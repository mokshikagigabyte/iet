import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';          // ✅ NEW
import '../../network/api_service.dart';                    // ✅ NEW
import '../../network/app_routes.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_strings.dart';
import '../../utils/app_icons.dart';
import '../../widgets/common_navigation.dart';
import '../../widgets/common_home_widgets.dart';
import '../../widgets/common_sidebar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  // ✅ Dynamic user info
  String  _userName  = 'Traveler';
  String? _userEmail;
  String? _avatarUrl;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  /// Greeting के लिए user का नाम fetch करता है।
  /// Priority:
  ///   1. Google login → FirebaseAuth.currentUser.displayName
  ///   2. Email/Register → backend fullName (AppUser)
  ///   3. Fallback → email का prefix
  ///   4. सब fail → "Traveler"
  Future<void> _loadUser() async {
    final fbUser = FirebaseAuth.instance.currentUser;

    String? name  = fbUser?.displayName;
    String? photo = fbUser?.photoURL;
    String? email = fbUser?.email;

    // Register flow → displayName null होगा, backend से fullName लो
    if ((name == null || name.trim().isEmpty) && fbUser != null) {
      try {
        final res = await ApiService.getMyProfile();
        if (res.ok && res.data != null) {
          final n = res.data!.fullName.trim();
          if (n.isNotEmpty) name = n;

          final p = res.data!.profileImage;
          if ((photo == null || photo.isEmpty) && p != null && p.isNotEmpty) {
            photo = p;
          }
          if (email == null || email.isEmpty) email = res.data!.email;
        }
      } catch (_) {
        // silent — fallback नीचे cover करेगा
      }
    }

    // अगर नाम अभी भी नहीं मिला → email prefix से
    if ((name == null || name.trim().isEmpty) &&
        email != null &&
        email.isNotEmpty) {
      final at = email.indexOf('@');
      name = at > 0 ? email.substring(0, at) : email;
    }

    if (!mounted) return;
    setState(() {
      _userName  = _formatName(name);
      _userEmail = email;
      _avatarUrl = photo;
    });
  }

  /// First word लेता है और Proper Case करता है।
  /// "Mahak Jain" → "Mahak" | "mahak" → "Mahak"
  String _formatName(String? raw) {
    if (raw == null) return 'Traveler';
    final t = raw.trim();
    if (t.isEmpty) return 'Traveler';
    final first = t.split(RegExp(r'\s+')).first;
    if (first.isEmpty) return 'Traveler';
    return first[0].toUpperCase() + first.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ✅ Dynamic Sidebar
      drawer: CommonSidebar(
        userName: _userName,
        userEmail: _userEmail ?? '',
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),

                // ==========================================
                // TOP APP BAR
                // ==========================================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Builder(
                      builder: (context) => IconButton(
                        icon: const Icon(
                          AppIcons.menu,
                          color: AppColors.primaryGreen,
                        ),
                        onPressed: () => Scaffold.of(context).openDrawer(),
                      ),
                    ),
                    Column(
                      children: [
                        Image.asset(
                          'assets/logo/logo.png',
                          height: 35,
                          fit: BoxFit.contain,
                        ),
                        const Text(
                          AppStrings.appNameFirst + AppStrings.appNameSecond,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                        const Text(
                          'TOURISM',
                          style: TextStyle(
                            fontSize: 8,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ],
                    ),
                    Stack(
                      children: [
                        const Icon(
                          AppIcons.notification,
                          color: AppColors.primaryGreen,
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: AppColors.red,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 8,
                              minHeight: 8,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // ==========================================
                // GREETING + PROFILE — ✅ Dynamic
                // ==========================================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hello, $_userName',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          AppStrings.homeSubGreeting,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ],
                    ),
                    // ✅ Google photo मिली तो वो, वरना default asset
                    CommonAvatar(
                      imageUrl: (_avatarUrl != null && _avatarUrl!.isNotEmpty)
                          ? _avatarUrl!
                          : 'assets/images/user_avatar.png',
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // ==========================================
                // SEARCH BAR — tap → Explore
                // ==========================================
                GestureDetector(
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.explore),
                  child: AbsorbPointer(
                    child: CommonSearchBar(
                      hintText: AppStrings.searchHint,
                      onChanged: (_) {},
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // ==========================================
                // AI BANNER
                // ==========================================
                Container(
                  width: double.infinity,
                  height: 140,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    image: const DecorationImage(
                      image: AssetImage('assets/images/ai_banner.png'),
                      fit: BoxFit.cover,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          AppColors.primaryGreen.withOpacity(0.9),
                          AppColors.primaryGreen.withOpacity(0.4),
                          AppColors.transparent,
                        ],
                      ),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          AppStrings.aiBannerTitle,
                          style: TextStyle(
                            color: AppColors.lightTan,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => Navigator.pushNamed(
                              context, AppRoutes.aiPlanner),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryGold,
                            foregroundColor: AppColors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                AppStrings.aiBannerButton,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(AppIcons.arrowForward, size: 12),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // ==========================================
                // GRID MENU
                // ==========================================
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.2,
                  children: [
                    HomeGridItem(
                      icon: AppIcons.destinations,
                      title: AppStrings.gridExplore,
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.explore),
                    ),
                    HomeGridItem(
                      icon: AppIcons.aiPlanner,
                      title: AppStrings.gridAi,
                      isSelected: true,
                      onTap: () => Navigator.pushNamed(
                          context, AppRoutes.aiPlanner),
                    ),
                    HomeGridItem(
                      icon: AppIcons.travelSafety,
                      title: AppStrings.gridSafety,
                      onTap: () {},
                    ),
                    HomeGridItem(
                      icon: AppIcons.scamProtection,
                      title: AppStrings.gridScam,
                      onTap: () {},
                    ),
                    HomeGridItem(
                      icon: AppIcons.culture,
                      title: AppStrings.gridCulture,
                      onTap: () {},
                    ),
                    HomeGridItem(
                      icon: AppIcons.emergency,
                      title: AppStrings.gridEmergency,
                      onTap: () {},
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // ==========================================
                // POPULAR DESTINATIONS — header + See All
                // ==========================================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      AppStrings.popularDestinations,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, AppRoutes.explore),
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Row(
                        children: [
                          Text(
                            AppStrings.seeAll,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.primaryGold,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Icon(
                            AppIcons.arrowForward,
                            size: 14,
                            color: AppColors.primaryGold,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // ==========================================
                // DESTINATIONS LIST (tap → Explore)
                // ==========================================
                SizedBox(
                  height: 100,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.explore,
                        ),
                        child: const DestinationCard(
                          name: 'Udaipur',
                          imageUrl: 'assets/images/dest_udaipur.png',
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.explore,
                        ),
                        child: const DestinationCard(
                          name: 'Jaipur',
                          imageUrl: 'assets/images/dest_jaipur.png',
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.explore,
                        ),
                        child: const DestinationCard(
                          name: 'Kerala',
                          imageUrl: 'assets/images/dest_kerala.png',
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),

      // ==========================================
      // BOTTOM NAV
      // ==========================================
      bottomNavigationBar: CommonBottomNav(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index == 1) {
            Navigator.pushReplacementNamed(context, AppRoutes.explore);
            return;
          }
          if (index == _currentIndex) return;
          setState(() => _currentIndex = index);
        },
      ),
    );
  }
}