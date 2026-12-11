import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

/// Reusable refresh button — FAB style ya normal style, dono support
/// Use: `useFab: true` for floating, `useFab: false` for inline button
class CommonRefreshButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isLoading;
  final String label;
  final IconData icon;
  final bool useFab;

  const CommonRefreshButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
    this.label = 'Refresh',
    this.icon = Icons.refresh,
    this.useFab = false,
  });

  Widget _iconContent() {
    if (isLoading) {
      return const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
      );
    }
    return Icon(icon, size: 18);
  }

  @override
  Widget build(BuildContext context) {
    if (useFab) {
      return FloatingActionButton.extended(
        onPressed: isLoading ? null : onPressed,
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: AppColors.white,
        icon: _iconContent(),
        label: Text(label),
      );
    }

    return ElevatedButton.icon(
      onPressed: isLoading ? null : onPressed,
      icon: _iconContent(),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: AppColors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}