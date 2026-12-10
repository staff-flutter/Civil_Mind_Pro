// lib/models/labour_models.dart
//
// Models for labour categories and items, parsed from the server response.

dynamic _pick(Map<String, dynamic> j, List<String> keys) {
  for (final k in keys) {
    final v = j[k];
    if (v != null) return v;
  }
  return null;
}

double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;

String _id(dynamic v) {
  if (v is Map) return '${v['_id'] ?? v['id'] ?? ''}';
  return v?.toString() ?? '';
}

class LabourKeys {
  // READ: first matching key wins.
  static const nameKeys = ['role', 'tradeName', 'roleName', 'labourName', 'itemName', 'name'];
  static const rateKeys = ['rate', 'dailyRate', 'currentRate', 'wage'];
  static const halfDayKeys = ['halfDayRate', 'halfDay'];
  static const otKeys = ['otPerHour', 'otRate'];
  static const skillKeys = ['skillLevel', 'skill'];
  static const categoryKeys = ['categoryId', 'category', 'labourCategoryId'];
  static const categoryNameKeys = ['categoryName', 'name'];
}

class LabourCategory {
  final String id;
  final String name;
  const LabourCategory({required this.id, required this.name});

  factory LabourCategory.fromJson(Map<String, dynamic> j) => LabourCategory(
    id: _id(j['_id'] ?? j['id']),
    name: '${_pick(j, LabourKeys.categoryNameKeys) ?? '—'}',
  );
}

class LabourItem {
  final String id;
  final String categoryId;
  final String name;
  final String skillLevel;
  final double dailyRate;
  final double halfDayRate;
  final double otPerHour;
  final double changePct; // signed
  final DateTime? lastUpdated;
  final String? notes;
  final String? status;
  final bool isActive;

  const LabourItem({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.skillLevel,
    required this.dailyRate,
    required this.halfDayRate,
    required this.otPerHour,
    required this.changePct,
    required this.lastUpdated,
    required this.notes,
    required this.status,
    required this.isActive,
  });

  factory LabourItem.fromJson(Map<String, dynamic> j) {
    var pct = _num(j['rateChangePercentage']);
    if (j['rateChangeDirection'] == 'down' && pct > 0) pct = -pct;
    final updated = _pick(j, ['lastRateUpdatedAt', 'updatedAt', 'createdAt']);
    return LabourItem(
      id: _id(j['_id'] ?? j['id']),
      categoryId: _id(_pick(j, LabourKeys.categoryKeys)),
      name: '${_pick(j, LabourKeys.nameKeys) ?? '—'}',
      skillLevel: '${_pick(j, LabourKeys.skillKeys) ?? ''}',
      dailyRate: _num(_pick(j, LabourKeys.rateKeys)),
      halfDayRate: _num(_pick(j, LabourKeys.halfDayKeys)),
      otPerHour: _num(_pick(j, LabourKeys.otKeys)),
      changePct: pct,
      lastUpdated: updated == null ? null : DateTime.tryParse('$updated')?.toLocal(),
      notes: j['notes']?.toString(),
      status: j['status']?.toString(),
      isActive: j['isActive'] != false,
    );
  }

  /// Request body for POST / PATCH /api/labour-items/v1/:organizationId
  static Map<String, dynamic> buildBody({
    required String categoryId,
    required String name,
    required String skillLevel,
    required double dailyRate,
    required double halfDayRate,
    required double otPerHour,
    String? notes,
  }) =>
      {
        'categoryId': categoryId,
        'role': name,
        'skillLevel': skillLevel,
        'rate': dailyRate,
        'halfDayRate': halfDayRate,
        'otPerHour': otPerHour,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      };
}