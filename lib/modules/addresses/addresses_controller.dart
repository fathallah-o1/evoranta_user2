// lib/modules/addresses/addresses_controller.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/session.dart';
import '../../core/api_service.dart';
import '../../data/models/address.dart';
import '../../data/repositories/address_repository.dart';

class AddressesController extends GetxController {
  late final AddressRepository repo;

  AddressesController() {
    // ضمان وجود ApiService حتى لو ما تسجّل في AppBinding
    final api = Get.isRegistered<ApiService>()
        ? Get.find<ApiService>()
        : Get.put<ApiService>(ApiService(), permanent: true);
    repo = AddressRepository(api);
  }

  /// حالة التحميل والحفظ
  final loading = false.obs;
  final saving  = false.obs;

  /// قائمة العناوين
  final items = <Address>[].obs;

  /// وضع اختيار العنوان (من شاشة أخرى)
  bool get pickMode => (Get.arguments?['pickMode'] ?? false) == true;

  /// معرف المستخدم
  int userId = 0;

  /// قفل لمنع النقر المتكرر أثناء التعيين كافتراضي
  final isSettingDefault = false.obs;

  @override
  void onInit() {
    super.onInit();
    _initUser();
  }

  Future<void> _initUser() async {
    try {
      userId = await Session.userId() ?? 0;
      debugPrint('[AddressesController] userId=$userId, pickMode=$pickMode');
    } catch (e) {
      debugPrint('[AddressesController] Session.userId error: $e');
      userId = 0;
    }
    await load();
  }

  /// تحميل عناوين المستخدم
  Future<void> load() async {
    loading.value = true;
    try {
      debugPrint('[AddressesController] fetching addresses for user=$userId');
      final list = await repo.fetch(userId);
      items.assignAll(list);
      debugPrint('[AddressesController] fetched ${list.length} address(es)');
    } catch (e, st) {
      Get.snackbar('خطأ', e.toString());
      debugPrint('[AddressesController.load] $e');
      debugPrint(st.toString());
    } finally {
      loading.value = false;
    }
  }

  /// فتح شاشة تعديل/إضافة (لو عندك شاشة مستقلة غير الـ bottom sheet)
  Future<void> addOrEdit([Address? existing]) async {
    final result = await Get.toNamed(
      '/address_edit',
      arguments: {'address': existing},
    );
    if (result == true) await load();
  }

  /// حذف عنوان
  Future<void> delete(Address a) async {
    final ok = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل تريد حذف "${a.label}"؟'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      debugPrint('[AddressesController] delete id=${a.id} user=$userId');
      await repo.delete(a.id, userId);
      items.removeWhere((x) => x.id == a.id);
      Get.snackbar('تم', 'تم حذف العنوان');
    } catch (e, st) {
      Get.snackbar('خطأ', e.toString());
      debugPrint('[AddressesController.delete] $e');
      debugPrint(st.toString());
    }
  }

  /// اختيار العنوان عند وضع الاختيار
  void pick(Address a) {
    if (pickMode) {
      debugPrint('[AddressesController] pick => ${a.id}');
      Get.back(result: a);
    }
  }

  // مُساعد داخلي: يرجّع نسخة جديدة من Address مع isDefault = flag
  Address _withDefault(Address src, int flag) => Address(
        id: src.id,
        userId: src.userId,
        label: src.label,
        lat: src.lat,
        lng: src.lng,
        addressText: src.addressText,
        isDefault: flag,
        createdAt: src.createdAt,
      );

  /// تعيين كعنوان افتراضي (تحديث لحظي + تراجع عند الفشل)
  Future<void> setDefault(Address a) async {
    if (isSettingDefault.value) return; // منع الضغط المتكرر
    isSettingDefault.value = true;

    // تحديث فوري للواجهة (Optimistic UI)
    final oldIdx = items.indexWhere((e) => e.isDefault == 1);
    final newIdx = items.indexWhere((e) => e.id == a.id);
    if (newIdx == -1) {
      isSettingDefault.value = false;
      return;
    }

    final prevId = (oldIdx >= 0) ? items[oldIdx].id : null;
    if (oldIdx >= 0) items[oldIdx] = _withDefault(items[oldIdx], 0);
    items[newIdx] = _withDefault(items[newIdx], 1);
    items.refresh();

    try {
      debugPrint('>>> set_default_address: user=$userId, id=${a.id}, prev=$prevId');
      await repo.setDefault(a.id, userId);
      Get.snackbar('تم', 'تم التعيين كعنوان افتراضي');

      // إعادة تحميل هادئة لضمان التطابق مع السيرفر
      await load();
    } catch (e, st) {
      // تراجع إذا فشل الطلب
      if (oldIdx >= 0) items[oldIdx] = _withDefault(items[oldIdx], 1);
      items[newIdx] = _withDefault(items[newIdx], 0);
      items.refresh();

      Get.snackbar('خطأ', e.toString());
      debugPrint('[AddressesController.setDefault] $e');
      debugPrint(st.toString());
    } finally {
      isSettingDefault.value = false;
    }
  }
}
