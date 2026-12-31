import 'package:firebase_auth/firebase_auth.dart';

import '../repositories/user_repository.dart';
import '../utils/app_constants.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Register a new student or teacher
  Future<User?> register(
      String name,
      String email,
      String password, {
      String role = AppConstants.roleStudent,
      List<String> subjects = const [],
      }) async {
    try {
      UserCredential result =
      await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      User? user = result.user;

      if (user != null) {
        await user.updateDisplayName(name);
        await user.reload();

        final updatedUser = _auth.currentUser;

        // Save the role now, so the teacher and student logins stay separate
        try {
          await UserRepository().createProfile(
            uid: user.uid,
            name: name,
            email: email,
            role: role,
            subjects: subjects,
          );
        } catch (e) {
          if (role == AppConstants.roleTeacher) {
            await user.delete();
            throw Exception('Could not create the teacher account. Publish the new Firestore rules and try again.');
          }
          // A student profile is also made at first login, so sign up can go on
        }

        await updatedUser?.sendEmailVerification();
        await _auth.signOut();

        return updatedUser;
      }

      return null;
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? 'Registration failed');
    }
  }

  // Login existing student
  Future<User?> login(String email, String password) async {
    try {
      UserCredential result =
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      User? user = result.user;

      if (user != null) {
        await user.reload();
        user = _auth.currentUser;

        if (user != null && !user.emailVerified) {
          await _auth.signOut();
          throw Exception('Please verify your email first.');
        }
      }

      return user;
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? 'Login failed');
    }
  }

  // Forgot password
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Current logged-in user
  User? get currentUser => _auth.currentUser;
}
