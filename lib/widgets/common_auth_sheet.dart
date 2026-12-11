import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class CommonAuthSheet extends StatefulWidget {
  final Widget child;

  const CommonAuthSheet({super.key, required this.child});

  @override
  State<CommonAuthSheet> createState() => _CommonAuthSheetState();
}

class _CommonAuthSheetState extends State<CommonAuthSheet> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedScale(
        // हॉवर करने पर पूरी शीट बहुत हल्की सी बड़ी होगी
        scale: _isHovered ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          // बाहर का कंटेनर (यह बॉर्डर का काम करेगा)
          decoration: BoxDecoration(
            // गोल्डन ग्रेडिएंट बॉर्डर (हॉवर पर और चमकदार)
            gradient: LinearGradient(
              colors: _isHovered
                  ? [const Color(0xFFFFD700), const Color(0xFFC88C41)] // शानदार गोल्डन
                  : [AppColors.primaryGold.withOpacity(0.6), AppColors.primaryGold.withOpacity(0.2)], // नॉर्मल गोल्डन
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(30),
              topRight: Radius.circular(30),
            ),
            boxShadow: [
              BoxShadow(
                // हॉवर करने पर गोल्डन ग्लो
                color: _isHovered
                    ? AppColors.primaryGold.withOpacity(0.4)
                    : Colors.black.withOpacity(0.1),
                blurRadius: _isHovered ? 25 : 10,
                spreadRadius: _isHovered ? 2 : 0,
                offset: const Offset(0, -5),
              )
            ],
          ),
          // पैडिंग से बॉर्डर की मोटाई तय होती है (2px मोटा)
          padding: const EdgeInsets.only(top: 2, left: 2, right: 2),

          // अंदर का कंटेनर (जहाँ फॉर्म रहेगा)
          child: Container(
            decoration: const BoxDecoration(
              // Cream to White Background
              gradient: LinearGradient(
                colors: [Color(0xFFFCF9F1), Colors.white],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(28), // 30 - 2 (padding)
                topRight: Radius.circular(28),
              ),
            ),
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(child: widget.child),
          ),
        ),
      ),
    );
  }
}