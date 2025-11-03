import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iforenta_app_2/modules/cart/cart_controller.dart';
import 'package:iforenta_app_2/modules/checkout/checkout_view.dart'; // << ربط شاشة التأكيد

// === إضافة: فتح شاشة العناوين بنمط الاختيار
import 'package:iforenta_app_2/app_routes.dart';
import 'package:iforenta_app_2/data/models/address.dart';

const _brown = Color(0xFF6F3F17);
const _light = Color(0xFFF6F5F3);
const _border = Color(0xFFE8E5E0);

class CartView extends StatelessWidget {
  const CartView({super.key});

  @override
  Widget build(BuildContext context) {
    // التحميل يتم داخل CartController.onInit
    final c = Get.find<CartController>();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_rounded,
              color: Colors.black87,
            ),
            onPressed: Get.back,
          ),
          title: const Text(
            'السلة',
            style: TextStyle(
              color: Colors.black87,
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: const [
            SizedBox(width: 8),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.black54,
              size: 20,
            ),
            SizedBox(width: 8),
          ],
        ),
        body: Obx(() {
          if (c.isBusy.value) {
            return const Center(child: CircularProgressIndicator());
          }
          if (c.cart.isEmpty) {
            return const Center(
              child: Text('السلة فارغة', style: TextStyle(fontSize: 16)),
            );
          }

          return Column(
            children: [
              // === إضافة: كرت اختيار العنوان من عناويني (pickMode)
              Obx(() {
                final label = c.selectedAddress.value?.label ?? 'اختر العنوان';
                return Container(
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text(label),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () async {
                      final result = await Get.toNamed(
                        AppRoutes.addresses,
                        arguments: {'pickMode': true},
                      );
                      if (result != null && result is Address) {
                        c.setSelectedAddress(result);
                      }
                    },
                  ),
                );
              }),

              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  itemCount: c.cart.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final e = c.cart[i];

                    final String name = (e['name'] ?? '').toString();

                    // NEW: cart_item_id للسطر نفسه (مع دعم بدائل مفتاح)
                    final int cartItemId = (e['cart_item_id'] ??
                            e['cart_id'] ??
                            e['id'] ??
                            0) is num
                        ? ((e['cart_item_id'] ?? e['cart_id'] ?? e['id'] ?? 0)
                                as num)
                            .toInt()
                        : int.tryParse('${e['cart_item_id'] ?? e['cart_id'] ?? e['id'] ?? 0}') ??
                            0;

                    // NEW: استخدم unit_total كسعر القطعة إن كان موجودًا (راجع get_cart.php)
                    final double basePrice = (e['price'] is num)
                        ? (e['price'] as num).toDouble()
                        : double.tryParse('${e['price'] ?? 0}') ?? 0.0;
                    final double unitTotal = (e['unit_total'] is num)
                        ? (e['unit_total'] as num).toDouble()
                        : double.tryParse('${e['unit_total'] ?? ''}') ?? basePrice;

                    final int qty = (e['quantity'] as num).toInt();
                    final String img = (e['image_url'] ?? '').toString();

                    // NEW: السطر المختصر الجاهز من API: "بدون: ... • + إضافات: ..."
                    final String shortDesc =
                        (e['short_desc'] ?? '').toString().trim();

                    // الإضافات
                    final List<Map<String, dynamic>> addons =
                        (e['addons'] is List)
                            ? (e['addons'] as List)
                                .cast<Map<String, dynamic>>()
                            : const [];

                    // ✅ قراءة قائمة المحذوفات من أكثر من مفتاح (محلي/سيرفر)
                    final List<Map<String, dynamic>> removals =
                        (e['removals'] is List)
                            ? (e['removals'] as List)
                                .cast<Map<String, dynamic>>()
                            : (e['components_rem'] is List) // NEW
                                ? (e['components_rem'] as List)
                                    .cast<Map<String, dynamic>>()
                                : const [];

                    return _CartItemCard(
                      itemId: (e['item_id'] as num?)?.toInt() ?? 0,
                      imageUrl: img,
                      title: name,
                      // NEW: العرض بسعر القطعة بعد الإضافات إن وُجد
                      price: unitTotal,
                      qty: qty,
                      addons: addons,
                      removals: removals, // ✅ تمريرها للواجهة
                      // NEW: تمرير shortDesc لعرضه أسفل العنوان
                      shortDesc: shortDesc,

                      // ====== أهم تعديل: ربط الأزرار بمعرّف السطر ======
                      onInc: () => c.incByCartId(cartItemId),
                      onDec: () => c.decByCartId(cartItemId),
                      onRemove: () => c.removeByCartId(cartItemId),

                      // لو عندك دوال add-on حسب cart_item_id استخدمها، وإلا خليه كما هو
                      onAddonInc: (addonId, current) =>
                          c.incAddonByCartId(cartItemId, addonId),
                      onAddonDec: (addonId, current) =>
                          c.decAddonByCartId(cartItemId, addonId),
                    );
                  },
                ),
              ),
              _SummaryBlock(
                subtotal: c.subtotal.value,
                delivery: c.delivery.value,
                services: c.services.value,
                total: c.total,
                onCheckout: () {
                  // >>>> الانتقال لصفحة تأكيد الطلب
                  Get.to(() => const CheckoutView());
                  // أو لو عامل راوت:
                  // Get.toNamed('/checkout');
                },
              ),
            ],
          );
        }),
      ),
    );
  }
}

