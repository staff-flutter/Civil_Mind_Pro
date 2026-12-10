String? _str(dynamic v) => v == null ? null : v.toString();

class LegalSource {
  final String id;
  String name;
  String editionOrRevision;
  String notes;
  final String verificationStatus; // VERIFIED | UNVERIFIED
  final String? verifiedBy;
  final DateTime? verifiedAt;

  LegalSource({
    required this.id,
    required this.name,
    this.editionOrRevision = '',
    this.notes = '',
    this.verificationStatus = 'UNVERIFIED',
    this.verifiedBy,
    this.verifiedAt,
  });

  bool get verified => verificationStatus == 'VERIFIED';

  factory LegalSource.fromJson(Map<String, dynamic> j) {
    final vb = j['verifiedBy'];
    return LegalSource(
      id: (j['_id'] ?? j['id'] ?? '').toString(),
      name: (j['name'] ?? '').toString(),
      editionOrRevision: (j['editionOrRevision'] ?? '').toString(),
      notes: (j['notes'] ?? '').toString(),
      verificationStatus: (j['verificationStatus'] ?? 'UNVERIFIED').toString(),
      verifiedBy: vb is Map ? _str(vb['userName'] ?? vb['name'] ?? vb['_id']) : _str(vb),
      verifiedAt: DateTime.tryParse((j['verifiedAt'] ?? '').toString()),
    );
  }
}