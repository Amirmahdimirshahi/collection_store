import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/secure_storage_service.dart';
import 'otp_screen.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color black = Color(0xFF171717);
  static const Color gold = Color(0xFFC5A46D);
  static const Color background = Color(0xFFF5F1E8);

  final TextEditingController phoneController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  final AuthService authService = AuthService();
  final SecureStorageService storageService = SecureStorageService();

  bool isLoading = false;
  bool hasPassword = false;

  Future<void> continueLogin() async {
    final phone = phoneController.text.trim();

    if (!RegExp(r'^09\d{9}$').hasMatch(phone)) {
      showMessage('شماره موبایل معتبر وارد کنید');
      return;
    }

    if (hasPassword) {
      await loginWithPassword(phone);
    } else {
      await registerOrSetPassword(phone);
    }
  }

  Future<void> saveUserData(Map<String, dynamic> user) async {
    final userId = int.tryParse(user['id'].toString());

    if (userId == null) {
      throw Exception('شناسه کاربر معتبر نیست.');
    }

    final token = user['access_token']?.toString() ?? '';

    if (token.isEmpty) {
      throw Exception('توکن ورود دریافت نشد.');
    }

    await storageService.saveUserData(
      accessToken: token,
      userId: userId,
      fullName: user['full_name']?.toString() ?? '',
      phoneNumber: user['phone_number']?.toString() ?? '',
      role: user['role']?.toString() ?? 'customer',
    );
  }

  Future<void> loginWithPassword(String phone) async {
    final password = passwordController.text;

    if (password.isEmpty) {
      showMessage('رمز عبور را وارد کنید');
      return;
    }

    setState(() => isLoading = true);

    try {
      final response = await authService.loginWithPassword(
        phoneNumber: phone,
        password: password,
      );

      if (!mounted) return;

      final user = buildUserData(response);

      await saveUserData(user);

      if (!mounted) return;

      Navigator.pop(context, user);
    } catch (e) {
      if (!mounted) return;
      showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> registerOrSetPassword(String phone) async {
    setState(() => isLoading = true);

    try {
      final phoneInfo = await authService.checkPhone(phone);

      if (!mounted) return;

      final accountHasPassword = phoneInfo['has_password'] == true;

      if (accountHasPassword) {
        setState(() {
          hasPassword = true;
          isLoading = false;
        });
        return;
      }

      await authService.sendCode(phone);

      if (!mounted) return;

      final requiresName = phoneInfo['has_account'] != true;

      final user = await Navigator.push<Map<String, dynamic>>(
        context,
        MaterialPageRoute(
          builder: (context) =>
              OtpScreen(phoneNumber: phone, requiresName: requiresName),
        ),
      );

      if (!mounted) return;

      if (user != null) {
        await saveUserData(user);

        if (!mounted) return;

        Navigator.pop(context, user);
      }
    } catch (e) {
      if (!mounted) return;
      showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> openForgotPassword() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ForgotPasswordScreen()),
    );
  }

  Map<String, dynamic> buildUserData(Map<String, dynamic> response) {
    final user = Map<String, dynamic>.from(response['user']);

    return {
      'id': user['id'],
      'full_name': user['full_name'],
      'phone_number': user['phone_number'],
      'role': user['role'],
      'access_token': response['access_token'],
    };
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    phoneController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  InputDecoration inputDecoration({
    required String label,
    String? hint,
    IconData? icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon, color: gold),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: gold.withValues(alpha: 0.5)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: gold.withValues(alpha: 0.5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: gold, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: background,
        appBar: AppBar(
          backgroundColor: black,
          foregroundColor: gold,
          centerTitle: true,
          title: const Text(
            'ورود به کالکتو',
            style: TextStyle(color: gold, fontWeight: FontWeight.bold),
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 45),
                Container(
                  width: 105,
                  height: 105,
                  decoration: BoxDecoration(
                    color: black,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Icon(
                    Icons.account_circle,
                    size: 75,
                    color: gold,
                  ),
                ),
                const SizedBox(height: 25),
                const Text(
                  'به کالکتو خوش آمدید',
                  style: TextStyle(
                    color: black,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'شماره موبایل خود را وارد کنید',
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 25),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  enabled: !hasPassword,
                  decoration: inputDecoration(
                    label: 'شماره موبایل',
                    hint: '09123456789',
                    icon: Icons.phone_android,
                  ),
                ),
                if (hasPassword) ...[
                  const SizedBox(height: 18),
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    textDirection: TextDirection.ltr,
                    decoration: inputDecoration(
                      label: 'رمز عبور',
                      icon: Icons.lock_outline,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: isLoading ? null : openForgotPassword,
                    child: const Text(
                      'رمز عبور را فراموش کرده‌ام',
                      style: TextStyle(color: black),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: black,
                      foregroundColor: gold,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: isLoading ? null : continueLogin,
                    child: isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: gold,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            hasPassword ? 'ورود به حساب' : 'ادامه',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                if (hasPassword) ...[
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: isLoading
                        ? null
                        : () {
                            setState(() {
                              hasPassword = false;
                              passwordController.clear();
                            });
                          },
                    child: const Text(
                      'تغییر شماره موبایل',
                      style: TextStyle(color: black),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
