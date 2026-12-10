import 'dart:convert';
import 'package:flutter/foundation.dart';

// ---------------------------------------------------------------------------
// SHA-256 (pure Dart, no package dependency)
// ---------------------------------------------------------------------------

class Sha256 {
  static const List<int> _k = [
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
    0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
    0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
    0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
    0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
    0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

  static const int _mask = 0xffffffff;

  static int _rotr(int x, int n) => ((x >> n) | (x << (32 - n))) & _mask;

  /// Hex digest of [input] encoded as UTF-8.
  static String hex(String input) {
    final msg = utf8.encode(input);
    final h = <int>[
      0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
      0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
    ];

    final bitLen = msg.length * 8;
    final data = <int>[...msg, 0x80];
    while (data.length % 64 != 56) {
      data.add(0);
    }
    for (var i = 7; i >= 0; i--) {
      data.add((bitLen >> (i * 8)) & 0xff);
    }

    final w = List<int>.filled(64, 0);
    for (var chunk = 0; chunk < data.length; chunk += 64) {
      for (var i = 0; i < 16; i++) {
        final j = chunk + i * 4;
        w[i] = (data[j] << 24) | (data[j + 1] << 16) | (data[j + 2] << 8) | data[j + 3];
      }
      for (var i = 16; i < 64; i++) {
        final s0 = _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >> 3);
        final s1 = _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & _mask;
      }

      var a = h[0], b = h[1], c = h[2], d = h[3];
      var e = h[4], f = h[5], g = h[6], hh = h[7];

      for (var i = 0; i < 64; i++) {
        final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
        final ch = (e & f) ^ ((~e & _mask) & g);
        final t1 = (hh + s1 + ch + _k[i] + w[i]) & _mask;
        final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final t2 = (s0 + maj) & _mask;

        hh = g;
        g = f;
        f = e;
        e = (d + t1) & _mask;
        d = c;
        c = b;
        b = a;
        a = (t1 + t2) & _mask;
      }

      h[0] = (h[0] + a) & _mask;
      h[1] = (h[1] + b) & _mask;
      h[2] = (h[2] + c) & _mask;
      h[3] = (h[3] + d) & _mask;
      h[4] = (h[4] + e) & _mask;
      h[5] = (h[5] + f) & _mask;
      h[6] = (h[6] + g) & _mask;
      h[7] = (h[7] + hh) & _mask;
    }

    return h.map((v) => v.toRadixString(16).padLeft(8, '0')).join();
  }
}

// ---------------------------------------------------------------------------
// Enums
// ---------------------------------------------------------------------------

enum Applicability { pending, required_, notApplicable }

extension ApplicabilityLabel on Applicability {
  String get label => switch (this) {
    Applicability.pending => 'PENDING',
    Applicability.required_ => 'REQUIRED',
    Applicability.notApplicable => 'N/A',
  };
}

enum GateStatus { future, current, approved, blocked }

enum ControlType { stopWork, ncr, rfi, change }

extension ControlTypeLabel on ControlType {
  String get label => switch (this) {
    ControlType.stopWork => 'STOP-WORK',
    ControlType.ncr => 'NCR',
    ControlType.rfi => 'RFI',
    ControlType.change => 'CHANGE',
  };
}

enum ControlSeverity { minor, major, critical }

extension ControlSeverityLabel on ControlSeverity {
  String get label => name.toUpperCase();
}

enum FormStatus { pending, submitted, accepted, notApplicable }

extension FormStatusLabel on FormStatus {
  String get label => switch (this) {
    FormStatus.pending => 'PENDING',
    FormStatus.submitted => 'SUBMITTED',
    FormStatus.accepted => 'ACCEPTED',
    FormStatus.notApplicable => 'N/A',
  };
}

enum LotStatus { open, inspected, accepted, rejected }

extension LotStatusLabel on LotStatus {
  String get label => name.toUpperCase();
}

// ---------------------------------------------------------------------------
// Models
// ---------------------------------------------------------------------------

class SourceEntry {
  final String code;
  final String title;
  String edition;
  String reference;
  bool verified;

  SourceEntry({
    required this.code,
    required this.title,
    this.edition = '',
    this.reference = '',
    this.verified = false,
  });

  Map<String, dynamic> toJson() => {
    'code': code,
    'title': title,
    'edition': edition,
    'reference': reference,
    'verified': verified,
  };
}

class Appointment {
  final String role;
  String name;
  String registrationNo;
  bool appointed;

  Appointment({required this.role, this.name = '', this.registrationNo = '', this.appointed = false});

  Map<String, dynamic> toJson() =>
      {'role': role, 'name': name, 'registrationNo': registrationNo, 'appointed': appointed};
}

class ChecklistItem {
  final String label;
  final bool mandatory;
  bool checked;

  ChecklistItem(this.label, {this.mandatory = true, this.checked = false});
}

