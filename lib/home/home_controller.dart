import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../data/models/offer.dart';
import '../data/models/category.dart';
import '../data/models/item.dart';
import '../data/repositories/home_repository.dart';
import '../core/api_service.dart';
import '../core/session.dart';

class HomeController extends GetxController {
  final repo = HomeRepository();
  final _api = ApiService();

  /// اسم العنوان الظاهر في الهيدر (يُحمَّل من السيرفر)
  final location = ''.obs;

  final loadingOffers = false.obs;
  final loadingCats = false.obs;
  final loadingMost = false.obs;
  final loadingTop = false.obs;
  final loadingAddress = false.obs; // تحميل عنوان الهيدر

  final offers = <OfferModel>[].obs;
  final categories = <CategoryModel>[].obs;
  final mostOrdered = <ItemModel>[].obs;
  final topRated = <ItemModel>[].obs;

  // =================== إضافات إدارة الأخطاء/الإنترنت ===================
  // لا نظهر للمستخدم رسائل تقنية — نعرض شريط علوي أنيق فقط
  final netError = false.obs;                // هل يوجد خطأ شبكي/عام؟
  final netMsg   = '⚠️ لا يوجد اتصال بالإنترنت'.obs; // الرسالة المعروضة

  void _handleError(Object e) {
    final t = e.toString();
    // رسائل/استثناءات الشبكة الشائعة
    if (t.contains('لا يوجد اتصال') ||
        t.contains('Failed host lookup') ||
        t.contains('SocketException') ||
        t.contains('NETWORK_ERROR')) {
      netError.value = true;
      netMsg.value   = '⚠️ لا يوجد اتصال بالإنترنت';
    } else {
      netError.value = true;
      netMsg.value   = 'حدث خطأ، حاول لاحقاً';
    }
    // ملاحظة: لا نعرض Snackbar هنا متعمداً حتى لا يظهر نص تقني للمستخدم.
  }

  /// يستدعى من الزر في الشريط لإعادة التحميل
  Future<void> retry() async {
    netError.value = false;
    await refreshAll();
  }
  // =====================================================================

  // تخزين محلي اختياري (كاش اسم العنوان)
  late final GetStorage _box;

  @override
  void onInit() {
    super.onInit();
    _initStorage();
    // نحمّل العنوان الافتراضي أولاً، ثم بقية البيانات
    _loadDefaultAddressFromServer().then((_) => refreshAll());
  }

  Future<void> _initStorage() async {
    try {
      await GetStorage.init();
      _box = GetStorage();
    } catch (_) {
      _box = GetStorage();
    }
  }

  /// استدعاء شاشة العناوين، وبعد العودة إعادة جلب الاسم من السيرفر
  Future<void> openAddresses() async {
    await Get.toNamed('/addresses');
    await _loadDefaultAddressFromServer();
  }

  /// يحدّث اسم العنوان الظاهر مع حفظه اختيارياً في التخزين المحلي
  void setLocationName(String name, {bool persist = true}) {
    final v = name.trim();
    location.value = v;
    if (persist) {
      try {
        _box.write('default_address_name', v);
      } catch (_) {}
    }
  }

  /// تحميل العنوان الافتراضي من API:
  /// - يستخدم user_id من Session
  /// - يبحث عن is_default == 1
  /// - إن لم يوجد افتراضي، يأخذ أول عنوان
  /// - إن لم توجد عناوين، يتركها فاضية
  Future<void> _loadDefaultAddressFromServer() async {
    loadingAddress.value = true;
    try {
      final uid = await Session.userId();
      if (uid == null || uid == 0) {
        // مستخدم غير مسجّل — نخليه فاضي
        setLocationName('', persist: false);
        return;
      }

      final res = await _api.get(
        'get_user_addresses.php',
        params: {
          'user_id': '$uid',
          't': '${DateTime.now().millisecondsSinceEpoch}',
        },
      );

      dynamic jsonObj;
      try {
        jsonObj = res is String ? jsonDecode(res) : res;
      } catch (_) {
        jsonObj = res;
      }

      // دعم أكثر من شكل استجابة محتمل
      List list = const [];
      if (jsonObj is Map &&
          jsonObj['status'] == 'success' &&
          jsonObj['data'] is List) {
        list = jsonObj['data'];
      } else if (jsonObj is Map && jsonObj['addresses'] is List) {
        list = jsonObj['addresses'];
      } else if (jsonObj is List) {
        list = jsonObj;
      }

      if (list.isEmpty) {
        setLocationName('', persist: false);
        return;
      }

      Map<String, dynamic>? def;
      for (final e in list) {
        final m = Map<String, dynamic>.from(e as Map);
        final isDefStr =
            (m['is_default'] ?? m['default'] ?? m['isDefault'] ?? 0).toString();
        final isDef = isDefStr == '1' || isDefStr.toLowerCase() == 'true';
        if (isDef) {
          def = m;
          break;
        }
      }
      def ??= Map<String, dynamic>.from(list.first as Map);

      final name = (def['name'] ?? def['label'] ?? def['title'] ?? '')
          .toString()
          .trim();
      setLocationName(name, persist: true);
    } catch (e) {
      debugPrint('load default address error: $e');

      // لو فشل السيرفر، جرّب نقرأ آخر اسم مخزون محلياً
      final cached = _box.read('default_address_name');
      if (cached is String && cached.trim().isNotEmpty) {
        setLocationName(cached, persist: false);
      } else {
        setLocationName('', persist: false);
      }

      // ✅ علّم الواجهة بوجود مشكلة (نت/سيرفر)
      _handleError(e);
    } finally {
      loadingAddress.value = false;
    }
  }

  Future<void> refreshAll() async {
    // ✅ في محاولة جديدة نُلغي حالة الخطأ حتى لا يبقى الشريط
    netError.value = false;

    try {
      await Future.wait([
        fetchOffers(),
        fetchCategories(),
        fetchMostOrdered(),
        fetchTopRated(),
      ]);
    } catch (e) {
      // احتياط إن حصل throw من أي استدعاء
      _handleError(e);
    }
  }

  /* ======================= جلب البيانات ======================= */

  Future<void> fetchOffers() async {
    loadingOffers.value = true;
    try {
      final list = await repo.fetchOffers();
      offers.assignAll(list);
      offers.refresh();
    } catch (e) {
      debugPrint('fetchOffers error: $e');
      _handleError(e); // ✅ علّم الواجهة فقط — لا رسالة تقنية
    } finally {
      loadingOffers.value = false;
    }
  }

  Future<void> fetchCategories() async {
    loadingCats.value = true;
    try {
      final list = await repo.fetchCategories();
      categories
        ..assignAll(list)
        ..refresh();
      update();
    } catch (e) {
      debugPrint('fetchCategories error: $e');
      _handleError(e); // ✅
    } finally {
      loadingCats.value = false;
    }
  }

  Future<void> fetchMostOrdered() async {
    loadingMost.value = true;
    try {
      mostOrdered.assignAll(await repo.fetchMostOrdered());
    } catch (e) {
      debugPrint('fetchMostOrdered error: $e');
      _handleError(e); // ✅
    } finally {
      loadingMost.value = false;
    }
  }

  Future<void> fetchTopRated() async {
    loadingTop.value = true;
    try {
      topRated.assignAll(await repo.fetchTopRated());
    } catch (e) {
      debugPrint('fetchTopRated error: $e');
      _handleError(e); // ✅
    } finally {
      loadingTop.value = false;
    }
  }
}
