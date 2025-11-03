import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:latlong2/latlong.dart';

class MapPickController extends GetxController {
  // نقطة افتراضية (سرت) — عدّلها لو تحب
  final LatLng initial = const LatLng(31.206518, 16.588744);

  /// موضع الكاميرا الحالي
  final center = Rx<LatLng>(const LatLng(31.206518, 16.588744));
  /// الماركر المختار
  final marker = Rx<LatLng?>(null);
  /// حالة تحميل زر تحديد موقعي
  final isBusy = false.obs;

  @override
  void onInit() {
    super.onInit();
    final args = (Get.arguments as Map?) ?? {};
    final double? lat = (args['lat'] as num?)?.toDouble();
    final double? lng = (args['lng'] as num?)?.toDouble();
    if (lat != null && lng != null) {
      final p = LatLng(lat, lng);
      center.value = p;
      marker.value = p;
    } else {
      center.value = initial;
    }
  }

  void onTap(LatLng p) {
    marker.value = p;
    center.value = p;
  }

  Future<void> myLocation() async {
    isBusy.value = true;
    try {
      final svc = await Geolocator.isLocationServiceEnabled();
      if (!svc) await Geolocator.openLocationSettings();

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        Get.snackbar('تنبيه', 'صلاحية الموقع مرفوضة دائمًا. افتح الإعدادات.');
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final p = LatLng(pos.latitude, pos.longitude);
      onTap(p);
    } finally {
      isBusy.value = false;
    }
  }

  Future<void> confirm() async {
    final p = marker.value;
    if (p == null) {
      Get.snackbar('تنبيه', 'اختر موقعًا على الخريطة أولًا');
      return;
    }
    String pretty = '';
    try {
      final list = await placemarkFromCoordinates(p.latitude, p.longitude);
      if (list.isNotEmpty) {
        final pl = list.first;
        pretty = [
          pl.country,
          pl.administrativeArea,
          pl.locality,
          pl.subLocality,
          pl.street
        ].where((e) => (e ?? '').toString().trim().isNotEmpty).join(' - ');
      }
    } catch (_) {}

    Get.back(result: {
      'lat': p.latitude,
      'lng': p.longitude,
      'address_text': pretty,
    });
  }
}