/* ==================== بطاقة عنصر ==================== */

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.itemId,
    required this.imageUrl,
    required this.title,
    required this.price,
    required this.qty,
    required this.onInc,
    required this.onDec,
    required this.onRemove,
    required this.addons,
    required this.removals, // ✅ جديد
    required this.onAddonInc,
    required this.onAddonDec,
    this.shortDesc = '', // NEW: نص مختصر جاهز من API
  });

  final int itemId;
  final String imageUrl;
  final String title;
  final double price;
  final int qty;
  final VoidCallback onInc;
  final VoidCallback onDec;
  final VoidCallback onRemove;

  /// [{id,name,price(double),qty(int),image_url}]
  final List<Map<String, dynamic>> addons;

  /// [{id,name}] — مكوّنات مطلوبة للحذف
  final List<Map<String, dynamic>> removals;

  final void Function(int addonId, int currentQty) onAddonInc;
  final void Function(int addonId, int currentQty) onAddonDec;

  // NEW
  final String shortDesc;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: _light,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // الصورة
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        width: 58,
                        height: 58,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        width: 58,
                        height: 58,
                        color: const Color(0xFFEDEAE6),
                      ),
              ),
              const SizedBox(width: 10),

              // الاسم + السعر + الوصف المختصر
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    // NEW: سطر الوصف المختصر (بدون/إضافات...)
                    if (shortDesc.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        shortDesc,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      'د.ل ${price.toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),

              // عداد + حذف
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 88, maxWidth: 140),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _QtyStepperCompact(
                        value: qty,
                        onMinus: onDec,
                        onPlus: onInc,
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        onPressed: onRemove,
                        icon: const Icon(Icons.delete_outline, color: _brown),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // ====== الإضافات ======
          if (addons.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, thickness: 1, color: Color(0xFFE9E6E1)),
            const SizedBox(height: 10),
            const Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'إضافات',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 8),

            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                itemCount: addons.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final a = addons[i];
                  final int id = (a['id'] as num?)?.toInt() ?? 0;
                  final String name = (a['name'] ?? '').toString();
                  final double p = (a['price'] is num)
                      ? (a['price'] as num).toDouble()
                      : double.tryParse('${a['price']}') ?? 0.0;
                  final int q = (a['qty'] is num)
                      ? (a['qty'] as num).toInt()
                      : int.tryParse('${a['qty'] ?? 0}') ?? 0;
                  final String img = (a['image_url'] ?? '').toString();

                  return _AddonCard(
                    name: name,
                    price: p,
                    qty: q,
                    imageUrl: img,
                    onPlus: () => onAddonInc(id, q),
                    onMinus: () => onAddonDec(id, q),
                  );
                },
              ),
            ),
          ],

          // ====== المحذوفات ======
          if (removals.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, thickness: 1, color: Color(0xFFE9E6E1)),
            const SizedBox(height: 10),
            const Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'محذوفات',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // عرض بسيط للمحذوفات على شكل Chips
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: removals.map((m) {
                  final name = (m['name'] ?? '').toString();
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Color(0xFFE6E3DE)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.block, size: 14, color: Colors.red),
                        const SizedBox(width: 6),
                        Text(name, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/* ==================== عدّاد صغير ==================== */

class _QtyStepperCompact extends StatelessWidget {
  const _QtyStepperCompact({
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final int value;
  final VoidCallback onMinus, onPlus;

  @override
  Widget build(BuildContext context) {
    Widget circle(IconData i, VoidCallback onTap) => InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 28,
        height: 28,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 3,
              offset: Offset(0, 1),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Icon(i, size: 18, color: _brown),
      ),
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        circle(Icons.remove, onMinus),
        const SizedBox(width: 8),
        Text('$value', style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(width: 8),
        circle(Icons.add, onPlus),
      ],
    );
  }
}

/* ==================== كرت الإضافة ==================== */

class _AddonCard extends StatelessWidget {
  const _AddonCard({
    required this.name,
    required this.price,
    required this.qty,
    required this.imageUrl,
    required this.onPlus,
    required this.onMinus,
  });

  final String name;
  final double price;
  final int qty;
  final String imageUrl;
  final VoidCallback onPlus, onMinus;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Color(0xFFE6E3DE)),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            top: 6,
            left: 6,
            right: 6,
            bottom: 28,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: imageUrl.isNotEmpty
                  ? Image.network(imageUrl, fit: BoxFit.cover)
                  : Container(color: const Color(0xFFF0EEE9)),
            ),
          ),
          Positioned(
            left: 6,
            right: 6,
            bottom: 4,
            child: Column(
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
                if (price > 0)
                  Text(
                    'د.ل ${price.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
              ],
            ),
          ),
          Positioned(top: 6, right: 8, child: _tinyIconBtn(Icons.add, onPlus)),
          Positioned(
            top: 6,
            left: 8,
            child: _tinyIconBtn(Icons.remove, onMinus),
          ),
          if (qty > 0)
            Positioned(
              top: 6,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2FBF71),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$qty',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tinyIconBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x1A000000),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 14, color: _brown),
      ),
    );
  }
}

/* ==================== ملخص الأسعار ==================== */

class _SummaryBlock extends StatelessWidget {
  const _SummaryBlock({
    required this.subtotal,
    required this.delivery,
    required this.services,
    required this.total,
    required this.onCheckout,
  });

  final double subtotal, delivery, services, total;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _light,
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // القيم
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _priceRow('د.ل ${subtotal.toStringAsFixed(0)}'),
                    _priceRow('د.ل ${delivery.toStringAsFixed(0)}'),
                    _priceRow('د.ل ${services.toStringAsFixed(0)}'),
                    const SizedBox(height: 12),
                    Text(
                      'د.ل ${total.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // التسميات
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _labelRow('سعر الأصناف'),
                    _labelRow('التوصيل'),
                    _labelRow('الخدمات'),
                    SizedBox(height: 12),
                    Text(
                      'الإجمالي',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: onCheckout,
              style: ElevatedButton.styleFrom(
                backgroundColor: _brown,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('إتمام الطلب'),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _priceRow(String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
      );
}

class _labelRow extends StatelessWidget {
  const _labelRow(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}