class Gate {
  final String code;
  final String title;
  final String group; // 'A · REGULATORY SETUP'
  final String description;
  final bool repeatable;
  final List<String> requiredRoles;
  final List<ChecklistItem> checklist;

  Applicability applicability;
  bool approved;
  bool needsReReview;
  String? approvedBy;
  DateTime? approvedAt;
  String? approvalHash;
  String notes;

  Gate({
    required this.code,
    required this.title,
    required this.group,
    required this.description,
    required this.checklist,
    this.requiredRoles = const [],
    this.repeatable = false,
    this.applicability = Applicability.required_,
    this.approved = false,
    this.needsReReview = false,
    this.notes = '',
  });

  bool get isNa => applicability == Applicability.notApplicable;

  Map<String, dynamic> toJson() => {
    'code': code,
    'title': title,
    'applicability': applicability.label,
    'approved': approved,
    'needsReReview': needsReReview,
    'approvedBy': approvedBy,
    'approvedAt': approvedAt?.toIso8601String(),
    'approvalHash': approvalHash,
  };
}

class StatutoryForm {
  final String id;
  final String title;
  final String citation;
  final String gateCode;
  final String responsibleRole;
  Applicability applicability;
  FormStatus status;
  String naReason;

  StatutoryForm({
    required this.id,
    required this.title,
    required this.citation,
    required this.gateCode,
    required this.responsibleRole,
    this.applicability = Applicability.required_,
    this.status = FormStatus.pending,
    this.naReason = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'gate': gateCode,
    'applicability': applicability.label,
    'status': status.label,
    'naReason': naReason,
  };
}

class InspectionLot {
  final String id;
  final String gateCode;
  final String reference;
  final String location;
  LotStatus status;
  final List<String> evidenceIds;
  String inspectedBy;
  DateTime createdAt;

  InspectionLot({
    required this.id,
    required this.gateCode,
    required this.reference,
    required this.location,
    this.status = LotStatus.open,
    List<String>? evidenceIds,
    this.inspectedBy = '',
    DateTime? createdAt,
  })  : evidenceIds = evidenceIds ?? <String>[],
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'gate': gateCode,
    'reference': reference,
    'location': location,
    'status': status.label,
    'evidence': evidenceIds,
  };
}

class EvidenceObject {
  final String id;
  final String name;
  final String kind;
  final String sha256;
  final String? linkedTo;
  final DateTime capturedAt;

  EvidenceObject({
    required this.id,
    required this.name,
    required this.kind,
    required this.sha256,
    this.linkedTo,
    DateTime? capturedAt,
  }) : capturedAt = capturedAt ?? DateTime.now();

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'kind': kind, 'sha256': sha256, 'linkedTo': linkedTo};
}

class ControlItem {
  final String id;
  final ControlType type;
  final String title;
  final String detail;
  final ControlSeverity severity;
  final String? affectedGate;
  bool open;
  String closureNote;
  DateTime raisedAt;

  ControlItem({
    required this.id,
    required this.type,
    required this.title,
    required this.detail,
    this.severity = ControlSeverity.major,
    this.affectedGate,
    this.open = true,
    this.closureNote = '',
    DateTime? raisedAt,
  }) : raisedAt = raisedAt ?? DateTime.now();

  bool get isBlocking =>
      open &&
          ((type == ControlType.stopWork) ||
              (type == ControlType.ncr && severity != ControlSeverity.minor) ||
              (type == ControlType.rfi && severity == ControlSeverity.critical));

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.label,
    'title': title,
    'severity': severity.label,
    'affectedGate': affectedGate,
    'open': open,
  };
}

class AuditEvent {
  final int seq;
  final DateTime at;
  final String actor;
  final String action;
  final String detail;
  final String prevHash;
  final String hash;

  AuditEvent({
    required this.seq,
    required this.at,
    required this.actor,
    required this.action,
    required this.detail,
    required this.prevHash,
    required this.hash,
  });

  Map<String, dynamic> toJson() => {
    'seq': seq,
    'at': at.toIso8601String(),
    'actor': actor,
    'action': action,
    'detail': detail,
    'prevHash': prevHash,
    'hash': hash,
  };
}

class ProjectRecord {
  String name = '';
  String siteAddress = '';
  String jurisdiction = '';
  String planningAuthority = '';
  String occupancy = '';
  String buildingHeight = '';
  String storeys = '';
  String dwellingUnits = '';
  String builtUpArea = '';
  String permitNumber = '';
  String permitValidity = '';
  String drawingRevision = '';

  Applicability highRise = Applicability.pending;
  Applicability fireNoc = Applicability.pending;
  Applicability occupancyRoute = Applicability.pending;

  /// The seven fields a gate approval depends on.
  static const int coreFieldCount = 7;

