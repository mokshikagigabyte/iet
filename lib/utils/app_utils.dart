import 'package:flutter/material.dart';

class AppUtils {
  // ---------- EMAIL VALIDATION ----------
  static bool isValidEmail(String email) {
    final re = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$');
    return re.hasMatch(email.trim());
  }

  // ---------- PHONE VALIDATION (India 10-digit) ----------
  static bool isValidPhone(String phone) {
    final re = RegExp(r'^[6-9]\d{9}$');
    return re.hasMatch(phone.trim());
  }

  // ---------- PASSWORD STRENGTH ----------
  static bool isStrongPassword(String pass) => pass.length >= 6;

  // ---------- SAFE NAVIGATION ----------
  static void go(BuildContext ctx, String route) {
    Navigator.pushNamedAndRemoveUntil(ctx, route, (_) => false);
  }

  static void push(BuildContext ctx, String route) {
    Navigator.pushNamed(ctx, route);
  }

  // ---------- SNACKBAR ----------
  static void snack(BuildContext ctx, String msg,
      {bool isError = false, Color? color}) {
    if (!ctx.mounted) return;
    ScaffoldMessenger.of(ctx).hideCurrentSnackBar();
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: color ??
          (isError ? const Color(0xFFE53935) : const Color(0xFF0F3E35)),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      duration: const Duration(seconds: 3),
    ));
  }

  // ---------- LOADING DIALOG ----------
  static void showLoader(BuildContext ctx) {
    showDialog(
      context: ctx,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: Color(0xFF0F3E35)),
      ),
    );
  }

  static void hideLoader(BuildContext ctx) {
    if (Navigator.canPop(ctx)) Navigator.pop(ctx);
  }

  // ---------- DATE FORMAT ----------
  static String formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-${d.year}';

  // ---------- INITIALS (avatar के लिए) ----------
  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}