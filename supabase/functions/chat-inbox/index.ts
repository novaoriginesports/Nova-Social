// Supabase Edge Function: authenticated, paginated chat inbox.
// Required secrets: SUPABASE_URL, SUPABASE_ANON_KEY, SUPABASE_SERVICE_ROLE_KEY.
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

  const url = new URL(req.url);
  const rawOffset = Number(url.searchParams.get("offset") ?? "0");
  const rawLimit = Number(url.searchParams.get("limit") ?? "30");
  if (!Number.isInteger(rawOffset) || rawOffset < 0 ||
      !Number.isInteger(rawLimit) || rawLimit < 1 || rawLimit > 50) {
    return json(400, { error: "invalid_pagination" });
  }
  const offset = rawOffset;
  const limit = rawLimit;

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return json(500, { error: "server_configuration_error" });
  }

  const authClient = createClient(supabaseUrl, anonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: { headers: { Authorization: `Bearer ${tokenMatch[1]}` } },
  });
  const { data: authData, error: authError } = await authClient.auth.getUser();
  if (authError || !authData.user) return json(401, { error: "invalid_session" });
  const userId = authData.user.id;

  // Elevated access is used only after JWT verification and is always scoped to userId.
  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  try {
    const { data: memberships, error: membershipError } = await admin
      .from("chat_members")
      .select("chat_id")
      .eq("user_id", userId)
      .order("chat_id", { ascending: true })
      .range(offset, offset + limit);
    if (membershipError) throw membershipError;

    const rows = memberships ?? [];
    const hasMore = rows.length > limit;
    const page = rows.slice(0, limit);
    const chatIds = [...new Set(page.map((row) => row.chat_id))];
    if (chatIds.length === 0) {
      return json(200, { conversations: [], next_offset: null, has_more: false });
    }

    const [memberResult, chatResult] = await Promise.all([
      admin.from("chat_members")
        .select("chat_id,user_id")
        .in("chat_id", chatIds)
        .neq("user_id", userId),
      admin.from("chats")
        .select("id,created_at,last_message_at")
        .in("id", chatIds),
    ]);
    if (memberResult.error) throw memberResult.error;
    if (chatResult.error) throw chatResult.error;

    const members = memberResult.data ?? [];
    const otherIds = [...new Set(members.map((row) => row.user_id))];
    const { data: profiles, error: profileError } = otherIds.length
      ? await admin.from("profiles")
          .select("id,username,display_name,avatar_url")
          .in("id", otherIds)
      : { data: [], error: null };
    if (profileError) throw profileError;

    // Fetch one latest message per chat. A global LIMIT can silently omit
    // previews for older conversations when the account has many chats.
    const latestResults = await Promise.all(chatIds.map(async (chatId) => {
      const result = await admin.from("messages")
        .select("id,chat_id,sender_id,body,message_type,created_at")
        .eq("chat_id", chatId)
        .order("created_at", { ascending: false })
        .limit(1)
        .maybeSingle();
      if (result.error) throw result.error;
      return [chatId, result.data] as const;
    }));

    const profileById = new Map((profiles ?? []).map((profile) => [profile.id, profile]));
    const chatById = new Map((chatResult.data ?? []).map((chat) => [chat.id, chat]));
    const latestByChat = new Map(latestResults);
    const firstOtherByChat = new Map<string, string>();
    for (const member of members) {
      if (!firstOtherByChat.has(member.chat_id)) firstOtherByChat.set(member.chat_id, member.user_id);
    }

    const conversations = chatIds.flatMap((chatId) => {
      const otherId = firstOtherByChat.get(chatId);
      if (!otherId) return [];
      const profile = profileById.get(otherId);
      const chat = chatById.get(chatId);
      const latest = latestByChat.get(chatId);
      return [{
        chat_id: chatId,
        other_user_id: otherId,
        username: profile?.username ?? null,
        display_name: profile?.display_name ?? profile?.username ?? "NOVA user",
        avatar_url: profile?.avatar_url ?? null,
        last_message_id: latest?.id ?? null,
        last_message_body: latest?.body ?? null,
        last_message_type: latest?.message_type ?? null,
        last_message_sender_id: latest?.sender_id ?? null,
        last_message_at: latest?.created_at ?? chat?.last_message_at ?? null,
      }];
    });

    conversations.sort((a, b) => {
      const aTime = a.last_message_at ? Date.parse(String(a.last_message_at)) : 0;
      const bTime = b.last_message_at ? Date.parse(String(b.last_message_at)) : 0;
      return bTime - aTime;
    });

    return json(200, {
      conversations,
      next_offset: hasMore ? offset + limit : null,
      has_more: hasMore,
    });
  } catch (error) {
    console.error("chat-inbox failed", error);
    return json(500, { error: "inbox_unavailable" });
  }
});
