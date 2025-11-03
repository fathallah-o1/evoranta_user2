import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'items_controller.dart';
import '../../data/models/item.dart';

class ItemsView extends GetView<ItemsController> {
  const ItemsView({super.key});

  static const brown = Color(0xFF6F3F17);

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: brown,
          title: Obx(() => Text(controller.pageTitle.value)),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: TextField(
                controller: controller.searchCtrl,
                onChanged: controller.onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'ابحث عن صنف',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: const Color(0xFFF2EFEA),
                  border: OutlineInputBorder(
                    borderSide: BorderSide.none,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Obx(() {
                if (controller.loading.value && controller.filtered.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (controller.filtered.isEmpty) {
                  return const Center(child: Text('لا توجد أصناف'));
                }
                final items = controller.filtered;
                return GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: .70,
                  ),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final it = items[i];
                    // ======= إضافة التنقّل للتفاصيل =======
                    return GestureDetector(
                      onTap: () => controller.openDetail(it),
                      child: _ItemCard(it),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard(this.it);
  final ItemModel it;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(.06), blurRadius: 10),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: it.imageUrl.isNotEmpty
                ? Image.network(
                    it.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _placeholder(),
                  )
                : _placeholder(),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  it.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                  textAlign: TextAlign.right,
                ),
                const SizedBox(height: 4),
                Text(
                  it.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                  textAlign: TextAlign.right,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${it.price.toStringAsFixed(0)} د.ل',
                    style: const TextStyle(
                      color: Color(0xFF6F3F17),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _placeholder() => Container(
        color: const Color(0xFFF2EFEA),
        child: const Center(
          child: Icon(Icons.image_not_supported_outlined, color: Colors.brown),
        ),
      );
}
