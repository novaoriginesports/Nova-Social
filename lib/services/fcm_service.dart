import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FcmService {
  FcmService._();
  static final FcmService instance = FcmService._();
  StreamSubscription<String>? _tokenSubscription;

  Future<void> registerCurrentDevice() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);
    final token = await messaging.getToken();
    if (token != null && token.isNotEmpty) {
      await _saveToken(client, user.id, token);
    }

    await _tokenSubscription?.cancel();
    _tokenSubscription = messaging.onTokenRefresh.listen((newToken) async {
      final currentUser = client.auth.currentUser;
      if (currentUser != null && newToken.isNotEmpty) {
        await _saveToken(client, currentUser.id, newToken);
      }
    });
  }

  Future<void> _saveToken(SupabaseClient client, String userId, String token) async {
    await client.from('device_tokens').upsert({
      'user_id': userId,
      'token': token,
      'platform': 'android',
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'token');
  }

  Future<void> unregisterCurrentDevice() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    final token = await FirebaseMessaging.instance.getToken();
    if (user != null && token != null) {
      await client.from('device_tokens').delete().eq('user_id', user.id).eq('token', token);
    }
    await _tokenSubscription?.cancel();
    _tokenSubscription = null;
  }
}
