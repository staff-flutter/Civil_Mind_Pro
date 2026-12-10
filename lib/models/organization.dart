/// Minimal model for the organization endpoints (10-14).
/// TODO: confirm these field names against a real response — best
/// guesses based on the endpoint doc, same caveat as AppUser mapping.
class Organization {
  final String id;
  String name;
  String? contactEmail;
  String? phone;
  String? logoUrl;

  Organization({
    required this.id,
    required this.name,
    this.contactEmail,
    this.phone,
    this.logoUrl
  });
  static String? _imageUrl(dynamic v) {
    if (v == null) return null;
    if (v is String) return v.isEmpty ? null : v;
    if (v is Map) {
      final u = v['url'];
      return (u is String && u.isNotEmpty) ? u : null;
    }
    return null;
  }
  factory Organization.fromJson(Map<String, dynamic> json) => Organization(
    id: (json['id'] ?? json['_id'] ?? '').toString(),
    name: (json['name'] ?? json['organizationName'] ?? '').toString(),
    contactEmail: json['contactEmail']?.toString(),
    phone: json['phone']?.toString(),
    logoUrl: _imageUrl(json['logo'] ?? json['image'] ?? json['logoImage']),  );
}