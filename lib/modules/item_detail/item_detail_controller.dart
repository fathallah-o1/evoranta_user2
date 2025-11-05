// lib/modules/item_detail/item_detail_controller.dart
import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart'; // ← لإظهار سناك ملوّن أنيق
import '../../data/models/item.dart';
import '../../core/api_service.dart';
import '../../core/session.dart';
import '../cart/cart_controller.dart'; // مهم لو بتحدّث عدّاد السلة مباشرة

/// موديل بسيط للخيار (إضافة/حذف)
class AddonOption {
  final int id;
  final String name;
  final double price; // للحذف يكون عادة 0
  final bool selected;

  const AddonOption({
    required this.id,
    required this.name,
    this.price = 0,
    this.selected = false,
  });

  AddonOption copyWith({bool? selected}) => AddonOption(
        id: id,
        name: name,
        price: price,
        selected: selected ?? this.selected,
      );

  factory AddonOption.fromJson(Map<String, dynamic> j) {
    return AddonOption(
      id: int.tryParse('${j['id'] ?? j['option_id'] ?? 0}') ?? 0,
      name: (j['name'] ?? j['title'] ?? '').toString(),
      price: double.tryParse('${j['price'] ?? 0}') ?? 0.0,
      selected: (j['selected']?.toString().toLowerCase() == 'true'),
    );
  }
}

class ItemDetailController extends GetxController {
  late final ItemModel item;
  final _api = ApiService();

  /// كمية الطلب
  final qty = 1.obs;

  /// حالة إضافة للسلة (لمنع الدبل-تتش)
  final isAdding = false.obs;

  /// مفضلة (من السيرفر)
  final isFavorite = false.obs;

  /// إضافات مدفوعة + مكوّنات للحذف
  final additions = <AddonOption>[].obs;
  final removals = <AddonOption>[].obs;

  int? _userId;

  // ===== التقييم =====
  /// النجوم المختارة (1-5)
  final selectedStars = 5.obs;

  /// مشغول أثناء الإرسال
  final ratingBusy = false.obs;

  /// متوسط التقييم الحالي (يظهر تحت العنوان)
  final avgRating = 0.0.obs;

  /// رسالة حالة بعد الإرسال
  final ratingMsg = ''.obs;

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
      return '⏳ انتهت مهلة الاتصال.\nجرّب مرة ثانية بعد لحظات.';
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
    _readItemFromArgs();

    // عين المتوسط مبدئياً من بيانات الصنف القادمة للشاشة
    try {
      avgRating.value = (item.rating).toDouble();
    } catch (_) {
      avgRating.value = 0.0;
    }

    _loadOptionsFromArgs(); // لا زالت موجودة (اختياري)
    _fetchOptionsFromApi(); // جديد: القراءة من API
    _loadUser(); // تحميل مبدئي

