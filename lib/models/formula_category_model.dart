String? _str(dynamic v) => v == null ? null : v.toString();

class FormulaCategoryRecord {
  final String id;
  final String? refNo;
  final String? categoryKey;
  final String name;
  final String? engineModules;
  final bool isActive;

  FormulaCategoryRecord({
    required this.id,
    this.refNo,
    this.categoryKey,
    required this.name,
    this.engineModules,
    this.isActive = true,
  });

  factory FormulaCategoryRecord.fromJson(Map<String, dynamic> j) => FormulaCategoryRecord(
    id: (j['_id'] ?? j['id'] ?? '').toString(),
    refNo: _str(j['refNo']),
    categoryKey: _str(j['categoryKey']),
    name: (j['categoryName'] ?? j['name'] ?? '').toString(),
    engineModules: _str(j['engineModules']),
    isActive: j['isActive'] != false,
  );
}