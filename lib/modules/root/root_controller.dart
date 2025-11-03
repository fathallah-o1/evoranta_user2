import 'package:get/get.dart';

class RootController extends GetxController {
  final index = 0.obs; // 0: Home, 1: Search, 2: Wallet, 3: Orders, 4: Account
  void changeTab(int i) => index.value = i;
}
