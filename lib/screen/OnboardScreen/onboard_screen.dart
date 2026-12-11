import 'package:flutter/material.dart';
import '../../network/app_routes.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_strings.dart';

class OnboardScreen extends StatelessWidget {
  const OnboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/bg/splash.png', fit: BoxFit.cover),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.white.withOpacity(0.8),
                  AppColors.white.withOpacity(0.3),
                  AppColors.transparent,
                  AppColors.black.withOpacity(0.1),
                ],
                stops: const [0.0, 0.4, 0.7, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 20),
                            const Text(AppStrings.onboardWelcome, style: TextStyle(fontSize: 24, color: AppColors.primaryGreen, fontWeight: FontWeight.w600)),
                            const Text(
                              AppStrings.appNameFirst + AppStrings.appNameSecond,
                              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppColors.primaryGreen, height: 1.1),
                            ),
                            const SizedBox(height: 4),
                            const Text(AppStrings.tourism, style: TextStyle(fontSize: 14, letterSpacing: 4, fontWeight: FontWeight.w600, color: AppColors.primaryGreen)),
                            const SizedBox(height: 8),
                            const Text(AppStrings.onboardSubtitle, style: TextStyle(fontSize: 14, color: AppColors.primaryGreen)),
                            const SizedBox(height: 40),
                            Center(
                              child: Image.asset('assets/logo/logo.png', height: 70, fit: BoxFit.contain),
                            ),
                            const SizedBox(height: 30),

                            _buildFeatureItem(icon: Icons.map_outlined, title: AppStrings.feature1Title, description: AppStrings.feature1Desc),
                            const SizedBox(height: 24),
                            _buildFeatureItem(icon: Icons.shield_outlined, title: AppStrings.feature2Title, description: AppStrings.feature2Desc),
                            const SizedBox(height: 24),
                            _buildFeatureItem(icon: Icons.star_border, title: AppStrings.feature3Title, description: AppStrings.feature3Desc),

                            const Spacer(),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () => Navigator.pushReplacementNamed(context, AppRoutes.home),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryGreen,
                                  foregroundColor: AppColors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                  elevation: 0,
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(AppStrings.getStarted, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                                    SizedBox(width: 8),
                                    Icon(Icons.arrow_forward, size: 18),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem({required IconData icon, required String title, required String description}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.bgCream,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primaryGold.withOpacity(0.5), width: 1),
          ),
          child: Icon(icon, color: AppColors.primaryGreen, size: 24),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primaryGreen, height: 1.2)),
              const SizedBox(height: 4),
              Text(description, style: TextStyle(fontSize: 11, color: AppColors.primaryGreen.withOpacity(0.8), height: 1.3)),
            ],
          ),
        ),
      ],
    );
  }
}