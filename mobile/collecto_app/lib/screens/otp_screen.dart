import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';

class OtpScreen extends StatefulWidget {
  final String phoneNumber;
  final bool requiresName;

  const OtpScreen({
    super.key,
    required this.phoneNumber,
    this.requiresName = false,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final TextEditingController codeController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  final AuthService authService = AuthService();

  bool isLoading = false;
  bool showPassword = false;

  static const Color black = Color(0xFF171717);
  static const Color gold = Color(0xFFC5A46D);
  static const Color cream = Color(0xFFF5F1E8);

  Future<void> verifyCode() async {
    final code = codeController.text.trim();
    final fullName = nameController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    if (widget.requiresName && fullName.isEmpty) {
      showMessage('نام و نام خانوادگی را وارد کنید.');
      return;
    }

    if (code.length != 6) {
      showMessage('کد تأیید باید ۶ رقم باشد.');
      return;
    }

    if (password.length < 8) {
      showMessage('رمز عبور باید حداقل ۸ کاراکتر باشد.');
      return;
    }

    if (password != confirmPassword) {
      showMessage('رمز عبور و تکرار آن یکسان نیستند.');
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final response = await authService.verifyCode(
        phoneNumber: widget.phoneNumber,
        fullName: widget.requiresName ? fullName : null,
        password: password,
        code: code,
      );

      final user = response['user'];
      final accessToken = response['access_token']?.toString();

      if (user == null || user['id'] == null) {
        throw Exception('اطلاعات کاربر از سرور دریافت نشد.');
      }

      if (accessToken == null || accessToken.isEmpty) {
        throw Exception('توکن ورود از سرور دریافت نشد.');
      }

      final userData = <String, dynamic>{
        'id': int.parse(user['id'].toString()),
        'full_name': user['full_name']?.toString() ?? fullName,
        'phone_number': user['phone_number']?.toString() ?? widget.phoneNumber,
        'role': user['role']?.toString() ?? 'customer',
        'access_token': accessToken,
      };

      if (!mounted) return;

      Navigator.pop(context, userData);
    } catch (e) {
      if (!mounted) return;

      showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), backgroundColor: black));
  }

  InputDecoration fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: gold),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: gold.withValues(alpha: 0.4)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: gold.withValues(alpha: 0.4)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: gold, width: 1.8),
      ),
    );
  }

  @override
  void dispose() {
    codeController.dispose();
    nameController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: cream,
        appBar: AppBar(
          title: const Text('تأیید شماره موبایل'),
          centerTitle: true,
          backgroundColor: black,
          foregroundColor: gold,
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.verified_user_outlined, size: 75, color: gold),
                const SizedBox(height: 24),
                Text(
                  widget.requiresName
                      ? 'ساخت حساب کاربری'
                      : 'تکمیل ورود به حساب',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: black,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'کد تأیید را وارد کنید و رمز عبور خود را تعیین کنید.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54, fontSize: 14),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.phoneNumber,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: black,
                  ),
                ),
                const SizedBox(height: 30),
                if (widget.requiresName) ...[
                  TextField(
                    controller: nameController,
                    textInputAction: TextInputAction.next,
                    decoration: fieldDecoration(
                      label: 'نام و نام خانوادگی',
                      icon: Icons.person_outline,
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                TextField(
                  controller: passwordController,
                  obscureText: !showPassword,
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.next,
                  decoration: fieldDecoration(
                    label: 'رمز عبور جدید',
                    icon: Icons.lock_outline,
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          showPassword = !showPassword;
                        });
                      },
                      icon: Icon(
                        showPassword ? Icons.visibility_off : Icons.visibility,
                        color: gold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: confirmPasswordController,
                  obscureText: !showPassword,
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.next,
                  decoration: fieldDecoration(
                    label: 'تکرار رمز عبور',
                    icon: Icons.lock_reset,
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: codeController,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: fieldDecoration(
                    label: 'کد تأیید ۶ رقمی',
                    icon: Icons.password,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : verifyCode,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: black,
                      foregroundColor: gold,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            width: 25,
                            height: 25,
                            child: CircularProgressIndicator(
                              color: gold,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'تأیید و ورود',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
