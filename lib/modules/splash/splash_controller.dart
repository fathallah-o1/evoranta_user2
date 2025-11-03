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
        // مستخدم موجود → انتقل للهوم
        Get.offAll(
          // لو تبّي بالاسم:
          // () => const HomeView(),
          // أو:
          // Get.offAllNamed(AppRoutes.home, ...)

          // إن ما عندك HomeView جاهزة هنا، خلّها بالراوتر بالاسم:
          // ملاحظة: استبدل LoginView بـ HomeView لما يكون عندك
          () => const LoginView(), // <-- استبدلها بصفحة الهوم الفعلية
          transition: Transition.downToUp,
          duration: const Duration(milliseconds: 1900),
          curve: Curves.easeInOutCubic,
        );
      } else {
        // لا توجد جلسة → انتقل لتسجيل الدخول
        Get.offAll(
          () => const LoginView(),
          transition: Transition.downToUp,
          duration: const Duration(milliseconds: 2100),
          curve: Curves.easeInOutCubic,
        );
      }
    } catch (_) {
      // في حال صار خطأ نأخذ المسار الآمن (تسجيل الدخول)
      Get.offAll(
        () => const LoginView(),
        transition: Transition.downToUp,
        duration: const Duration(milliseconds: 2100),
        curve: Curves.easeInOutCubic,
      );
    }
  }
}
