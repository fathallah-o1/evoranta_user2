// lib/modules/favorites/favorites_controller.dart
import 'package:get/get.dart';
import 'package:iforenta_app_2/core/api_service.dart';
import 'package:iforenta_app_2/core/session.dart';

import '../../app_routes.dart';
import '../../data/models/item.dart';

class FavoritesController extends GetxController {
  final _api = ApiService();

  final isBusy = false.obs;
  final favIds = <int>{}.obs;
  final favorites = <Map<String, dynamic>>[].obs;

  int? _userId;

  @override
  void onInit() {
    super.onInit();
    bindToCurrentUser(); // تحميل أولي
  }

  /// ← تستدعيها بعد أي Login/Logout
  Future<void> bindToCurrentUser() async {
    _userId = await Session.userId();
    favorites.clear();
    favIds.clear();
    if (_userId != null && _userId! > 0) {
      await load();
    }
    update();
  }

  Future<void> load() async {
    if (_userId == null) return;
    isBusy.value = true;
    try {
      final r = await _api.get(
        'get_favorites.php',
        params: {'user_id': '$_userId'},
      );
      if (r['ok'] == true) {
        final list = (r['favorites'] as List).cast<Map<String, dynamic>>();
        favorites.assignAll(list);
        favIds
          ..clear()
          ..addAll(list.map((e) => int.tryParse('${e['item_id']}') ?? 0));
      }
    } finally {
      isBusy.value = false;
    }
  }

  Future<void> toggle(int itemId) async {
    if (_userId == null) return;
    final isFav = favIds.contains(itemId);
    if (isFav) {
      await _api.post(
        'remove_favorite.php',
        body: {'user_id': '$_userId', 'item_id': '$itemId'},
      );
      favIds.remove(itemId);
      favorites.removeWhere(
        (e) => (int.tryParse('${e['item_id']}') ?? 0) == itemId,
      );
    } else {
      await _api.post(
        'add_favorite.php',
        body: {'user_id': '$_userId', 'item_id': '$itemId'},
      );
      await load();
    }
  }

  // ====== جديد: تحويل خريطة المفضلة إلى ItemModel بشكل آمن ======
  ItemModel _mapToItem(Map<String, dynamic> m) {
    // بعض الـ APIs ترجع أسماء مفاتيح مختلفة؛ نعالج الحالات الشائعة
    final id = int.tryParse('${m['item_id'] ?? m['id'] ?? 0}') ?? 0;
    final name = (m['name'] ?? m['item_name'] ?? '').toString();
    final desc = (m['description'] ?? m['item_description'] ?? '').toString();
    final img = (m['image_url'] ?? m['imageUrl'] ?? m['item_image'] ?? '')
        .toString();
    final price =
        double.tryParse('${m['price'] ?? m['item_price'] ?? 0}') ?? 0.0;
    final discount = (m['discount'] ?? m['item_discount'])?.toString();

    // إن كان عندك حقل category_id في الرد:
    final categoryId =
        int.tryParse('${m['category_id'] ?? m['cat_id'] ?? 0}') ?? 0;

    // تحضير القيم المطلوبة حديثاً: isActive و quotaUsed
    final dynamic isActiveValue = (() {
      final v = m['is_active'] ?? m['active'] ?? m['status'] ?? '1';
      final s = v?.toString().toLowerCase();
      if (s == '1' || s == 'true' || s == 'yes') return true;
      if (s == '0' || s == 'false' || s == 'no') return false;
      return true;
    })();

    final dynamic quotaUsed =
        int.tryParse(
          '${m['quota_used'] ?? m['quotaUsed'] ?? m['quota'] ?? 0}',
        ) ??
        double.tryParse(
          '${m['quota_used'] ?? m['quotaUsed'] ?? m['quota'] ?? 0}',
        ) ??
        0;

    return ItemModel(
      id: id,
      name: name,
      description: desc,
      imageUrl: img,
      price: price,
      discount: discount,
      categoryId: categoryId,
      isActive: isActiveValue,
      quotaUsed: quotaUsed,
    );
  }

  /// ——— فتح تفاصيل الصنف من شاشة المفضلة ———
  void openFavDetail(Map<String, dynamic> favMap) {
    final item = _mapToItem(favMap);
    Get.toNamed(AppRoutes.itemDetail, arguments: item.toJson());
  }
}
