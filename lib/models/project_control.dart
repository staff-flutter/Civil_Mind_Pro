String? _str(dynamic v) => v == null ? null : v.toString();

class ProjectControl {
  final String id;
  final String type;               // STOP | NCR | RFI | CHANGE
  final String description;
  final String severity;           // LOW | MEDIUM | HIGH | CRITICAL
  final bool blocksWork;
  final String affectedFromGateId; // gate business code, e.g. "G3"
  final String? scopeId;           // inspection lot _id
  final String status;             // OPEN | CLOSED
  final String? resolution;
  final List<String> evidenceIds;
  final String? closedByName;
  final String? closedByRole;
  final String? closedByReg;
  final DateTime? closedAt;
  final DateTime? createdAt;

  ProjectControl({
    required this.id,
    required this.type,
    required this.description,
    this.severity = 'MEDIUM',
    this.blocksWork = false,
    required this.affectedFromGateId,
    this.scopeId,
    this.status = 'OPEN',
    this.resolution,
    this.evidenceIds = const [],
    this.closedByName,
    this.closedByRole,
    this.closedByReg,
    this.closedAt,
    this.createdAt,
  });

  bool get isOpen => status == 'OPEN';
  bool get isBlocking => isOpen && blocksWork;

  factory ProjectControl.fromJson(Map<String, dynamic> j) {
    final c = j['closure'] is Map ? Map<String, dynamic>.from(j['closure'] as Map) : null;
    final scope = j['scopeId'];
    return ProjectControl(
      id: (j['_id'] ?? j['id'] ?? '').toString(),
      type: (j['type'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      severity: (j['severity'] ?? 'MEDIUM').toString(),
      blocksWork: j['blocksWork'] == true,
      affectedFromGateId: (j['affectedFromGateId'] ?? '').toString(),
      scopeId: scope is Map ? _str(scope['_id'] ?? scope['id']) : _str(scope),
      status: (j['status'] ?? 'OPEN').toString(),
      resolution: _str(j['resolution']),
      evidenceIds: (j['evidenceIds'] is List)
          ? (j['evidenceIds'] as List)
          .map((e) => e is Map ? (e['_id'] ?? e['id']).toString() : e.toString())
          .toList()
          : [],
      closedByName: _str(c?['actorName']),
      closedByRole: _str(c?['actorRole']),
      closedByReg: _str(c?['actorReg']),
      closedAt: DateTime.tryParse((c?['closedAt'] ?? '').toString()),
      createdAt: DateTime.tryParse((j['createdAt'] ?? '').toString()),
    );
  }
}