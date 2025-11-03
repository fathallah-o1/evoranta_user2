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
        Get.snackbar('تنبيه', 'سجّل الدخول أولاً');
        return;
      }

      final u = await _repo.getProfile(id: id, phone: phone);
      user.value = u;

      // حدّث الجلسة بالمعلومات الجديدة (اختياري)
      await Session.saveLoggedIn(user: u.toJson());
    } catch (e) {
      Get.snackbar('خطأ', e.toString(), snackPosition: SnackPosition.BOTTOM);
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
      Get.snackbar('تنبيه', 'سجّل الدخول أولاً');
      return;
    }
    Get.toNamed(AppRoutes.profileView, arguments: user.value);
  }
    /// NEW
  void openDevelopers() {
    Get.toNamed(AppRoutes.developersView);
  }
  
}
