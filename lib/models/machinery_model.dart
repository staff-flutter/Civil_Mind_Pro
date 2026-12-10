import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class MachinerySource {
  final String key;
  final String title;
  final String url;
  const MachinerySource({required this.key, required this.title, required this.url});

  factory MachinerySource.fromJson(Map<String, dynamic> j) => MachinerySource(
    key: (j['key'] ?? '').toString(),
    title: (j['title'] ?? '').toString(),
    url: (j['url'] ?? '').toString(),
  );
}

class Machine {
  final String id;
  final String section; // L = labour-saving, H = heavy
  final String stage;
  final String name;
  final String replaces;
  final String brands;
  final String capabilities;
  final num buyMin;
  final num buyMax;
  final String buyText;
  final num rentPerDay; // 0 = not usually rented
  final String rentText;
  final String labourSaved;
  final String confidence; // S | L | G
  final List<String> sources;
  final String notes;
  final String outputTitle;
  final String outputDetail;
  final String outputConfidence;

  const Machine({
    required this.id,
    required this.section,
    required this.stage,
    required this.name,
    required this.replaces,
    required this.brands,
    required this.capabilities,
    required this.buyMin,
    required this.buyMax,
    required this.buyText,
    required this.rentPerDay,
    required this.rentText,
    required this.labourSaved,
    required this.confidence,
    required this.sources,
    required this.notes,
    required this.outputTitle,
    required this.outputDetail,
    required this.outputConfidence,
  });

  bool get isLabour => section == 'L';
  String get confidenceLabel =>
      const {'S': 'SOURCED', 'L': 'LIKELY', 'G': 'GUESS'}[confidence] ?? confidence;

  /// Name without brackets / dash suffix, used for search links.
  String get cleanName =>
      name.replaceAll(RegExp(r'\s*\([^)]*\)'), '').replaceAll(RegExp(r'[—–].*$'), '').trim();

  bool get availableOnRent => rentPerDay > 0 || rentText.contains('₹');

  /// Same budget buckets as the web version.
  bool inBudget(String bucket) {
    if (bucket.isEmpty) return true;
    final lo = buyMin;
    final hi = buyMax == 0 ? lo : buyMax;
    if (lo == 0 && hi == 0) return false;
    final mid = (lo + hi) / 2;
    switch (bucket) {
      case '1':
        return lo < 100000;
      case '2':
        return mid >= 100000 && mid < 1000000;
      case '3':
        return mid >= 1000000 && mid <= 5000000;
      default:
        return hi > 5000000;
    }
  }

  factory Machine.fromJson(Map<String, dynamic> j) => Machine(
    id: (j['id'] ?? '').toString(),
    section: (j['section'] ?? 'L').toString(),
    stage: (j['stage'] ?? '').toString(),
    name: (j['name'] ?? '').toString(),
    replaces: (j['replaces'] ?? '').toString(),
    brands: (j['brands'] ?? '').toString(),
    capabilities: (j['capabilities'] ?? '').toString(),
    buyMin: (j['buyMin'] ?? 0) as num,
    buyMax: (j['buyMax'] ?? 0) as num,
    buyText: (j['buyText'] ?? '').toString(),
    rentPerDay: (j['rentPerDay'] ?? 0) as num,
    rentText: (j['rentText'] ?? '').toString(),
    labourSaved: (j['labourSaved'] ?? '').toString(),
    confidence: (j['confidence'] ?? 'G').toString(),
    sources: (j['sources'] is List) ? (j['sources'] as List).map((e) => e.toString()).toList() : const [],
    notes: (j['notes'] ?? '').toString(),
    outputTitle: (j['outputTitle'] ?? '').toString(),
    outputDetail: (j['outputDetail'] ?? '').toString(),
    outputConfidence: (j['outputConfidence'] ?? '').toString(),
  );
}

class MachineryCatalog {
  final List<String> stages;
  final List<MachinerySource> sources;
  final List<Machine> machines;
  const MachineryCatalog({required this.stages, required this.sources, required this.machines});

  /// Loads assets/data/machinery.json (declare it in pubspec.yaml).
  static Future<MachineryCatalog> load() async {
    final raw = await rootBundle.loadString('assets/data/machinery.json');
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return MachineryCatalog(
      stages: (j['stages'] as List).map((e) => e.toString()).toList(),
      sources: (j['sources'] as List)
          .map((e) => MachinerySource.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      machines: (j['machines'] as List)
          .map((e) => Machine.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}