  int get coreFieldsFilled {
    final core = [
      name,
      siteAddress,
      jurisdiction,
      planningAuthority,
      occupancy,
      buildingHeight,
      builtUpArea,
    ];
    return core.where((v) => v.trim().isNotEmpty).length;
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'siteAddress': siteAddress,
    'jurisdiction': jurisdiction,
    'planningAuthority': planningAuthority,
    'occupancy': occupancy,
    'buildingHeight': buildingHeight,
    'storeys': storeys,
    'dwellingUnits': dwellingUnits,
    'builtUpArea': builtUpArea,
    'permitNumber': permitNumber,
    'permitValidity': permitValidity,
    'drawingRevision': drawingRevision,
    'highRise': highRise.label,
    'fireNoc': fireNoc.label,
    'occupancyRoute': occupancyRoute.label,
  };
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

class ComplianceState extends ChangeNotifier {
  static const String prototypeBoundary =
      'Prototype boundary: this build demonstrates the correct workflow architecture, '
      'evidence hashing and role-policy logic. Production anti-bypass control must be '
      'enforced by authenticated backend APIs, server-side professional appointments, '
      'database constraints and append-only audit storage.';

  final ProjectRecord project = ProjectRecord();

  String signatoryName = 'Demo Administrator';
  String signatoryRole = 'Admin';
  String signatoryOrg = 'INTERNAL-DEMO';

  int _seq = 0;

  final List<SourceEntry> sources = [
    SourceEntry(
      code: 'SRC-TNCDBR',
      title: 'Tamil Nadu Combined Development and Building Rules base text',
      edition: '2019 base text',
    ),
    SourceEntry(code: 'SRC-AMEND', title: 'Applicable TNCDBR amendment / Gazette set'),
    SourceEntry(code: 'SRC-LOCAL', title: 'Local authority conditions / circulars'),
    SourceEntry(
      code: 'SRC-NBC',
      title: 'NBC project source set (licensed copy / citations only)',
      edition: 'NBC 2016 project basis',
    ),
    SourceEntry(
      code: 'SRC-IS',
      title: 'Project-specific Indian Standards register',
      edition: 'Controlled register',
    ),
  ];

  final List<Appointment> appointments = [
    Appointment(role: 'Registered Architect / Engineer'),
    Appointment(role: 'Registered Structural Engineer'),
    Appointment(role: 'Registered Construction Engineer'),
    Appointment(role: 'Quality Auditor'),
    Appointment(role: 'Fire & Life Safety Consultant'),
    Appointment(role: 'MEP Lead'),
  ];

  final List<Gate> gates = _buildGates();
  final List<StatutoryForm> forms = _buildForms();
  final List<InspectionLot> lots = [];
  final List<EvidenceObject> evidence = [];
  final List<ControlItem> controls = [];
  final List<AuditEvent> audit = [];

  // --- derived -------------------------------------------------------------

  bool get sourceSetVerified => sources.every((s) => s.verified);
  String get sourceSetLabel => sourceSetVerified ? 'VERIFIED' : 'BLOCKED';

  List<Gate> get activeGates => gates.where((g) => !g.isNa).toList();
  int get approvedGateCount => activeGates.where((g) => g.approved && !g.needsReReview).length;
  int get totalGateCount => activeGates.length;
  double get gateCompletion =>
      totalGateCount == 0 ? 0 : approvedGateCount / totalGateCount;

  int get reReviewCount => gates.where((g) => g.needsReReview).length;
  List<ControlItem> get openControls => controls.where((c) => c.open).toList();
  List<ControlItem> get closedControls => controls.where((c) => !c.open).toList();
  int get openStopWork =>
      controls.where((c) => c.open && c.type == ControlType.stopWork).length;

  List<StatutoryForm> get applicableForms =>
      forms.where((f) => f.applicability != Applicability.notApplicable).toList();
  int get acceptedFormCount =>
      forms.where((f) => f.status == FormStatus.accepted).length;
  int get resolvedFormCount => forms
      .where((f) => f.status == FormStatus.accepted || f.status == FormStatus.notApplicable)
      .length;

  int get releasedLotCount => lots.where((l) => l.status == LotStatus.accepted).length;

  /// First gate that still needs work — the sequential hard stop.
  Gate? get currentRequiredGate {
    for (final g in activeGates) {
      if (!g.approved || g.needsReReview) return g;
    }
    return null;
  }

  GateStatus statusOf(Gate gate) {
    if (gate.isNa) return GateStatus.future;
    if (gate.approved && !gate.needsReReview) return GateStatus.approved;
    if (currentRequiredGate?.code == gate.code) return GateStatus.current;
    return GateStatus.future;
  }

  bool isUnlocked(Gate gate) => currentRequiredGate?.code == gate.code;

  List<ControlItem> blockersFor(Gate gate) => controls
      .where((c) => c.isBlocking && (c.affectedGate == null || c.affectedGate == gate.code))
      .toList();

  bool formsOkFor(Gate gate) => forms
      .where((f) => f.gateCode == gate.code && f.applicability == Applicability.required_)
      .every((f) => f.status == FormStatus.accepted);

