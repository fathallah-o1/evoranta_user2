import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app_routes.dart';
import '../../core/api_service.dart';
import '../../core/session.dart';
import '../../data/repositories/auth_repository.dart';
import 'package:iforenta_app_2/modules/account/account_controller.dart';

class LoginController extends GetxController {
  final formKey = GlobalKey<FormState>();
  final phoneCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  final loading = false.obs;
  final hidePass = true.obs;

  final AuthRepository _repo = AuthRepository(ApiService());

  void togglePass() => hidePass.value = !hidePass.value;
  void goToRegister() => Get.toNamed(AppRoutes.register);

  String? validatePhone(String? v) {
    if (v == null || v.trim().isEmpty) return 'أدخل رقم الهاتف';
    final d = v.replaceAll(RegExp(r'\D'), '');
    if (d.length < 6) return 'رقم غير صحيح';
    return null;
  }

  String? validatePass(String? v) =>
      (v == null || v.isEmpty) ? 'أدخل كلمة المرور' : null;

  Future<void> login() async {
    if (!(formKey.currentState?.validate() ?? false)) return;

    loading.value = true;
    try {
      final phone = phoneCtrl.text.trim();
      final password = passCtrl.text;

      // 1) امسح أي جلسة وذاكرة قديمة قبل عملية تسجيل الدخول
      await Session.clear();
      if (Get.isRegistered<AccountController>()) {
        Get.delete<AccountController>(force: true);
      }

      // 2) نفّذ تسجيل الدخول على السيرفر
      final user = await _repo.login(
        phone: phone,
        password: password,
      );

      // 3) خزّن الجلسة الجديدة محليًا
      await Session.saveLoggedIn(user: user.toJson());

      // 4) انتقل للصفحة الرئيسية
      Get.offAllNamed(AppRoutes.home);
    } catch (e) {
      // ✅ رسائل واضحة فقط للمستخدم
      final msg = e.toString().contains('لا يوجد اتصال')
          ? '⚠️ لا يوجد اتصال بالإنترنت'
          : 'حدث خطأ، حاول لاحقاً';
      Get.snackbar(
        'تنبيه',
        msg,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      loading.value = false;
    }
  }

  @override
  void onClose() {
    phoneCtrl.dispose();
    passCtrl.dispose();
    super.onClose();
  }
}
