import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'home_controller.dart';
import '../data/models/item.dart';
import '../data/models/offer.dart';
import '../data/models/category.dart';
import '../app_routes.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});
  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  late final HomeController c;

  @override
  void initState() {
    super.initState();
    c = Get.put(HomeController(), permanent: true);
  }

  bool _isSoldOut(ItemModel it) {
    final q = it.dailyQuota;
    final used = it.quotaUsed;
    if (q == null) return false;
    final rem = q - used;
    return rem <= 0;
  }

  int? _remaining(ItemModel it) {
    final q = it.dailyQuota;
    if (q == null) return null;
    final rem = q - it.quotaUsed;
    return rem < 0 ? 0 : rem;
  }

  void _openItemDetail(ItemModel item) {
    if (!item.isActive) {
      Get.snackbar(
        'غير متوفر',
        'هذا الصنف غير متوفر حالياً',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    if (_isSoldOut(item)) {
      Get.snackbar(
        'نفدت الكمية',
        'تم استهلاك الحدّ اليومي لهذا الصنف',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    Get.toNamed(AppRoutes.itemDetail, arguments: item.toJson());
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color.fromARGB(255, 255, 255, 255),
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: c.refreshAll,
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _Header(c: c)),

                // ======= شريط حالة الاتصال/الأخطاء (إضافة جديدة) =======
                SliverToBoxAdapter(
                  child: Obx(() {
                    if (!c.netError.value) return const SizedBox(height: 0);
                    return Container(
                      margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.withOpacity(0.2)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.wifi_off),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              c.netMsg.value,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          TextButton(
                            onPressed: () => c.retry(),
                            child: const Text('إعادة المحاولة'),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
                // =======================================================

                const SliverToBoxAdapter(child: SizedBox(height: 12)),

                // ===== العروض =====
                _titleRow('عروض', onTap: c.fetchOffers),
                SliverToBoxAdapter(child: _Offers(c: c)),

                // ===== الأقسام =====
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      children: const [
                        Text(
                          'الأقسام',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Spacer(),
                        _ShowAllCategoriesButton(),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: _Categories(c: c)),

                // ===== الأكثر طلباً =====
                _titleRow('الأكثر طلباً', onTap: c.fetchMostOrdered),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 220,
                    child: Obx(() {
                      if (c.loadingMost.value && c.mostOrdered.isEmpty) {
                        return const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        );
                      }
                      if (c.mostOrdered.isEmpty) {
                        return const Center(
                          child: Text('لا توجد عناصر حالياً'),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: c.mostOrdered.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, i) {
                          final item = c.mostOrdered[i];
                          final soldOut = _isSoldOut(item);
                          final remain = _remaining(item);
                          return GestureDetector(
                            onTap: () => _openItemDetail(item),
                            child: _FoodCard(
                              item: item,
                              isSoldOut: soldOut,
                              remaining: remain,
                            ),
                          );
                        },
                      );
                    }),
                  ),
                ),

                // ===== الأعلى تقييماً =====
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      children: const [
                        Text(
                          'الأعلى تقييماً',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Obx(
                  () => SliverList(
                    delegate: SliverChildBuilderDelegate((context, i) {
                      final item = c.topRated[i];
                      final soldOut = _isSoldOut(item);
                      final remain = _remaining(item);
                      return GestureDetector(
                        onTap: () => _openItemDetail(item),
                        child: _TopRatedTile(
                          item: item,
                          isSoldOut: soldOut,
                          remaining: remain,
                        ),
                      );
                    }, childCount: c.topRated.length),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/* ====================== زر "عرض الكل" للأقسام ====================== */
class _ShowAllCategoriesButton extends StatelessWidget {
  const _ShowAllCategoriesButton();

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Get.toNamed(AppRoutes.categories),
      child: Row(
        children: const [
          Text('عرض الكل', style: TextStyle(color: Colors.grey)),
          SizedBox(width: 4),
          Icon(Icons.chevron_left_rounded, color: Colors.grey),
        ],
      ),
    );
  }
}

/* ====================== الهيدر ====================== */
class _Header extends StatelessWidget {
  const _Header({required this.c});
  final HomeController c;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          // العنوان والموقع (يمين)
          Expanded(
            child: InkWell(
              onTap: c
                  .openAddresses, // ← يفتح صفحة العناوين ويحدّث الاسم بعد الرجوع
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6.0),
                child: Obx(() {
                  final isLoading = c.loadingAddress.value;
                  final name = c.location.value.trim();

                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'توصيل إلى',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              if (isLoading)
                                const SizedBox(
                                  height: 14,
                                  width: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              if (isLoading) const SizedBox(width: 6),
                              Text(
                                name.isNotEmpty ? name : 'اختر عنوانًا',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: name.isNotEmpty
                                      ? Colors.black
                                      : Colors.grey,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 20,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
          // المفضلة ثم السلة (يسار)
          _iconBtn(
            Icons.favorite_border_rounded,
            () => Get.toNamed('/favorites'),
          ),
          const SizedBox(width: 8),
          _iconBtn(Icons.shopping_bag_outlined, () => Get.toNamed('/cart')),
        ],
      ),
    );
  }

  static Widget _iconBtn(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
            ],
          ),
          child: Icon(icon, size: 22),
        ),
      );
}

/* ====================== عنوان قسم عام ====================== */
SliverToBoxAdapter _titleRow(String title, {VoidCallback? onTap}) =>
    SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Row(
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            InkWell(onTap: onTap, child: const SizedBox.shrink()),
          ],
        ),
      ),
    );

/* ====================== العروض ====================== */
class _Offers extends StatelessWidget {
  const _Offers({required this.c});
  final HomeController c;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (c.loadingOffers.value && c.offers.isEmpty) {
        return const SizedBox(
          height: 160,
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        );
      }
      if (c.offers.isEmpty) {
        return const SizedBox(
          height: 160,
          child: Center(child: Text('لا توجد عروض حالياً')),
        );
      }
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: CarouselSlider.builder(
          itemCount: c.offers.length,
          itemBuilder: (context, i, _) => _OfferCard(offer: c.offers[i]),
          options: CarouselOptions(
            height: 160,
            autoPlay: true,
            viewportFraction: 0.92,
            enlargeCenterPage: true,
          ),
        ),
      );
    });
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer});
  final OfferModel offer;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.network(
              offer.imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  Container(color: const Color(0xFFD7C7B7)),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0x00000000),
                    Colors.black.withOpacity(0.35),
                  ],
                ),
              ),
            ),
          ),
          if (offer.discountLabel.isNotEmpty)
            Positioned(
              right: 12,
              top: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF6F3F17),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  offer.discountLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  offer.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
                  ),
                ),
                if (offer.subtitle.isNotEmpty) const SizedBox(height: 4),
                if (offer.subtitle.isNotEmpty)
                  Text(
                    offer.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  // CTA مخفي الآن
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* ====================== الأقسام ====================== */
class _Categories extends StatelessWidget {
  const _Categories({required this.c});
  final HomeController c;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: Obx(() {
        if (c.loadingCats.value && c.categories.isEmpty) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }
        if (c.categories.isEmpty) {
          return const Center(child: Text('لا توجد أقسام'));
        }
        return ListView.separated(
          primary: false,
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          scrollDirection: Axis.horizontal,
          itemCount: c.categories.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, i) {
            final CategoryModel cat = c.categories[i];
            return GestureDetector(
              onTap: () => Get.toNamed(
                AppRoutes.items,
                arguments: {'categoryId': cat.id, 'categoryName': cat.name},
              ),
              child: Column(
                children: [
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(3.0),
                      child: ClipOval(
                        child: Image.network(
                          cat.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.image_not_supported_outlined),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 78,
                    child: Text(
                      cat.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      }),
    );
  }
}

/* ====================== بطاقة صنف (الأكثر طلباً) ====================== */
class _FoodCard extends StatelessWidget {
  const _FoodCard({
    required this.item,
    required this.isSoldOut,
    required this.remaining,
  });

  final ItemModel item;
  final bool isSoldOut;
  final int? remaining;

  @override
  Widget build(BuildContext context) {
    final unavailable = !item.isActive || isSoldOut;
    final statusText = !item.isActive
        ? 'غير متوفر'
        : (isSoldOut ? 'نفدت الكمية' : null);

    return Opacity(
      opacity: unavailable ? 0.55 : 1.0,
      child: Stack(
        children: [
          Container(
            width: 220,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 120,
                  width: 220,
                  child: Image.network(
                    item.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        Container(color: const Color(0xFFF2EFEA)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                  child: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    item.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.grey),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  child: Row(
                    children: [
                      const Icon(Icons.local_fire_department_rounded, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          unavailable ? (statusText ?? '') : 'الأكثر طلباً',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: unavailable ? Colors.red : Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'د.ل ${item.price.toStringAsFixed(0)}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (statusText != null)
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(.9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'غير متاح',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ),
          if (!unavailable && remaining != null)
            Positioned(
              left: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.brown.shade700,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'المتبقي اليوم: $remaining',
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/* ====================== الأعلى تقييماً (تايل) ====================== */
class _TopRatedTile extends StatelessWidget {
  const _TopRatedTile({
    required this.item,
    required this.isSoldOut,
    required this.remaining,
  });
  final ItemModel item;
  final bool isSoldOut;
  final int? remaining;

  @override
  Widget build(BuildContext context) {
    const double imgSize = 120;
    final hasDiscount = (item.discount ?? '').trim().isNotEmpty;
    final unavailable = !item.isActive || isSoldOut;
    final statusText = !item.isActive
        ? 'غير متوفر'
        : (isSoldOut ? 'نفدت الكمية' : null);

    final double r = (item.rating).toDouble();
    final String ratingLabel = r > 0
        ? '${r.toStringAsFixed(1)} / 5'
        : '0.0 / 5';

    return Opacity(
      opacity: unavailable ? 0.55 : 1.0,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: imgSize),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: imgSize,
                      height: imgSize,
                      child: Image.network(
                        item.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            Container(color: const Color(0xFFF2EFEA)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.grey),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 18,
                                  color: Colors.amber,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    statusText ?? ratingLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: statusText != null
                                          ? Colors.red
                                          : Colors.black87,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'د.ل ${item.price.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Material(
                                  color: unavailable
                                      ? Colors.grey
                                      : const Color(0xFF6F3F17),
                                  borderRadius: BorderRadius.circular(12),
                                  child: InkWell(
                                    onTap: unavailable
                                        ? null
                                        : () => Get.toNamed(
                                            AppRoutes.itemDetail,
                                            arguments: item.toJson(),
                                          ),
                                    borderRadius: BorderRadius.circular(8),
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 7,
                                      ),
                                      child: Text(
                                        'أضف للسلة',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (!unavailable && remaining != null) ...[
                              const SizedBox(height: 6),
                              const Text(
                                'المتبقي اليوم: ', // نعرض العدد في البطاقة العليا
                                style: TextStyle(
                                  color: Colors.brown,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (hasDiscount)
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.brown,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        item.discount!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                if (statusText != null)
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(.9),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        statusText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
