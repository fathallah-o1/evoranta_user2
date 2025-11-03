import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iforenta_app_2/modules/account/account_view.dart';
import 'package:iforenta_app_2/modules/orders/my_orders_page.dart';
import 'package:iforenta_app_2/modules/search/search_view.dart';

import '../../home/home_view.dart';

import 'root_controller.dart';

class RootView extends StatelessWidget {
  const RootView({super.key});

  @override
  Widget build(BuildContext context) {
    final rc = Get.put(RootController(), permanent: true);

    final tabs = [
      const HomeView(), // الرئيسية (بدون شريط سفلي داخلي)
      const SearchView(), // البحث
      // const WalletView(), // المحفظة
      const MyOrdersPage(), // طلباتي
      const AccountView(), // الحساب
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Obx(
        () => Scaffold(
          body: IndexedStack(index: rc.index.value, children: tabs),
          bottomNavigationBar: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: rc.index.value,
            onTap: rc.changeTab,
            selectedItemColor: const Color(0xFF6F3F17),
            unselectedItemColor: Colors.black87,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_rounded),
                label: 'الرئيسية',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.search_rounded),
                label: 'بحث',
              ),
              // BottomNavigationBarItem(
              //   icon: Icon(Icons.account_balance_wallet_outlined),
              //   label: 'المحفظة',
              // ),
              BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long_rounded),
                label: 'طلباتي',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline_rounded),
                label: 'الحساب',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
