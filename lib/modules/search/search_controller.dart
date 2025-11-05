import 'dart:async';
import 'dart:convert';
import 'dart:io'; // ✅ لإدارة أخطاء الشبكة
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../../core/env.dart';
import '../../data/models/item.dart';

class SearchControllerX extends GetxController {
  final q = ''.obs;
  final loading = false.obs;
  final results = <ItemModel>[].obs;
  final input = TextEditingController();

  Future<void> run() async {
    final query = input.text.trim();
    q.value = query;
    if (query.isEmpty) {
      results.clear();
      return;
    }

    loading.value = true;
    try {
      final url = Uri.parse('${Env.baseUrl}/get_items.php?q=$query&limit=50');
      final res = await http.get(url).timeout(const Duration(seconds: 15));

      if (res.statusCode != 200) {
        Get.snackbar(
          'تعذّر الاتصال',
          'فشل الاتصال بالخادم. الرجاء المحاولة لاحقًا.',
          snackPosition: SnackPosition.BOTTOM,
        );
        results.clear();
        return;
      }

      final d = json.decode(res.body);
      final list = (d is List) ? d : (d['items'] ?? []);
      results.assignAll(
        list
            .map<ItemModel>(
              (e) => ItemModel.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList(),
      );
    } on SocketException {
      Get.snackbar(
        'لا يوجد اتصال بالإنترنت',
        'تحقق من الشبكة ثم أعد المحاولة.',
        snackPosition: SnackPosition.BOTTOM,
      );
      results.clear();
    } on TimeoutException {
      Get.snackbar(
        'انتهت مهلة الاتصال',
        'الخادم لم يستجب في الوقت المحدد، حاول مرة أخرى لاحقًا.',
        snackPosition: SnackPosition.BOTTOM,
      );
      results.clear();
    } on FormatException {
      Get.snackbar(
        'خطأ في البيانات',
        'حدث خطأ أثناء قراءة النتائج، حاول مجددًا بعد قليل.',
        snackPosition: SnackPosition.BOTTOM,
      );
      results.clear();
    } catch (e) {
      Get.snackbar(
        'حدث خطأ غير متوقع',
        'تعذّر تنفيذ البحث الآن. حاول لاحقًا.',
        snackPosition: SnackPosition.BOTTOM,
      );
      results.clear();
    } finally {
      loading.value = false;
    }
  }
}
