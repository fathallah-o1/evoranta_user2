// lib/auth/forgot/forgot_controller.dart
import 'dart:convert';
import 'package:flutter/material.dart'; // ✅ لإظهار Snackbar أنيق
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class ForgotController extends GetxController {
  /// عدّل حسب بيئتك (نفسه المستخدم عندك)
  /// - Windows/Web/Device:  http://127.0.0.1/iforenta_api
  /// - Android Emulator:    http://10.0.2.2/iforenta_api
  final String baseUrl = 'https://evoranta.ly';

  final sending = false.obs;
  final verifying = false.obs;
  final resetting = false.obs;

  // =================== إضافات عرض رسائل ودّية للمستخدم ===================
  DateTime? _lastSnackAt;
  static const _snackThrottle = Duration(seconds: 4);

  void _showUserError(String msg) {
    final now = DateTime.now();
    if (_lastSnackAt != null && now.difference(_lastSnackAt!) < _snackThrottle) {
      return; // منع الإزعاج
    }
    _lastSnackAt = now;

    Get.rawSnackbar(
      borderRadius: 14,
      snackStyle: SnackStyle.FLOATING,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      backgroundColor: const Color(0xFF1F2937),
      messageText: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'تعذّر إتمام العملية',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
            ),
            SizedBox(height: 6),
          ],
        ),
      ),
      // نضيف الرسالة كنص منفصل كي لا نفقد التنسيق العربي
      titleText: Directionality(
        textDirection: TextDirection.rtl,
        child: Text(
          msg,
          style: const TextStyle(color: Color(0xFFE5E7EB), fontSize: 13.5, height: 1.3),
        ),
      ),
      mainButton: TextButton(
        onPressed: () => Get.back(),
        child: const Text('إغلاق', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      duration: const Duration(seconds: 4),
    );
  }

  String _friendlyMessage(Object e) {
    final t = e.toString().toLowerCase();

    if (t.contains('failed host lookup') ||
        t.contains('socketexception') ||
        t.contains('network is unreachable') ||
        t.contains('network_error') ||
        t.contains('no address associated with hostname') ||
        t.contains('لا يوجد اتصال')) {
      return '⚠️ لا يوجد اتصال بالإنترنت.\nتحقّق من الشبكة ثم أعد المحاولة.';
    }

    if (t.contains('timeout') ||
        t.contains('timed out') ||
        t.contains('deadline exceeded')) {
      return '⏳ انتهت مهلة الاتصال.\nحاول مجدداً بعد لحظات.';
    }

    if (t.contains('handshakeexception') ||
        t.contains('certificate') ||
        t.contains('ssl')) {
      return '🔐 مشكلة أمان مؤقتة أثناء الاتصال بالخادم.\nيرجى المحاولة لاحقاً.';
    }

    if (t.contains('formatexception') ||
        t.contains('unexpected character') ||
        t.contains('json')) {
      return '⚠️ حدث خلل في البيانات المستلمة.\nسنحاول إصلاحه، جرّب لاحقاً.';
    }

    return 'حدث خطأ غير متوقع.\nيرجى المحاولة لاحقاً.';
    }

  String _friendlyHttp(int code) {
    if (code == 401) return '🔒 يلزم تسجيل الدخول للمتابعة.';
    if (code == 403) return '⛔ الوصول مرفوض. يرجى المحاولة بحساب مصرح.';
    if (code == 404) return '🔎 لم يتم العثور على المطلوب حالياً.';
    if (code == 429) return '🚦 محاولات كثيرة خلال وقت قصير.\nانتظر قليلاً ثم أعد المحاولة.';
    if (code >= 500 && code <= 504) {
      return '🛠️ الخدمة غير متاحة مؤقتاً.\nنقوم بالصيانة أو يوجد ضغط كبير.';
    }
    return 'تعذّر التواصل مع الخادم (HTTP $code). حاول لاحقاً.';
  }

  bool _isErrorStatus(dynamic s) {
    // ندعم صيغ مختلفة: 'error' / 'fail' / false / 0
    if (s == null) return true;
    if (s is bool) return s == false;
    final str = s.toString().toLowerCase();
    return str == 'error' || str == 'fail' || str == '0' || str == 'false';
  }

  String _serverMessage(Map<String, dynamic> m, {String fallback = 'حدث خطأ، حاول لاحقاً.'}) {
    final cands = [
      m['message'],
      m['msg'],
      m['error'],
      m['detail'],
      m['desc'],
    ];
    for (final c in cands) {
      if (c is String && c.trim().isNotEmpty) return c.trim();
    }
    return fallback;
  }
  // ====================================================================

  String normalizeLyPhone(String v) {
    var d = v.replaceAll(RegExp(r'\D'), '');
    if (!d.startsWith('218')) {
      if (d.startsWith('0')) d = d.substring(1);
      d = '218$d';
    }
    return d;
  }

  Map<String, dynamic> _safe(http.Response r) {
    try { return jsonDecode(r.body) as Map<String, dynamic>; }
    catch (_) { return {'status':'error','http':r.statusCode,'raw':r.body}; }
  }

  Future<Map<String, dynamic>> sendOtp(String phone) async {
    sending.value = true;
    try {
      final p = normalizeLyPhone(phone);
      final r = await http.post(
        Uri.parse('$baseUrl/auth/send_otp.php'),
        body: {'phone': p, 'service_name':'EVORANTA', 'len':'6'},
      );

      if (r.statusCode < 200 || r.statusCode >= 300) {
        final msg = _friendlyHttp(r.statusCode);
        _showUserError(msg);
        return {'status':'error','code': r.statusCode, 'message': msg};
      }

      final data = _safe(r);
      if (_isErrorStatus(data['status'])) {
        final msg = _serverMessage(data, fallback: 'تعذّر إرسال رمز التحقق. حاول لاحقاً.');
        _showUserError(msg);
      }
      return data;
    } catch (e) {
      final msg = _friendlyMessage(e);
      _showUserError(msg);
      return {'status':'error','message': msg};
    } finally {
      sending.value = false;
    }
  }

  Future<Map<String, dynamic>> verifyOtp({
    required String phone,
    required String code,
    required String otpId,
  }) async {
    verifying.value = true;
    try {
      final p = normalizeLyPhone(phone);
      final r = await http.post(
        Uri.parse('$baseUrl/auth/verify_otp.php'),
        body: {'phone': p, 'code': code, 'otp_id': otpId},
      );

      if (r.statusCode < 200 || r.statusCode >= 300) {
        final msg = _friendlyHttp(r.statusCode);
        _showUserError(msg);
        return {'status':'error','code': r.statusCode, 'message': msg};
      }

      final data = _safe(r);
      if (_isErrorStatus(data['status'])) {
        final fallback = 'رمز التحقق غير صحيح أو منتهي.';
        final msg = _serverMessage(data, fallback: fallback);
        _showUserError(msg);
      }
      return data;
    } catch (e) {
      final msg = _friendlyMessage(e);
      _showUserError(msg);
      return {'status':'error','message': msg};
    } finally {
      verifying.value = false;
    }
  }

  Future<Map<String, dynamic>> resetPassword({
    required String phone,
    required String newPassword,
  }) async {
    resetting.value = true;
    try {
      final p = normalizeLyPhone(phone);
      final r = await http.post(
        Uri.parse('$baseUrl/auth/reset_password.php'),
        body: {'phone': p, 'new_password': newPassword},
      );

      if (r.statusCode < 200 || r.statusCode >= 300) {
        final msg = _friendlyHttp(r.statusCode);
        _showUserError(msg);
        return {'status':'error','code': r.statusCode, 'message': msg};
      }

      final data = _safe(r);
      if (_isErrorStatus(data['status'])) {
        final msg = _serverMessage(data, fallback: 'تعذّر إعادة تعيين كلمة المرور.');
        _showUserError(msg);
      }
      return data;
    } catch (e) {
      final msg = _friendlyMessage(e);
      _showUserError(msg);
      return {'status':'error','message': msg};
    } finally {
      resetting.value = false;
    }
  }
}
