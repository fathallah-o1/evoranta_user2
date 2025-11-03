import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'login_controller.dart';
import 'package:iforenta_app_2/auth/forgot/forgot_phone_view.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  late final LoginController c;

  @override
  void initState() {
    super.initState();
    c = Get.put(LoginController());
  }

  @override
  Widget build(BuildContext context) {
    const brand = Color(0xFFFFA000); // البرتقالي
    const dark = Color(0xFF1F2021); // رأس الصفحة الأسود
    const fieldFill = Color(0xFFEDEDED);
    const pageBg = Color(0xFFFFFFFF);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: pageBg,
        body: SafeArea(
          child: Stack(
            children: [
              // الهيدر المقوّس
              const SizedBox.expand(
                child: CustomPaint(painter: _HeaderPainter(color: dark)),
              ),
              // المحتوى
              ListView(
                padding: EdgeInsets.zero,
                children: [
                  const SizedBox(height: 28),
                  // لوجو + اسم
                  Column(
                    children: [
                      Image.asset(
                        'assets/images/logo.png',
                        width: 76,
                        height: 76,
                        color: brand,
                        colorBlendMode: BlendMode.srcIn,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'EVORANTA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 150),

                  // بطاقة تسجيل الدخول
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 24,
                            offset: Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Form(
                        key: c.formKey, // استخدم formKey الخاص بالكنترولر
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // رقم الهاتف
                            TextFormField(
                              controller: c.phoneCtrl,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'رقم الهاتف',
                                labelStyle: TextStyle(
                                  color: Colors.black54,
                                  fontWeight: FontWeight.w700,
                                ),
                                filled: true,
                                fillColor: fieldFill,
                                border: OutlineInputBorder(
                                  borderSide: BorderSide.none,
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(10),
                                  ),
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                              ),
                              validator: c.validatePhone,
                            ),
                            const SizedBox(height: 12),

                            // كلمة المرور مع إظهار/إخفاء
                            Obx(
                              () => TextFormField(
                                controller: c.passCtrl,
                                obscureText: c.hidePass.value,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _tryLogin(),
                                decoration: InputDecoration(
                                  labelText: 'كلمة المرور',
                                  labelStyle: const TextStyle(
                                    color: Colors.black54,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  filled: true,
                                  fillColor: fieldFill,
                                  border: const OutlineInputBorder(
                                    borderSide: BorderSide.none,
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(10),
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 14,
                                  ),
                                  suffixIcon: IconButton(
                                    onPressed: c.togglePass,
                                    icon: Icon(
                                      c.hidePass.value
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                    ),
                                  ),
                                ),
                                validator: c.validatePass,
                              ),
                            ),
                            const SizedBox(height: 10),

                            // نسيت كلمة المرور
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: () {// إلى شاشة إدخال الهاتف
                                    Get.to(const ForgotPhoneView());}, // TODO: صفحة استرجاع
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  foregroundColor: const Color(0xFFFF8A00),
                                ),
                                child: const Text('نسيت كلمة المرور؟'),
                              ),
                            ),
                            const SizedBox(height: 4),

                            // زر الدخول
                            SizedBox(
                              height: 46,
                              child: Obx(
                                () => ElevatedButton(
                                  onPressed: c.loading.value ? null : _tryLogin,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: brand,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    elevation: 0,
                                  ),
                                  child: c.loading.value
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Text(
                                          'تسجيل دخول',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  // إنشاء حساب
                  Center(
                    child: TextButton(
                      onPressed: c.goToRegister,
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFFF8A00),
                      ),
                      child: const Text(
                        'إنشاء حساب جديد',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _tryLogin() {
    FocusScope.of(context).unfocus(); // اقفل الكيبورد
    final ok = c.formKey.currentState?.validate() ?? false;
    if (ok) c.login();
  }
}

// رسّام الهيدر بالقوس + ظل
class _HeaderPainter extends CustomPainter {
  final Color color;
  const _HeaderPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const double h = 235;
    const double depth = 52;

    final shadowPaint = Paint()
      ..color = const Color(0x1A000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);

    final shadowPath = Path()
      ..moveTo(0, h - depth + 10)
      ..quadraticBezierTo(
        size.width / 2,
        h + depth + 10,
        size.width,
        h - depth + 10,
      )
      ..lineTo(size.width, h + 40)
      ..lineTo(0, h + 40)
      ..close();
    canvas.drawPath(shadowPath, shadowPaint);

    final paint = Paint()..color = color;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(0, h - depth)
      ..quadraticBezierTo(size.width / 2, h + depth, size.width, h - depth)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HeaderPainter oldDelegate) =>
      oldDelegate.color != color;
}
