import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:iforenta_app_2/auth/login/login_view.dart';
import 'package:iforenta_app_2/core/session.dart';
// لو تستعمل الراوتر بالأسماء:
// import 'package:iforenta_app_2/app_routes.dart';
// ولو تفضّل الذهاب مباشرة لواجهة الهوم:
// import 'package:iforenta_app_2/modules/home/home_view.dart';

class SplashController extends GetxController {
  /// مدة عرض الشعار قبل الانتقال
  static const _splashDelay = Duration(milliseconds: 2400);

  @override
  void onReady() {
    super.onReady();
    _start();
  }

  Future<void> _start() async {
    // نضمن تهيئة الـ SharedPreferences
    await Session.init();

    // نترك أنيميشن الشعار يشتغل
    await Future.delayed(_splashDelay);

    try {
      final uid = await Session.userId();

      if (uid != null && uid > 0) {
        // ✅ مستخدم موجود → انتقل للهوم
        Get.offAll(
          // استبدل LoginView بـ HomeView عند توفرها
          () => const LoginView(),
          transition: Transition.downToUp,
          duration: const Duration(milliseconds: 1900),
          curve: Curves.easeInOutCubic,
        );
      } else {
        // ✅ لا توجد جلسة → انتقل لتسجيل الدخول
        Get.offAll(
          () => const LoginView(),
          transition: Transition.downToUp,
          duration: const Duration(milliseconds: 2100),
          curve: Curves.easeInOutCubic,
        );
      }
    } on TimeoutException {
      // ✅ في حال بطء أو فشل أثناء التحقق من الجلسة
      Get.snackbar(
        'انتهت المهلة',
        'الاتصال استغرق وقتًا طويلاً، حاول مجددًا بعد قليل.',
        snackPosition: SnackPosition.BOTTOM,
      );
      Get.offAll(
        () => const LoginView(),
        transition: Transition.downToUp,
        duration: const Duration(milliseconds: 2100),
        curve: Curves.easeInOutCubic,
      );
    } on Exception catch (e) {
      // ✅ أي خطأ آخر → نعرض رسالة ودّية بدل التقنية
      Get.snackbar(
        'حدث خطأ',
        'تعذّر تحميل البيانات: ${_friendlyError(e)}',
        snackPosition: SnackPosition.BOTTOM,
      );
      Get.offAll(
        () => const LoginView(),
        transition: Transition.downToUp,
        duration: const Duration(milliseconds: 2100),
        curve: Curves.easeInOutCubic,
      );
    } catch (e) {
      // ✅ fallback عام لأي استثناء غير متوقّع
      Get.snackbar(
        'تنبيه',
        'حدث خطأ غير متوقّع أثناء التهيئة. سيتم تحويلك لصفحة تسجيل الدخول.',
        snackPosition: SnackPosition.BOTTOM,
      );
      Get.offAll(
        () => const LoginView(),
        transition: Transition.downToUp,
        duration: const Duration(milliseconds: 2100),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  /// دالة ترجمة الأخطاء إلى نصود ودّية
  String _friendlyError(Object e) {
    final t = e.toString().toLowerCase();
    if (t.contains('socket') || t.contains('network')) {
      return 'تحقق من اتصال الإنترنت.';
    }
    if (t.contains('timeout')) {
      return 'انتهت مهلة الاتصال.';
    }
    if (t.contains('format')) {
      return 'استجابة غير متوقعة من الخادم.';
    }
    return 'حاول مجددًا لاحقًا.';
  }
}
