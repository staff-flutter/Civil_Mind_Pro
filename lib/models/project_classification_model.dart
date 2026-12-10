String? _str(dynamic v) => v == null ? null : v.toString();
DateTime? _date(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());

class ProjectClassification {
  final String? id;
  final String? userId;
  final String? occupancyType;
  final double? buildingHeight;
  final int? numberOfStoreys;
  final int? dwellingUnits;
  final double? builtUpArea;
  final String? permitNumber;
  final DateTime? permitValidTo;
  final String? controlledDrawingRevision;
  final String highRiseDetermination; // PENDING | YES | NO
  final String fireNocApplicability;  // PENDING | REQUIRED | NA
  final String completionRoute;       // PENDING | COMPLETION | OCCUPANCY | PROFESSIONAL_DETERMINATION

  ProjectClassification({
    this.id,
    this.userId,
    this.occupancyType,
    this.buildingHeight,
    this.numberOfStoreys,
    this.dwellingUnits,
    this.builtUpArea,
    this.permitNumber,
    this.permitValidTo,
    this.controlledDrawingRevision,
    this.highRiseDetermination = 'PENDING',
    this.fireNocApplicability = 'PENDING',
    this.completionRoute = 'PENDING',
  });

  factory ProjectClassification.fromJson(Map<String, dynamic> j) => ProjectClassification(
    id: _str(j['_id'] ?? j['id']),
    occupancyType: _str(j['occupancyType']),
    buildingHeight: (j['buildingHeight'] as num?)?.toDouble(),
    numberOfStoreys: (j['numberOfStoreys'] as num?)?.toInt(),
    dwellingUnits: (j['dwellingUnits'] as num?)?.toInt(),
    builtUpArea: (j['builtUpArea'] as num?)?.toDouble(),
    permitNumber: _str(j['permitNumber']),
    permitValidTo: _date(j['permitValidTo']),
    controlledDrawingRevision: _str(j['controlledDrawingRevision']),
    highRiseDetermination: _str(j['highRiseDetermination']) ?? 'PENDING',
    fireNocApplicability: _str(j['fireNocApplicability']) ?? 'PENDING',
    completionRoute: _str(j['completionRoute']) ?? 'PENDING',
    userId: () {
      final v = j['userId'];
      if (v == null) return null;
      if (v is Map) return (v['_id'] ?? v['id'])?.toString();
      return v.toString();
    }(),
  );
}

class ProjectAppointment {
  final String id;
  final String role;
  final String name;
  final String? registrationNumber;
  final bool isValid;
  final DateTime? validFrom;
  final DateTime? validTo;
  final String? scopeNotes;
  final DateTime? verifiedAt;

  ProjectAppointment({
    required this.id,
    required this.role,
    required this.name,
    this.registrationNumber,
    this.isValid = false,
    this.validFrom,
    this.validTo,
    this.scopeNotes,
    this.verifiedAt,
  });

  bool get verified => verifiedAt != null;

  factory ProjectAppointment.fromJson(Map<String, dynamic> j) => ProjectAppointment(
    id: (j['_id'] ?? j['id'] ?? '').toString(),
    role: (j['role'] ?? '').toString(),
    name: (j['name'] ?? '').toString(),
    registrationNumber: _str(j['registrationNumber']),
    isValid: j['isValid'] == true,
    validFrom: _date(j['validFrom']),
    validTo: _date(j['validTo']),
    scopeNotes: _str(j['scopeNotes']),
    verifiedAt: _date(j['verifiedAt']),
  );
}