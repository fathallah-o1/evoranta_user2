// lib/auth/register/register_controller.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/api_service.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../core/session.dart';
import '../../../app_routes.dart';

// ✅ إضافات OTP
import '../otp/otp_controller.dart';
import '../otp/otp_verification_view.dart';

class RegisterController extends GetxController {
  final nameCtrl  = TextEditingController();
  final phoneCtrl = TextEditingController();
  final passCtrl  = TextEditingController();
  final pass2Ctrl = TextEditingController();
  final loading   = false.obs;

  late final AuthRepository _repo;
  late final OtpController otp; // كنترولر OTP

  @override
  void onInit() {
    super.onInit();
    _repo = AuthRepository(ApiService());
    otp   = Get.put(OtpController(), permanent: false);
  }

  /// تسجيل فعلي في السيرفر بعد نجاح OTP
  Future<void> _registerAfterOtp({
    required String name,
    required String phone,
    required String pass,
  }) async {
    loading.value = true;
    try {
      // بعض السيرفرات ترجع {"status":"success"} فقط بدون user
      // والريبو قد يرمي استثناء REGISTER_SUCCESS_NO_USER.
      final user = await _repo.register(
        username: name,
        phone: phone,
        password: pass,
      );

      // إن رجع user عادي نخزّنه (اختياري)
      await Session.saveLoggedIn(user: user.toJson());
      Get.snackbar('تم', 'تم إنشاء الحساب بنجاح. يمكنك الآن تسجيل الدخول.',
          snackPosition: SnackPosition.BOTTOM);

      // انتقال للّوجين ثم حذف الكنترولر بأمان بعد الانتقال
      Get.offAllNamed(AppRoutes.login);
      Future.delayed(const Duration(milliseconds: 300), () {
        if (Get.isRegistered<RegisterController>()) {
          Get.delete<RegisterController>(force: true);
        }
      });
      return;
    } catch (e) {
      final msg = e.toString();

      // ✅ اعتبره نجاحًا لو كانت الاستجابة success بدون user
      if (msg.contains('REGISTER_SUCCESS_NO_USER') ||
          msg.contains('"status":"success"') ||
          msg.contains('status: success') ||
          msg.contains('success')) {
        Get.snackbar('تم', 'تم إنشاء الحساب بنجاح. يمكنك الآن تسجيل الدخول.',
            snackPosition: SnackPosition.BOTTOM);

        Get.offAllNamed(AppRoutes.login);
        Future.delayed(const Duration(milliseconds: 300), () {
          if (Get.isRegistered<RegisterController>()) {
            Get.delete<RegisterController>(force: true);
          }
        });
        return;
      }

      // غير ذلك: خطأ حقيقي
      Get.snackbar('خطأ', msg, snackPosition: SnackPosition.BOTTOM);
    } finally {
      loading.value = false;
    }
  }

  /// ✅ التدفق: أخذ القيم → إرسال OTP → تحقق → تسجيل مستخدم → انتقال للّوجين
  Future<void> registerWithOtp() async {
    // 1) خُذ القيم الآن (لن نقرأ الكنترولرات بعد الإغلاق)
    final name  = nameCtrl.text.trim();
    final phone = phoneCtrl.text.trim();
    final pass  = passCtrl.text.trim();
    final pass2 = pass2Ctrl.text.trim();

    // 2) تحقق حقول
    if (name.isEmpty || phone.isEmpty || pass.isEmpty) {
      Get.snackbar('تنبيه', 'أدخل كل الحقول', snackPosition: SnackPosition.BOTTOM);
      return;
    }
    if (pass != pass2) {
      Get.snackbar('تنبيه', 'تأكيد كلمة المرور غير متطابق', snackPosition: SnackPosition.BOTTOM);
      return;
    }

    // 3) إرسال OTP (فعلي — بدون test)
    final r = await otp.sendOtp(phone: phone);
    if ((r['status'] ?? '').toString().toLowerCase() != 'ok') {
      Get.snackbar(
        'خطأ',
        (r['message'] ?? 'تعذّر إرسال رمز التحقق').toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    final String otpId = (r['otp_id'] ?? '').toString();

    // 4) شاشة التحقق: عند النجاح نسجّل بالقيم المأخوذة
    Get.to(() => OtpVerificationView(
          phone: phone,
          otpId: otpId,
          onVerified: () async {
            await _registerAfterOtp(name: name, phone: phone, pass: pass);
          },
        ));
  }

  /// (بديل لو حبيت تسجيل مباشر بلا OTP)
  Future<void> register() async {
    final name  = nameCtrl.text.trim();
    final phone = phoneCtrl.text.trim();
    final pass  = passCtrl.text.trim();
    final pass2 = pass2Ctrl.text.trim();

    if (name.isEmpty ||  phone.isEmpty || pass.isEmpty) {
      Get.snackbar('تنبيه', 'أدخل كل الحقول', snackPosition: SnackPosition.BOTTOM);
      return;
    }
    if (pass != pass2) {
      Get.snackbar('تنبيه', 'تأكيد كلمة المرور غير متطابق', snackPosition: SnackPosition.BOTTOM);
      return;
    }

    loading.value = true;
    try {
      final user = await _repo.register(
        username: name,
        phone: phone,
        password: pass,
      );

      await Session.saveLoggedIn(user: user.toJson());
      Get.snackbar('تم', 'تم إنشاء الحساب بنجاح', snackPosition: SnackPosition.BOTTOM);

      Get.offAllNamed(AppRoutes.login);
      Future.delayed(const Duration(milliseconds: 300), () {
        if (Get.isRegistered<RegisterController>()) {
          Get.delete<RegisterController>(force: true);
        }
      });
    } catch (e) {
      final msg = e.toString();

      // نفس المعالجة هنا أيضًا لو رجع success فقط
      if (msg.contains('REGISTER_SUCCESS_NO_USER') ||
          msg.contains('"status":"success"') ||
          msg.contains('status: success') ||
          msg.contains('success')) {
        Get.snackbar('تم', 'تم إنشاء الحساب بنجاح. يمكنك الآن تسجيل الدخول.',
            snackPosition: SnackPosition.BOTTOM);

        Get.offAllNamed(AppRoutes.login);
        Future.delayed(const Duration(milliseconds: 300), () {
          if (Get.isRegistered<RegisterController>()) {
            Get.delete<RegisterController>(force: true);
          }
        });
      } else if (msg.contains('PHONE_EXISTS')) {
        Get.snackbar('تنبيه', 'رقم الهاتف مستخدم من قبل', snackPosition: SnackPosition.BOTTOM);
      } else {
        Get.snackbar('خطأ', msg, snackPosition: SnackPosition.BOTTOM);
      }
    } finally {
      loading.value = false;
    }
  }

  @override
  void onClose() {
    // ⚠️ لا تتخلّص من الكنترولات هنا لتجنّب use-after-dispose أثناء الانتقالات
    // nameCtrl.dispose();
    // phoneCtrl.dispose();
    // passCtrl.dispose();
    // pass2Ctrl.dispose();
    super.onClose();
  }
}