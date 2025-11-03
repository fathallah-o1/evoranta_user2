import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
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
      Get.snackbar(
        'تنبيه',
        'يرجى تسجيل الدخول أولاً',
        snackPosition: SnackPosition.BOTTOM,
      );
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
        Get.snackbar(
          'تم',
          'تمت الإزالة من المفضلة',
          snackPosition: SnackPosition.BOTTOM,
        );
      } else {
        await _api.post(
          'add_favorite.php',
          body: {'user_id': '$_userId', 'item_id': '${item.id}'},
        );
        isFavorite.value = true;
        Get.snackbar(
          'تم',
          'تمت الإضافة إلى المفضلة',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      Get.snackbar(
        'خطأ',
        'فشل تحديث المفضلة: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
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
    } catch (_) {}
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

        Get.snackbar(
          'تم',
          'تمت إضافة الطلب إلى السلة',
          snackPosition: SnackPosition.TOP,
        );
      } else {
        Get.snackbar(
          'خطأ',
          'لم يتم الحفظ في السلة',
          snackPosition: SnackPosition.TOP,
        );
      }
    } catch (e) {
      Get.snackbar(
        'خطأ',
        'فشل الاتصال بالسيرفر: $e',
        snackPosition: SnackPosition.TOP,
      );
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
      } else {
        ratingMsg.value = 'تعذّر حفظ التقييم';
      }
    } catch (e) {
      ratingMsg.value = 'خطأ أثناء إرسال التقييم: $e';
    } finally {
      ratingBusy.value = false;
    }
  }
}
