import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'order_tracking_controller.dart';

// OSM
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart';

class OrderTrackingView extends StatelessWidget {
  const OrderTrackingView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(OrderTrackingController());

    final yellow = const Color(0xFFFFC107);
    final darkBg = const Color(0xFF0E1116);

    // NEW: MapController لتحريك الخريطة تلقائيًا
    final mapCtrl = fm.MapController();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Obx(() {
        final current = c.stepIndex.value.clamp(0, 3);
        final st = c.status.value;

        // لو فيه موقع سائق .. حرّك الخريطة فورًا عليه
        final LatLng? dpos = c.driverPos.value;
        if (dpos != null) {
          // تحريك خفيف بدون أي حذف أو تغيير في البنية
          Future.microtask(() {
            mapCtrl.move(dpos, 15);
          });
        }

        final LatLng fallbackCenter = const LatLng(31.206518, 16.588744);
        final LatLng center = dpos ??
            c.destPos.value ??
            c.pickupPos.value ??
            fallbackCenter;

        // markers بإصدار flutter_map 7.x يستخدم child بدل builder
        final List<fm.Marker> markers = <fm.Marker>[];

        if (c.pickupPos.value != null) {
          markers.add(
            fm.Marker(
              point: c.pickupPos.value!,
              width: 36,
              height: 36,
              child: const Icon(
                Icons.store_mall_directory,
                color: Colors.white,
                size: 28,
              ),
            ),
          );
        }

        if (c.destPos.value != null) {
          markers.add(
            fm.Marker(
              point: c.destPos.value!,
              width: 36,
              height: 36,
              child: const Icon(
                Icons.home_filled,
                color: Colors.lightGreenAccent,
                size: 28,
              ),
            ),
          );
        }

        if (dpos != null) {
          markers.add(
            fm.Marker(
              point: dpos,
              width: 42,
              height: 42,
              child: Icon(
                Icons.local_shipping_rounded,
                color: yellow,
                size: 34,
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: darkBg,
          appBar: AppBar(
            backgroundColor: darkBg,
            elevation: 0,
            centerTitle: true,
            title: const Text('تتبّع الطلب'),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: _TrackingTimeline(
                  currentStep: current,
                  activeColor: yellow,
                  inactiveColor: Colors.white.withOpacity(.25),
                  labels: const [
                    'تم تقديم\nالطلب',
                    'تم تأكيد\nالطلب',
                    'تحضير\nالسّلعة',
                    'التسليم\nفي الطريق',
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.06),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Icon(Icons.receipt_long, color: yellow),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('رقم الطلب: ${c.orderId.value ?? "-"}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                )),
                            const SizedBox(height: 4),
                            Text(
                              c.arabicStatus,
                              style: TextStyle(
                                color: Colors.white.withOpacity(.9),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () => c.onReady(), // تحديث سريع
                        child: CircleAvatar(
                          backgroundColor: Colors.white.withOpacity(.08),
                          child: const Icon(Icons.refresh, color: Colors.white),
                        ),
                      )
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // الخريطة (OSM)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      children: [
                        fm.FlutterMap(
                          mapController: mapCtrl, // NEW
                          key: ValueKey(
                              '${center.latitude},${center.longitude},${markers.length}'),
                          options: fm.MapOptions(
                            initialCenter: center,
                            initialZoom: 13,
                          ),
                          children: [
                            fm.TileLayer(
                              urlTemplate:
                                  'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                              subdomains: const ['a', 'b', 'c'],
                              userAgentPackageName: 'com.evoranta.app',
                            ),
                            fm.MarkerLayer(markers: markers),
                          ],
                        ),

                        if (st == 'rejected' || st == 'cancelled')
                          _statusBanner('تم إلغاء الطلب', Colors.red),
                        if (st == 'delivered')
                          _statusBanner('تم التسليم بنجاح', Colors.green),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: yellow,
            onPressed: () => c.onReady(),
            child: const Icon(Icons.refresh, color: Colors.black),
          ),
        );
      }),
    );
  }

  Widget _statusBanner(String text, Color color) {
    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(.9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(text, style: const TextStyle(color: Colors.white)),
      ),
    );
  }
}

class _TrackingTimeline extends StatelessWidget {
  final int currentStep; // 0..3
  final List<String> labels;
  final Color activeColor;
  final Color inactiveColor;

  const _TrackingTimeline({
    required this.currentStep,
    required this.labels,
    required this.activeColor,
    required this.inactiveColor,
  }) : assert(labels.length == 4);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.06),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(labels.length * 2 - 1, (i) {
          if (i.isOdd) {
            final leftIndex = (i - 1) ~/ 2;
            final done = currentStep > leftIndex;
            return Expanded(
              child: Container(
                margin: const EdgeInsets.only(top: 11),
                height: 2,
                decoration: BoxDecoration(
                  color: done ? activeColor : inactiveColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          } else {
            final idx = i ~/ 2;
            final isActive = currentStep >= idx;
            return _StepNode(
              label: labels[idx],
              active: isActive,
              activeColor: activeColor,
              inactiveColor: inactiveColor,
            );
          }
        }),
      ),
    );
  }
}

class _StepNode extends StatelessWidget {
  final String label;
  final bool active;
  final Color activeColor;
  final Color inactiveColor;

  const _StepNode({
    required this.label,
    required this.active,
    required this.activeColor,
    required this.inactiveColor,
  });

  @override
  Widget build(BuildContext context) {
    final circleColor = active ? activeColor : inactiveColor;
    final textColor = active ? Colors.white : Colors.white70;

    return Column(
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: circleColor,
            shape: BoxShape.circle,
          ),
          child: active
              ? const Icon(Icons.check, size: 14, color: Colors.black)
              : null,
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: 70,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              height: 1.2,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
