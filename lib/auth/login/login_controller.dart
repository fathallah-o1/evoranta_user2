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

  // ===================== إضافات رسائل احترافية للمستخدم ======================
  DateTime? _lastSnackAt;
  static const _snackThrottle = Duration(seconds: 4);

  void _showUserError(String msg, {bool showRetry = false}) {
    final now = DateTime.now();
    if (_lastSnackAt != null && now.difference(_lastSnackAt!) < _snackThrottle) {
      return; // منع التكرار المزعج
    }
    _lastSnackAt = now;

    Get.rawSnackbar(
      borderRadius: 14,
      snackStyle: SnackStyle.FLOATING,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      backgroundColor: const Color(0xFF1F2937), // رمادي داكن أنيق
      messageText: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'تعذّر تسجيل الدخول',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
            ),
            SizedBox(height: 6),
          ],
        ),
      ),
      titleText: Directionality(
        textDirection: TextDirection.rtl,
        child: Text(
          msg,
          style: const TextStyle(color: Color(0xFFE5E7EB), fontSize: 13.5, height: 1.3),
        ),
      ),
      mainButton: showRetry
          ? TextButton(
              onPressed: () {
                if (!loading.value) {
                  Get.back(); // إغلاق السناك
                  login();     // إعادة المحاولة
                }
              },
              child: const Text('إعادة المحاولة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            )
          : TextButton(
              onPressed: () => Get.back(),
              child: const Text('إغلاق', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
      duration: const Duration(seconds: 4),
    );
  }

  String _friendlyMessage(Object e) {
    final t = e.toString().toLowerCase();

    // انقطاع الإنترنت / DNS / Socket
    if (t.contains('failed host lookup') ||
        t.contains('socketexception') ||
        t.contains('network is unreachable') ||
        t.contains('network_error') ||
        t.contains('no address associated with hostname') ||
        t.contains('لا يوجد اتصال')) {
      return '⚠️ لا يوجد اتصال بالإنترنت.\nتحقّق من الشبكة ثم أعد المحاولة.';
    }

    // مهلة/Timeout
    if (t.contains('timeout') ||
        t.contains('timed out') ||
        t.contains('deadline exceeded')) {
      return '⏳ انتهت مهلة الاتصال.\nحاول مجدداً بعد لحظات.';
    }

    // طبقة الأمان
    if (t.contains('handshakeexception') ||
        t.contains('certificate') ||
        t.contains('ssl')) {
      return '🔐 مشكلة أمان مؤقتة أثناء الاتصال بالخادم.\nيرجى المحاولة لاحقاً.';
    }

    // JSON/Parsing
    if (t.contains('formatexception') ||
        t.contains('unexpected character') ||
        t.contains('json')) {
      return '⚠️ حدث خلل في البيانات المستلمة.\nسنحاول إصلاحه، جرّب لاحقاً.';
    }

    // كلمات شائعة لأخطاء اعتماد
    if (t.contains('invalid') && (t.contains('credential') || t.contains('password') || t.contains('login'))) {
      return 'بيانات الدخول غير صحيحة.\nتحقّق من رقم الهاتف وكلمة المرور.';
    }

    return 'حدث خطأ غير متوقع.\nيرجى المحاولة لاحقاً.';
  }

  String _friendlyHttp(int code) {
    if (code == 401 || code == 403) return 'بيانات الدخول غير صحيحة أو غير مصرح.\nتحقّق من رقم الهاتف وكلمة المرور.';
    if (code == 404) return 'الخدمة غير متاحة حالياً. حاول لاحقاً.';
    if (code == 429) return '🚦 محاولات كثيرة خلال وقت قصير.\nانتظر قليلاً ثم أعد المحاولة.';
    if (code >= 500 && code <= 504) {
      return '🛠️ الخدمة غير متاحة مؤقتاً.\nنقوم بالصيانة أو يوجد ضغط كبير.';
    }
    return 'تعذّر التواصل مع الخادم (HTTP $code). حاول لاحقاً.';
  }
  // ======================================================================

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
      // ✅ رسائل واضحة فقط للمستخدم (غير تقنية)
      final txt = e.toString();

      // لو المستودع يرمي أخطاء تتضمن كود HTTP داخل الرسالة
      final httpCodeMatch = RegExp(r'HTTP\s*([0-9]{3})').firstMatch(txt);
      if (httpCodeMatch != null) {
        final code = int.tryParse(httpCodeMatch.group(1) ?? '');
        final msg = _friendlyHttp(code ?? 0);
        _showUserError(msg, showRetry: true);
      } else {
        // ترجمة عامة للخطأ
        final msg = _friendlyMessage(e);
        // في حالة الشك إنها بيانات اعتماد خاطئة، خلّي الرسالة أدقّ:
        final isCredErr = txt.toLowerCase().contains('invalid') ||
                          txt.toLowerCase().contains('credential') ||
                          txt.toLowerCase().contains('password') ||
                          txt.toLowerCase().contains('unauthorized') ||
                          txt.toLowerCase().contains('401') ||
                          txt.toLowerCase().contains('403');
        _showUserError(
          isCredErr ? 'بيانات الدخول غير صحيحة.\nتحقّق من رقم الهاتف وكلمة المرور.' : msg,
          showRetry: true,
        );
      }
    } finally {
      loading.value = false;
    }
  }

  @override
  void onClose() {
    // phoneCtrl.dispose();
    // passCtrl.dispose();
    super.onClose();
  }
}
