import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Session {
  static SharedPreferences? _sp;
  static const _kUser = 'sess_user';

  // لازم تنادى في main() قبل runApp
  static Future<void> init() async {
    _sp ??= await SharedPreferences.getInstance();
  }

  /// حفظ الجلسة (يمسح القديم، ويوحّد المفاتيح المهمة)
  static Future<void> saveLoggedIn({required Map<String, dynamic> user}) async {
    await init();

    // امسح أي جلسة قديمة أولاً لتفادي بقايا مفاتيح مختلفة
    await _sp!.remove(_kUser);

    // طبّع البيانات: ثبّت id و phone
    final u = Map<String, dynamic>.from(user);

    // id ← يدعم id أو user_id
    final id = int.tryParse('${u['id'] ?? u['user_id'] ?? ''}');
    if (id != null) {
      u['id'] = id; // نخزنها دائماً كمفتاح id
    } else {
      u.remove('id');
    }

    // phone كسلسلة
    final phone = (u['phone'] ?? '').toString();
    if (phone.isNotEmpty) {
      u['phone'] = phone;
    } else {
      u.remove('phone');
    }

    await _sp!.setString(_kUser, jsonEncode(u));
  }

  /// قراءة الجلسة كـ Map
  static Future<Map<String, dynamic>?> readLoggedIn() async {
    await init();
    final s = _sp!.getString(_kUser);
    if (s == null || s.isEmpty) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(s));
    } catch (_) {
      return null;
    }
  }

  /// التحقق من تسجيل الدخول (بدون توكن)
  static Future<bool> hasLoggedIn() async {
    final u = await readLoggedIn();
    if (u == null) return false;
    final id = int.tryParse('${u['id'] ?? u['user_id'] ?? ''}');
    final phone = (u['phone'] ?? '').toString();
    return (id != null && id > 0) || phone.isNotEmpty;
  }

  /// ملخصات مريحة
  static Future<int?> userId() async {
    final u = await readLoggedIn();
    if (u == null) return null;
    return int.tryParse('${u['id'] ?? u['user_id'] ?? ''}');
  }

  static Future<String?> userPhone() async {
    final u = await readLoggedIn();
    if (u == null) return null;
    final p = (u['phone'] ?? '').toString();
    return p.isEmpty ? null : p;
  }

  /// تحديث حقل واحد في الجلسة (اختياري ومفيد)
  static Future<void> setField(String key, dynamic value) async {
    await init();
    final u = await readLoggedIn() ?? {};
    if (value == null) {
      u.remove(key);
    } else {
      u[key] = value;
    }
    await _sp!.setString(_kUser, jsonEncode(u));
  }

  /// خروج
  static Future<void> clear() async {
    await init();
    await _sp!.remove(_kUser);
    await _sp!.remove('hasDefaultAddress'); // تنظيف العلم المحلّي
  }

  /// Debug: طباعة محتوى الجلسة للمساعدة في التشخيص
  static Future<void> debugDump() async {
    final u = await readLoggedIn();
    if (kDebugMode) {
      debugPrint('SESSION DEBUG -> $u');
    }
  }

  // ========= إضافة لحفظ حالة وجود عنوان افتراضي =========
  static Future<void> setHasDefaultAddress(bool v) async {
    await init();
    await _sp!.setBool('hasDefaultAddress', v);
  }

  static Future<bool> hasDefaultAddress() async {
    await init();
    return _sp!.getBool('hasDefaultAddress') ?? false;
  }
}
