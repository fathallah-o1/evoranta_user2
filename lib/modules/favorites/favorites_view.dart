import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iforenta_app_2/modules/favorites/favorites_controller.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final f = Get.find<FavoritesController>()..load();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('المفضّلة')),
        body: Obx(() {
          if (f.isBusy.value) {
            return const Center(child: CircularProgressIndicator());
          }
          if (f.favorites.isEmpty) {
            return const Center(child: Text('لا توجد عناصر مضافة'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: f.favorites.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (_, i) {
              final e = f.favorites[i];
              return ListTile(
                leading: e['image_url'] != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          e['image_url'],
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                        ),
                      )
                    : null,
                title: Text(e['name'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  'السعر: ${e['price']} | التقييم: ${e['rating'] ?? '-'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.favorite, color: Colors.red),
                  onPressed: () => f.toggle(int.parse(e['item_id'].toString())),
                ),
                // ======= إضافة التنقّل للتفاصيل =======
                onTap: () => f.openFavDetail(e),
              );
            },
          );
        }),
      ),
    );
  }
}
