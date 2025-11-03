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
        // لو عندك الدالة/الخاصية موجودة
        // (تجاهل لو غير موجودة — مش هتعمل شيء)
        // ignore: invalid_use_of_protected_member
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
      // لاحظ: ApiService.get لديك يستخدم params:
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
        // لتحريك الـ Obx إن لزم
        cart.subtotal.refresh();
      } else {
        if (r is Map && r['message'] != null) {
          if (kDebugMode) debugPrint('calc_delivery message: ${r['message']}');
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('refreshDeliveryFee error: $e');
    }
  }

  Future<void> placeOrder() async {
    if (_userId == null) {
      Get.snackbar('تنبيه', 'الرجاء تسجيل الدخول أولاً');
      return;
    }

    // التحقق من العنوان فقط لو توصيل
    if (statusOrder.value == 'delivery') {
      if (!(formKey.currentState?.validate() ?? false)) return;
    }

    if (cart.cart.isEmpty) {
      Get.snackbar('تنبيه', 'السلة فارغة');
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

      // ===== إصلاح: شرط النجاح (ORs)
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
      Get.snackbar(
        'تم',
        orderId == null
            ? 'تم إرسال طلبك بنجاح'
            : 'تم إرسال طلبك بنجاح (رقم الطلب: $orderId)',
      );

      Get.offNamed(
        '/my-orders',
        parameters: {'tab': 'current'},
        arguments: {'highlightOrderId': orderId},
        );
    } catch (e) {
      if (kDebugMode) debugPrint('placeOrder error: $e');
      Get.snackbar('خطأ', e.toString(), snackPosition: SnackPosition.BOTTOM);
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