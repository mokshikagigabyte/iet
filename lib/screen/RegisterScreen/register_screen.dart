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

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      await AuthService.emailRegister(
        _emailCtrl.text.trim(), _passCtrl.text,
        fullName: _nameCtrl.text.trim(), phoneNumber: _phoneCtrl.text.trim(),
      );
      if (mounted) {
        AppUtils.snack(context, 'Account created successfully ✅');
        Navigator.pushReplacementNamed(context, AppRoutes.home);
      }
    } catch (e) {
      AppUtils.snack(context, AuthService.errorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(image: AssetImage('assets/bg/splash.png'), fit: BoxFit.cover),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                // 👇 AppColors का इस्तेमाल
                colors: [AppColors.black.withOpacity(0.2), AppColors.transparent],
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
                          // Back Button
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                              child: IconButton(
                                // 👇 AppIcons.arrowBack का इस्तेमाल
                                icon: const Icon(AppIcons.arrowBack, color: AppColors.white),
                                onPressed: () => Navigator.pop(context),
                              ),
                            ),
                          ),

                          // Logo Area
                          Expanded(
                            flex: 2,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Image.asset(
                                  'assets/logo/logo.png',
                                  height: 70,
                                  fit: BoxFit.contain,
                                ),
                                const SizedBox(height: 10),

                                // App Title (RichText: Green + Gold)
                                RichText(
                                  text: TextSpan(
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'Serif',
                                      letterSpacing: 0.5,
                                      shadows: [
                                        // 👇 AppColors का इस्तेमाल
                                        Shadow(color: AppColors.black.withOpacity(0.15), blurRadius: 8, offset: const Offset(1, 1))
                                      ],
                                    ),
                                    children: const [
                                      TextSpan(text: AppStrings.appNameFirst, style: TextStyle(color: AppColors.primaryGreen)),
                                      TextSpan(text: AppStrings.appNameSecond, style: TextStyle(color: AppColors.primaryGold)),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 6),

                                // TOURISM Row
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
                                        // 👇 AppColors का इस्तेमाल
                                        shadows: [Shadow(color: AppColors.white, blurRadius: 5)],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    _buildDecorativeLine(),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // Form Area
                          Expanded(
                            flex: 8,
                            child: CommonAuthSheet(
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    const Center(
                                      child: Text(AppStrings.createAccount, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primaryGreen)),
                                    ),
                                    const SizedBox(height: 24),

                                    // 👇 AppIcons.fullName का इस्तेमाल
                                    CommonTextField(
                                      controller: _nameCtrl,
                                      hint: AppStrings.fullName,
                                      prefixIcon: AppIcons.fullName,
                                      enabled: !_loading,
                                      textCapitalization: TextCapitalization.words,
                                      validator: (val) => (val == null || val.isEmpty) ? AppStrings.nameRequired : null,
                                    ),
                                    const SizedBox(height: 16),

                                    // 👇 AppIcons.email का इस्तेमाल
                                    CommonTextField(
                                      controller: _emailCtrl,
                                      hint: AppStrings.email,
                                      prefixIcon: AppIcons.email,
                                      enabled: !_loading,
                                      keyboardType: TextInputType.emailAddress,
                                      validator: (val) {
                                        if (val == null || val.isEmpty) return AppStrings.emailRequired;
                                        if (!AppUtils.isValidEmail(val)) return AppStrings.emailInvalid;
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),

                                    // 👇 AppIcons.phone का इस्तेमाल
                                    CommonTextField(
                                      controller: _phoneCtrl,
                                      hint: AppStrings.phone,
                                      prefixIcon: AppIcons.phone,
                                      enabled: !_loading,
                                      keyboardType: TextInputType.phone,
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
                                      validator: (val) {
                                        if (val == null || val.isEmpty) return AppStrings.passRequired;
                                        if (val.length < 6) return AppStrings.passShort;
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 24),

                                    PrimaryButton(label: AppStrings.register, loading: _loading, onPressed: _register),
                                    const SizedBox(height: 16),

                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        // 👇 AppColors.grey का इस्तेमाल
                                        const Text(AppStrings.alreadyHaveAccount, style: TextStyle(color: AppColors.grey)),
                                        TextButton(
                                          onPressed: () => Navigator.pop(context),
                                          child: const Text(AppStrings.login, style: TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.bold)),
                                        ),
                                      ],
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