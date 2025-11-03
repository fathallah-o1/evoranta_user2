import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'register_controller.dart';
import '../../../app_routes.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  late final RegisterController c;

  @override
  void initState() {
    super.initState();
    c = Get.put(RegisterController(), permanent: true);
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
        body: SafeArea(
          child: Stack(
            children: [
              SizedBox.expand(
                child: CustomPaint(painter: _HeaderPainter(color: dark)),
              ),
              ListView(
                padding: EdgeInsets.zero,

                children: [
                  const SizedBox(height: 28),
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
                  const SizedBox(height: 200),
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
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: c.nameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'الاسم الكامل',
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
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'أدخل الاسم'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                // Container(
                                //   padding: const EdgeInsets.symmetric(
                                //     horizontal: 12,
                                //     vertical: 12,
                                //   ),
                                //   decoration: BoxDecoration(
                                //     color: fieldFill,
                                //     borderRadius: BorderRadius.circular(10),
                                //   ),
                                //   child: const Row(
                                //     children: [
                                //       Icon(
                                //         Icons.keyboard_arrow_down,
                                //         size: 18,
                                //         color: Colors.black54,
                                //       ),
                                //       SizedBox(width: 4),
                                //       Text(
                                //         '+218',
                                //         style: TextStyle(
                                //           fontWeight: FontWeight.w700,
                                //         ),
                                //       ),
                                //     ],
                                //   ),
                                // ),
                                // const SizedBox(width: 8),
                                Expanded(
                                  child: TextFormField(
                                    controller: c.phoneCtrl,
                                    keyboardType: TextInputType.phone,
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
                                    validator: (v) {
                                      v = v?.trim() ?? '';
                                      if (v.isEmpty) return 'أدخل رقم الهاتف';
                                      if (v.length < 7) return 'رقم غير صالح';
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: c.passCtrl,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'كلمة المرور',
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
                              validator: (v) =>
                                  (v == null || v.trim().length < 6)
                                  ? 'ستة أحرف على الأقل'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: c.pass2Ctrl,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'تأكيد كلمة المرور',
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
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'أعد التأكيد';
                                }
                                if (v.trim() != c.passCtrl.text.trim()) {
                                  return 'تأكيد كلمة المرور غير متطابق';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 46,
                              child: Obx(
                                () => ElevatedButton(
                                  onPressed: c.loading.value
                                      ? null
                                      : () {
                                          if (!(_formKey.currentState
                                                  ?.validate() ??
                                              false)) {
                                            return;
                                          }
                                          c.registerWithOtp();
                                        },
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
                                          'إنشاء حساب',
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
                  Center(
                    child: TextButton(
                      onPressed: () => Get.offNamed(AppRoutes.login),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFFF8A00),
                      ),
                      child: const Text(
                        'لديك حساب؟ تسجيل دخول',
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
}

// نفس رسّام الهيدر بالقوس + الظل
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

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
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
