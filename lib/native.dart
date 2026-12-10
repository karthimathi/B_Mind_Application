import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Standard plan: spam blocks allowed per month. Change this one number to change the limit.
const kFreeLimit = 10;

class Native {
  static const _c = MethodChannel('bmind/native');

  static Future<void> syncFrom(SharedPreferences p) async {
    try {
      await _c.invokeMethod('sync', {
        'contacts': p.getBool('contacts') ?? false,
        'blockUnknown': p.getBool('blockUnknown') ?? false,
        'blockSpam': p.getBool('blockSpam') ?? false,
        'premium': p.getBool('premium') ?? false,
        'limit': kFreeLimit,
      });
    } catch (_) {}
  }

  static Future<void> setSpam(List<String> numbers) async {
    try {
      await _c.invokeMethod('setSpam', {'numbers': numbers});
    } catch (_) {}
  }

  static Future<int> usage() async {
    try {
      return await _c.invokeMethod<int>('usage') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<bool> isRoleHeld() async {
    try {
      return await _c.invokeMethod<bool>('isRoleHeld') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestRole() async {
    try {
      return await _c.invokeMethod<bool>('requestRole') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<List<String>> log() async {
    try {
      final r = await _c.invokeMethod<List<dynamic>>('getLog');
      return (r ?? []).map((e) => e.toString()).toList();
    } catch (_) {
      return [];
    }
  }
}