/// A material category (endpoints 21-29). Field names are best guesses
/// from the doc — confirm against a real response.
class MaterialCategory {
  final String id;
  String categoryName;
  String? code;
  String? description;
  String? icon;
  String? color;
  bool isActive;

  MaterialCategory({
    required this.id,
    required this.categoryName,
    this.code,
    this.description,
    this.icon,
    this.color,
    this.isActive = true,
  });

  factory MaterialCategory.fromJson(Map<String, dynamic> json) => MaterialCategory(
    id: (json['id'] ?? json['_id'] ?? '').toString(),
    categoryName: (json['categoryName'] ?? '').toString(),
    code: json['code']?.toString(),
    description: json['description']?.toString(),
    icon: json['icon']?.toString(),
    color: json['color']?.toString(),
    isActive: json['isActive'] ?? true,
  );
}