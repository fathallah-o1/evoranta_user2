// lib/modules/checkout/checkout_controller.dart
import 'dart:convert';
import 'dart:math';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iforenta_app_2/core/api_service.dart';
import 'package:iforenta_app_2/core/session.dart';
import 'package:iforenta_app_2/modules/cart/cart_controller.dart';

import 'package:iforenta_app_2/app_routes.dart';
import 'package:iforenta_app_2/data/models/address.dart';

import 'package:http/http.dart' as http;

class CheckoutController extends GetxController {
  final formKey = GlobalKey<FormState>();

  final addressCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  /// 0 = كاش, 1 = بطاقة/أونلاين
  final payment = 0.obs;

  /// 'delivery' | 'pickup'
  final statusOrder = 'delivery'.obs;

  /// cash | yesser | masrafy | sahari | bank | ...
  final gatewayKey = 'cash'.obs;

  final destLat = RxnDouble();
  final destLng = RxnDouble();
  final pickupLat = RxnDouble();
  final pickupLng = RxnDouble();

  final isPlacing = false.obs;

  final _api = ApiService();
  late final CartController cart;
  int? _userId;

  // ───────── رسائل Snackbar ─────────
  DateTime? _lastSnackAt;
  static const _snackThrottle = Duration(seconds: 4);

