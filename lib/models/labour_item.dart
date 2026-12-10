/// Kept as raw strings rather than enums since the API doc doesn't spell
/// out the exact ISkillLevel / ILabourItemStatus values.
/// TODO: confirm against a real response and tighten to an enum if the
/// backend uses a fixed small set.
class LabourItem {
  final String id;
  String categoryId;
  String role;
  String skillLevel;
  double rate;
  double halfDayRate;
  double otPerHour;
  String? status;
  String? notes;
  bool isActive;

  LabourItem({
    required this.id,
    required this.categoryId,
    required this.role,
    required this.skillLevel,
    required this.rate,
    required this.halfDayRate,
    required this.otPerHour,
    this.status,
    this.notes,
    this.isActive = true,
  });

  factory LabourItem.fromJson(Map<String, dynamic> json) {
    double asDouble(dynamic v) =>
        v == null ? 0 : (v is num ? v.toDouble() : double.tryParse('$v') ?? 0);

    // categoryId may come back as a plain id string or a populated object.
    final rawCategory = json['categoryId'];
    final categoryId = rawCategory is Map
        ? (rawCategory['_id'] ?? rawCategory['id']).toString()
        : (rawCategory ?? '').toString();

    return LabourItem(
      id: (json['_id'] ?? json['id']).toString(),
      categoryId: categoryId,
      role: (json['role'] ?? '').toString(),
      skillLevel: (json['skillLevel'] ?? '').toString(),
      rate: asDouble(json['rate']),
      halfDayRate: asDouble(json['halfDayRate']),
      otPerHour: asDouble(json['otPerHour']),
      status: json['status']?.toString(),
      notes: json['notes']?.toString(),
      isActive: json['isActive'] ?? true,
    );
  }
}