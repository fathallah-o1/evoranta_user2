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

  // 🔹 منع تكرار السنبackbar بشكل مزعج
  DateTime? _lastSnackAt;
  static const _snackThrottle = Duration(seconds: 4);

  // 🔹 مولّد رسالة عربية احترافية حسب نوع الخطأ
  String _friendlyMessage(Object e) {
    final t = e.toString().toLowerCase();

    // انقطاع الإنترنت / DNS / سوكِت
    if (t.contains('failed host lookup') ||
        t.contains('socketexception') ||
        t.contains('network is unreachable') ||
        t.contains('network_error') ||
        t.contains('no address associated with hostname') ||
        t.contains('لا يوجد اتصال')) {
      return '⚠️ لا يوجد اتصال بالإنترنت.\nتحقّق من الشبكة ثم أعد المحاولة.';
    }

    // مهلة منتهية
    if (t.contains('timeout') ||
        t.contains('timed out') ||
        t.contains('deadline exceeded')) {
      return '⏳ انتهت مهلة الاتصال.\nحاول مجدداً بعد لحظات.';
    }

    // أخطاء HTTP شائعة (لو الرسالة تحتوي الكود)
    if (t.contains(' 401') || t.contains('unauthorized')) {
      return '🔒 يلزم تسجيل الدخول للمتابعة.';
    }
    if (t.contains(' 403') || t.contains('forbidden')) {
      return '⛔ الوصول مرفوض. يرجى المحاولة بحساب مصرح.';
    }
    if (t.contains(' 404') || t.contains('not found')) {
      return '🔎 لم يتم العثور على المطلوب حالياً.';
    }
    if (t.contains(' 500') || t.contains(' 502') ||
        t.contains(' 503') || t.contains(' 504') ||
        t.contains('internal server error') ||
        t.contains('bad gateway') ||
        t.contains('service unavailable') ||
        t.contains('gateway timeout')) {
      return '🛠️ الخدمة غير متاحة مؤقتاً.\nنقوم بالصيانة أو يوجد ضغط كبير.';
    }

    // بيانات تالفة / JSON غير متوقّع
    if (t.contains('formatexception') ||
        t.contains('unexpected character') ||
        t.contains('json')) {
      return '⚠️ حدث خلل في البيانات المستلمة.\nسنحاول إصلاحه، جرّب لاحقاً.';
    }

    // SSL/TLS
    if (t.contains('handshakeexception') ||
        t.contains('certificate') ||
        t.contains('ssl')) {
      return '🔐 مشكلة أمان مؤقتة أثناء الاتصال بالخادم.\nيرجى المحاولة لاحقاً.';
    }

    // افتراضي
    return 'حدث خطأ غير متوقع.\nيرجى المحاولة لاحقاً.';
  }

  void _showUserError(String msg) {
    // ثروتل بسيط
    final now = DateTime.now();
    if (_lastSnackAt != null && now.difference(_lastSnackAt!) < _snackThrottle) {
      return;
    }
    _lastSnackAt = now;

    // Snackbar أنيق غير تقني
    Get.rawSnackbar(
      borderRadius: 14,
      snackStyle: SnackStyle.FLOATING,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      backgroundColor: const Color(0xFF1F2937), // رمادي داكن أنيق
      messageText: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'تعذّر إتمام العملية',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              msg,
              style: const TextStyle(
                color: Color(0xFFE5E7EB),
                fontSize: 13.5,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
      mainButton: TextButton(
        onPressed: () {
          Get.back(); // إخفاء السناك
          retry();    // إعادة محاولة عامة
        },
        child: const Text(
          'إعادة المحاولة',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      duration: const Duration(seconds: 4),
    );
  }

  void _handleError(Object e) {
    // نحدّد رسالة ودّية
    final pretty = _friendlyMessage(e);

    // نحدّث حالة الشريط العلوي
    netError.value = true;
    netMsg.value   = pretty;

    // نظهر Snackbar احترافي (غير تقني)
    _showUserError(pretty);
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
