import 'dart:convert';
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
      final res = await http.get(url);
      final d = json.decode(res.body);
      final list = (d is List) ? d : (d['items'] ?? []);
      results.assignAll(
        list
            .map<ItemModel>(
              (e) => ItemModel.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList(),
      );
    } catch (e) {
      results.clear();
    } finally {
      loading.value = false;
    }
  }
}
