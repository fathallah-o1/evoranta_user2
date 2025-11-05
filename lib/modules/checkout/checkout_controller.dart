// lib/modules/checkout/checkout_controller.dart
import 'dart:convert'; // مهم للـ jsonEncode
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iforenta_app_2/core/api_service.dart';
import 'package:iforenta_app_2/core/session.dart';
import 'package:iforenta_app_2/modules/cart/cart_controller.dart';

// === إضافة: ربط شاشة العناوين
import 'package:iforenta_app_2/app_routes.dart';
import 'package:iforenta_app_2/data/models/address.dart';

class CheckoutController extends GetxController {
  final formKey = GlobalKey<FormState>();

  final addressCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  /// 0 = كاش, 1 = بطاقة
  final payment = 0.obs;

  /// 'delivery' | 'pickup'
  final statusOrder = 'delivery'.obs;

  /// إحداثيات اختيارية
  final destLat = RxnDouble();
  final destLng = RxnDouble();
  final pickupLat = RxnDouble();
  final pickupLng = RxnDouble();

  final isPlacing = false.obs;

  final _api = ApiService();
  late final CartController cart;
  int? _userId;

  // ===================== رسائل ودّية + Snackbar أنيق ======================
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
    if (_lastSnackAt != null && now.difference(_lastSnackAt!) < _snackThrottle) return;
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
            Text(title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 6),
            Text(msg,
                style: const TextStyle(color: Color(0xFFE5E7EB), fontSize: 13.5, height: 1.3)),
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
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
      duration: Duration(seconds: seconds),
    );
  }

  void _showUserError(String msg, {String title = 'تعذّر إتمام العملية', VoidCallback? onRetry}) {
    _showSnack(
      bg: const Color(0xFF1F2937),
      title: title,
      msg: msg,
      actionLabel: onRetry != null ? 'إعادة المحاولة' : 'إغلاق',
      onAction: onRetry,
    );
  }

  void _showInfo(String msg, {String title = 'تنبيه'}) {
    _showSnack(bg: const Color(0xFF374151), title: title, msg: msg, seconds: 3);
  }

  void _showSuccess(String msg, {String title = 'تم'}) {
    _showSnack(bg: const Color(0xFF065F46), title: title, msg: msg, seconds: 3);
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
    if (t.contains('timeout') || t.contains('timed out') || t.contains('deadline exceeded')) {
      return '⏳ انتهت مهلة الاتصال.\nحاول مجدداً بعد لحظات.';
    }
    if (t.contains('handshakeexception') || t.contains('certificate') || t.contains('ssl')) {
      return '🔐 مشكلة أمان مؤقتة أثناء الاتصال بالخادم.\nيرجى المحاولة لاحقاً.';
    }
    if (t.contains('formatexception') || t.contains('unexpected character') || t.contains('json')) {
      return '⚠️ حدث خلل في البيانات المستلمة.\nسنحاول إصلاحه، جرّب لاحقاً.';
    }
    return 'حدث خطأ غير متوقع.\nيرجى المحاولة لاحقاً.';
  }
  // ======================================================================

  @override
  void onInit() {
    super.onInit();
    cart = Get.find<CartController>();
  }

  @override
  Future<void> onReady() async {
    super.onReady();
    _userId = await Session.userId();

    // تعبئة عنوان مبدئي من الجلسة لو موجود
    final u = await Session.readLoggedIn();
    if (u != null) {
      final savedAddress = (u['address'] ?? '').toString();
      if (savedAddress.isNotEmpty) addressCtrl.text = savedAddress;
    }

    // تعبئة من العنوان المختار في السلة إن وُجد
    final a = cart.selectedAddress.value;
    if (a != null) {
      _applySelectedAddress(a);
    }
  }

  // ===== إصلاح: التحقق المطلوب
  String? req(String? v, String label) {
    if (v == null || v.trim().isEmpty) return 'أدخل $label';
    return null;
  }

  double _asDouble(dynamic v, [double fallback = 0.0]) {
    if (v == null) return fallback;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? fallback;
  }

  /// تحويل عناصر السلة لصيغة موحّدة للسيرفر
  List<Map<String, dynamic>> _serializeCartItems() {
    final list = <Map<String, dynamic>>[];

    for (final raw in cart.cart) {
      final m = Map<String, dynamic>.from(raw as Map);

      final int itemId =
          int.tryParse('${m['item_id'] ?? m['id'] ?? m['itemId'] ?? ''}') ?? 0;
      final String title = (m['title'] ?? m['name'] ?? '').toString();
      final int quantity =
          int.tryParse('${m['quantity'] ?? m['qty'] ?? 1}') ?? 1;

      double unitPrice = _asDouble(m['unit_price'], _asDouble(m['price'], 0.0));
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

  // === إضافة: اختيار عنوان من شاشة "عناويني"
  Future<void> pickAddress() async {
    final result = await Get.toNamed(
      AppRoutes.addresses,
      arguments: {'pickMode': true},
    );
    if (result != null && result is Address) {
      _applySelectedAddress(result);
      // حفظه في CartController كمرجع عام (اختياري)
      try {
        cart.setSelectedAddress(result);
      } catch (_) {}
    }
  }

  // تطبيق العنوان المختار على الحقول + تحديث رسوم التوصيل
  void _applySelectedAddress(Address a) {
    addressCtrl.text = a.label; // أو address_text لو تحب
    destLat.value = a.lat;
    destLng.value = a.lng;
    // تقدير رسوم التوصيل فورًا
    refreshDeliveryFee();
  }

  /// === إضافة: حساب رسوم التوصيل من السيرفر (تقدير قبل الإرسال)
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
        cart.subtotal.refresh(); // لتحريك الـ Obx إن لزم
      } else {
        // رسالة ودّية فقط لو رجع الرد مش success
        if (r is Map && r['message'] != null) {
          if (kDebugMode) debugPrint('calc_delivery message: ${r['message']}');
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('refreshDeliveryFee error: $e');
      _showInfo('تعذّر حساب رسوم التوصيل حالياً.\nسنحاول مرة أخرى لاحقاً.');
    }
  }

  Future<void> placeOrder() async {
    if (_userId == null) {
      _showInfo('الرجاء تسجيل الدخول أولاً', title: 'تنبيه');
      return;
    }

    // التحقق من العنوان فقط لو توصيل
    if (statusOrder.value == 'delivery') {
      if (!(formKey.currentState?.validate() ?? false)) return;
    }

    if (cart.cart.isEmpty) {
      _showInfo('السلة فارغة', title: 'تنبيه');
      return;
    }

    isPlacing.value = true;
    try {
      final items = _serializeCartItems();

      final body = <String, String>{
        'user_id': _userId.toString(),
        'address': addressCtrl.text.trim(), // فارغ لو pickup
        'payment': payment.value.toString(), // 0/1
        'total': _total.toStringAsFixed(2),
        'status_order': statusOrder.value, // delivery/pickup
        'notes': noteCtrl.text.trim(),
        'initial_status': 'pending',

        if (destLat.value != null) 'dest_lat': destLat.value!.toString(),
        if (destLng.value != null) 'dest_lng': destLng.value!.toString(),
        if (pickupLat.value != null) 'pickup_lat': pickupLat.value!.toString(),
        if (pickupLng.value != null) 'pickup_lng': pickupLng.value!.toString(),

        // العناصر كـ JSON
        'items_json': jsonEncode(items),
      };

      final res = await _api.post('create_order.php', body: body);

      // ===== شرط النجاح (ORs)
      final bool ok = (res is Map) && (
        res['ok'] == true ||
        res['success'] == true ||
        res['status'] == 'ok' ||
        res['status'] == 'success'
      );

      if (!ok) {
        final msg = (res is Map && res['message'] != null)
            ? res['message'].toString()
            : 'تعذّر إنشاء الطلب';
        throw Exception(msg);
      }

      final orderId = (res is Map && res['order_id'] != null)
          ? int.tryParse(res['order_id'].toString())
          : null;

      // تفريغ السلة
      await cart.clear();

      // إشعار + توجيه إلى "طلباتي"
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
