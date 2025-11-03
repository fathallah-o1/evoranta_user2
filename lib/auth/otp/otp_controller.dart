// lib/auth/otp/otp_controller.dart
import 'dart:async';
import 'dart:convert';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../../app_routes.dart'; // للانتقال إلى صفحة تسجيل الدخول

class OtpController extends GetxController {
  /// عدّل هذا حسب بيئتك:
  /// - Windows/Web/Device:  http://127.0.0.1/iforenta_api  (أو IP جهازك على الشبكة)
  /// - Android Emulator:     http://10.0.2.2/iforenta_api
  final String baseUrl = 'https://evoranta.ly';

  final isSending   = false.obs;
  final isVerifying = false.obs;
  final resendLeft  = 60.obs;
  Timer? _timer;

  void startTimer([int secs = 60]) {
    resendLeft.value = secs;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (resendLeft.value <= 0) {
        t.cancel();
      } else {
        resendLeft.value--;
      }
    });
  }

  // --- Helpers ---
  String _normalizeLibyaPhone(String input) {
    var digits = input.replaceAll(RegExp(r'\D'), '');
    if (!digits.startsWith('218')) {
      if (digits.startsWith('0')) digits = digits.substring(1);
      digits = '218$digits';
    }
    return digits;
  }

  Map<String, dynamic> _safeJson(String body, int statusCode) {
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } catch (_) {
      return {
        'status': 'error',
        'http': statusCode,
        'message': 'رد غير JSON من السيرفر',
        'raw': body.substring(0, body.length > 400 ? 400 : body.length),
      };
    }
  }

  // --- API ---
  Future<Map<String, dynamic>> sendOtp({
    required String phone,
  }) async {
    isSending.value = true;
    try {
      final normalized = _normalizeLibyaPhone(phone);

      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/send_otp.php'),
            body: {
              'phone': normalized,
              'service_name': 'EVORANTA',
              'len': '6',
              // ⚠️ لا نرسل test في الإرسال الفعلي
            },
          )
          .timeout(const Duration(seconds: 25));

      return _safeJson(res.body, res.statusCode);
    } on TimeoutException {
      return {'status': 'error', 'message': 'انتهت مهلة الاتصال (Timeout)'};
    } catch (e) {
      return {'status': 'error', 'message': e.toString()};
    } finally {
      isSending.value = false;
    }
  }

  Future<Map<String, dynamic>> verifyOtp({
    required String phone,
    required String code,
    required String otpId,
  }) async {
    isVerifying.value = true;
    try {
      final normalized = _normalizeLibyaPhone(phone);

      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/verify_otp.php'),
            body: {
              'phone': normalized,
              'code': code,
              'otp_id': otpId,
            },
          )
          .timeout(const Duration(seconds: 25));

      return _safeJson(res.body, res.statusCode);
    } on TimeoutException {
      return {'status': 'error', 'message': 'انتهت مهلة الاتصال (Timeout)'};
    } catch (e) {
      return {'status': 'error', 'message': e.toString()};
    } finally {
      isVerifying.value = false;
    }
  }

  /// ✅ واجهة مريحة: تؤكد OTP ثم تعرض رسالة نجاح وتحوّل لصفحة تسجيل الدخول
  Future<void> confirmOtpAndFinish({
    required String phone,
    required String code,
    required String otpId,
  }) async {
    isVerifying.value = true;
    try {
      final res = await verifyOtp(phone: phone, code: code, otpId: otpId);

      final status = (res['status'] ?? '').toString().toLowerCase();
      if (status == 'ok' ||  status == 'success' || status == 'verified') {
        // رسالة نجاح واضحة
        final msg = (res['message'] ?? 'تم التحقق وتسجيل الحساب بنجاح. يمكنك الآن تسجيل الدخول.').toString();
        Get.snackbar('تم', msg, snackPosition: SnackPosition.BOTTOM);

        // انتقال تلقائي لصفحة تسجيل الدخول
        Get.offAllNamed(AppRoutes.login);
        return;
      }

      // فشل موضح من السيرفر
      final msg = (res['message'] ?? 'تعذّر التحقق، حاول مرة أخرى').toString();
      Get.snackbar('خطأ', msg, snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('خطأ', e.toString(), snackPosition: SnackPosition.BOTTOM);
    } finally {
      isVerifying.value = false;
    }
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }
}