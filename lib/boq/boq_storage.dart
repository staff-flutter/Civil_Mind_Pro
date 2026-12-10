import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'boq_models.dart';

class BoqStorageService {
  static const _draftsKey = 'cmp_boq_drafts_v1';
  static const _projectsKey = 'cmp_boq_projects_v1';

  /// Stand-in project list, seeded to match the dashboard mock-up.
  /// Swap this for a call into your real Projects data source once
  /// that's wired up — everything downstream just needs `ProjectRef`.
  List<ProjectRef> _seedProjects() => const [
    ProjectRef(id: 'p1', code: 'VL-2025-005', name: 'scsc', areaSqft: 1111),
    ProjectRef(id: 'p2', code: 'VL-2026-001', name: 'Sharma Residence', areaSqft: 1800),
    ProjectRef(id: 'p3', code: 'VL-2026-002', name: 'Gupta Villa', areaSqft: 3200),
    ProjectRef(id: 'p4', code: 'VL-2026-003', name: 'KT Commercial', areaSqft: 5000),
    ProjectRef(id: 'p5', code: 'VL-2026-004', name: 'Pillai Home', areaSqft: 1200),
  ];

  Future<List<ProjectRef>> loadProjects() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_projectsKey);
    if (raw == null) {
      final seeded = _seedProjects();
      await prefs.setString(_projectsKey, jsonEncode(seeded.map((p) => p.toJson()).toList()));
      return seeded;
    }
    final list = jsonDecode(raw) as List;
    return list.map((p) => ProjectRef.fromJson(p as Map<String, dynamic>)).toList();
  }

  Future<List<BoqDraft>> loadDrafts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_draftsKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((d) => BoqDraft.fromJson(d as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveDrafts(List<BoqDraft> drafts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_draftsKey, jsonEncode(drafts.map((d) => d.toJson()).toList()));
  }
}
