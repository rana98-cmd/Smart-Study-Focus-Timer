import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/user_controller.dart';
import '../../utils/app_constants.dart';

/// Post (assignment, exam ya class) ka Subject: teacher sirf wohi subjects
/// chun sakta hai jo us ne signup par chune the. Apna koi aur subject likhne
/// ka option nahi, is liye wo sirf apne subject ka data bhejta hai.
class TeacherSubjectField extends StatelessWidget {
  final TextEditingController controller;

  const TeacherSubjectField({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<UserController>()) {
      return _field(AppConstants.semesterSubjects, false);
    }
    final userC = Get.find<UserController>();
    return Obx(() => _field(userC.teacherSubjects, userC.hasOwnSubjects));
  }

  Widget _field(List<String> subjects, bool ownSubjects) {
    // Har subject sirf ek dafa (dropdown mein do jaise naam nahi chal sakte)
    final items = <String>{
      for (final s in subjects)
        if (s.trim().isNotEmpty) s.trim(),
    }.toList();

    // Edit karte waqt purana subject list mein ho to wohi chuna hua dikhe
    final current = controller.text.trim();
    final String? initial = items.contains(current) ? current : null;

    return DropdownButtonFormField<String>(
      key: ValueKey<String>(items.join('|')),
      initialValue: initial,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Subject',
        prefixIcon: const Icon(Icons.book_outlined),
        border: const OutlineInputBorder(),
        helperText: ownSubjects
            ? 'Only the subjects you teach'
            : 'No subjects on your profile, showing the semester list',
        helperMaxLines: 2,
      ),
      items: [
        for (final s in items)
          DropdownMenuItem<String>(
            value: s,
            child: Text(s, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (value) => controller.text = value ?? '',
      validator: (value) =>
          (value == null || value.isEmpty) ? 'Please choose your subject' : null,
    );
  }
}
