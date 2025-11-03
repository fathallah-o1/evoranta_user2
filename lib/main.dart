import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:iforenta_app_2/modules/cart/cart_controller.dart';
import 'package:iforenta_app_2/modules/categories/categories_view.dart';
import 'package:iforenta_app_2/modules/favorites/favorites_controller.dart';
import 'package:iforenta_app_2/modules/item_detail/item_detail_controller.dart';
import 'package:iforenta_app_2/modules/item_detail/item_detail_view.dart';
import 'package:iforenta_app_2/modules/orders/my_orders_page.dart';
import 'package:iforenta_app_2/modules/orders/order_tracking_view.dart';
import 'package:iforenta_app_2/modules/orders/order_details_view.dart';
import 'package:iforenta_app_2/modules/orders/order_details_controller.dart';
import 'modules/account/profile_view.dart';
import 'core/session.dart';
import 'theme/app_theme.dart';
import 'app_routes.dart';

import 'modules/addresses/addresses_view.dart';
import 'auth/login/login_view.dart';
import 'auth/register/register_view.dart';

import 'modules/root/root_view.dart';
import 'modules/cart/cart_view.dart';
import 'modules/favorites/favorites_view.dart';

import 'modules/items/items_controller.dart';
import 'modules/items/items_view.dart';

import 'modules/splash/splash_screen.dart';
import 'modules/account/account_view.dart';
import 'modules/account/account_controller.dart';

// ⚠️ غيّر اسم الويجت/المسار لو صفحة الخريطة لديك باسم مختلف
import 'modules/addresses/map_pick_view.dart';


import 'modules/account/developers_view.dart';

/// ✅ تفعيل طباعة الأخطاء التفصيلية
void setupErrorHandling() {
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('🔥 [Flutter Error] ${details.exception}');
    debugPrint(details.stack.toString());
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('🔥 [Dart Error] $error');
    debugPrint(stack.toString());
    return true; // يمنع إيقاف التطبيق
  };
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setupErrorHandling(); // ← تفعيل الطباعة الكاملة
  await Session.init(); // مهم قبل تشغيل التطبيق
  runApp(const EvorantaApp());
}

class EvorantaApp extends StatelessWidget {
  const EvorantaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'EVORANTA',
      theme: AppTheme.light,
      locale: const Locale('ar', 'LY'),
      fallbackLocale: const Locale('ar', 'LY'),

      // نبدأ دائمًا بالسبلاش – هي اللي تقرر إلى أين نروح
      initialRoute: AppRoutes.splash,

      // نحقن الكونترولرات الأساسية من البداية
      initialBinding: BindingsBuilder(() {
        Get.lazyPut<CartController>(() => CartController(), fenix: true);
        Get.lazyPut<FavoritesController>(
          () => FavoritesController(),
          fenix: true,
        );
        Get.lazyPut<AccountController>(() => AccountController(), fenix: true);
      }),

      getPages: [
        GetPage(name: AppRoutes.splash, page: () => const SplashView()),
        GetPage(name: AppRoutes.login, page: () => const LoginView()),
        GetPage(name: AppRoutes.register, page: () => const RegisterView()),
        GetPage(name: AppRoutes.home, page: () => const RootView()),
        GetPage(name: AppRoutes.cart, page: () => const CartView()),
        GetPage(name: AppRoutes.addresses, page: () => const AddressesView()),
        GetPage(name: AppRoutes.favorites, page: () => const FavoritesScreen()),
         GetPage(name: AppRoutes.developersView, page: () => const DevelopersViewPage()), // NEW
        GetPage(name: '/orders', page: () => const MyOrdersPage()),

        GetPage(
          name: AppRoutes.items,
          page: () => const ItemsView(),
          binding: BindingsBuilder(() {
            Get.lazyPut<ItemsController>(() => ItemsController(), fenix: true);
          }),
        ),

        GetPage(
          name: '/order-details',
          page: () => const OrderDetailsView(),
          binding: BindingsBuilder(() => Get.put(OrderDetailsController())),
        ),
        // داخل قائمة GetPage:
        GetPage(
          name: AppRoutes.profileView,
          page: () => const ProfileViewPage(),
        ),
        // (موجودة لديك مسبقاً – تركتها كما هي)
        GetPage(name: '/order-details', page: () => const OrderDetailsView()),

        /// ✅ صفحة الخريطة
        GetPage(
          name: AppRoutes.mapPick,
          page: () => const MapPickView(), // لو اسمك مختلف بدّله
        ),


        GetPage(
          name: AppRoutes.account,
          page: () => const AccountView(),
          binding: BindingsBuilder(() {
            Get.lazyPut<AccountController>(
              () => AccountController(),
              fenix: true,
            );
          }),
        ),
        GetPage(
          name: AppRoutes.itemDetail,
          page: () => ItemDetailView(),
          binding: BindingsBuilder(() => Get.put(ItemDetailController())),
        ),
        GetPage(name: AppRoutes.ordertracking, page: () => OrderTrackingView()),
        GetPage(name: '/my-orders', page: () => const MyOrdersPage()),
        GetPage(
          name: AppRoutes.categories,
          page: () => const CategoriesView(),
          // لو عندك CategoriesController ضعه هنا:
          // binding: BindingsBuilder(() => Get.put(CategoriesController())),
        ),
        GetPage(
          name: AppRoutes.orderDetails,
          page: () => const OrderDetailsView(),
          binding: BindingsBuilder(() {
            // لو الكنترولر مش موجود، سجلّه
            if (!Get.isRegistered<OrderDetailsController>()) {
              Get.put(OrderDetailsController());
            }
          }),
        ),
      ],
    );
  }
}
