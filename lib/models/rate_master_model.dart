import 'dart:convert';

String? _str(dynamic v) => v == null ? null : v.toString();
double? _num(dynamic v) => v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');

class RateMasterCategory {
  final String id;
  final String? refNo;
  final String name;
  final bool isActive;
  RateMasterCategory({required this.id, this.refNo, required this.name, this.isActive = true});

  factory RateMasterCategory.fromJson(Map<String, dynamic> j) => RateMasterCategory(
    id: (j['_id'] ?? j['id'] ?? '').toString(),
    refNo: _str(j['refNo']),
    name: (j['categoryName'] ?? j['name'] ?? '').toString(),
    isActive: j['isActive'] != false,
  );
}

class RateMasterItem {
  final String id;
  final String? refNo;
  final String? categoryId;
  final String? categoryName; // only if the backend populates categoryId
  final String sourceCategory;
  final String service;
  final String? unit;
  final double? vl;   // selling / value rate
  final double? low;
  final double? high;
  final String spec, crew, productivity, notes, basis, sourceUrl;
  final String status;      // e.g. PROPOSED
  final String confidence;  // e.g. DERIVED
  final String? imageUrl;
  final bool isActive;
  final DateTime? updatedAt;

  RateMasterItem({
    required this.id,
    this.refNo,
    this.categoryId,
    this.categoryName,
    this.sourceCategory = '',
    required this.service,
    this.unit,
    this.vl,
    this.low,
    this.high,
    this.spec = '',
    this.crew = '',
    this.productivity = '',
    this.notes = '',
    this.basis = '',
    this.sourceUrl = '',
    this.status = 'PROPOSED',
    this.confidence = 'DERIVED',
    this.imageUrl,
    this.isActive = true,
    this.updatedAt,
  });

  factory RateMasterItem.fromJson(Map<String, dynamic> j) {
    final cat = j['categoryId'];
    final img = j['image'];
    String s(String k) => (j[k] ?? '').toString();
    return RateMasterItem(
      id: (j['_id'] ?? j['id'] ?? '').toString(),
      refNo: _str(j['refNo']),
      categoryId: cat is Map ? _str(cat['_id'] ?? cat['id']) : _str(cat),
      categoryName: cat is Map ? _str(cat['categoryName']) : null,
      sourceCategory: s('sourceCategory'),
      service: s('service'),
      unit: _str(j['unit']),
      vl: _num(j['vl']),
      low: _num(j['low']),
      high: _num(j['high']),
      spec: s('spec'),
      crew: s('crew'),
      productivity: s('productivity'),
      notes: s('notes'),
      basis: s('basis'),
      sourceUrl: s('sourceUrl'),
      status: (j['status'] ?? 'PROPOSED').toString(),
      confidence: (j['confidence'] ?? 'DERIVED').toString(),
      imageUrl: img is Map ? _str(img['url']) : (img is String ? img : null),
      isActive: j['isActive'] != false,
      updatedAt: DateTime.tryParse('${j['updatedAt'] ?? j['createdAt'] ?? ''}'),
    );
  }
}