    // حاول تجيب أحدث متوسط من السيرفر بهدوء
    _refreshAvgFromServer();
  }

  Future<void> _loadUser() async {
    try {
      _userId = await Session.userId();
      if (_userId != null && _userId! > 0) {
        await checkFavorite();
      }
    } catch (_) {}
  }

  /// تأكد من وجود UserId حتى لو استدعيت addToCart/submitRating بسرعة
  Future<bool> _ensureUser() async {
    if (_userId != null && _userId! > 0) return true;
    _userId = await Session.userId();
    if (_userId == null || _userId == 0) {
      _showInfo('يرجى تسجيل الدخول أولاً', title: 'تنبيه');
      return false;
    }
    return true;
  }

  void _readItemFromArgs() {
    final args = Get.arguments;
    if (args is ItemModel) {
      item = args;
      return;
    }
    if (args is Map) {
      try {
        item = ItemModel.fromJson(Map<String, dynamic>.from(args));
        return;
      } catch (e) {
        if (kDebugMode) debugPrint('item parse error: $e');
      }
    }
    throw Exception('لم يتم تمرير الصنف إلى صفحة التفاصيل');
  }

  void _loadOptionsFromArgs() {
    final args = Get.arguments;
    if (args is Map) {
      final addSrc = args['additions'];
      final remSrc = args['removals'];
      if (addSrc is List) {
        additions.assignAll(
          addSrc.map((e) => AddonOption.fromJson(Map<String, dynamic>.from(e))),
        );
      }
      if (remSrc is List) {
        removals.assignAll(
          remSrc.map((e) => AddonOption.fromJson(Map<String, dynamic>.from(e))),
        );
      }
    }
  }

  /// جديد: جلب الخيارات من السيرفر
  Future<void> _fetchOptionsFromApi() async {
    try {
      final res = await _api.get(
        'get_item_components.php',
        params: {'item_id': '${item.id}'},
      );
      if (res is Map && (res['ok'] == true || '${res['ok']}' == '1')) {
        final addSrc = (res['additions'] as List?) ?? const [];
        final remSrc = (res['removals'] as List?) ?? const [];
        additions.assignAll(
          addSrc.map((e) => AddonOption.fromJson(Map<String, dynamic>.from(e))),
        );
        removals.assignAll(
          remSrc.map((e) => AddonOption.fromJson(Map<String, dynamic>.from(e))),
        );
      }
    } catch (e) {
      if (kDebugMode) debugPrint('fetch options error: $e');
      _showInfo('تعذّر تحميل المكوّنات حالياً.');
    }
  }

  // ——— عمليات واجهة ———
  void incQty() => qty.value++;
  void decQty() {
    if (qty.value > 1) qty.value--;
  }

  void toggleAddition(int i) {
    final a = additions[i];
    additions[i] = a.copyWith(selected: !a.selected);
  }

  void toggleRemoval(int i) {
    final r = removals[i];
    removals[i] = r.copyWith(selected: !r.selected);
  }

  Future<void> toggleFavorite() async {
    if (!await _ensureUser()) return;
    final fav = isFavorite.value;
    try {
      if (fav) {
        await _api.post(
          'remove_favorite.php',
          body: {'user_id': '$_userId', 'item_id': '${item.id}'},
        );
        isFavorite.value = false;
        _showInfo('أُزيل من المفضلة', title: 'تم');
      } else {
        await _api.post(
          'add_favorite.php',
          body: {'user_id': '$_userId', 'item_id': '${item.id}'},
        );
        isFavorite.value = true;
        _showSuccess('أُضيف إلى المفضلة');
      }
    } catch (e) {
      _showUserError(_friendlyMessage(e), onRetry: () => toggleFavorite());
    }
  }

  Future<void> checkFavorite() async {
    if (_userId == null) return;
    try {
      final r = await _api.get(
        'get_favorites.php',
        params: {'user_id': '$_userId', 'item_id': '${item.id}'},
      );
      if (r is Map) {
        final ok =
            (r['ok'] == true) ||
            ('${r['ok']}'.toLowerCase() == '1') ||
            ('${r['status']}'.toLowerCase() == 'ok');
        final isFavResp =
            (r['is_favorite'] == true) ||
            ('${r['is_favorite']}'.toLowerCase() == '1') ||
            ('${r['favorite']}'.toLowerCase() == '1');
        if (ok && isFavResp) isFavorite.value = true;
      }
    } catch (_) {
      // نتجاهل بهدوء
    }
  }

  // ——— إجماليات ———
  double get additionsCost =>
      additions.where((e) => e.selected).fold(0.0, (s, e) => s + e.price);

  double get unitTotal => (item.price) + additionsCost;

  double get total => unitTotal * qty.value;

  // ——— إضافة للسلة ———
  Future<void> addToCart() async {
    if (isAdding.value) return; // منع الدبل-تتش
    isAdding.value = true;
    try {
      // أهم خطوة: تأكد من اليوزر حتى لو onInit لسه ما خلصتش
      if (!await _ensureUser()) return;

      final selectedAdds = additions
          .where((e) => e.selected)
          .map((e) => e.id)
          .toList();
      final selectedRems = removals
          .where((e) => e.selected)
          .map((e) => e.id)
          .toList();

      final res = await _api.post(
        'add_to_cart.php',
        body: {
          'user_id': '$_userId',
          'item_id': '${item.id}',
          'quantity': '${qty.value}',
          // نرسلها كسلسلة IDs مفصولة بفواصل — والسيرفر يتحقق ويحسب السعر
          'additions': selectedAdds.join(','),
          'removals': selectedRems.join(','),
        },
      );

      if (res is Map && (res['ok'] == true || '${res['ok']}' == '1')) {
        // حدّث السلة مباشرة (لو عندك CartController)
        final cart = Get.isRegistered<CartController>()
            ? Get.find<CartController>()
            : null;
        await cart?.load();

        _showSuccess('تمت إضافة الطلب إلى السلة');
      } else {
        _showUserError('لم يتم الحفظ في السلة');
      }
    } catch (e) {
      _showUserError(_friendlyMessage(e), onRetry: () => addToCart());
    } finally {
      isAdding.value = false;
    }
  }

  // ======== تقييم الصنف ========

  /// جلب متوسط التقييم من السيرفر (اختياري عند فتح الصفحة)
  Future<void> _refreshAvgFromServer() async {
    try {
      // نعتمد على نفس إندبوينت العناصر مع فلتر item_id
      final res = await _api.get(
        'receiver_get_items.php',
        params: {'item_id': '${item.id}'},
      );

      Map<String, dynamic>? m;
      if (res is List && res.isNotEmpty && res.first is Map) {
        m = Map<String, dynamic>.from(res.first as Map);
      } else if (res is Map &&
          res['items'] is List &&
          (res['items'] as List).isNotEmpty) {
        m = Map<String, dynamic>.from((res['items'] as List).first as Map);
      }

      if (m != null) {
        final r = double.tryParse('${m['rating'] ?? 0}') ?? 0.0;
        avgRating.value = r;
      }
    } catch (_) {
      // تجاهل بصمت
    }
  }

  /// إرسال تقييم/تعليق، وتحديث المتوسط مباشرة
  Future<void> submitRating(String? comment) async {
    if (ratingBusy.value) return;
    if (!await _ensureUser()) return;

    ratingBusy.value = true;
    ratingMsg.value = '';
    try {
      final res = await _api.post(
        'rate_item.php',
        body: {
          'user_id': '$_userId',
          'item_id': '${item.id}',
          'stars': '${selectedStars.value}',
          if (comment != null && comment.trim().isNotEmpty)
            'comment': comment.trim(),
        },
      );

      if (res is Map && (res['ok'] == true || '${res['ok']}' == '1')) {
        final newAvg = double.tryParse('${res['avg_rating'] ?? ''}');
        if (newAvg != null) {
          avgRating.value = newAvg;
        } else {
          // احتياطاً لو ما رجع المتوسط
          await _refreshAvgFromServer();
        }
        ratingMsg.value = 'تم حفظ تقييمك بنجاح';
        _showSuccess('شكراً لمشاركتك رأيك!');
      } else {
        ratingMsg.value = 'تعذّر حفظ التقييم';
        _showInfo('تعذّر حفظ التقييم حالياً.');
      }
    } catch (e) {
      ratingMsg.value = _friendlyMessage(e);
      _showUserError(ratingMsg.value, onRetry: () => submitRating(comment));
    } finally {
      ratingBusy.value = false;
    }
  }
}
