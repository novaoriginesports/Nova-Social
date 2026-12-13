import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class UserProfileService {
  UserProfileService({FirebaseFirestore? db, FirebaseAuth? auth, FirebaseStorage? storage})
      : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  final FirebaseStorage _storage;

  String get uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to manage your NOVA profile.');
    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> get _profile => _db.collection('users').doc(uid);

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchProfile() => _profile.snapshots();

  Future<Map<String, dynamic>> loadOrCreate() async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to manage your NOVA profile.');
    final ref = _db.collection('users').doc(user.uid);
    final snapshot = await ref.get();
    if (!snapshot.exists) {
      final data = {
        'uid': user.uid,
        'displayName': user.displayName ?? 'NOVA Creator',
        'username': (user.email?.split('@').first ?? 'nova_user').replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_'),
        'email': user.email ?? '',
        'bio': 'Welcome to my NOVA SOCIAL profile ✨',
        'photoUrl': user.photoURL ?? '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await ref.set(data);
      return data;
    }
    return snapshot.data() ?? <String, dynamic>{};
  }

  Future<void> save({
    required String displayName,
    required String username,
    required String bio,
  }) async {
    await _profile.set({
      'uid': uid,
      'displayName': displayName.trim(),
      'username': username.trim().replaceFirst(RegExp(r'^@'), ''),
      'bio': bio.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await _auth.currentUser?.updateDisplayName(displayName.trim());
  }

  Future<String> uploadAvatar(File image) async {
    final ref = _storage.ref('users/$uid/profile/avatar.jpg');
    await ref.putFile(image, SettableMetadata(contentType: 'image/jpeg'));
    final url = await ref.getDownloadURL();
    await _profile.set({
      'photoUrl': url,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await _auth.currentUser?.updatePhotoURL(url);
    return url;
  }
}
