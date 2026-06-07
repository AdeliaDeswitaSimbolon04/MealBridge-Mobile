import 'package:flutter/material.dart';

class AppColors {
  // ── Pastel Palette ──────────────────────────────────────────
  static const Color primary       = Color(0xFF6BAE75);  // Pastel Green
  static const Color primaryLight  = Color(0xFFA8D5A2);  // Light Mint
  static const Color primaryPale   = Color(0xFFE8F5E9);  // Pale Mint bg

  static const Color secondary     = Color(0xFFFF9A3C);  // Pastel Orange
  static const Color secondaryLight= Color(0xFFFFCC80);  // Light Orange
  static const Color secondaryPale = Color(0xFFFFF3E0);  // Pale Orange bg

  static const Color cream         = Color(0xFFFAF3E0);  // Warm Cream
  static const Color creamLight    = Color(0xFFFFFBF0);  // Off-white cream
  static const Color creamDark     = Color(0xFFF0E6C8);  // Darker cream

  // ── Text ────────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF2D4A35);  // Deep forest green
  static const Color textSecondary = Color(0xFF5C7A5E);  // Muted green
  static const Color subtitle      = Color(0xFF8FAE8F);  // Soft grey-green

  // ── Utility ─────────────────────────────────────────────────
  static const Color border        = Color(0xFFDEEDD6);  // Soft green border
  static const Color success       = Color(0xFF6BAE75);
  static const Color warning       = Color(0xFFFF9A3C);
  static const Color danger        = Color(0xFFE57373);  // Soft red
  static const Color info          = Color(0xFF64B5F6);  // Soft blue

  // ── Surface ─────────────────────────────────────────────────
  static const Color cardBg        = Color(0xFFFFFFFF);
  static const Color scaffold      = Color(0xFFFAF7F0);  // Warm cream scaffold

  // ── Gradients ───────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6BAE75), Color(0xFF95C77A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient orangeGradient = LinearGradient(
    colors: [Color(0xFFFF9A3C), Color(0xFFFFB347)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient warmGradient = LinearGradient(
    colors: [Color(0xFF6BAE75), Color(0xFFFF9A3C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient creamGradient = LinearGradient(
    colors: [Color(0xFFFAF3E0), Color(0xFFFFF8EE)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
