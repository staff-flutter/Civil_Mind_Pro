/// A material item — the real backend equivalent of what RateMasterScreen
/// used to fake with mock MaterialRate objects. Field names/types are
/// best guesses from the doc (IMaterialUnit / IMaterialItemStatus are
/// referenced but not spelled out as enums, so both are kept as plain
/// strings here) — confirm against a real response.
class MaterialItem {
  final String id;
  String categoryId;
  String productName;
  String? brand;
  String unit;
  double currentRate;
  String? status;
  String? source;
  String? notes;
  bool isActive;

  MaterialItem({
    required this.id,
    required this.categoryId,
    required this.productName,
    this.brand,
    required this.unit,
    required this.currentRate,
    this.status,
    this.source,
    this.notes,
    this.isActive = true,
  });

  factory MaterialItem.fromJson(Map<String, dynamic> json) => MaterialItem(
    id: (json['id'] ?? json['_id'] ?? '').toString(),
    categoryId: (json['categoryId'] ?? '').toString(),
    productName: (json['productName'] ?? '').toString(),
    brand: json['brand']?.toString(),
    unit: (json['unit'] ?? '').toString(),
    currentRate: (json['currentRate'] is num) ? (json['currentRate'] as num).toDouble() : 0,
    status: json['status']?.toString(),
    source: json['source']?.toString(),
    notes: json['notes']?.toString(),
    isActive: json['isActive'] ?? true,
  );
}