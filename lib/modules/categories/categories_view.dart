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
          return Column(
            children: [
              // ===== شريط تنبيه علوي جميل عند انقطاع الشبكة / خطأ عام =====
              if (c.netError.value)
                _NetBanner(
                  message: c.netMsg.value,
                  onRetry: c.retry, // يعيد تحميل كل شيء
                ),

              // ===== المحتوى الرئيسي مع سحب للتحديث =====
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => c.fetchCategories(),
                  child: _buildBody(context, c),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildBody(BuildContext context, HomeController c) {
    if (c.loadingCats.value && c.categories.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (c.categories.isEmpty) {
      // حالة عدم وجود أقسام: رسالة ودّية وزر إعادة المحاولة
      return _EmptyState(
        title: c.netError.value ? 'تعذّر جلب الأقسام' : 'لا توجد أقسام حالياً',
        message: c.netError.value
            ? '⚠️ قد يكون الإنترنت مقطوعاً مؤقتاً. تحقّق من الشبكة وحاول مرة أخرى.'
            : 'سيتم عرض الأقسام عند توفرها من المطعم.',
        actionLabel: 'إعادة المحاولة',
        onAction: c.fetchCategories,
      );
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
                // صورة بديلة هادئة عند الخطأ (بدون رسالة تقنية)
                errorBuilder: (_, __, ___) =>
                    Container(color: const Color(0xFFF2EFEA)),
                // يمكن إضافة loadingBuilder إن رغبت لاحقًا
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

/// شريط علوي أنيق لعرض رسالة الشبكة/الخطأ + زر إعادة المحاولة
class _NetBanner extends StatelessWidget {
  const _NetBanner({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFE2B5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Color(0xFFB46B00)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                color: Color(0xFF8A5200),
                fontSize: 13.5,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onRetry,
            child: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    );
    }
}

/// واجهة فراغ أنيقة برسالة ودّية وزر إجراء
class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.category_outlined, size: 56, color: Color(0xFF9CA3AF)),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.35,
                color: Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 14),
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
