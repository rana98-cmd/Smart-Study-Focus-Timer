import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../models/user_model.dart';
import '../repositories/user_repository.dart';
import '../utils/app_constants.dart';

/// Holds the logged-in user's Firestore profile and role (student / teacher).
class UserController extends GetxController {
  final UserRepository _repo = UserRepository();

  final Rxn<UserModel> user = Rxn<UserModel>();
  StreamSubscription<UserModel?>? _sub;

  // Completes once the profile document exists, so other code can wait for it
  final Completer<void> _ready = Completer<void>();
  Future<void> get ready => _ready.future;

  bool get isTeacher => user.value?.isTeacher ?? false;
  String get roleLabel => isTeacher ? 'Teacher' : 'Student';

  // Teacher ne signup par jo subjects chune
  bool get hasOwnSubjects =>
      (user.value?.subjects ?? const <String>[]).isNotEmpty;

  // Teacher sirf in subjects ka data bhej sakta hai. Purane teacher account
  // mein subjects save nahi, to semester ki list, taake wo bhi post kar sake.
  List<String> get teacherSubjects {
    final own = user.value?.subjects ?? const <String>[];
    return own.isNotEmpty ? own : AppConstants.semesterSubjects;
  }

  // Post ko edit ya delete sirf usi subject ka teacher kar sakta hai
  bool canManageSubject(String subject) {
    if (!isTeacher) return false;
    final wanted = subject.trim().toLowerCase();
    return teacherSubjects.any((s) => s.trim().toLowerCase() == wanted);
  }

  @override
  void onInit() {
    super.onInit();
    _start();
  }

  Future<void> _start() async {
    final current = FirebaseAuth.instance.currentUser;
    if (current == null) {
      _ready.complete();
      return;
    }

    try {
      await _repo.ensureUser(
        uid: current.uid,
        name: current.displayName ?? '',
        email: current.email ?? '',
      );
    } catch (_) {
      // Offline or Firestore not set up yet: the app still works as a student
    } finally {
      if (!_ready.isCompleted) _ready.complete();
    }

    _sub = _repo.watchUser(current.uid).listen(
          (profile) => user.value = profile,
          onError: (_) {},
        );
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }
}
