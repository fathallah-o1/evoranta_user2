// lib/modules/categories/categories_view.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app_routes.dart';
import '../../home/home_controller.dart';
import '../../data/models/category.dart';

class CategoriesView extends StatelessWidget {
  const CategoriesView({super.key});

  static const pageBg = Color(0xFFF5F5F7);
  static const brown = Color(0xFF6F3F17);

  @override
  Widget build(BuildContext context) {
    // نستخدم نفس HomeController اللي محطوط في الهوم
    final HomeController c = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>()
        : Get.put(HomeController(), permanent: true);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: pageBg,
        appBar: AppBar(
          title: const Text('جميع الأقسام'),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0.5,
        ),
        body: Obx(() {
          if (c.loadingCats.value && c.categories.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (c.categories.isEmpty) {
            return const Center(child: Text('لا توجد أقسام حالياً'));
          }
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, // شبكتين
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.05,
            ),
            itemCount: c.categories.length,
            itemBuilder: (_, i) {
              final CategoryModel cat = c.categories[i];
              return _CategoryCard(
                name: cat.name,
                imageUrl: cat.imageUrl,
                onTap: () => Get.toNamed(
                  AppRoutes.items,
                  arguments: {'categoryId': cat.id, 'categoryName': cat.name},
                ),
              );
            },
          );
        }),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.name,
    required this.imageUrl,
    required this.onTap,
  });

  final String name;
  final String imageUrl;
  final VoidCallback onTap;

  static const brown = Color(0xFF6F3F17);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Expanded(
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                errorBuilder: (_, __, ___) =>
                    Container(color: const Color(0xFFF2EFEA)),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: const BoxDecoration(
                color: brown,
                borderRadius: BorderRadius.vertical(top: Radius.zero),
              ),
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
