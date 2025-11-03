import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iforenta_app_2/modules/favorites/favorites_controller.dart';
import '../../data/models/item.dart';
import 'item_detail_controller.dart';

class ItemDetailView extends StatelessWidget {
  ItemDetailView({super.key});

  static const brown = Color(0xFF6F3F17);
  static const pageBg = Color(0xFFF5F5F7);

  // حالة محلية بسيطة لتعطيل الزر أثناء الإرسال
  final RxBool _adding = false.obs;

  // نص التقييم (تعليق اختياري)
  final TextEditingController _ratingNote = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final c = Get.put(ItemDetailController());

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: pageBg,
        body: CustomScrollView(
          slivers: [
            _HeaderImage(item: c.item, onBack: Get.back),

            // العنوان/السعر + شارة المتبقي/غير متاح
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: _TitlePrice(it: c.item),
              ),
            ),

            // ===== قسم التقييم =====
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: _RatingSection(c: c, noteCtrl: _ratingNote),
              ),
            ),

            // --- إضافة مكوّنات ---
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 6),
                child: Text(
                  'إضافة مكوّنات',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Obx(() {
                final list = c.additions;
                if (list.isEmpty) {
                  return const _EmptyLine('لا توجد إضافات لهذا الصنف');
                }
                return Column(
                  children: List.generate(list.length, (i) {
                    final a = list[i];
                    return CheckboxListTile(
                      value: a.selected,
                      onChanged: (_) => c.toggleAddition(i),
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                      ),
                      title: Text(
                        a.name,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      secondary: a.price > 0
                          ? Text(
                              '${a.price.toStringAsFixed(0)} د.ل',
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 13,
                              ),
                            )
                          : const SizedBox.shrink(),
                    );
                  }),
                );
              }),
            ),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: Divider(height: 24),
              ),
            ),

            // --- حذف مكوّنات ---
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: Text(
                  'حذف مكوّنات',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Obx(() {
                final list = c.removals;
                if (list.isEmpty) {
                  return const _EmptyLine('لا توجد مكوّنات للحذف');
                }
                return Column(
                  children: List.generate(list.length, (i) {
                    final r = list[i];
                    return CheckboxListTile(
                      value: r.selected,
                      onChanged: (_) => c.toggleRemoval(i),
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                      ),
                      title: Text(
                        r.name,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    );
                  }),
                );
              }),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ),

        // --- الشريط السفلي: عداد + الإجمالي + زر السلة ---
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 14,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: Obx(() {
              // منطق التعطيل بناءً على التفعيل/الكمية المتبقية
              final item = c.item;
              final remaining = item.remaining; // قد تكون null
              final qty = c.qty.value;
              final outOfStock = item.outOfStock; // غير مفعّل أو نفدت الكمية
              final exceed = (remaining != null && qty > remaining);
              final disabled = _adding.value || outOfStock || exceed;

              return Row(
                children: [
                  _QtyStepper(
                    onMinus: c.decQty,
                    onPlus: () {
                      if (remaining == null || c.qty.value < remaining) {
                        c.incQty();
                      }
                    },
                    value: c.qty,
                    max: remaining,
                  ),
                  const Spacer(),
                  Text(
                    '${c.total.toStringAsFixed(0)} د.ل',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: disabled ? Colors.grey : brown,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    onPressed: disabled ? null : () => _onAddToCart(context, c),
                    icon: _adding.value
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.shopping_bag_outlined),
                    label: Text(
                      _adding.value
                          ? 'جاري الإضافة...'
                          : outOfStock
                          ? 'غير متاح'
                          : exceed
                          ? 'الكميّة غير متاحة'
                          : 'إضافة إلى السلة',
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Future<void> _onAddToCart(
    BuildContext context,
    ItemDetailController c,
  ) async {
    final item = c.item;
    final remaining = item.remaining;
    final qty = c.qty.value;

    if (item.outOfStock) {
      Get.snackbar(
        'تنبيه',
        'هذا الصنف غير متاح حاليًا (نفدت الكمية أو غير مفعّل).',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    if (remaining != null && qty > remaining) {
      Get.snackbar(
        'تنبيه',
        'المتبقي اليوم $remaining فقط.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    _adding.value = true;
    try {
      await c.addToCart();
      if (context.mounted) {
        await showModalBottomSheet(
          context: context,
          backgroundColor: Colors.transparent,
          builder: (_) => _AddedSheet(onGoCart: () => Get.toNamed('/cart')),
        );
      }
    } finally {
      _adding.value = false;
    }
  }
}

/* ============ Widgets مساعدة ============ */

class _HeaderImage extends StatelessWidget {
  const _HeaderImage({required this.item, required this.onBack});

  final ItemModel item;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final outOfStock = item.outOfStock;

    return SliverToBoxAdapter(
      child: Stack(
        children: [
          // صورة المنتج
          SizedBox(
            height: 250,
            width: double.infinity,
            child: item.imageUrl.isNotEmpty
                ? Image.network(item.imageUrl, fit: BoxFit.cover)
                : Container(color: const Color(0xFFF2EFEA)),
          ),

          // الأزرار فوق الصورة
          Positioned(
            top: 40,
            right: 12,
            child: CircleAvatar(
              backgroundColor: Colors.white,
              child: IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.black,
                ),
                onPressed: onBack,
              ),
            ),
          ),
          Positioned(
            top: 40,
            left: 12,
            child: Obx(() {
              final fav = Get.find<FavoritesController>();
              final isFav = fav.favIds.contains(item.id);
              return CircleAvatar(
                backgroundColor: Colors.white,
                child: IconButton(
                  icon: Icon(
                    isFav ? Icons.favorite : Icons.favorite_border,
                    color: isFav ? Colors.red : Colors.black,
                  ),
                  onPressed: () => fav.toggle(item.id),
                ),
              );
            }),
          ),

          // شارة نفاد الكمية/غير متاح
          if (outOfStock)
            Positioned(
              bottom: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'نفدت الكمية',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TitlePrice extends StatelessWidget {
  const _TitlePrice({required this.it});
  final ItemModel it;

  @override
  Widget build(BuildContext context) {
    final r = (it.rating).toDouble();
    final q = it.dailyQuota;
    final rem = it.remaining;
    final out = it.outOfStock;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '${it.price.toStringAsFixed(0)} د.ل',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
            const Spacer(),
            Expanded(
              child: Text(
                it.name,
                textAlign: TextAlign.left,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
            const SizedBox(width: 4),
            Text(
              r > 0 ? r.toStringAsFixed(1) : 'الأعلى تقييماً',
              style: const TextStyle(color: Colors.black54),
            ),
            const Spacer(),
            if (q != null && !out)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFE2D7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'المتبقي اليوم: ${rem ?? 0} / $q',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            if (out)
              const Text(
                ' • غير متاح',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w800,
                ),
              ),
          ],
        ),
        if (it.description.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            it.description,
            style: const TextStyle(color: Colors.black54),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}

class _EmptyLine extends StatelessWidget {
  const _EmptyLine(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Center(
        child: Text(text, style: const TextStyle(color: Colors.black54)),
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({
    required this.onMinus,
    required this.onPlus,
    required this.value,
    this.max,
  });

  final VoidCallback onMinus, onPlus;
  final RxInt value;
  final int? max;

  @override
  Widget build(BuildContext context) {
    final canPlus = max == null || value.value < max!;
    final canMinus = value.value > 1;

    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF0ECE7),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          _circleBtn(Icons.remove, canMinus ? onMinus : null),
          const SizedBox(width: 10),
          Obx(
            () => Text(
              '${value.value}',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
          ),
          const SizedBox(width: 10),
          _circleBtn(Icons.add, canPlus ? onPlus : null),
        ],
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback? onTap) {
    final disabled = onTap == null;
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: disabled ? const Color(0xFFE6E2DD) : Colors.white,
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 18, color: disabled ? Colors.black38 : null),
      ),
    );
  }
}

/* ===== أسفل-شاشة تأكيد الإضافة مع زر الذهاب للسلة ===== */

class _AddedSheet extends StatelessWidget {
  const _AddedSheet({required this.onGoCart});
  final VoidCallback onGoCart;

  static const brown = Color(0xFF6F3F17);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle, color: Colors.green, size: 36),
          const SizedBox(height: 8),
          const Text(
            'تمت إضافة الصنف إلى السلة',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Get.back(),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFB08A6B)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('متابعة التسوّق'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Get.back();
                    onGoCart();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brown,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(
                    Icons.shopping_cart_outlined,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'اذهب للسلة',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

/* ===== قسم التقييم (نجوم + تعليق + إرسال) ===== */

class _RatingSection extends StatelessWidget {
  const _RatingSection({required this.c, required this.noteCtrl});
  final ItemDetailController c;
  final TextEditingController noteCtrl;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final avg = c.avgRating.value;
      final busy = c.ratingBusy.value;
      final selected = c.selectedStars.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // المتوسط الحالي
          Row(
            children: [
              const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
              const SizedBox(width: 6),
              Text(
                avg > 0
                    ? 'متوسط التقييم: ${avg.toStringAsFixed(1)} / 5'
                    : 'لم يتم تقييمه بعد',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // اختيار النجوم
          Row(
            children: List.generate(5, (i) {
              final idx = i + 1;
              final filled = idx <= selected;
              return InkWell(
                onTap: busy ? null : () => c.selectedStars.value = idx,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: Icon(
                    filled ? Icons.star_rounded : Icons.star_border_rounded,
                    color: Colors.amber,
                    size: 28,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),

          // ملاحظة/تعليق
          // TextField(
          //   controller: noteCtrl,
          //   maxLines: 2,
          //   textInputAction: TextInputAction.done,
          //   decoration: InputDecoration(
          //     hintText: 'اكتب تعليقاً (اختياري)',
          //     filled: true,
          //     fillColor: Colors.white,
          //     contentPadding: const EdgeInsets.symmetric(
          //       horizontal: 12,
          //       vertical: 10,
          //     ),
          //     border: OutlineInputBorder(
          //       borderRadius: BorderRadius.circular(12),
          //       borderSide: const BorderSide(color: Color(0xFFE6E2DD)),
          //     ),
          //     enabledBorder: OutlineInputBorder(
          //       borderRadius: BorderRadius.circular(12),
          //       borderSide: const BorderSide(color: Color(0xFFE6E2DD)),
          //     ),
          //   ),
          //   enabled: !busy,
          // ),
          const SizedBox(height: 8),

          // زر إرسال
          Align(
            alignment: Alignment.centerLeft,
            child: ElevatedButton.icon(
              onPressed: busy
                  ? null
                  : () => c.submitRating(noteCtrl.text.trim()),
              icon: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, color: Colors.white),
              label: Text(
                busy ? 'إرسال...' : 'إرسال التقييم',
                style: const TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: busy ? Colors.grey : const Color(0xFF6F3F17),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
            ),
          ),

          // رسالة حالة (نجاح/فشل) إن وجدت
          if (c.ratingMsg.value.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              c.ratingMsg.value,
              style: TextStyle(
                color:
                    c.ratingMsg.value.contains('خطأ') ||
                        c.ratingMsg.value.contains('تعذّر')
                    ? Colors.red
                    : Colors.green,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          const SizedBox(height: 6),
          const Divider(height: 28),
        ],
      );
    });
  }
}
