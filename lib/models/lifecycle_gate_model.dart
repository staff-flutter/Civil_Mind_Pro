String? _str(dynamic v) => v == null ? null : v.toString();

class GateChecklistItem {
  final String? id;
  final String label;
  bool checked;
  GateChecklistItem({this.id, required this.label, this.checked = false});

  factory GateChecklistItem.fromJson(Map<String, dynamic> j) => GateChecklistItem(
    id: _str(j['_id'] ?? j['id']),
    label: (j['label'] ?? '').toString(),
    checked: j['checked'] == true,
  );

  Map<String, dynamic> toJson() => {
    if (id != null) '_id': id,
    'label': label,
    'checked': checked,
  };
}

class LifecycleGate {
  final String id;            // Mongo _id (used in URLs)
  final String gateId;        // business code, e.g. "G1"
  final String phase;
  final String title;
  String applicability;       // REQUIRED | NA | PENDING
  String naReason;
  List<GateChecklistItem> checklist;
  List<String> evidenceIds;
  String notes;
  String status;              // DRAFT | LOCKED | REVIEW_REQUIRED
  final String? reviewReason;
  final String? signedByName;
  final String? signedByRole;
  final String? signedByReg;
  final DateTime? signedAt;

  LifecycleGate({
    required this.id,
    required this.gateId,
    required this.phase,
    required this.title,
    this.applicability = 'PENDING',
    this.naReason = '',
    this.checklist = const [],
    this.evidenceIds = const [],
    this.notes = '',
    this.status = 'DRAFT',
    this.reviewReason,
    this.signedByName,
    this.signedByRole,
    this.signedByReg,
    this.signedAt,
  });

  bool get isLocked => status == 'LOCKED';
  bool get needsReview => status == 'REVIEW_REQUIRED';

  factory LifecycleGate.fromJson(Map<String, dynamic> j) {
    final so = j['signOff'] is Map ? Map<String, dynamic>.from(j['signOff'] as Map) : null;
    return LifecycleGate(
      id: (j['_id'] ?? j['id'] ?? '').toString(),
      gateId: (j['gateId'] ?? '').toString(),
      phase: (j['phase'] ?? '').toString(),
      title: (j['title'] ?? '').toString(),
      applicability: (j['applicability'] ?? 'PENDING').toString(),
      naReason: (j['naReason'] ?? '').toString(),
      checklist: (j['checklist'] is List)
          ? (j['checklist'] as List)
          .whereType<Map>()
          .map((m) => GateChecklistItem.fromJson(Map<String, dynamic>.from(m)))
          .toList()
          : [],
      evidenceIds: (j['evidenceIds'] is List)
          ? (j['evidenceIds'] as List)
          .map((e) => e is Map ? (e['_id'] ?? e['id']).toString() : e.toString())
          .toList()
          : [],
      notes: (j['notes'] ?? '').toString(),
      status: (j['status'] ?? 'DRAFT').toString(),
      reviewReason: _str(j['reviewReason']),
      signedByName: _str(so?['actorName']),
      signedByRole: _str(so?['actorRole']),
      signedByReg: _str(so?['actorReg']),
      signedAt: DateTime.tryParse((so?['signedAt'] ?? '').toString()),
    );
  }

  /// Body for PATCH (70).
  Map<String, dynamic> toDraftJson() => {
    'applicability': applicability,
    'naReason': applicability == 'NA' && naReason.trim().isNotEmpty ? naReason.trim() : null,
    'checklist': checklist.map((c) => c.toJson()).toList(),
    'evidenceIds': evidenceIds,
    'notes': notes.trim().isEmpty ? null : notes.trim(),
  };
}