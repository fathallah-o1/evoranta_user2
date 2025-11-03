// lib/auth/forgot/new_password_view.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app_routes.dart';
import 'forgot_controller.dart';

class NewPasswordView extends StatefulWidget {
  final String phone;
  const NewPasswordView({super.key, required this.phone});

  @override
  State<NewPasswordView> createState() => _NewPasswordViewState();
}

class _NewPasswordViewState extends State<NewPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _p1 = TextEditingController();
  final _p2 = TextEditingController();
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
    _p1.dispose();
    _p2.dispose();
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
        appBar: AppBar(backgroundColor: dark, title: const Text('كلمة مرور جديدة')),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
              decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(14),
                boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 24, offset: Offset(0, 12))],
              ),
              child: Form(
                key: _formKey,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('الهاتف: ${widget.phone}', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _p1, obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'كلمة المرور الجديدة',
                      filled: true, fillColor: fieldFill,
                      border: OutlineInputBorder(borderSide: BorderSide.none, borderRadius: BorderRadius.all(Radius.circular(10))),
                      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    ),
                    validator: (v) => (v==null || v.trim().length<6) ? 'ستة أحرف على الأقل' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _p2, obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'تأكيد كلمة المرور',
                      filled: true, fillColor: fieldFill,
                      border: OutlineInputBorder(borderSide: BorderSide.none, borderRadius: BorderRadius.all(Radius.circular(10))),
                      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    ),
                    validator: (v) => (v?.trim()!=_p1.text.trim()) ? 'غير متطابق' : null,
                  ),
                  const SizedBox(height: 12),
                  Obx(() => SizedBox(
                        height: 46,
                        child: ElevatedButton(
                          onPressed: c.resetting.value ? null : _save,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: brand, foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0,
                          ),
                          child: c.resetting.value
                              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('حفظ', style: TextStyle(fontWeight: FontWeight.w800)),
                              ),
                      )),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final pass = _p1.text.trim();
    final r = await c.resetPassword(phone: widget.phone, newPassword: pass);
    if ((r['status'] ?? '').toString().toLowerCase() == 'ok') {
      Get.snackbar('تم', 'تم تحديث كلمة المرور. يمكنك تسجيل الدخول الآن', snackPosition: SnackPosition.BOTTOM);
      Get.offAllNamed(AppRoutes.login);
    } else {
      Get.snackbar('خطأ', (r['message'] ?? 'تعذّر التحديث').toString(), snackPosition: SnackPosition.BOTTOM);
    }
  }
}