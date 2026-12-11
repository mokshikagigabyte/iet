import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../utils/app_icons.dart';

// ============================================================
// 1. SEARCH BAR
// ============================================================
class CommonSearchBar extends StatelessWidget {
  final String hintText;
  final Function(String)? onChanged;

  /// अगर true है → TextField edit नहीं होगा, सिर्फ़ tap register होगा।
  /// HomeScreen में tap → Explore पर भेजने के लिए use करें।
  final bool readOnly;

  /// `readOnly = true` के साथ tap handler
  final VoidCallback? onTap;

  const CommonSearchBar({
    super.key,
    required this.hintText,
    this.onChanged,
    this.readOnly = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        readOnly: readOnly,
        onTap: onTap,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(fontSize: 12, color: AppColors.grey),
          icon: const Icon(AppIcons.search, color: AppColors.grey, size: 20),
          suffixIcon:
          const Icon(AppIcons.filter, color: AppColors.grey, size: 20),
          border: InputBorder.none,
        ),
      ),
    );
  }
}

// ============================================================
// 2. CIRCULAR AVATAR
// ============================================================
class CommonAvatar extends StatelessWidget {
  final String imageUrl;
  final double radius;

  const CommonAvatar({super.key, required this.imageUrl, this.radius = 24});

  @override
  Widget build(BuildContext context) {
    // Local asset तो सीधे; अगर URL http से शुरू हो तो NetworkImage
    final isNetwork = imageUrl.startsWith('http://') ||
        imageUrl.startsWith('https://');

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.greyLight,
      // Fallback initial icon
      child: ClipOval(
        child: isNetwork
            ? Image.network(
          imageUrl,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallback(),
        )
            : Image.asset(
          imageUrl,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallback(),
        ),
      ),
    );
  }

  Widget _fallback() {
    return Icon(
      Icons.person,
      size: radius,
      color: AppColors.primaryGreen.withOpacity(0.6),
    );
  }
}

// ============================================================
// 3. GRID ITEM (Dashboard Menu)
// ============================================================
class HomeGridItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool isSelected;
  final VoidCallback? onTap;

  const HomeGridItem({
    super.key,
    required this.icon,
    required this.title,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: AppColors.primaryGold.withOpacity(0.15),
        highlightColor: AppColors.primaryGold.withOpacity(0.08),
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? AppColors.lightTan : AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? AppColors.primaryGold.withOpacity(0.5)
                  : AppColors.transparent,
            ),
            boxShadow: [
              if (!isSelected)
                BoxShadow(
                  color: AppColors.black.withOpacity(0.03),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected
                    ? AppColors.primaryGold
                    : AppColors.primaryGreen,
                size: 24,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryGreen,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 4. DESTINATION CARD
// ============================================================
class DestinationCard extends StatelessWidget {
  final String name;
  final String imageUrl;
  final VoidCallback? onTap;

  const DestinationCard({
    super.key,
    required this.name,
    required this.imageUrl,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isNetwork = imageUrl.startsWith('http://') ||
        imageUrl.startsWith('https://');

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: AppColors.primaryGold.withOpacity(0.2),
        child: SizedBox(
          width: 140,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ---- Image ----
              if (isNetwork)
                Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _imageFallback(),
                )
              else
                Image.asset(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _imageFallback(),
                ),

              // ---- Gradient overlay ----
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.transparent,
                      AppColors.black.withOpacity(0.7),
                    ],
                    stops: const [0.6, 1.0],
                  ),
                ),
              ),

              // ---- Name ----
              Padding(
                padding: const EdgeInsets.all(10),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imageFallback() {
    return Container(
      color: AppColors.greyLight,
      child: const Icon(
        AppIcons.destinations,
        color: AppColors.primaryGreen,
        size: 36,
      ),
    );
  }
}