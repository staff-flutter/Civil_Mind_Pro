/// Core data model for the BOQ (Bill of Quantities) feature.
///
/// NOTE: `ProjectRef` below is a small stand-in for your real Project
/// model. Once you share your actual `Project` class, replace
/// `ProjectRef` with it (or add a `.toRef()` adapter) — nothing else
/// in this file needs to change since the rest of the BOQ code only
/// depends on `id`, `code`, `name`, and `areaSqft`.
class ProjectRef {
  final String id;
  final String code; // e.g. "VL-2025-005"
  final String name; // e.g. "scsc" / "Sharma Residence"
  final double areaSqft;

  const ProjectRef({
    required this.id,
    required this.code,
    required this.name,
    required this.areaSqft,
  });

  String get label => '$code — $name (${areaSqft.toStringAsFixed(0)} sqft)';

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'areaSqft': areaSqft,
  };

  factory ProjectRef.fromJson(Map<String, dynamic> json) => ProjectRef(
    id: json['id'] as String,
    code: json['code'] as String,
    name: json['name'] as String,
    areaSqft: (json['areaSqft'] as num).toDouble(),
  );
}

enum BoqPriority { p1, p2 }

enum BoqFieldType { number, dropdown }

/// One selectable option inside a dropdown field. `factor` carries
/// whatever numeric or symbolic data the calculator needs (a
/// thickness in metres, a mix ratio, a rate per unit, etc.) — its
/// meaning is defined by the calculator function for that category.
class BoqOption {
  final String label;
  final dynamic factor;
  const BoqOption(this.label, this.factor);
}

class BoqFieldSpec {
  final String key;
  final String label;
  final String? unit;
  final BoqFieldType type;
  final List<BoqOption>? options;
  final dynamic defaultValue;

  const BoqFieldSpec({
    required this.key,
    required this.label,
    required this.type,
    this.unit,
    this.options,
    this.defaultValue,
  });
}

class BoqCategoryDef {
  final String id;
  final String name;
  final String isCode;
  final BoqPriority priority;
  final List<BoqFieldSpec> fields;

  const BoqCategoryDef({
    required this.id,
    required this.name,
    required this.isCode,
    required this.priority,
    required this.fields,
  });
}

class BoqLineItem {
  final String description;
  final String unit;
  final double? qty; // null when the row has no meaningful quantity
  final double? rate; // null when there's no unit rate (e.g. lump items)
  final double amount;
  final String isRef;

  const BoqLineItem({
    required this.description,
    required this.unit,
    required this.qty,
    required this.rate,
    required this.amount,
    this.isRef = '-',
  });

  Map<String, dynamic> toJson() => {
    'description': description,
    'unit': unit,
    'qty': qty,
    'rate': rate,
    'amount': amount,
    'isRef': isRef,
  };

  factory BoqLineItem.fromJson(Map<String, dynamic> json) => BoqLineItem(
    description: json['description'] as String,
    unit: json['unit'] as String,
    qty: (json['qty'] as num?)?.toDouble(),
    rate: (json['rate'] as num?)?.toDouble(),
    amount: (json['amount'] as num).toDouble(),
    isRef: json['isRef'] as String? ?? '-',
  );
}

class BoqCategoryResult {
  final String categoryId;
  final String categoryName;
  final String isCode;
  final List<BoqLineItem> items;

  const BoqCategoryResult({
    required this.categoryId,
    required this.categoryName,
    required this.isCode,
    required this.items,
  });

  double get subtotal => items.fold(0.0, (sum, i) => sum + i.amount);

  Map<String, dynamic> toJson() => {
    'categoryId': categoryId,
    'categoryName': categoryName,
    'isCode': isCode,
    'items': items.map((i) => i.toJson()).toList(),
  };

  factory BoqCategoryResult.fromJson(Map<String, dynamic> json) => BoqCategoryResult(
    categoryId: json['categoryId'] as String,
    categoryName: json['categoryName'] as String,
    isCode: json['isCode'] as String,
    items: (json['items'] as List)
        .map((i) => BoqLineItem.fromJson(i as Map<String, dynamic>))
        .toList(),
  );
}

enum BoqStatus { draft, approved }

class BoqDraft {
  final String id;
  final ProjectRef project;
  final String version; // e.g. "v1 — New" or "v1 — Draft"
  final List<String> selectedCategoryIds;
  final Map<String, Map<String, dynamic>> dimensionValues; // categoryId -> field key -> value
  List<BoqCategoryResult> results;
  BoqStatus status;
  final DateTime generatedDate;

  BoqDraft({
    required this.id,
    required this.project,
    required this.version,
    required this.selectedCategoryIds,
    required this.dimensionValues,
    required this.results,
    this.status = BoqStatus.draft,
    required this.generatedDate,
  });

  double get grandTotal => results.fold(0.0, (sum, r) => sum + r.subtotal);

  Map<String, dynamic> toJson() => {
    'id': id,
    'project': project.toJson(),
    'version': version,
    'selectedCategoryIds': selectedCategoryIds,
    'dimensionValues': dimensionValues,
    'results': results.map((r) => r.toJson()).toList(),
    'status': status.name,
    'generatedDate': generatedDate.toIso8601String(),
  };

  factory BoqDraft.fromJson(Map<String, dynamic> json) => BoqDraft(
    id: json['id'] as String,
    project: ProjectRef.fromJson(json['project'] as Map<String, dynamic>),
    version: json['version'] as String,
    selectedCategoryIds: List<String>.from(json['selectedCategoryIds'] as List),
    dimensionValues: (json['dimensionValues'] as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)),
    ),
    results: (json['results'] as List)
        .map((r) => BoqCategoryResult.fromJson(r as Map<String, dynamic>))
        .toList(),
    status: BoqStatus.values.firstWhere((s) => s.name == json['status'], orElse: () => BoqStatus.draft),
    generatedDate: DateTime.parse(json['generatedDate'] as String),
  );
}
