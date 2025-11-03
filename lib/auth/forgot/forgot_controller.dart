// lib/auth/forgot/forgot_controller.dart
import 'dart:convert';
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
      return _safe(r);
    } finally { sending.value = false; }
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
      return _safe(r);
    } finally { verifying.value = false; }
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
      return _safe(r);
    } finally { resetting.value = false; }
  }
}