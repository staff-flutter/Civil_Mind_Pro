String? _str(dynamic v) => v == null ? null : v.toString();

class InspectionLot {
  final String id;          // Mongo _id (used in URLs)
  final String gateId;      // gate business code, e.g. "G3"
  String lotType;
  String location;
  String drawingRev;
  String itpRef;
  String criteriaRef;
  String notes;
  List<String> evidenceIds;
  final String status;      // DRAFT | RELEASED | BLOCKED
  final String? signedByName;
  final String? signedByRole;
  final String? signedByReg;
  final DateTime? signedAt;
  final DateTime? createdAt;

  InspectionLot({
    required this.id,
    required this.gateId,
    required this.lotType,
    required this.location,
    this.drawingRev = '',
    this.itpRef = '',
    this.criteriaRef = '',
    this.notes = '',
    this.evidenceIds = const [],
    this.status = 'DRAFT',
    this.signedByName,
    this.signedByRole,
    this.signedByReg,
    this.signedAt,
    this.createdAt,
  });

  bool get isReleased => status == 'RELEASED';
  bool get isBlocked => status == 'BLOCKED';

  factory InspectionLot.fromJson(Map<String, dynamic> j) {
    final so = j['signOff'] is Map ? Map<String, dynamic>.from(j['signOff'] as Map) : null;
    return InspectionLot(
      id: (j['_id'] ?? j['id'] ?? '').toString(),
      gateId: (j['gateId'] ?? '').toString(),
      lotType: (j['lotType'] ?? '').toString(),
      location: (j['location'] ?? '').toString(),
      drawingRev: (j['drawingRev'] ?? '').toString(),
      itpRef: (j['itpRef'] ?? '').toString(),
      criteriaRef: (j['criteriaRef'] ?? '').toString(),
      notes: (j['notes'] ?? j['note'] ?? j['remarks'] ?? '').toString(),
      evidenceIds: (j['evidenceIds'] is List)
          ? (j['evidenceIds'] as List)
          .map((e) => e is Map ? (e['_id'] ?? e['id']).toString() : e.toString())
          .toList()
          : [],
      status: (j['status'] ?? 'DRAFT').toString(),
      signedByName: _str(so?['actorName']),
      signedByRole: _str(so?['actorRole']),
      signedByReg: _str(so?['actorReg']),
      signedAt: DateTime.tryParse((so?['signedAt'] ?? '').toString()),
      createdAt: DateTime.tryParse((j['createdAt'] ?? '').toString()),
    );
  }

  /// Body for PATCH (75). Empty optional fields are sent as null.
  Map<String, dynamic> toDraftJson() {
    return {
      'lotType': lotType.trim(),
      'location': location.trim(),
      'drawingRev': drawingRev.trim(),
      'itpRef': itpRef.trim(),
      'criteriaRef': criteriaRef.trim(),
      'notes': notes.trim(),
      'evidenceIds': evidenceIds,
    };
  }
}