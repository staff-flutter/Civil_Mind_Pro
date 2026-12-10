/// Full backend project record (endpoints 15, 18, 19). Deliberately a
/// separate class from the local `Project` in models.dart — that one is
/// a lightweight BOQ-flow draft with a different shape; this one
/// mirrors the actual Mongoose schema. Field names are best guesses
/// from the schema/doc — confirm against a real response.
class ProjectRecord {
  final String id;
  String organizationId;
  String projectName;
  String? projectCode;
  String projectType;
  String clientName;
  String siteAddress;
  double builtUpArea;
  int numberOfFloors;
  String basement; // "no" | "yes" | "stilt"
  double? plotArea;
  String? plotDimensions;
  String? facingDirection;
  DateTime? startDate;
  DateTime? plannedCompletion;
  String status; // "Planning" | "Active" | "On Hold" | "Completed"
  String? currentStage;
  String? siteEngineerId;
  String? mainContractor;
  String? contractorMobile;
  String? clientMobile;
  bool isActive;

  ProjectRecord({
    required this.id,
    required this.organizationId,
    required this.projectName,
    this.projectCode,
    required this.projectType,
    required this.clientName,
    required this.siteAddress,
    required this.builtUpArea,
    required this.numberOfFloors,
    this.basement = 'no',
    this.plotArea,
    this.plotDimensions,
    this.facingDirection,
    this.startDate,
    this.plannedCompletion,
    this.status = 'Planning',
    this.currentStage,
    this.siteEngineerId,
    this.mainContractor,
    this.contractorMobile,
    this.clientMobile,
    this.isActive = true,
  });

  factory ProjectRecord.fromJson(Map<String, dynamic> json) => ProjectRecord(
    id: (json['_id'] ?? json['id'] ?? '').toString(),
    organizationId: (json['organizationId'] ?? '').toString(),
    projectName: (json['projectName'] ?? '').toString(),
    projectCode: json['projectCode']?.toString(),
    projectType: (json['projectType'] ?? '').toString(),
    clientName: (json['clientName'] ?? '').toString(),
    siteAddress: (json['siteAddress'] ?? '').toString(),
    builtUpArea: (json['builtUpArea'] is num) ? (json['builtUpArea'] as num).toDouble() : 0,
    numberOfFloors: (json['numberOfFloors'] is num) ? (json['numberOfFloors'] as num).toInt() : 0,
    basement: (json['basement'] ?? 'no').toString(),
    plotArea: (json['plotArea'] is num) ? (json['plotArea'] as num).toDouble() : null,
    plotDimensions: json['plotDimensions']?.toString(),
    facingDirection: json['facingDirection']?.toString(),
    startDate: json['startDate'] != null ? DateTime.tryParse(json['startDate'].toString()) : null,
    plannedCompletion: json['plannedCompletion'] != null
        ? DateTime.tryParse(json['plannedCompletion'].toString())
        : null,
    status: (json['status'] ?? 'Planning').toString(),
    currentStage: json['currentStage']?.toString(),
    siteEngineerId: json['siteEngineerId']?.toString(),
    mainContractor: json['mainContractor']?.toString(),
    contractorMobile: json['contractorMobile']?.toString(),
    clientMobile: json['clientMobile']?.toString(),
    isActive: json['isActive'] ?? true,
  );
}

/// Lightweight entry from the dropdown endpoint (17) — the doc doesn't
/// specify its exact shape, so this is a guess: probably just enough
/// to populate a picker (id + display name).
class ProjectDropdownItem {
  final String id;
  final String name;
  ProjectDropdownItem({required this.id, required this.name});

  factory ProjectDropdownItem.fromJson(Map<String, dynamic> json) => ProjectDropdownItem(
    id: (json['_id'] ?? json['id'] ?? '').toString(),
    name: (json['projectName'] ?? json['name'] ?? '').toString(),
  );
}