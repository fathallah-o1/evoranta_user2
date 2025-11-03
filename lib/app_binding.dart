import 'package:get/get.dart';
import 'package:iforenta_app_2/core/api_service.dart';
import 'package:iforenta_app_2/modules/cart/cart_controller.dart';
import 'package:iforenta_app_2/modules/favorites/favorites_controller.dart';

class AppBinding extends Bindings {
  @override
  void dependencies() {
    // ✅ تسجيل ApiService مرة واحدة للتطبيق بالكامل
    if (!Get.isRegistered<ApiService>()) {
      Get.put<ApiService>(ApiService(), permanent: true);
    }

    // الكنترولرات الأساسية للتطبيق
    Get.put<FavoritesController>(FavoritesController(), permanent: true);
    Get.put<CartController>(CartController(), permanent: true);
  }
}
