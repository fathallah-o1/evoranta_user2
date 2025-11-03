// lib/auth/forgot/forgot_phone_view.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../otp/otp_verification_view.dart';
import 'forgot_controller.dart';
import 'package:iforenta_app_2/auth/forgot/new_password_view.dart';

class ForgotPhoneView extends StatefulWidget {
  const ForgotPhoneView({super.key});

  @override
  State<ForgotPhoneView> createState() => _ForgotPhoneViewState();
}

class _ForgotPhoneViewState extends State<ForgotPhoneView> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  late final ForgotController c;

  @override
  void initState() {
    super.initState();
    c = Get.isRegistered<ForgotController>()
        ? Get.find<ForgotController>()
        : Get.put(ForgotController());
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const brand = Color(0xFFFFA000);
    const dark = Color(0xFF1F2021);
    const fieldFill = Color(0xFFEDEDED);
    const pageBg = Color(0xFFFFFFFF);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: pageBg,
        appBar: AppBar(backgroundColor: dark, title: const Text('استعادة كلمة المرور')),
        body: Stack(
          children: [
            const SizedBox.expand(child: _HeaderBackground(color: dark)),
            ListView(
              padding: const EdgeInsets.fromLTRB(18, 180, 18, 18),
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 24, offset: Offset(0, 12))],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const Text('أدخل رقم هاتفك لإرسال رمز التحقق', textAlign: TextAlign.center),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'رقم الهاتف',
                          filled: true, fillColor: fieldFill,
                          border: OutlineInputBorder(borderSide: BorderSide.none, borderRadius: BorderRadius.all(Radius.circular(10))),
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        ),
                        validator: (v) {
                          v = v?.trim() ?? '';
                          final d = v.replaceAll(RegExp(r'\D'), '');
                          if (d.isEmpty) return 'أدخل رقم الهاتف';
                          if (d.length < 7) return 'رقم غير صالح';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Obx(() => SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              onPressed: c.sending.value ? null : _send,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: brand, foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0,
                              ),
                              child: c.sending.value
                                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                  : const Text('إرسال الرمز', style: TextStyle(fontWeight: FontWeight.w800)),
                            ),
                          )),
                    ]),
                  ),
                ),
                ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _send() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final phone = _phone.text.trim();

    final r = await c.sendOtp(phone);
    if ((r['status'] ?? '').toString().toLowerCase() != 'ok') {
      Get.snackbar('خطأ', (r['message'] ?? 'تعذّر إرسال رمز التحقق').toString(),
          snackPosition: SnackPosition.BOTTOM);
      return;
    }
    final otpId = (r['otp_id'] ?? '').toString();

    // إلى شاشة الـ OTP — عند النجاح نذهب لشاشة كلمة مرور جديدة
    Get.to(() => OtpVerificationView(
          phone: phone,
          otpId: otpId,
          onVerified: () async {
            Get.to(() => NewPasswordView(phone: phone));
          },
        ));
  }
}

/// خلفية منحنية بنفس طابعك
class _HeaderBackground extends StatelessWidget {
  final Color color;
  const _HeaderBackground({required this.color});
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _HeaderPainter(color: color), size: Size.infinite);
}

class _HeaderPainter extends CustomPainter {
  final Color color;
  const _HeaderPainter({required this.color});
  @override
  void paint(Canvas canvas, Size size) {
    const double h = 235, depth = 52;
    final shadowPaint = Paint()..color = const Color(0x1A000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
    final shadowPath = Path()
      ..moveTo(0, h - depth + 10)
      ..quadraticBezierTo(size.width/2, h + depth + 10, size.width, h - depth + 10)
      ..lineTo(size.width, h + 40)..lineTo(0, h + 40)..close();
    canvas.drawPath(shadowPath, shadowPaint);
    final paint = Paint()..color = color;
    final path = Path()
      ..moveTo(0, 0)..lineTo(0, h - depth)
      ..quadraticBezierTo(size.width/2, h + depth, size.width, h - depth)
      ..lineTo(size.width, 0)..close();
    canvas.drawPath(path, paint);
  }
  @override bool shouldRepaint(covariant _HeaderPainter oldDelegate) => oldDelegate.color != color;
}