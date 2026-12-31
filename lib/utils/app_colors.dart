import 'package:flutter/material.dart';

/// App ke saare brand colors ek jagah. Ye app icon ke indigo se liye gaye hain.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF4F46E5); // indigo
  static const Color primaryDark = Color(0xFF3730A3); // dark indigo (cards)
  static const Color secondary = Color(0xFF3730A3); // icon gradient ka dark indigo
  static const Color primaryLight = Color(0xFFE0E7FF); // halka indigo background
  static const Color primarySoft = Color(0xFFA5B4FC); // chart ki halki bars
  static const Color warning = Color(0xFFD97706); // pehli distraction
  static const Color danger = Color(0xFFDC2626); // session fail / overdue

  // Splash screen ka gradient (app icon jaisa)
  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFF4F46E5), Color(0xFF3730A3)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
