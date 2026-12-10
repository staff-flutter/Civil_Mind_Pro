enum ProjectType { residential, commercial, industrial, institutional }

enum ProjectStatus { draft, inProgress, completed }

enum BoqStatus { draft, pendingApproval, approved }

extension ProjectTypeLabel on ProjectType {
  String get label => switch (this) {
    ProjectType.residential => 'Residential',
    ProjectType.commercial => 'Commercial',
    ProjectType.industrial => 'Industrial',
    ProjectType.institutional => 'Institutional',
  };
}

extension ProjectStatusLabel on ProjectStatus {
  String get label => switch (this) {
    ProjectStatus.draft => 'Draft',
    ProjectStatus.inProgress => 'In progress',
    ProjectStatus.completed => 'Completed',
  };
}

extension BoqStatusLabel on BoqStatus {
  String get label => switch (this) {
    BoqStatus.draft => 'Draft',
    BoqStatus.pendingApproval => 'Pending approval',
    BoqStatus.approved => 'Approved',
  };
}

class Project {
  final String id;
  final String projectCode;
  final String clientName;
  final String siteAddress;
  final double builtUpAreaSqft;
  final int floors;
  final ProjectType projectType;
  final ProjectStatus status;
  final DateTime createdAt;

  Project({
    required this.id,
    required this.projectCode,
    required this.clientName,
    required this.siteAddress,
    required this.builtUpAreaSqft,
    required this.floors,
    required this.projectType,
    required this.status,
    required this.createdAt,
  });
}

/// One of the 19 BOQ categories a user can select in Step 1, plus the
/// dimension inputs the formula engine needs for that category in Step 2.
class BoqCategoryDef {
  final String key;
  final String label;
  final String moduleGroup; // Substructure / Superstructure / Finishes / MEP
  final List<DimensionField> fields;

  const BoqCategoryDef({
    required this.key,
    required this.label,
    required this.moduleGroup,
    required this.fields,
  });
}

class DimensionField {
  final String key;
  final String label;
  final String unit;

  const DimensionField(this.key, this.label, this.unit);
}

class LineItem {
  final String description;
  final String isCodeRef;
  final String unit;
  final double quantity;
  final double rateINR;
  double get amountINR => quantity * rateINR;

  LineItem({
    required this.description,
    required this.isCodeRef,
    required this.unit,
    required this.quantity,
    required this.rateINR,
  });
}

class BoqSection {
  final String category;
  final List<LineItem> lineItems;
  final List<String> warnings;

  BoqSection({
    required this.category,
    required this.lineItems,
    this.warnings = const [],
  });

  double get subtotalINR =>
      lineItems.fold(0, (sum, item) => sum + item.amountINR);
}

class Boq {
  final String id;
  final String boqCode;
  final int version;
  BoqStatus status;
  final List<BoqSection> sections;
  final DateTime generatedAt;
  String? approvedBy;

  Boq({
    required this.id,
    required this.boqCode,
    required this.version,
    required this.status,
    required this.sections,
    required this.generatedAt,
    this.approvedBy,
  });

  double get totalCostINR =>
      sections.fold(0, (sum, s) => sum + s.subtotalINR);
}

class MaterialRate {
  final String materialCode;
  final String materialName;
  final String unit;
  double rateINR;
  DateTime lastUpdated;
  String source;

  MaterialRate({
    required this.materialCode,
    required this.materialName,
    required this.unit,
    required this.rateINR,
    required this.lastUpdated,
    required this.source,
  });
}