  void _showSnack({
    required Color bg,
    required String title,
    required String msg,
    String? actionLabel,
    VoidCallback? onAction,
    int seconds = 4,
  }) {
    final now = DateTime.now();
    if (_lastSnackAt != null &&
        now.difference(_lastSnackAt!) < _snackThrottle) return;
    _lastSnackAt = now;

    Get.rawSnackbar(
      borderRadius: 14,
      snackStyle: SnackStyle.FLOATING,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      backgroundColor: bg,
      messageText: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15),
            ),
            const SizedBox(height: 6),
            Text(
              msg,
              style: const TextStyle(
                  color: Color(0xFFE5E7EB), fontSize: 13.5, height: 1.3),
            ),
          ],
        ),
      ),
      mainButton: TextButton(
        onPressed: () {
          Get.back();
          if (onAction != null) onAction();
        },
        child: Text(
          actionLabel ?? 'إغلاق',
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
      duration: Duration(seconds: seconds),
    );
  }

  void _showUserError(String msg,
      {String title = 'تعذّر إتمام العملية', VoidCallback? onRetry}) {
    _showSnack(
      bg: const Color(0xFF1F2937),
      title: title,
      msg: msg,
      actionLabel: onRetry != null ? 'إعادة المحاولة' : 'إغلاق',
      onAction: onRetry,
    );
  }

  void _showInfo(String msg, {String title = 'تنبيه'}) {
    _showSnack(
        bg: const Color(0xFF374151), title: title, msg: msg, seconds: 3);
  }

  void _showSuccess(String msg, {String title = 'تم'}) {
    _showSnack(
        bg: const Color(0xFF065F46), title: title, msg: msg, seconds: 3);
  }

  String _friendlyMessage(Object e) {
    // نعرض رسالة الاستثناء كما هي (لتسهيل تتبع المشاكل)
    return e.toString();
  }

  @override
  void onInit() {
    super.onInit();
    cart = Get.find<CartController>();
  }

  @override
  Future<void> onReady() async {
    super.onReady();
    _userId = await Session.userId();

    final u = await Session.readLoggedIn();
    if (u != null) {
      final savedAddress = (u['address'] ?? '').toString();
      if (savedAddress.isNotEmpty) addressCtrl.text = savedAddress;
    }

    final a = cart.selectedAddress.value;
    if (a != null) {
      _applySelectedAddress(a);
    }
  }

  String? req(String? v, String label) {
    if (v == null || v.trim().isEmpty) return 'أدخل $label';
    return null;
  }

  double _asDouble(dynamic v, [double fallback = 0.0]) {
    if (v == null) return fallback;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? fallback;
  }

  List<Map<String, dynamic>> _serializeCartItems() {
    final list = <Map<String, dynamic>>[];

    for (final raw in cart.cart) {
      final m = Map<String, dynamic>.from(raw as Map);

      final int itemId =
          int.tryParse('${m['item_id'] ?? m['id'] ?? m['itemId'] ?? ''}') ?? 0;
      final String title = (m['title'] ?? m['name'] ?? '').toString();
      final int quantity =
          int.tryParse('${m['quantity'] ?? m['qty'] ?? 1}') ?? 1;

      double unitPrice =
          _asDouble(m['unit_price'], _asDouble(m['price'], 0.0));
      final String imageUrl = (m['image_url'] ?? m['image'] ?? '').toString();

      final additionsRaw =
          (m['additions'] ?? m['extras'] ?? []) as List? ?? const [];
      final removalsRaw = (m['removals'] ?? []) as List? ?? const [];

      final additions = additionsRaw.map<Map<String, dynamic>>((e) {
        final mm = Map<String, dynamic>.from(e as Map);
        return {
          'id': mm['id'],
          'name': (mm['name'] ?? '').toString(),
          'price': _asDouble(mm['price'], 0.0),
        };
      }).toList();

      final removals = removalsRaw.map<Map<String, dynamic>>((e) {
        final mm = Map<String, dynamic>.from(e as Map);
        return {'id': mm['id'], 'name': (mm['name'] ?? '').toString()};
      }).toList();

      list.add({
        'item_id': itemId,
        'title': title,
        'quantity': quantity,
        'unit_price': unitPrice,
        'image_url': imageUrl,
        'additions': additions,
        'removals': removals,
      });
    }

    return list;
  }

  double get _total {
    try {
      final t = cart.total;
      if (t is num) return t.toDouble();
    } catch (_) {}
    double sum = 0.0;
    for (final raw in cart.cart) {
      final m = Map<String, dynamic>.from(raw as Map);
      final qty = int.tryParse('${m['quantity'] ?? m['qty'] ?? 1}') ?? 1;
      final unit = _asDouble(m['unit_price'], _asDouble(m['price'], 0.0));
      sum += unit * qty;
    }
    return sum;
  }

  Future<void> pickAddress() async {
    final result = await Get.toNamed(
      AppRoutes.addresses,
      arguments: {'pickMode': true},
    );
    if (result != null && result is Address) {
      _applySelectedAddress(result);
      try {
        cart.setSelectedAddress(result);
      } catch (_) {}
    }
  }

  void _applySelectedAddress(Address a) {
    addressCtrl.text = a.label;
    destLat.value = a.lat;
    destLng.value = a.lng;
    refreshDeliveryFee();
  }

  Future<void> refreshDeliveryFee() async {
    final lat = destLat.value;
    final lng = destLng.value;
    if (lat == null || lng == null) return;

    try {
      final r = await _api.get(
        'delivery/calc_delivery.php',
        params: {
          'dest_lat': lat.toString(),
          'dest_lng': lng.toString(),
          if (pickupLat.value != null) 'pickup_lat': pickupLat.value!.toString(),
          if (pickupLng.value != null) 'pickup_lng': pickupLng.value!.toString(),
        },
      );

      if (r is Map && r['ok'] == true) {
        final fee = (r['delivery_fee'] as num).toDouble();
        cart.delivery.value = fee;
        cart.subtotal.refresh();
      } else {
        if (r is Map && r['message'] != null) {
          if (kDebugMode) {
            debugPrint('calc_delivery message: ${r['message']}');
          }
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('refreshDeliveryFee error: $e');
      _showInfo('تعذّر حساب رسوم التوصيل حالياً.\nسنحاول مرة أخرى لاحقاً.');
    }
  }

  // ───────── إعدادات بوابة مسارات (MITF/Yusor) ─────────

  static const String _mitfBaseDirect =
      'http://160.19.103.122:40120/YusorOnline';
  static const String _mitfBaseProxy = 'https://evoranta.ly/payments/mitf';

  /// true = نستخدم سكربتات الـ PHP على سيرفرك كوسيط
  static const bool _viaProxy = true;

  // بيانات مسارات (كما وصلتك من الشركة)
  static const _merchantCreds = {
    'userId': 100589,
    'pin': 'U3f@Zh',
    'providerId': 4278,
    'authUserType': 0,
  };

  static const _posCreds = {
    'userId': 55663325,
    'pin': 'U3f@Zh',
    'providerId': 4278,
    'authUserType': 1,
  };

  static const String _testIdentityCard = '335556663';

  Map<String, dynamic> get _activeCreds {
    // تقدر تبدّل حسب نوع البوابة لو حاب:
    // مثلاً: masrafy/yesser/sahari تستخدم نقطة البيع، والباقي تاجر رئيسي
    switch (gatewayKey.value) {
      case 'masrafy':
      case 'yesser':
      case 'sahari':
        return _posCreds;
      default:
        return _merchantCreds;
    }
  }

  void setGateway(String key) {
    gatewayKey.value = key;
  }

  String _endpoint(String apiName) {
    if (_viaProxy) {
      switch (apiName) {
        case 'Signin':
          return '$_mitfBaseProxy/signin.php';
        case 'OpenSession':
          return '$_mitfBaseProxy/open_session.php';
        case 'CompleteSession':
          return '$_mitfBaseProxy/complete_session.php';
        default:
          return '$_mitfBaseProxy/$apiName';
      }
    } else {
      return '$_mitfBaseDirect/api/OnlinePaymentServices/$apiName';
    }
  }

  bool _isOk(Map res) {
    return res['ok'] == true ||
        res['success'] == true ||
        res['status'] == 'ok' ||
        res['status'] == 'success' ||
        res['type'] == 1;
  }

  String _firstMessage(Map res, {String fallback = 'عملية مكتملة'}) {
    if (res['messages'] is List && (res['messages'] as List).isNotEmpty) {
      return '${(res['messages'] as List).first}';
    }
    if (res['message'] != null) return '${res['message']}';
    if (res['error'] != null) return '${res['error']}';
    return fallback;
  }

  Map<String, dynamic> _contentAsMap(Map res) {
    final c = res['content'];
    if (c is Map) return Map<String, dynamic>.from(c);
    if (c is String && c.trim().isNotEmpty) {
      try {
        final m = jsonDecode(c);
        if (m is Map) return Map<String, dynamic>.from(m);
      } catch (_) {}
      return {'value': c};
    }
    return <String, dynamic>{};
  }

  String? _extractToken(Map<String, dynamic> content) {
    return content['value']?.toString() ??
        content['token']?.toString() ??
        content['access_token']?.toString();
  }

  Future<Map<String, dynamic>> _httpJsonPost(
    String url,
    Map<String, dynamic> body, {
    Map<String, String>? headers,
  }) async {
    final resp = await http
        .post(
          Uri.parse(url),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            if (headers != null) ...headers,
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 60));

    final text = resp.body.isEmpty ? '{}' : resp.body;

    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return decoded;
      return <String, dynamic>{
        'type': 0,
        'messages': ['Bad JSON shape'],
        'content': null
      };
    } catch (_) {
      // هنا يكون الرد فعلاً Non-JSON (HTML, نص..)
      return <String, dynamic>{
        'type': 0,
        'messages': ['Non-JSON response', 'status=${resp.statusCode}'],
        'content': {'raw': text}
      };
    }
  }

  Future<(bool ok, String msg, Map<String, dynamic> content)> _mitfSignin()
      async {
    final url = _endpoint('Signin');
    final res = await _httpJsonPost(url, _activeCreds);
    final ok = _isOk(res);
    final msg =
        _firstMessage(res, fallback: ok ? 'تم تسجيل الدخول' : 'فشل الدخول');
    final content = _contentAsMap(res);
    return (ok, msg, content);
  }

  Future<(bool ok, String msg, Map<String, dynamic> content)> _mitfOpenSession({
    required int amount,
    required String identityCard,
    required String transactionId,
    int onlineOperation = 1,
    Map<String, dynamic>? signinContent,
  }) async {
    final url = _endpoint('OpenSession');
    final token = _extractToken(signinContent ?? {});
    final headers = <String, String>{};
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    String? bank;
    switch (gatewayKey.value) {
      case 'masrafy':
        bank = 'gumhouria'; // مصرف الجمهورية
        break;
      case 'yesser':
        bank = 'tejari'; // التجاري
        break;
      case 'sahari':
        bank = 'sahari'; // الصحاري
        break;
      default:
        bank = null;
    }

    final res = await _httpJsonPost(
        url,
        {
          'amount': amount,
          'identityCard': identityCard,
          'transactionId': transactionId,
          'onlineOperation': onlineOperation,
          'gateway': gatewayKey.value,
          if (bank != null) 'bank': bank,
        },
        headers: headers);

    final ok =
        _isOk(res); // type=1 أو status=ok أو ok=true من السكربت الوسيط (normalize)
    final msg =
        _firstMessage(res, fallback: ok ? 'تم فتح الجلسة' : 'فشل فتح الجلسة');
    final content = _contentAsMap(res);
    return (ok, msg, content);
  }

  // ✅ هنا التعديل: CompleteSession يستقبل الـ token الخاص بالجلسة
  Future<(bool ok, String msg)> _mitfCompleteSession({
    required String otp,
    required String sessionToken,
  }) async {
    final url = _endpoint('CompleteSession');

    final res = await _httpJsonPost(
      url,
      {
        'otp': otp,
        'token': sessionToken,       // نرسل التوكن القادم من OpenSession
        'gateway': gatewayKey.value,
      },
    );

    final ok = _isOk(res);
    final msg = _firstMessage(res,
        fallback: ok ? 'تمت عملية الدفع' : 'فشل إكمال العملية');
    return (ok, msg);
  }

  Future<String?> _askForIdentityCard(String preset) async {
    final ctrl = TextEditingController(text: preset);
    String? result;
    await Get.defaultDialog(
      title: 'رقم بطاقة الزبون',
      content: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          children: [
            const SizedBox(height: 6),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(
                hintText: 'أدخل رقم البطاقة (IdentityCard)',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
      textCancel: 'إلغاء',
      textConfirm: 'متابعة',
      onConfirm: () {
        final v = ctrl.text.trim();
        if (v.isEmpty) return;
        result = v;
        Get.back();
      },
      onCancel: () {},
    );
    return result;
  }

  Future<String?> _askForOtp() async {
    final ctrl = TextEditingController();
    String? result;
    await Get.defaultDialog(
      title: 'رمز التحقق (OTP)',
      content: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          children: [
            const SizedBox(height: 6),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(
                hintText: 'أدخل رمز OTP الذي وصلك',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
      textCancel: 'إلغاء',
      textConfirm: 'تأكيد',
      onConfirm: () {
        final v = ctrl.text.trim();
        if (v.isEmpty) return;
        result = v;
        Get.back();
      },
      onCancel: () {},
    );
    return result;
  }

  String _genTxId() {
    final r = Random().nextInt(99999).toString().padLeft(5, '0');
    return 'EV-${_userId ?? 0}-${DateTime.now().millisecondsSinceEpoch}-$r';
  }

  Future<void> mitfSelfTest() async {
    isPlacing.value = true;
    try {
      final (ok, msg, _) = await _mitfSignin();
      if (ok) {
        _showSuccess('اتصال ناجح ببوابة مسارات: $msg', title: 'اختبار الاتصال');
      } else {
        _showUserError('فشل تسجيل الدخول: $msg');
      }
    } catch (e) {
      _showUserError(_friendlyMessage(e));
    } finally {
      isPlacing.value = false;
    }
  }

  Future<void> _handleOnlineFlowAndPlace() async {
    final (okSignin, msgSignin, signinContent) = await _mitfSignin();
    if (!okSignin) {
      _showUserError('فشل الدخول للبوابة: $msgSignin');
      return;
    }

    final identity = await _askForIdentityCard(_testIdentityCard);
    if (identity == null) {
      _showInfo('تم إلغاء عملية الدفع.');
      return;
    }

    final int amount = _total.round();
    final txId = _genTxId();

    // 🔹 نأخذ محتوى OpenSession (فيه التوكن)
    final (okOpen, msgOpen, openContent) = await _mitfOpenSession(
      amount: amount,
      identityCard: identity,
      transactionId: txId,
      signinContent: signinContent,
    );
    if (!okOpen) {
      _showUserError('لم نستطع فتح جلسة الدفع: $msgOpen');
      return;
    }

    // 🔹 استخراج التوكن من رد OpenSession
    final sessionToken = _extractToken(openContent);
    if (sessionToken == null || sessionToken.isEmpty) {
      _showUserError('لم نستلم رمز جلسة الدفع من البوابة.');
      return;
    }

    final otp = await _askForOtp();
    if (otp == null) {
      _showInfo('تم إلغاء عملية الدفع.');
      return;
    }

    // 🔹 نرسل الـ OTP + token من OpenSession
    final (okComplete, msgComplete) =
        await _mitfCompleteSession(otp: otp, sessionToken: sessionToken);
    if (!okComplete) {
      _showUserError('فشل إتمام الدفع: $msgComplete');
      return;
    }

    try {
      final items = _serializeCartItems();

      final body = <String, String>{
        'user_id': _userId.toString(),
        'address': addressCtrl.text.trim(),
        'payment': '1', // بطاقة
        'total': _total.toStringAsFixed(2),
        'status_order': statusOrder.value,
        'notes':
            '${noteCtrl.text.trim()} | MITF:$txId (${gatewayKey.value})',
        'initial_status': 'pending',
        'gateway': gatewayKey.value,
        if (destLat.value != null) 'dest_lat': destLat.value!.toString(),
        if (destLng.value != null) 'dest_lng': destLng.value!.toString(),
        if (pickupLat.value != null) 'pickup_lat': pickupLat.value!.toString(),
        if (pickupLng.value != null) 'pickup_lng': pickupLng.value!.toString(),
        'items_json': jsonEncode(items),
      };

      final res = await _api.post('create_order.php', body: body);

      final bool ok = (res is Map) &&
          (res['ok'] == true ||
              res['success'] == true ||
              res['status'] == 'ok' ||
              res['status'] == 'success' ||
              res['type'] == 1);

      if (!ok) {
        final msg = (res is Map &&
                (res['message'] != null || res['messages'] != null))
            ? (res['message']?.toString() ??
                (res['messages'] as List?)?.first?.toString() ??
                'تعذّر إنشاء الطلب بعد الدفع')
            : 'تعذّر إنشاء الطلب بعد الدفع';
        throw Exception(msg);
      }

      final orderId = (res is Map && res['order_id'] != null)
          ? int.tryParse(res['order_id'].toString())
          : null;

      await cart.clear();

      _showSuccess(
        orderId == null
            ? 'تم الدفع وإرسال الطلب بنجاح'
            : 'تم الدفع وإرسال طلبك بنجاح (رقم الطلب: $orderId)',
        title: 'تم',
      );

      Get.offNamed(
        '/my-orders',
        parameters: {'tab': 'current'},
        arguments: {'highlightOrderId': orderId},
      );
    } catch (e) {
      if (kDebugMode) debugPrint('placeOrder(after online) error: $e');
      _showUserError(_friendlyMessage(e));
    }
  }

  Future<void> placeOrder() async {
    if (_userId == null) {
      _showInfo('الرجاء تسجيل الدخول أولاً', title: 'تنبيه');
      return;
    }

    if (statusOrder.value == 'delivery') {
      if (!(formKey.currentState?.validate() ?? false)) return;
    }

    if (cart.cart.isEmpty) {
      _showInfo('السلة فارغة', title: 'تنبيه');
      return;
    }

    if (payment.value == 1) {
      isPlacing.value = true;
      try {
        await _handleOnlineFlowAndPlace();
      } catch (e) {
        if (kDebugMode) debugPrint('online flow error: $e');
        _showUserError(_friendlyMessage(e));
      } finally {
        isPlacing.value = false;
      }
      return;
    }

    // كاش
    isPlacing.value = true;
    try {
      final items = _serializeCartItems();

      final body = <String, String>{
        'user_id': _userId.toString(),
        'address': addressCtrl.text.trim(),
        'payment': payment.value.toString(),
        'total': _total.toStringAsFixed(2),
        'status_order': statusOrder.value,
        'notes': noteCtrl.text.trim(),
        'initial_status': 'pending',
        'gateway': gatewayKey.value,
        if (destLat.value != null) 'dest_lat': destLat.value!.toString(),
        if (destLng.value != null) 'dest_lng': destLng.value!.toString(),
        if (pickupLat.value != null) 'pickup_lat': pickupLat.value!.toString(),
        if (pickupLng.value != null) 'pickup_lng': pickupLng.value!.toString(),
        'items_json': jsonEncode(items),
      };

      final res = await _api.post('create_order.php', body: body);

      final bool ok = (res is Map) &&
          (res['ok'] == true ||
              res['success'] == true ||
              res['status'] == 'ok' ||
              res['status'] == 'success' ||
              res['type'] == 1);

      if (!ok) {
        final msg = (res is Map &&
                (res['message'] != null || res['messages'] != null))
            ? (res['message']?.toString() ??
                (res['messages'] as List?)?.first?.toString() ??
                'تعذّر إنشاء الطلب')
            : 'تعذّر إنشاء الطلب';
        throw Exception(msg);
      }

      final orderId = (res is Map && res['order_id'] != null)
          ? int.tryParse(res['order_id'].toString())
          : null;

      await cart.clear();

      _showSuccess(
        orderId == null
            ? 'تم إرسال طلبك بنجاح'
            : 'تم إرسال طلبك بنجاح (رقم الطلب: $orderId)',
        title: 'تم',
      );

      Get.offNamed(
        '/my-orders',
        parameters: {'tab': 'current'},
        arguments: {'highlightOrderId': orderId},
      );
    } catch (e) {
      if (kDebugMode) debugPrint('placeOrder error: $e');
      _showUserError(_friendlyMessage(e));
    } finally {
      isPlacing.value = false;
    }
  }

  @override
  void onClose() {
    addressCtrl.dispose();
    noteCtrl.dispose();
    super.onClose();
  }
}
