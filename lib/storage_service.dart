import 'dart:convert';
import 'package:civil_mind_pro/user_role.dart';
import 'package:shared_preferences/shared_preferences.dart';


/// Handles reading and writing users and SOP checklists to local
/// on-device storage, so data survives an app restart.
class StorageService {
  static const _usersKey = 'cmp_users_v1';
  static const _sopKey = 'cmp_sop_v1';

  Future<List<AppUser>> loadUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_usersKey);
    if (raw == null) {
      final seeded = AppUser.seed();
      await saveUsers(seeded);
      return seeded;
    }
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => AppUser.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      final seeded = AppUser.seed();
      await saveUsers(seeded);
      return seeded;
    }
  }

  Future<void> saveUsers(List<AppUser> users) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(users.map((u) => u.toJson()).toList());
    await prefs.setString(_usersKey, raw);
  }

  Future<List<SopCategory>> loadSop() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sopKey);
    if (raw == null) {
      final seeded = SopCategory.seed();
      await saveSop(seeded);
      return seeded;
    }
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => SopCategory.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      final seeded = SopCategory.seed();
      await saveSop(seeded);
      return seeded;
    }
  }

  Future<void> saveSop(List<SopCategory> categories) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(categories.map((c) => c.toJson()).toList());
    await prefs.setString(_sopKey, raw);
  }
}
