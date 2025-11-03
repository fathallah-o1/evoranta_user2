import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'env.dart';

class ApiService {
  ApiService()
      : _dio = Dio(
          BaseOptions(
            baseUrl: _fixBaseUrl(Env.baseUrl),
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 20),
            headers: const {
              'Accept': 'application/json',
              // نمنع أي كاش على مستوى البروكسي/السيرفر/العميل
              'Cache-Control':
                  'no-store, no-cache, must-revalidate, max-age=0',
              'Pragma': 'no-cache',
            },
          ),
        )..interceptors.add(
            LogInterceptor(requestBody: true, responseBody: true),
          );

  final Dio _dio;

  static String _fixBaseUrl(String s) => s.endsWith('/') ? s : '$s/';
  static String _norm(String path) =>
      (path.startsWith('http://') || path.startsWith('https://'))
          ? path
          : (path.startsWith('/') ? path : '/$path');

  /// 🔹 دالة خاصة لفحص الاتصال قبل أي طلب
  Future<void> _checkConnection() async {
    final result = await Connectivity().checkConnectivity();
    if (result == ConnectivityResult.none) {
      throw Exception('لا يوجد اتصال بالإنترنت');
    }
  }

  Future<dynamic> get(String path, {Map<String, String>? params}) async {
    await _checkConnection(); // ✅ فحص الاتصال أولاً
    try {
      // كاسر كاش لكل GET
      final qp = <String, dynamic>{
        if (params != null) ...params,
        '_ts': DateTime.now().millisecondsSinceEpoch.toString(),
      };

      final r = await _dio.get(
        _norm(path),
        queryParameters: qp,
        options: Options(
          headers: const {
            'Cache-Control': 'no-store, no-cache, must-revalidate, max-age=0',
            'Pragma': 'no-cache',
          },
        ),
      );
      if (kDebugMode) {
        debugPrint('[GET] ${r.requestOptions.uri} -> ${r.statusCode}');
      }
      return r.data;
    } on DioException catch (e) {
      final res = e.response?.data;
      final msg = (res is Map && res['message'] != null)
          ? res['message'].toString()
          : e.message ?? 'NETWORK_ERROR';
      throw Exception(msg);
    }
  }

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) async {
    await _checkConnection(); // ✅ فحص الاتصال أولاً
    try {
      final r = await _dio.post(
        _norm(path),
        data: body ?? const {},
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          headers: const {
            'Cache-Control': 'no-store, no-cache, must-revalidate, max-age=0',
            'Pragma': 'no-cache',
          },
        ),
      );
      if (kDebugMode) {
        debugPrint('[POST] ${r.requestOptions.uri} -> ${r.statusCode}');
      }
      return r.data;
    } on DioException catch (e) {
      final res = e.response?.data;
      final msg = (res is Map && res['message'] != null)
          ? res['message'].toString()
          : e.message ?? 'NETWORK_ERROR';
      throw Exception(msg);
    }
  }

  Future<Map<String, dynamic>> postForm(
    String path,
    Map<String, dynamic> data,
  ) async {
    await _checkConnection(); // ✅ فحص الاتصال أولاً
    try {
      final r = await _dio.post(
        _norm(path),
        data: FormData.fromMap(data),
        options: Options(
          headers: const {
            'Cache-Control': 'no-store, no-cache, must-revalidate, max-age=0',
            'Pragma': 'no-cache',
          },
        ),
      );
      if (r.data is Map) {
        return Map<String, dynamic>.from(r.data as Map);
      }
      throw Exception('INVALID_RESPONSE');
    } on DioException catch (e) {
      final res = e.response?.data;
      final msg = (res is Map && res['message'] != null)
          ? res['message'].toString()
          : e.message ?? 'NETWORK_ERROR';
      throw Exception(msg);
    }
  }
}
