// lib/auth/otp/otp_verification_view.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'otp_controller.dart';

class OtpVerificationView extends StatefulWidget {
  final String phone;
  final String otpId;

  // يُستدعى بعد نجاح التحقق (مثلاً: انتقال لواجهة تسجيل الدخول)
  final Future<void> Function() onVerified;

  const OtpVerificationView({
    super.key,
    required this.phone,
    required this.otpId,
    required this.onVerified,
  });

  @override
  State<OtpVerificationView> createState() => _OtpVerificationViewState();
}

class _OtpVerificationViewState extends State<OtpVerificationView> {
  // لم نعد نستخدم TextEditingController لتفادي أي use-after-dispose
  String _code = '';
  late final OtpController otpC;

  bool _navigating = false; // لمنع ضغطات متكررة أثناء الانتقال

  @override
  void initState() {
    super.initState();
    otpC = Get.isRegistered<OtpController>()
        ? Get.find<OtpController>()
        : Get.put(OtpController());
    otpC.startTimer(60);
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
        appBar: AppBar(
          backgroundColor: dark,
          title: const Text('التحقق من الرمز'),
          centerTitle: true,
        ),
        body: Stack(
          children: [
            SizedBox.expand(child: CustomPaint(painter: _HeaderPainter(color: dark))),
            ListView(
              padding: const EdgeInsets.fromLTRB(18, 240, 18, 18),
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(color: Color(0x14000000), blurRadius: 24, offset: Offset(0, 12)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'أدخل الرمز المُرسل إلى: ${widget.phone}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 16),

                      TextField(
                        enabled: !_navigating,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        textAlign: TextAlign.center,
                        maxLength: 6,
                        onChanged: (v) => _code = v,
                        onSubmitted: (_) => _onVerify(),
                        decoration: const InputDecoration(
                          counterText: '',
                          filled: true,
                          fillColor: fieldFill,
                          border: OutlineInputBorder(
                            borderSide: BorderSide.none,
                            borderRadius: BorderRadius.all(Radius.circular(10)),
                          ),
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        ),
                        style: const TextStyle(fontSize: 24, letterSpacing: 6),
                      ),
                      const SizedBox(height: 12),

                      // زر التحقق
                      Obx(() => SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              onPressed: (_navigating || otpC.isVerifying.value) ? null : _onVerify,
                              style: ElevatedButton.styleFrom(backgroundColor: brand,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                elevation: 0,
                              ),
                              child: (otpC.isVerifying.value || _navigating)
                                  ? const SizedBox(
                                      width: 22, height: 22,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Text('تحقق', style: TextStyle(fontWeight: FontWeight.w800)),
                            ),
                          )),

                      const SizedBox(height: 12),

                      // إعادة الإرسال
                      Center(
                        child: Obx(() {
                          if (otpC.resendLeft.value > 0) {
                            return Text('إعادة الإرسال بعد ${otpC.resendLeft.value} ثانية');
                          }
                          return TextButton(
                            onPressed: _navigating
                                ? null
                                : () async {
                                    FocusScope.of(context).unfocus();
                                    final r = await otpC.sendOtp(phone: widget.phone); // إرسال فعلي
                                    if ((r['status'] ?? '').toString().toLowerCase() == 'ok') {
                                      Get.snackbar('تم', 'أُعيد إرسال الرمز', snackPosition: SnackPosition.BOTTOM);
                                      otpC.startTimer(60);
                                    } else {
                                      Get.snackbar(
                                        'خطأ',
                                        (r['message'] ?? 'تعذّر إرسال الرمز').toString(),
                                        snackPosition: SnackPosition.BOTTOM,
                                      );
                                    }
                                  },
                            child: const Text('إعادة إرسال الرمز'),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onVerify() async {
    final code = _code.trim();
    if (code.length < 4) {
      Get.snackbar('تنبيه', 'أدخل الرمز كاملاً', snackPosition: SnackPosition.BOTTOM);
      return;
    }

    FocusScope.of(context).unfocus();
    final r = await otpC.verifyOtp(
      phone: widget.phone,
      code: code,
      otpId: widget.otpId,
    );
    if (!mounted) return;

    final status = (r['status'] ?? '').toString().toLowerCase();
    if (status == 'ok' || status == 'success' || status == 'verified') {
      setState(() => _navigating = true); // قفل التفاعل قبل الانتقال
      Get.snackbar(
        'تم',
        (r['message'] ?? 'تم التحقق بنجاح. يمكنك المتابعة.').toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
      await Future.microtask(() => widget.onVerified());
      return;
    }
    if (status == 'expired') {
      Get.snackbar('انتهى', 'انتهت صلاحية الرمز، أعد الإرسال', snackPosition: SnackPosition.BOTTOM);
      return;
    }
    Get.snackbar('فشل', (r['message'] ?? 'رمز خاطئ').toString(), snackPosition: SnackPosition.BOTTOM);
  }
}

/// نفس رسام الهيدر المستخدم في شاشاتك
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
        size.width / 2,h + depth + 10,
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
  bool shouldRepaint(covariant _HeaderPainter oldDelegate) => oldDelegate.color != color;
}