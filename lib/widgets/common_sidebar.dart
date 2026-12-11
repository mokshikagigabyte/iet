import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';
import '../utils/app_icons.dart';
import '../services/auth_service.dart';
import '../network/app_routes.dart';

class CommonSidebar extends StatelessWidget {
  final String userName;
  final String userEmail;
  final String? profileImage;

  const CommonSidebar({
    super.key,
    this.userName = 'Mahak Dhanotiya',
    this.userEmail = 'mahak@email.com',
    this.profileImage,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.primaryGreen,
      child: Stack(
        children: [
          // 1. बैकग्राउंड इमेज (लोकल एसेट)
          Positioned.fill(
            child: Image.asset(
              'assets/images/dest_udaipur.png', // 👈 इस इमेज को डाउनलोड करके assets/images/ में रखें
              fit: BoxFit.cover,
            ),
          ),

          // 2. ग्रेडिएंट ओवरले (डार्क ग्रीन से ट्रांसपेरेंट)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primaryGreen.withOpacity(0.98),
                    AppColors.primaryGreen.withOpacity(0.95),
                    AppColors.primaryGreen.withOpacity(0.85),
                    AppColors.primaryGreen.withOpacity(0.4),
                  ],
                  stops: const [0.0, 0.4, 0.7, 1.0],
                ),
              ),
            ),
          ),

          // 3. फोरग्राउंड कंटेंट
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // क्लोज़ बटन
                Padding(
                  padding: const EdgeInsets.only(right: 16.0, top: 8.0),
                  child: Align(
                    alignment: Alignment.topRight,
                    child: IconButton(
                      icon: const Icon(AppIcons.close, color: AppColors.white, size: 24),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),

                // लोगो एरिया
                Center(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/logo/logo.png',
                            height: 30,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'India Excursion',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppStrings.tagline,
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.white.withOpacity(0.7),
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // यूज़र प्रोफाइल कार्ड
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
                    decoration: BoxDecoration(
                      color: AppColors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          // लोकल अवतार
                          backgroundImage: AssetImage(profileImage ?? 'assets/images/ai_banner'),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                userName,
                                style: const TextStyle(
                                  color: AppColors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                userEmail,
                                style: const TextStyle(
                                  color: AppColors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          AppIcons.chevronRight,
                          color: AppColors.white.withOpacity(0.7),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // मेन्यू आइटम्स
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    children: [
                      _buildMenuItem(
                        context,
                        icon: AppIcons.home,
                        title: AppStrings.navHome,
                        isActive: true,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushReplacementNamed(context, AppRoutes.home);
                        },
                      ),
                      _buildMenuItem(
                        context,
                        icon: AppIcons.destinations,
                        title: 'Explore Destinations',
                      ),
                      _buildMenuItem(
                        context,
                        icon: AppIcons.smartToy,
                        title: 'AI Travel Assistant',
                      ),
                      _buildMenuItem(
                        context,
                        icon: AppIcons.calendar,
                        title: 'My Trip / Itinerary',
                      ),
                      _buildMenuItem(
                        context,
                        icon: AppIcons.favorite,
                        title: 'Saved Places',
                      ),
                      _buildMenuItem(
                        context,
                        icon: AppIcons.safety,
                        title: 'Safety & Emergency',
                      ),
                      _buildMenuItem(
                        context,
                        icon: AppIcons.guide,
                        title: 'Travel Guide',
                        trailing: Icon(
                          AppIcons.arrowDown,
                          color: AppColors.white.withOpacity(0.8),
                          size: 20,
                        ),
                      ),
                      _buildMenuItem(
                        context,
                        icon: AppIcons.scam,
                        title: 'Report a Scam',
                      ),

                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                        child: Divider(
                          color: AppColors.primaryGold.withOpacity(0.3),
                          thickness: 1,
                        ),
                      ),

                      _buildMenuItem(
                        context,
                        icon: AppIcons.help,
                        title: 'Help & Support',
                      ),
                      _buildMenuItem(
                        context,
                        icon: AppIcons.info,
                        title: 'About the App',
                      ),

                      // लॉगआउट
                      ListTile(
                        leading: const Icon(AppIcons.logout, color: AppColors.errorRed),
                        title: const Text(
                          'Logout',
                          style: TextStyle(color: AppColors.errorRed, fontWeight: FontWeight.w600),
                        ),
                        onTap: () async {
                          Navigator.pop(context);
                          await AuthService.logout();
                          if (context.mounted) {
                            Navigator.pushReplacementNamed(context, AppRoutes.login);
                          }
                        },
                      ),

                      const SizedBox(height: 80), // एडिट बटन के लिए जगह
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 4. नीचे बाईं ओर 'Edit' बटन
          Positioned(
            left: 24,
            bottom: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.black.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Text(
                'Edit',
                style: TextStyle(
                  color: AppColors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // रीयूज़ेबल मेन्यू आइटम
  Widget _buildMenuItem(
      BuildContext context, {
        required IconData icon,
        required String title,
        bool isActive = false,
        Widget? trailing,
        VoidCallback? onTap,
      }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: isActive ? AppColors.primaryGold.withOpacity(0.15) : AppColors.transparent,
        borderRadius: BorderRadius.circular(20),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 0.0),
        dense: true,
        leading: Icon(
          icon,
          color: isActive ? AppColors.primaryGold : AppColors.white,
          size: 22,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isActive ? AppColors.white : AppColors.white.withOpacity(0.9),
            fontSize: 13,
            fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        trailing: trailing,
        onTap: onTap ?? () => Navigator.pop(context),
      ),
    );
  }
}