import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_map/flutter_map.dart';
import 'map_pick_controller.dart';

class MapPickView extends StatelessWidget {
  const MapPickView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(MapPickController());

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('اختر الموقع على الخريطة'),
          actions: [
            Obx(
              () => IconButton(
                onPressed: c.isBusy.value ? null : c.myLocation,
                icon: c.isBusy.value
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location_outlined),
              ),
            ),
          ],
        ),
        body: Obx(
          () => FlutterMap(
            options: MapOptions(
              initialCenter: c.center.value,
              initialZoom: 14,
              onTap: (_, p) => c.onTap(p),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'evoranta.ly',
              ),
              if (c.marker.value != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: c.marker.value!,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.location_on,
                        size: 40,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: ElevatedButton.icon(
              onPressed: c.confirm,
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('تأكيد هذا الموقع'),
            ),
          ),
        ),
      ),
    );
  }
}
