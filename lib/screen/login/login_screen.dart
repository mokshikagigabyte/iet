import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../network/app_routes.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_strings.dart';
import '../../utils/app_icons.dart'; // 👈 नया इम्पोर्ट जोड़ा गया है
import '../../utils/app_utils.dart';
import '../../widgets/common_text_field.dart';
import '../../widgets/common_button.dart';
import '../../widgets/common_auth_sheet.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;

    try {
      await AuthService.emailLogin(email, pass);
      _goHome();
    } on FirebaseAuthException catch (e) {
      // 🚨 अगर पासवर्ड गलत है या यूज़र नहीं मिला, तो स्मार्ट पॉप-अप दिखाएं
      if (e.code == 'wrong-password' || e.code == 'user-not-found' || e.code == 'invalid-credential') {
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Login Failed'),
            content: Text(
              'If you created this account using "Continue with Google", please click on "Continue with Google".\n\nOtherwise, click "Reset Password" to set a new password for $email.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await AuthService.sendSetPasswordEmail(email);
                  if (!mounted) return;
                  AppUtils.snack(context, 'Password reset link sent to $email ✅');
                },
                child: const Text('Reset Password'),
              ),
            ],
          ),
        );
      } else {
        // बाकी एरर्स के लिए सामान्य मैसेज
        AppUtils.snack(context, AuthService.errorMessage(e), isError: true);
      }
    } catch (e) {
      AppUtils.snack(context, AuthService.errorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _googleLogin() async {
    setState(() => _loading = true);
    try {
      final cred = await AuthService.googleLogin();
      if (cred != null) _goHome();
    } catch (e) {
      AppUtils.snack(context, AuthService.errorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    if (_emailCtrl.text.isEmpty) {
      AppUtils.snack(context, AppStrings.emailRequired, isError: true);
      return;
    }
    try {
      await AuthService.forgotPassword(_emailCtrl.text);
      AppUtils.snack(context, 'Reset link ${_emailCtrl.text} पर भेज दिया गया है ✅');
    } catch (e) {
      AppUtils.snack(context, AuthService.errorMessage(e), isError: true);
    }
  }

  void _goHome() {
    if (!mounted) return;
    // पहले यह AppRoutes.home था
    Navigator.pushReplacementNamed(context, AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Image
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(image: AssetImage('assets/bg/splash.png'), fit: BoxFit.cover),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [AppColors.black.withOpacity(0.2), AppColors.transparent], // 👈 AppColors का इस्तेमाल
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
                      child: Column(
                        children: [
                          // Top Logo area (Splash जैसा डिज़ाइन)
                          Expanded(
                            flex: 4,
                            child: Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.only(top: 20),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // लोगो
                                  Image.asset(
                                    'assets/logo/logo.png',
                                    height: 90,
                                    fit: BoxFit.contain,
                                  ),
                                  const SizedBox(height: 10),

                                  // App Title (RichText: Green + Gold)
                                  RichText(
                                    text: const TextSpan(
                                      style: TextStyle(
                                        fontSize: 32,
                                        fontWeight: FontWeight.w700,
                                        fontFamily: 'Serif',
                                        letterSpacing: 0.5,
                                        shadows: [
                                          Shadow(color: Colors.black26, blurRadius: 8, offset: Offset(1, 1))
                                        ],
                                      ),
                                      children: [
                                        TextSpan(text: AppStrings.appNameFirst, style: TextStyle(color: AppColors.primaryGreen)),
                                        TextSpan(text: AppStrings.appNameSecond, style: TextStyle(color: AppColors.primaryGold)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 6),

                                  // TOURISM (डायमंड वाली लाइन के साथ)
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
                                          shadows: [Shadow(color: Colors.white70, blurRadius: 5)],
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      _buildDecorativeLine(),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Bottom Common Sheet
                          Expanded(
                            flex: 6,
                            child: CommonAuthSheet(
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    const Center(
                                      child: Text(AppStrings.welcomeBack, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primaryGreen)),
                                    ),
                                    const SizedBox(height: 24),

                                    // 👇 AppIcons.email का इस्तेमाल
                                    CommonTextField(
                                      controller: _emailCtrl,
                                      hint: AppStrings.email,
                                      prefixIcon: AppIcons.email,
                                      enabled: !_loading,
                                      validator: (val) {
                                        if (val == null || val.isEmpty) return AppStrings.emailRequired;
                                        if (!AppUtils.isValidEmail(val)) return AppStrings.emailInvalid;
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),

                                    // 👇 AppIcons.password का इस्तेमाल
                                    CommonTextField(
                                      controller: _passCtrl,
                                      hint: AppStrings.password,
                                      prefixIcon: AppIcons.password,
                                      obscure: true,
                                      enableObscureToggle: true,
                                      enabled: !_loading,
                                      onSubmitted: (_) => _submit(),
                                      validator: (val) {
                                        if (val == null || val.isEmpty) return AppStrings.passRequired;
                                        if (val.length < 6) return AppStrings.passShort;
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 8),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: _loading ? null : _forgotPassword,
                                        child: const Text(AppStrings.forgotPassword, style: TextStyle(color: AppColors.primaryGreen, fontSize: 12)),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    PrimaryButton(label: AppStrings.login, loading: _loading, onPressed: _submit),
                                    const SizedBox(height: 24),

                                    // Divider
                                    Row(children: [
                                      Expanded(child: Divider(color: AppColors.grey.withOpacity(0.5))),
                                      const Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 16),
                                        child: Text(AppStrings.orContinueWith, style: TextStyle(fontSize: 10, color: AppColors.grey, fontWeight: FontWeight.bold)),
                                      ),
                                      Expanded(child: Divider(color: AppColors.grey.withOpacity(0.5))),
                                    ]),
                                    const SizedBox(height: 24),

                                    // 👇 AppIcons.google का इस्तेमाल
                                    OutlineIconButton(
                                      label: AppStrings.continueWithGoogle,
                                      leading: const Icon(AppIcons.google, size: 30, color: Colors.blue),
                                      onPressed: _googleLogin,
                                      loading: _loading,
                                    ),
                                    const SizedBox(height: 24),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Text(AppStrings.dontHaveAccount, style: TextStyle(color: AppColors.grey)),
                                        TextButton(
                                          onPressed: () => Navigator.pushNamed(context, AppRoutes.register),
                                          child: const Text(AppStrings.register, style: TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    ),
                                    Center(
                                      child: TextButton(
                                        onPressed: () => Navigator.pushReplacementNamed(context, AppRoutes.home),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(AppStrings.exploreAsGuest, style: TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.bold)),
                                            SizedBox(width: 4),
                                            // 👇 AppIcons.arrowForwardOutlined का इस्तेमाल
                                            Icon(AppIcons.arrowForwardOutlined, color: AppColors.primaryGold, size: 16),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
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

  // स्प्लैश स्क्रीन वाला डिज़ाइन फंक्शन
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