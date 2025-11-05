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
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 6),
            Text(msg,
              style: const TextStyle(color: Color(0xFFE5E7EB), fontSize: 13.5, height: 1.3),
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

  String _friendlyHttp(int code) {
    if (code == 400) return 'البيانات غير مكتملة أو غير صالحة.';
    if (code == 401 || code == 403) return '⛔ غير مصرح. سجّل الدخول ثم حاول مجدداً.';
    if (code == 404) return '🔎 الخدمة غير متاحة حالياً.';
    if (code == 409) return 'العنوان موجود مسبقاً.';
    if (code == 429) return '🚦 محاولات كثيرة خلال وقت قصير. انتظر قليلاً ثم أعد المحاولة.';
    if (code >= 500 && code <= 504) {
      return '🛠️ الخدمة غير متاحة مؤقتاً. نقوم بالصيانة أو يوجد ضغط كبير.';
    }
    return 'تعذّر التواصل مع الخادم (HTTP $code). حاول لاحقاً.';
  }
  // ======================================================================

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
      // رسالة ودّية بدل التقنية
      _showUserError(_friendlyMessage(e), onRetry: () => load());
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
        title: const Text('تأكيد الحذف', textDirection: TextDirection.rtl),
        content: Text('هل تريد حذف "${a.label}"؟', textDirection: TextDirection.rtl),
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
      _showSuccess('تم حذف العنوان');
    } catch (e, st) {
      _showUserError(_friendlyMessage(e), onRetry: () => delete(a));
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
      _showSuccess('تم التعيين كعنوان افتراضي');

      // إعادة تحميل هادئة لضمان التطابق مع السيرفر
      await load();
    } catch (e, st) {
      // تراجع إذا فشل الطلب
      if (oldIdx >= 0) items[oldIdx] = _withDefault(items[oldIdx], 1);
      items[newIdx] = _withDefault(items[newIdx], 0);
      items.refresh();

      _showUserError(_friendlyMessage(e), onRetry: () => setDefault(a));
      debugPrint('[AddressesController.setDefault] $e');
      debugPrint(st.toString());
    } finally {
      isSettingDefault.value = false;
    }
  }
}
