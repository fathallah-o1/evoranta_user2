import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/api_service.dart';
import '../../data/models/item.dart';
import '../../data/repositories/items_repository.dart';
import '../../app_routes.dart';

class ItemsController extends GetxController {
  final ItemsRepository _repo = ItemsRepository(ApiService());

  // حالة/قوائم
  final loading = false.obs;
  final items = <ItemModel>[].obs;
  final filtered = <ItemModel>[].obs;

  // فلترة وبحث
  final searchCtrl = TextEditingController();
  final RxnInt activeCategoryId = RxnInt();
  final pageTitle = 'الأصناف'.obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      activeCategoryId.value = args['categoryId'] as int?;
      final name = (args['categoryName'] ?? '').toString();
      if (name.isNotEmpty) pageTitle.value = name;
    }
  }

  @override
  void onReady() {
    super.onReady();
    fetchItems(categoryId: activeCategoryId.value);
  }

  void onSearchChanged(String _) => _applyFilters();

  void _applyFilters() {
    final q = searchCtrl.text.trim();
    final cat = activeCategoryId.value;

    Iterable<ItemModel> base = items;
    if (cat != null) base = base.where((e) => e.categoryId == cat);
    if (q.isNotEmpty) {
      base = base.where((e) => e.name.contains(q) || e.description.contains(q));
    }
    filtered.assignAll(base);
  }

  Future<void> fetchItems({int? categoryId}) async {
    try {
      loading(true);
      final list = await _repo.fetchItems(categoryId: categoryId);
      items.assignAll(list);
      _applyFilters(); // يفلتر محليًا لو السيرفر رجّع كل الأصناف
    } catch (e) {
      items.clear();
      filtered.clear();
      Get.snackbar('خطأ', e.toString());
    } finally {
      loading(false);
    }
  }

  /// ——— فتح تفاصيل الصنف من شاشة الأصناف ———
  void openDetail(ItemModel item) {
    // نمرّر كـ Map لتفادي مشاكل isolate
    Get.toNamed(AppRoutes.itemDetail, arguments: item.toJson());
  }
}
