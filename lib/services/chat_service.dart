import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// Firestore-backed direct messaging. Requires Firebase.initializeApp() and
/// an authenticated Firebase user before these methods are called.
class ChatService {
  ChatService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirebaseStorage? storage,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  final FirebaseStorage _storage;

  String get currentUid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to NOVA SOCIAL to use messages.');
    return user.uid;
  }

  String _chatId(String otherUid) {
    final ids = [currentUid, otherUid]..sort();
    return ids.join('_');
  }

  CollectionReference<Map<String, dynamic>> get _chats => _db.collection('chats');

  Stream<QuerySnapshot<Map<String, dynamic>>> watchChats() {
    return _chats
        .where('participantIds', arrayContains: currentUid)
        .orderBy('updatedAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMessages(String chatId) {
    return _chats
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots();
  }

  Future<String> openChat({
    required String otherUid,
    required String otherName,
  }) async {
    if (otherUid == currentUid) throw ArgumentError('You cannot message yourself.');
    final id = _chatId(otherUid);
    final ref = _chats.doc(id);
    final snapshot = await ref.get();
    if (!snapshot.exists) {
      await ref.set({
        'participantIds': [currentUid, otherUid]..sort(),
        'participantNames': {currentUid: _auth.currentUser?.displayName ?? 'NOVA member', otherUid: otherName},
        'lastMessage': '',
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return id;
  }

  Future<void> sendText({required String chatId, required String text}) async {
    final body = text.trim();
    if (body.isEmpty) return;
    await _sendMessage(chatId, {
      'type': 'text',
      'text': body,
    }, body);
  }

  Future<void> sendImage({required String chatId, required File image}) async {
    final uid = currentUid;
    final messageRef = _chats.doc(chatId).collection('messages').doc();
    final imageRef = _storage.ref('chats/$chatId/$uid-${messageRef.id}.jpg');
    final upload = await imageRef.putFile(image);
    final url = await upload.ref.getDownloadURL();
    await messageRef.set({
      'type': 'image',
      'imageUrl': url,
      'senderId': uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await _chats.doc(chatId).update({
      'lastMessage': 'Photo',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _sendMessage(
    String chatId,
    Map<String, dynamic> payload,
    String preview,
  ) async {
    final uid = currentUid;
    await _chats.doc(chatId).collection('messages').add({
      ...payload,
      'senderId': uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await _chats.doc(chatId).update({
      'lastMessage': preview,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