  bool lotsOkFor(Gate gate) {
    if (!gate.repeatable) return true;
    final own = lots.where((l) => l.gateCode == gate.code);
    return own.isNotEmpty && own.every((l) => l.status == LotStatus.accepted);
  }

  bool roleAuthorisedFor(Gate gate) {
    if (gate.requiredRoles.isEmpty) return true;
    return gate.requiredRoles.any((r) => r.toLowerCase() == signatoryRole.toLowerCase());
  }

  /// Every reason [gate] cannot currently be signed off.
  List<String> blockReasonsFor(Gate gate) {
    final reasons = <String>[];
    if (!isUnlocked(gate)) reasons.add('Prior sequential gate is not approved');
    if (!sourceSetVerified) reasons.add('Controlled legal source set is not verified');
    if (project.coreFieldsFilled < ProjectRecord.coreFieldCount) {
      reasons.add('Core project classification fields incomplete');
    }
    if (!roleAuthorisedFor(gate)) {
      reasons.add('Logged-in role is not an authorised signatory for this gate');
    }
    for (final c in blockersFor(gate)) {
      reasons.add('Open ${c.type.label} ${c.id} is blocking');
    }
    if (!formsOkFor(gate)) reasons.add('Required statutory forms not accepted');
    if (!lotsOkFor(gate)) reasons.add('Repeatable inspection lots not accepted');
    final missing = gate.checklist.where((c) => c.mandatory && !c.checked).length;
    if (missing > 0) reasons.add('$missing mandatory checklist item(s) outstanding');
    return reasons;
  }

  bool canApprove(Gate gate) => blockReasonsFor(gate).isEmpty;

  // --- mutations -----------------------------------------------------------

  void log(String action, String detail) {
    _seq++;
    final prev = audit.isEmpty ? '0' * 64 : audit.last.hash;
    final at = DateTime.now();
    final payload = jsonEncode({
      'seq': _seq,
      'at': at.toIso8601String(),
      'actor': '$signatoryName · $signatoryRole',
      'action': action,
      'detail': detail,
      'prevHash': prev,
    });
    audit.add(AuditEvent(
      seq: _seq,
      at: at,
      actor: '$signatoryName · $signatoryRole',
      action: action,
      detail: detail,
      prevHash: prev,
      hash: Sha256.hex(payload),
    ));
  }

  /// Recomputes the chain. Returns null when intact, else the failing sequence.
  int? verifyHashChain() {
    var prev = '0' * 64;
    for (final e in audit) {
      final payload = jsonEncode({
        'seq': e.seq,
        'at': e.at.toIso8601String(),
        'actor': e.actor,
        'action': e.action,
        'detail': e.detail,
        'prevHash': prev,
      });
      if (e.prevHash != prev || Sha256.hex(payload) != e.hash) return e.seq;
      prev = e.hash;
    }
    return null;
  }

  void touchProject(String field) {
    log('PROJECT_FIELD_EDIT', field);
    _invalidateDownstream('Project record changed: $field');
    notifyListeners();
  }

  void setSignatory(String name, String role, String org) {
    signatoryName = name;
    signatoryRole = role;
    signatoryOrg = org;
    log('SESSION_SWITCH', '$name · $role');
    notifyListeners();
  }

  void verifySource(SourceEntry entry) {
    if (entry.edition.trim().isEmpty) return;
    entry.verified = true;
    log('SOURCE_VERIFIED', '${entry.code} @ ${entry.edition}');
    notifyListeners();
  }

  void editSource(SourceEntry entry, {String? edition, String? reference}) {
    if (edition != null) entry.edition = edition;
    if (reference != null) entry.reference = reference;
    if (entry.verified) {
      entry.verified = false;
      log('SOURCE_INVALIDATED', '${entry.code} edited after verification');
      _invalidateDownstream('Legal source ${entry.code} changed');
    }
    notifyListeners();
  }

  void setAppointment(Appointment a, String name, String reg) {
    a.name = name;
    a.registrationNo = reg;
    a.appointed = name.trim().isNotEmpty && reg.trim().isNotEmpty;
    log('APPOINTMENT_RECORDED', '${a.role} → $name ($reg)');
    notifyListeners();
  }

  void setGateApplicability(Gate gate, Applicability value) {
    gate.applicability = value;
    log('GATE_APPLICABILITY', '${gate.code} → ${value.label}');
    notifyListeners();
  }

  void toggleChecklist(Gate gate, ChecklistItem item, bool value) {
    item.checked = value;
    log('GATE_CHECKLIST', '${gate.code} · ${item.label} → $value');
    notifyListeners();
  }

