import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../utils/app_constants.dart';

/// Data layer for the "users" collection.
class UserRepository {
  final CollectionReference<Map<String, dynamic>> _users =
      FirestoreService.collection(AppConstants.usersCollection);

  /// Creates the user's profile the first time they log in.
  /// Accounts made before sign-up saved a role become students.
  Future<void> ensureUser({
    required String uid,
    required String name,
    required String email,
  }) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists) {
      await _users.doc(uid).set({
        'name': name,
        'email': email,
        'role': AppConstants.roleStudent,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  /// Saves the profile at sign up, with the role the person chose (student or teacher).
  Future<void> createProfile({
    required String uid,
    required String name,
    required String email,
    required String role,
    List<String> subjects = const [],
  }) async {
    await _users.doc(uid).set({
      'name': name,
      'email': email,
      'role': role,
      if (subjects.isNotEmpty) 'subjects': subjects,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// "student" or "teacher" (older accounts without a profile are students).
  Future<String> getRole(String uid) async {
    final doc = await _users.doc(uid).get();
    final role = doc.data()?['role'];
    return role is String && role.isNotEmpty ? role : AppConstants.roleStudent;
  }

  /// Live profile (so a role change in Firestore shows instantly)
  Stream<UserModel?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map(
          (doc) => doc.exists ? UserModel.fromDoc(doc) : null,
        );
  }

  /// Saves this device's FCM token so the backend can reach it.
  Future<void> saveFcmToken(String uid, String token) async {
    await _users.doc(uid).set(
      {
        'fcmToken': token,
        'tokenUpdatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}
