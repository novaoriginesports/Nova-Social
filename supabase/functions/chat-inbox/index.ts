// Supabase Edge Function: authenticated, privacy-preserving chat inbox.
// Required function secrets: SUPABASE_URL, SUPABASE_ANON_KEY, SUPABASE_SERVICE_ROLE_KEY.
// The service-role client is server-only and is used only after JWT verification.

import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};

function json(status: number, body: unknown) {
  return new Response(JSON.stringify(body), { status, headers: corsHeaders });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });

  const authorization = req.headers.get("Authorization") ?? "";
  const tokenMatch = authorization.match(/^Bearer\s+(.+)$/i);
  if (!tokenMatch) return json(401, { error: "missing_bearer_token" });

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return json(500, { error: "server_configuration_error" });
  }

  // Verify the caller's JWT with Supabase Auth before using elevated access.
  const authClient = createClient(supabaseUrl, anonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: { headers: { Authorization: `Bearer ${tokenMatch[1]}` } },
  });
  const { data: authData, error: authError } = await authClient.auth.getUser();
  if (authError || !authData.user) return json(401, { error: "invalid_session" });
  const userId = authData.user.id;

  // This client bypasses RLS. Never trust a user ID from request JSON;
  // all queries below are anchored to the identity verified above.
  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  try {
    const { data: ownMemberships, error: ownError } = await admin
      .from("chat_members")
      .select("chat_id")
      .eq("user_id", userId);
    if (ownError) throw ownError;

    const chatIds = [...new Set((ownMemberships ?? []).map((row) => row.chat_id))];
    if (chatIds.length === 0) return json(200, { conversations: [] });

    const [memberResult, chatResult, messageResult] = await Promise.all([
      admin.from("chat_members").select("chat_id,user_id").in("chat_id", chatIds).neq("user_id", userId),
      admin.from("chats").select("id,created_at,last_message_at").in("id", chatIds),
      admin.from("messages").select("id,chat_id,sender_id,body,message_type,created_at")
        .in("chat_id", chatIds).order("created_at", { ascending: false }).limit(500),
    ]);
    if (memberResult.error) throw memberResult.error;
    if (chatResult.error) throw chatResult.error;
    if (messageResult.error) throw messageResult.error;

    const otherMembers = memberResult.data ?? [];
    const otherIds = [...new Set(otherMembers.map((row) => row.user_id))];
    const { data: profiles, error: profileError } = otherIds.length
      ? await admin.from("profiles")
          .select("id,username,display_name,avatar_url")
          .in("id", otherIds)
      : { data: [], error: null };
    if (profileError) throw profileError;

    const profileById = new Map((profiles ?? []).map((profile) => [profile.id, profile]));
    const chatById = new Map((chatResult.data ?? []).map((chat) => [chat.id, chat]));
    const latestByChat = new Map<string, Record<string, unknown>>();
    for (const message of messageResult.data ?? []) {
      if (!latestByChat.has(message.chat_id)) latestByChat.set(message.chat_id, message);
    }

    const conversations = otherMembers.map((member) => {
      const profile = profileById.get(member.user_id);
      const chat = chatById.get(member.chat_id);
      const latest = latestByChat.get(member.chat_id);
      return {
        chat_id: member.chat_id,
        other_user_id: member.user_id,
        username: profile?.username ?? null,
        display_name: profile?.display_name ?? profile?.username ?? "NOVA user",
        avatar_url: profile?.avatar_url ?? null,
        last_message_id: latest?.id ?? null,
        last_message_body: latest?.body ?? null,
        last_message_type: latest?.message_type ?? null,
        last_message_sender_id: latest?.sender_id ?? null,
        last_message_at: latest?.created_at ?? chat?.last_message_at ?? null,
      };
    }).filter((item) => item.display_name !== "NOVA user" || item.other_user_id);

    conversations.sort((a, b) => {
      const aTime = a.last_message_at ? Date.parse(String(a.last_message_at)) : 0;
      const bTime = b.last_message_at ? Date.parse(String(b.last_message_at)) : 0;
      return bTime - aTime;
    });

    return json(200, { conversations });
  } catch (error) {
    console.error("chat-inbox failed", error);
    return json(500, { error: "inbox_unavailable" });
  }
});