  String? approveGate(Gate gate) {
    final reasons = blockReasonsFor(gate);
    if (reasons.isNotEmpty) return reasons.first;
    gate.approved = true;
    gate.needsReReview = false;
    gate.approvedBy = '$signatoryName · $signatoryRole';
    gate.approvedAt = DateTime.now();
    gate.approvalHash = Sha256.hex(jsonEncode({
      'gate': gate.code,
      'by': gate.approvedBy,
      'at': gate.approvedAt!.toIso8601String(),
      'evidence': evidence.where((e) => e.linkedTo == gate.code).map((e) => e.sha256).toList(),
      'sources': sources.map((s) => '${s.code}@${s.edition}').toList(),
    }));
    log('GATE_APPROVED', '${gate.code} locked by ${gate.approvedBy}');
    notifyListeners();
    return null;
  }

  void _invalidateDownstream(String reason) {
    var hit = false;
    for (final g in gates) {
      if (g.approved && !g.needsReReview) {
        g.needsReReview = true;
        hit = true;
      }
    }
    if (hit) log('APPROVALS_INVALIDATED', reason);
  }

  void addLot(String gateCode, String reference, String location) {
    final id = 'LOT-${(lots.length + 1).toString().padLeft(3, '0')}';
    lots.add(InspectionLot(id: id, gateCode: gateCode, reference: reference, location: location));
    log('LOT_CREATED', '$id against $gateCode · $reference');
    notifyListeners();
  }

  String? setLotStatus(InspectionLot lot, LotStatus status) {
    if (status == LotStatus.accepted && lot.evidenceIds.isEmpty) {
      return 'Lot ${lot.id} cannot be released without attached evidence.';
    }
    lot.status = status;
    lot.inspectedBy = '$signatoryName · $signatoryRole';
    log('LOT_STATUS', '${lot.id} → ${status.label}');
    notifyListeners();
    return null;
  }

  EvidenceObject addEvidence(String name, String kind, {String? linkedTo, String? seed}) {
    final id = 'EVD-${(evidence.length + 1).toString().padLeft(3, '0')}';
    final obj = EvidenceObject(
      id: id,
      name: name,
      kind: kind,
      linkedTo: linkedTo,
      sha256: Sha256.hex(seed ?? '$id|$name|$kind|${DateTime.now().microsecondsSinceEpoch}'),
    );
    evidence.add(obj);
    log('EVIDENCE_STORED', '$id · $name · sha256:${obj.sha256.substring(0, 16)}…');
    notifyListeners();
    return obj;
  }

  void attachEvidenceToLot(InspectionLot lot, EvidenceObject obj) {
    lot.evidenceIds.add(obj.id);
    log('EVIDENCE_LINKED', '${obj.id} → ${lot.id}');
    notifyListeners();
  }

  ControlItem raiseControl({
    required ControlType type,
    required String title,
    required String detail,
    ControlSeverity severity = ControlSeverity.major,
    String? affectedGate,
  }) {
    final prefix = switch (type) {
      ControlType.stopWork => 'STP',
      ControlType.ncr => 'NCR',
      ControlType.rfi => 'RFI',
      ControlType.change => 'CHG',
    };
    final n = controls.where((c) => c.type == type).length + 1;
    final item = ControlItem(
      id: '$prefix-${n.toString().padLeft(3, '0')}',
      type: type,
      title: title,
      detail: detail,
      severity: severity,
      affectedGate: affectedGate,
    );
    controls.add(item);
    log('CONTROL_RAISED', '${item.id} · ${item.type.label} · ${item.severity.label}');
    if (type == ControlType.change) {
      _invalidateDownstream('Change ${item.id} raised');
    }
    notifyListeners();
    return item;
  }

  String? closeControl(ControlItem c, String note) {
    if (note.trim().isEmpty) {
      return 'Closure requires a recorded technical answer and an authorised role.';
    }
    c.open = false;
    c.closureNote = note;
    log('CONTROL_CLOSED', '${c.id} closed by $signatoryName · $signatoryRole');
    notifyListeners();
    return null;
  }

  void setFormApplicability(StatutoryForm f, Applicability value, {String reason = ''}) {
    f.applicability = value;
    f.naReason = reason;
    if (value == Applicability.notApplicable) {
      f.status = FormStatus.notApplicable;
      log('FORM_NA', '${f.id} marked N/A — $reason');
    } else if (f.status == FormStatus.notApplicable) {
      f.status = FormStatus.pending;
    }
    notifyListeners();
  }

  void setFormStatus(StatutoryForm f, FormStatus status) {
    f.status = status;
    log('FORM_STATUS', '${f.id} → ${status.label}');
    notifyListeners();
  }

  Map<String, dynamic> exportAudit() => {
    'exportedAt': DateTime.now().toIso8601String(),
    'signatory': {'name': signatoryName, 'role': signatoryRole, 'org': signatoryOrg},
    'project': project.toJson(),
    'sources': sources.map((s) => s.toJson()).toList(),
    'appointments': appointments.map((a) => a.toJson()).toList(),
    'gates': gates.map((g) => g.toJson()).toList(),
    'forms': forms.map((f) => f.toJson()).toList(),
    'lots': lots.map((l) => l.toJson()).toList(),
    'evidence': evidence.map((e) => e.toJson()).toList(),
    'controls': controls.map((c) => c.toJson()).toList(),
    'audit': audit.map((e) => e.toJson()).toList(),
    'chainIntact': verifyHashChain() == null,
  };

