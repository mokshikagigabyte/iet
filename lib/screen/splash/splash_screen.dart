import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import '../../network/app_preload_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_strings.dart';
import '../../widgets/common_animations.dart';
import 'package:firebase_auth/firebase_auth.dart';  // ऊपर import जोड़ें
import '../../network/app_routes.dart';             // ऊपर import जोड़ें



class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _waveController;
  late AnimationController _logoController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotationAnimation;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    // initState के सबसे नीचे:
    _start();

    // 1. Continuous Wave Flow Controller
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    // 2. Logo Flip & Scale Entry Controller
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    // Subtle scale up
    _scaleAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOutBack),
    );

    // Gentle 3D flip effect using rotation
    _rotationAnimation = Tween<double>(begin: math.pi * 0.15, end: 0.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOutCubic),
    );

    _logoController.forward();
  }

  Future<void> _start() async {
    await Future.wait([
      AppPreloadService.warmUp(),
      Future.delayed(const Duration(milliseconds: 2500)),
    ]);

    if (!mounted) return;

    final user = FirebaseAuth.instance.currentUser;

    Navigator.pushReplacementNamed(
      context,
      user == null ? AppRoutes.login : AppRoutes.home,
    );
  }


  @override
  void dispose() {
    _waveController.dispose();
    _logoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColors.bgCream,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Background Image (Lake & Sunset)
          Positioned.fill(
            child: Image.asset(
              'assets/bg/splash.png',
              fit: BoxFit.cover,
              alignment: Alignment.bottomCenter,
            ),
          ),

          // 2. Animated Moving Sunset Gradient Waves
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _waveController,
              builder: (context, child) {
                return CustomPaint(
                  painter: AnimatedSunsetWavePainter(
                    animationValue: _waveController.value,
                  ),
                );
              },
            ),
          ),

          // 3. Logo and Typography Section with Animated Flip/Scale Entry
          SafeArea(
            child: FadeSlideAnimation(
              slideOffset: 0.1,
              duration: const Duration(milliseconds: 1500),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  SizedBox(height: size.height * 0.11),

                  // Animated Flip & Scale Lotus Logo
                  AnimatedBuilder(
                    animation: _logoController,
                    builder: (context, child) {
                      return Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.001) // perspective
                          ..rotateY(_rotationAnimation.value),
                        child: Transform.scale(
                          scale: _scaleAnimation.value,
                          child: Image.asset(
                            'assets/logo/logo.png',
                            height: size.height * 0.11,
                            fit: BoxFit.contain,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  // App Title
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Serif',
                        letterSpacing: 0.5,
                      ),
                      children: [
                        TextSpan(text: AppStrings.appNameFirst, style: TextStyle(color: AppColors.primaryGreen)),
                        TextSpan(text: AppStrings.appNameSecond, style: TextStyle(color: AppColors.primaryGold)),
                      ],
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Tourism Header with Diamond Accents
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildDecorativeLine(),
                      const SizedBox(width: 10),
                      const Text(
                        AppStrings.tourism,
                        style: TextStyle(
                          fontSize: 13,
                          letterSpacing: 4.5,
                          color: AppColors.primaryGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      _buildDecorativeLine(),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Tagline
                  const Text(
                    AppStrings.tagline,
                    style: TextStyle(
                      fontSize: 13,
                      letterSpacing: 0.3,
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 4. Bottom Progress Bar
          Positioned(
            bottom: size.height * 0.05,
            left: 0,
            right: 0,
            child: Center(
              child: AnimatedProgressBar(
                maxWidth: 130,
                backgroundColor: const Color(0xFFD6CBC0).withOpacity(0.5),
                progressColor: AppColors.primaryGold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDecorativeLine() {
    return Row(
      children: [
        Container(
          width: 28,
          height: 1,
          color: AppColors.primaryGold.withOpacity(0.6),
        ),
        const SizedBox(width: 4),
        Transform.rotate(
          angle: 0.785398,
          child: Container(
            width: 4,
            height: 4,
            color: AppColors.primaryGold,
          ),
        ),
      ],
    );
  }
}



// Custom Painter with Smooth Wave Movement (Sine wave math applied)
class AnimatedSunsetWavePainter extends CustomPainter {
  final double animationValue;

  AnimatedSunsetWavePainter({required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    double shift = animationValue * math.pi * 2;

    // Top Gradient Paint
    final Rect topRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.45);
    final Paint topPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFFAF6F0).withOpacity(0.90),
          const Color(0xFFFCEADE).withOpacity(0.45),
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(topRect)
      ..style = PaintingStyle.fill;

    final topPath = Path();
    topPath.moveTo(0, 0);
    topPath.lineTo(0, size.height * 0.32);

    // Dynamic moving wave curve for top
    for (double x = 0; x <= size.width; x++) {
      double waveY = (size.height * 0.32) + math.sin((x / size.width * math.pi * 2) + shift) * 10;
      topPath.lineTo(x, waveY);
    }

    topPath.lineTo(size.width, 0);
    topPath.close();
    canvas.drawPath(topPath, topPaint);

    // Bottom Gradient Paint
    final Rect bottomRect = Rect.fromLTWH(0, size.height * 0.65, size.width, size.height * 0.35);
    final Paint bottomPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          const Color(0xFFFAF6F0).withOpacity(0.90),
          const Color(0xFFFCEADE).withOpacity(0.45),
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(bottomRect)
      ..style = PaintingStyle.fill;

    final bottomPath = Path();
    bottomPath.moveTo(0, size.height);
    bottomPath.lineTo(0, size.height * 0.84);

    // Dynamic moving wave curve for bottom (opposite phase)
    for (double x = 0; x <= size.width; x++) {
      double waveY = (size.height * 0.84) + math.sin((x / size.width * math.pi * 2) - shift) * 10;
      bottomPath.lineTo(x, waveY);
    }

    bottomPath.lineTo(size.width, size.height);
    bottomPath.close();
    canvas.drawPath(bottomPath, bottomPaint);
  }

  @override
  bool shouldRepaint(covariant AnimatedSunsetWavePainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }


}