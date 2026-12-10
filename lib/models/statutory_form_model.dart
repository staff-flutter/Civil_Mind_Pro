String? _str(dynamic v) => v == null ? null : v.toString();

class StatutoryFormRecord {
  final String id;        // Mongo _id (used in URLs)
  final String formId;    // business id, e.g. "FORM-01"
  final String gateId;
  String applicability;   // REQUIRED | NA | PENDING
  String naReason;
  final String status;    // DRAFT | COMPLETE | NA
  List<String> evidenceIds;
  final String? signedByName;
  final String? signedByRole;
  final String? signedByReg;
  final DateTime? signedAt;

  StatutoryFormRecord({
    required this.id,
    required this.formId,
    required this.gateId,
    this.applicability = 'PENDING',
    this.naReason = '',
    this.status = 'DRAFT',
    this.evidenceIds = const [],
    this.signedByName,
    this.signedByRole,
    this.signedByReg,
    this.signedAt,
  });

  bool get isDraft => status == 'DRAFT';
  bool get isComplete => status == 'COMPLETE';

  factory StatutoryFormRecord.fromJson(Map<String, dynamic> j) {
    final so = j['signOff'] is Map ? Map<String, dynamic>.from(j['signOff'] as Map) : null;
    return StatutoryFormRecord(
      id: (j['_id'] ?? j['id'] ?? '').toString(),
      formId: (j['formId'] ?? '').toString(),
      gateId: (j['gateId'] ?? '').toString(),
      applicability: (j['applicability'] ?? 'PENDING').toString(),
      naReason: (j['naReason'] ?? '').toString(),
      status: (j['status'] ?? 'DRAFT').toString(),
      evidenceIds: (j['evidenceIds'] is List)
          ? (j['evidenceIds'] as List)
          .map((e) => e is Map ? (e['_id'] ?? e['id']).toString() : e.toString())
          .toList()
          : [],
      signedByName: _str(so?['actorName']),
      signedByRole: _str(so?['actorRole']),
      signedByReg: _str(so?['actorReg']),
      signedAt: DateTime.tryParse((so?['signedAt'] ?? '').toString()),
    );
  }

  /// Body for PATCH (89).
  Map<String, dynamic> toDraftJson() => {
    'applicability': applicability,
    'naReason': applicability == 'NA' && naReason.trim().isNotEmpty ? naReason.trim() : null,
    'evidenceIds': evidenceIds,
  };
}