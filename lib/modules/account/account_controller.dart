import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iforenta_app_2/modules/cart/cart_controller.dart';
import 'package:iforenta_app_2/modules/favorites/favorites_controller.dart';
import '../../core/session.dart';
import '../../data/models/user.dart';
import '../../data/repositories/user_repository.dart';
import '../../core/api_service.dart';
import '../../app_routes.dart';

class AccountController extends GetxController {
  final UserRepository _repo = UserRepository(ApiService());

  final loading = false.obs;
  final user = Rxn<UserModel>();

  // ===================== رسائل ودّية + Snackbar أنيق ======================
  DateTime? _lastSnackAt;
  static const _snackThrottle = Duration(seconds: 4);

  void _showUserError(
    String msg, {
    String title = 'تعذّر إتمام العملية',
    VoidCallback? onRetry,
  }) {
    final now = DateTime.now();
    if (_lastSnackAt != null && now.difference(_lastSnackAt!) < _snackThrottle) return;
    _lastSnackAt = now;

    Get.rawSnackbar(
      borderRadius: 14,
      snackStyle: SnackStyle.FLOATING,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      backgroundColor: const Color(0xFF1F2937),
      messageText: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 6),
            Text(msg,
                style: const TextStyle(
                    color: Color(0xFFE5E7EB), fontSize: 13.5, height: 1.3)),
          ],
        ),
      ),
      mainButton: TextButton(
        onPressed: () {
          Get.back();
          if (onRetry != null) onRetry();
        },
        child: Text(onRetry != null ? 'إعادة المحاولة' : 'إغلاق',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      duration: const Duration(seconds: 4),
    );
  }

  void _showInfo(String msg, {String title = 'تنبيه'}) {
    Get.rawSnackbar(
      borderRadius: 14,
      snackStyle: SnackStyle.FLOATING,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      backgroundColor: const Color(0xFF374151),
      messageText: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 6),
            Text(msg,
                style: const TextStyle(
                    color: Color(0xFFE5E7EB), fontSize: 13.5, height: 1.3)),
          ],
        ),
      ),
      duration: const Duration(seconds: 3),
    );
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
    if (code == 401 || code == 403) return '⛔ غير مصرح. سجّل الدخول ثم حاول مجدداً.';
    if (code == 404) return '🔎 الخدمة غير متاحة حالياً.';
    if (code == 429) return '🚦 محاولات كثيرة خلال وقت قصير. انتظر قليلاً ثم أعد المحاولة.';
    if (code >= 500 && code <= 504) {
      return '🛠️ الخدمة غير متاحة مؤقتاً. نقوم بالصيانة أو يوجد ضغط كبير.';
    }
    return 'تعذّر التواصل مع الخادم (HTTP $code). حاول لاحقاً.';
  }
  // ======================================================================

  /// يفتح شاشة إدارة العناوين (CRUD)
  void goToAddress() {
    Get.toNamed(AppRoutes.addresses);
  }

  /// آخر userId ربطناه للسلة/المفضلة لتفادي الربط المتكرر
  int? _lastBoundUserId;

  @override
  void onReady() {
    super.onReady();
    fetchProfile(); // تحميل أولي لليوزر الحالي فقط
  }

  /// يربط Cart/Favorites بالمستخدم الحالي (أو يصفّرهما لو مافيش مستخدم)
  Future<void> _rebindControllersIfNeeded() async {
    final currentId = await Session.userId();
    if (_lastBoundUserId == currentId) return;
    _lastBoundUserId = currentId;

    try {
      await Get.find<CartController>().bindToCurrentUser();
    } catch (_) {}
    try {
      await Get.find<FavoritesController>().bindToCurrentUser();
    } catch (_) {}
  }

  /// استدعِها بعد اللوجين مباشرة لو حبيت (اختياري)
  Future<void> applyCurrentSession() async {
    await _rebindControllersIfNeeded();
    await fetchProfile();
  }

  /// يجلب بيانات حساب اليوزر الحالي فقط
  Future<void> fetchProfile() async {
    try {
      loading(true);
      final local = await Session.readLoggedIn(); // دايمًا من التخزين
      int? id = int.tryParse('${local?['id'] ?? ''}');
      String? phone = (local?['phone'] ?? '').toString();

      if (id == null && (phone.isEmpty)) {
        _showInfo('سجّل الدخول أولاً');
        return;
      }

      final u = await _repo.getProfile(id: id, phone: phone);
      user.value = u;

      // حدّث الجلسة بالمعلومات الجديدة (اختياري)
      await Session.saveLoggedIn(user: u.toJson());
    } catch (e) {
      final txt = e.toString();
      // لو الرسالة تحتوي كود HTTP، اعرض رسالة ودّية مناسبة
      final m = RegExp(r'HTTP\s*([0-9]{3})').firstMatch(txt);
      if (m != null) {
        final code = int.tryParse(m.group(1) ?? '');
        _showUserError(_friendlyHttp(code ?? 0));
      } else {
        _showUserError(_friendlyMessage(e));
      }
    } finally {
      loading(false);
    }
  }

  Future<void> logout() async {
    await Session.clear();
    user.value = null;
    _lastBoundUserId = null;
    await _rebindControllersIfNeeded();
    Get.offAllNamed('/login');
  }

  // تنقلات...
  void goToOrders() => Get.toNamed('/orders');
  void goToCart() => Get.toNamed('/cart');
  void goToFavorites() => Get.toNamed('/favorites');
  void goToGeneralInfo() => Get.toNamed('/profile_edit', arguments: user.value);
  void goToFAQ() => Get.toNamed('/faq');
  void goToTerms() => Get.toNamed('/terms');
  void goToAbout() => Get.toNamed('/about');

  /// NEW: فتح واجهة عرض البيانات
  void openProfileView() {
    if (user.value == null) {
      _showInfo('سجّل الدخول أولاً');
      return;
    }
    Get.toNamed(AppRoutes.profileView, arguments: user.value);
  }

  /// NEW
  void openDevelopers() {
    Get.toNamed(AppRoutes.developersView);
  }
}
