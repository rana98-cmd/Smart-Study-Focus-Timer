import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';

class SignupScreen extends StatefulWidget {
  SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final AuthController authController = Get.put(AuthController());

  bool hidePassword = true;
  String role = AppConstants.roleStudent;

  // Teacher: the subjects they teach (5th semester list + their own)
  final customSubjectController = TextEditingController();
  final Set<String> teacherSubjects = <String>{};
  static const List<String> commonSubjects = AppConstants.semesterSubjects;

  bool get isTeacher => role == AppConstants.roleTeacher;

  void addCustomSubject() {
    final text = customSubjectController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      teacherSubjects.add(text);
      customSubjectController.clear();
    });
  }

  Future<void> register() async {
    if (nameController.text.trim().isEmpty ||
        emailController.text.trim().isEmpty ||
        passwordController.text.isEmpty ||
        confirmPasswordController.text.isEmpty) {
      Get.snackbar('Error', 'Please fill all fields');
      return;
    }

    if (!GetUtils.isEmail(emailController.text.trim())) {
      Get.snackbar('Error', 'Please enter a valid email address');
      return;
    }

    if (passwordController.text != confirmPasswordController.text) {
      Get.snackbar('Error', 'Passwords do not match');
      return;
    }

    if (passwordController.text.length < 6) {
      Get.snackbar('Error', 'Password must be at least 6 characters');
      return;
    }

    if (isTeacher && teacherSubjects.isEmpty) {
      Get.snackbar('Error', 'Please choose at least one subject you teach');
      return;
    }

    final error = await authController.register(
      nameController.text.trim(),
      emailController.text.trim(),
      passwordController.text,
      role: role,
      subjects: isTeacher ? teacherSubjects.toList() : const [],
    );

    if (error != null) {
      Get.snackbar('Registration Failed', error);
    } else {
      Get.snackbar(
        'Registration Successful',
        'Verification email sent. Please verify your email before login.',
        duration: const Duration(seconds: 5),
      );

      // Signup was opened from Login, so go back to it with the same tab chosen
      authController.loginRole.value = role;
      if (!mounted) return;
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    customSubjectController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Create Account'),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/icon/icon.png',
                    width: 80,
                    height: 80,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.school,
                      size: 65,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Center(
                child: Text(
                  'Join Smart Study',
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // I am a student / teacher
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: AppConstants.roleStudent,
                      label: Text('Student'),
                      icon: Icon(Icons.school_outlined),
                    ),
                    ButtonSegment(
                      value: AppConstants.roleTeacher,
                      label: Text('Teacher'),
                      icon: Icon(Icons.co_present_outlined),
                    ),
                  ],
                  selected: {role},
                  onSelectionChanged: (value) => setState(() => role = value.first),
                ),
              ),
              const SizedBox(height: 24),

              // Teacher picks the subjects they teach, or adds their own
              if (isTeacher) ...[
                const Text(
                  'Subjects you teach',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final subject in {...commonSubjects, ...teacherSubjects})
                      FilterChip(
                        label: Text(subject),
                        selected: teacherSubjects.contains(subject),
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            teacherSubjects.add(subject);
                          } else {
                            teacherSubjects.remove(subject);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: customSubjectController,
                        textCapitalization: TextCapitalization.words,
                        onSubmitted: (_) => addCustomSubject(),
                        decoration: const InputDecoration(
                          hintText: 'Add another subject',
                          prefixIcon: Icon(Icons.menu_book_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: addCustomSubject,
                      icon: const Icon(Icons.add),
                      tooltip: 'Add subject',
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],

              const Text('Full Name'),
              const SizedBox(height: 8),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  hintText: 'Enter your full name',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 18),
              const Text('Email Address'),
              const SizedBox(height: 8),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'Enter your email',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 18),
              const Text('Password'),
              const SizedBox(height: 8),
              TextField(
                controller: passwordController,
                obscureText: hidePassword,
                decoration: InputDecoration(
                  hintText: 'Create password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      hidePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        hidePassword = !hidePassword;
                      });
                    },
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 18),
              const Text('Confirm Password'),
              const SizedBox(height: 8),
              TextField(
                controller: confirmPasswordController,
                obscureText: hidePassword,
                decoration: const InputDecoration(
                  hintText: 'Confirm your password',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 28),
              Obx(
                    () => SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: authController.isLoading.value
                        ? null
                        : register,
                    child: authController.isLoading.value
                        ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                        : const Text(
                      'Create Account',
                      style: TextStyle(fontSize: 17),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 15),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Already have an account?'),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    child: const Text('Login'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