  String exportAuditJson() =>
      const JsonEncoder.withIndent('  ').convert(exportAudit());
}

// ---------------------------------------------------------------------------
// Seed data
// ---------------------------------------------------------------------------

const String _gA = 'A · REGULATORY SETUP';
const String _gB = 'B · DESIGN RELEASE';
const String _gC = 'C · PERMISSION';
const String _gD = 'D · CONSTRUCTION';
const String _gE = 'E · COMPLETION';
const String _gF = 'F · OCCUPANCY';

List<Gate> _buildGates() => [
  Gate(
    code: 'REG-00',
    title: 'Regulatory & Code Freeze',
    group: _gA,
    description:
    'Freeze the project legal source set before any compliance decision. Any later '
        'source-set change triggers re-review of affected approvals.',
    requiredRoles: const ['Admin', 'Compliance Manager'],
    checklist: [
      ChecklistItem('Planning / building authority identified'),
      ChecklistItem('TNCDBR base text and applicable amendments/Gazettes recorded'),
      ChecklistItem('Local authority circulars / approval conditions recorded'),
      ChecklistItem('NBC / IS source register prepared with edition / revision status'),
      ChecklistItem('Project-specific NOCs / special statutes identified'),
    ],
  ),
  Gate(
    code: 'CLS-01',
    title: 'Project Classification & Applicability',
    group: _gA,
    description:
    'Record height, use and area. Applicability decisions are released only through '
        'this signed gate — the prototype hard-codes no thresholds.',
    requiredRoles: const ['Admin', 'Compliance Manager'],
    checklist: [
      ChecklistItem('Occupancy / proposed use recorded against the controlled source set'),
      ChecklistItem('Building height, storeys and built-up area recorded'),
      ChecklistItem('High-rise determination made by a registered professional'),
      ChecklistItem('Fire NOC applicability determined'),
      ChecklistItem('Completion / occupancy route determined'),
    ],
  ),
  Gate(
    code: 'PRO-02',
    title: 'Professional Appointments & Responsibility Matrix',
    group: _gA,
    description:
    'Every statutory signature must map to a named, registered professional with a '
        'server-side project appointment.',
    requiredRoles: const ['Admin'],
    checklist: [
      ChecklistItem('Registered Architect / Engineer appointed with registration number'),
      ChecklistItem('Registered Structural Engineer appointed'),
      ChecklistItem('Registered Construction Engineer appointed'),
      ChecklistItem('Quality Auditor appointed'),
      ChecklistItem('Fire & Life Safety Consultant appointed', mandatory: false),
      ChecklistItem('MEP Lead appointed', mandatory: false),
    ],
  ),
  Gate(
    code: 'DES-03',
    title: 'Architectural & Life-Safety Design Compliance Release',
    group: _gB,
    description:
    'Release the architectural and life-safety design set against the frozen source '
        'set before any permission application.',
    requiredRoles: const ['Registered Architect / Engineer', 'Admin'],
    checklist: [
      ChecklistItem('Setbacks, coverage, FSI and parking checked against controlled rules'),
      ChecklistItem('Means of egress, travel distance and staircase provisions checked'),
      ChecklistItem('Controlled drawing revision recorded'),
      ChecklistItem('Deviations logged as Change records, not silent edits'),
    ],
  ),
  Gate(
    code: 'STR-04',
    title: 'Structural Design Basis, Form 1 & Structural Drawings',
    group: _gB,
    description:
    'Structural design basis report and structural drawings signed by the Registered '
        'Structural Engineer.',
    requiredRoles: const ['Registered Structural Engineer', 'Admin'],
    checklist: [
      ChecklistItem('Design basis report prepared with IS code references'),
      ChecklistItem('Form 1 prepared and signed by the Registered Structural Engineer'),
      ChecklistItem('Soil investigation report attached as evidence'),
      ChecklistItem('Structural drawing revision matches the controlled set'),
    ],
  ),
  Gate(
    code: 'FIR-05',
    title: 'Fire, MEP & Service Coordination',
    group: _gB,
    description:
    'Fire and MEP service coordination released before permission, including NOC '
        'routing where applicable.',
    requiredRoles: const ['Fire & Life Safety Consultant', 'MEP Lead', 'Admin'],
    checklist: [
      ChecklistItem('Fire detection, suppression and water storage provisions coordinated'),
      ChecklistItem('Fire NOC route confirmed or recorded as not applicable with reason'),
      ChecklistItem('MEP shafts, clearances and service routes coordinated'),
    ],
  ),
  Gate(
    code: 'PER-06',
    title: 'Planning Permission / Building Permit',
    group: _gC,
    description:
    'Permit number, validity and approval conditions recorded before any site work '
        'is released.',
    requiredRoles: const ['Admin', 'Compliance Manager'],
    checklist: [
      ChecklistItem('Permit number and validity recorded'),
      ChecklistItem('Sanctioned drawing set stored as evidence'),
      ChecklistItem('Approval conditions extracted into the compliance register'),
    ],
  ),
  Gate(
    code: 'COM-07',
    title: 'Commencement Control — Form 2',
    group: _gC,
    description: 'Notice for commencement of work issued to the authority before work starts.',
    requiredRoles: const ['Registered Architect / Engineer', 'Admin'],
    checklist: [
      ChecklistItem('Form 2 prepared and issued to the authority'),
      ChecklistItem('Acknowledgement / dispatch proof stored as evidence'),
      ChecklistItem('Site setting-out verified against sanctioned drawings'),
    ],
  ),
  Gate(
    code: 'PRE-08',
    title: 'Pre-Construction Execution Release',
    group: _gD,
    description:
    'Execution readiness: approved good-for-construction set, quality plan and '
        'site safety arrangements.',
    requiredRoles: const ['Registered Construction Engineer', 'Admin'],
    checklist: [
      ChecklistItem('Good-for-construction drawing revision issued to site'),
      ChecklistItem('Quality plan and inspection & test plan released'),
      ChecklistItem('Site safety and barricading arrangements verified'),
    ],
  ),
  Gate(
    code: 'FDN-09',
    title: 'Foundation Inspection Lots',
    group: _gD,
    description:
    'Each footing, pour and concealed-service inspection carries its own lot record '
        'with real evidence.',
    repeatable: true,
    requiredRoles: const ['Registered Construction Engineer', 'Quality Auditor', 'Admin'],
    checklist: [
      ChecklistItem('Every foundation lot created and accepted'),
      ChecklistItem('Reinforcement and cover checked before pour'),
      ChecklistItem('Concrete test results recorded against each pour'),
    ],
  ),
  Gate(
    code: 'PLT-10',
    title: 'Plinth Statutory Hold — Form 3 + Form 9',
    group: _gD,
    description:
    'Statutory hold at plinth level. Work above plinth stays blocked until the '
        'progress certificate is accepted.',
    requiredRoles: const ['Registered Architect / Engineer', 'Admin'],
    checklist: [
      ChecklistItem('Form 3 progress certificate prepared for plinth stage'),
      ChecklistItem('Form 9 supervision certificate prepared'),
      ChecklistItem('Plinth level verified against sanctioned drawings'),
    ],
  ),
  Gate(
    code: 'SUP-11',
    title: 'Superstructure Inspection Lots',
    group: _gD,
    description: 'Floor-by-floor inspection lots for the superstructure frame.',
    repeatable: true,
    requiredRoles: const ['Registered Construction Engineer', 'Quality Auditor', 'Admin'],
    checklist: [
      ChecklistItem('Every superstructure lot created and accepted'),
      ChecklistItem('Formwork, reinforcement and cover checked per floor'),
      ChecklistItem('Cube test results recorded against each pour'),
    ],
  ),
  Gate(
    code: 'LST-12',
    title: 'Last Storey Statutory Hold — Form 4 + Form 9',
    group: _gD,
    description: 'Statutory hold at last storey before finishes are released.',
    requiredRoles: const ['Registered Architect / Engineer', 'Admin'],
    checklist: [
      ChecklistItem('Form 4 progress certificate prepared for last storey'),
      ChecklistItem('Form 9 supervision certificate prepared'),
      ChecklistItem('Built height and storeys verified against the permit'),
    ],
  ),
  Gate(
    code: 'ARC-13',
    title: 'Envelope, Interiors, MEP & Egress Completion',
    group: _gE,
    description: 'Finishes, waterproofing and concealed-service lots through to completion.',
    repeatable: true,
    requiredRoles: const ['Registered Architect / Engineer', 'MEP Lead', 'Admin'],
    checklist: [
      ChecklistItem('Waterproofing and envelope lots accepted'),
      ChecklistItem('Egress widths, doors and signage verified as built'),
      ChecklistItem('Concealed MEP services inspected before closing'),
    ],
  ),
  Gate(
    code: 'TST-14',
    title: 'Final Testing & Commissioning',
    group: _gE,
    description: 'Fire, electrical, plumbing and lift systems tested and commissioned.',
    requiredRoles: const ['Fire & Life Safety Consultant', 'MEP Lead', 'Admin'],
    checklist: [
      ChecklistItem('Fire detection and suppression systems tested'),
      ChecklistItem('Electrical and earthing tests completed'),
      ChecklistItem('Lift and utility statutory clearances obtained'),
    ],
  ),
  Gate(
    code: 'ASB-15',
    title: 'As-Built & Completion Dossier — Forms 5–10 as Applicable',
    group: _gE,
    description:
    'Completion dossier assembled with all applicable statutory completion '
        'certificates and as-built drawings.',
    requiredRoles: const ['Registered Architect / Engineer', 'Admin'],
    checklist: [
      ChecklistItem('As-built drawing set prepared and stored'),
      ChecklistItem('Forms 5–10 prepared or recorded N/A with professional reason'),
      ChecklistItem('Structural stability certificate obtained'),
    ],
  ),
  Gate(
    code: 'OCC-16',
    title: 'Completion / Occupancy Approval',
    group: _gF,
    description:
    'Occupancy release stays disabled until the applicable completion / occupancy '
        'approval is verified.',
    requiredRoles: const ['Admin', 'Compliance Manager'],
    checklist: [
      ChecklistItem('Completion application submitted with the full dossier'),
      ChecklistItem('Authority completion / occupancy approval received and verified'),
      ChecklistItem('Approval conditions closed out'),
    ],
  ),
  Gate(
    code: 'HOV-17',
    title: 'Handover & O&M',
    group: _gF,
    description: 'Handover of the compliance record, O&M manuals and warranties.',
    requiredRoles: const ['Admin'],
    checklist: [
      ChecklistItem('O&M manuals and warranties handed over'),
      ChecklistItem('Compliance record and audit export archived'),
      ChecklistItem('Open controls closed or formally transferred'),
    ],
  ),
];

List<StatutoryForm> _buildForms() => [
  StatutoryForm(
    id: 'FORM-01',
    title: 'Form 1 — Structural Design Basis Report',
    citation: 'TNCDBR Rule 51(3) / Annexure XIV',
    gateCode: 'STR-04',
    responsibleRole: 'Registered Structural Engineer',
  ),
  StatutoryForm(
    id: 'FORM-02',
    title: 'Form 2 — Notice for Commencement of Work',
    citation: 'Annexure XIV',
    gateCode: 'COM-07',
    responsibleRole: 'Registered Architect / Engineer / applicable professional',
  ),
  StatutoryForm(
    id: 'FORM-03',
    title: 'Form 3 — Progress Certificate: Plinth Stage',
    citation: 'TNCDBR Rule 20 / Annexure XIV',
    gateCode: 'PLT-10',
    responsibleRole: 'Applicable registered professionals',
  ),
  StatutoryForm(
    id: 'FORM-04',
    title: 'Form 4 — Progress Certificate: Last Storey',
    citation: 'TNCDBR Rule 20 / Annexure XIV',
    gateCode: 'LST-12',
    responsibleRole: 'Applicable registered professionals',
  ),
  StatutoryForm(
    id: 'FORM-05',
    title: 'Form 5 — Completion Report',
    citation: 'TNCDBR Rule 20 / Annexure XIV',
    gateCode: 'ASB-15',
    responsibleRole: 'Applicant / registered professionals as prescribed',
  ),
  StatutoryForm(
    id: 'FORM-06',
    title: 'Form 6 — Building Completion Certificate by RA / RE',
    citation: 'Annexure XIV',
    gateCode: 'ASB-15',
    responsibleRole: 'Registered Architect / Engineer',
  ),
  StatutoryForm(
    id: 'FORM-07',
    title: 'Form 7 — Building Completion Certificate by Registered Construction Engineer',
    citation: 'Annexure XIV',
    gateCode: 'ASB-15',
    responsibleRole: 'Registered Construction Engineer',
  ),
  StatutoryForm(
    id: 'FORM-08',
    title: 'Form 8 — Building Completion Certificate by Registered Structural Engineer',
    citation: 'Annexure XIV',
    gateCode: 'ASB-15',
    responsibleRole: 'Registered Structural Engineer',
  ),
  StatutoryForm(
    id: 'FORM-09',
    title: 'Form 9 — Supervision Certificate',
    citation: 'Annexure XIV',
    gateCode: 'PLT-10',
    responsibleRole: 'Registered professional supervising the work',
  ),
  StatutoryForm(
    id: 'FORM-10',
    title: 'Form 10 — Structural Stability Certificate',
    citation: 'Annexure XIV',
    gateCode: 'ASB-15',
    responsibleRole: 'Registered Structural Engineer',
  ),
  StatutoryForm(
    id: 'FORM-11',
    title: 'Fire & Life Safety Compliance Certificate / NOC',
    citation: 'Project-specific — applicability to be determined',
    gateCode: 'TST-14',
    responsibleRole: 'Fire & Life Safety Consultant',
    applicability: Applicability.pending,
  ),
  StatutoryForm(
    id: 'FORM-12',
    title: 'Lift / Electrical / Utility Statutory Clearances',
    citation: 'Project-specific — applicability to be determined',
    gateCode: 'OCC-16',
    responsibleRole: 'MEP Lead',
    applicability: Applicability.pending,
  ),
];