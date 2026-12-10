import 'package:flutter/material.dart';

String? _str(dynamic v) => v == null ? null : v.toString();

enum DefectStatus { open, inProgress, rectified, closed }

extension DefectStatusX on DefectStatus {
  String get api => switch (this) {
    DefectStatus.open => 'open',
    DefectStatus.inProgress => 'inprogress',
    DefectStatus.rectified => 'rectified',
    DefectStatus.closed => 'closed',
  };

  String get label => switch (this) {
    DefectStatus.open => 'Open',
    DefectStatus.inProgress => 'In progress',
    DefectStatus.rectified => 'Rectified',
    DefectStatus.closed => 'Closed',
  };

  Color get color => switch (this) {
    DefectStatus.open => const Color(0xFFC0432B),
    DefectStatus.inProgress => const Color(0xFFD98A1F),
    DefectStatus.rectified => const Color(0xFF2F6FED),
    DefectStatus.closed => const Color(0xFF2E9E6B),
  };

  String get actionLabel => switch (this) {
    DefectStatus.open => 'Start work',
    DefectStatus.inProgress => 'Mark rectified',
    DefectStatus.rectified => 'Close defect',
    DefectStatus.closed => 'Reopen',
  };

  DefectStatus get next => switch (this) {
    DefectStatus.open => DefectStatus.inProgress,
    DefectStatus.inProgress => DefectStatus.rectified,
    DefectStatus.rectified => DefectStatus.closed,
    DefectStatus.closed => DefectStatus.open,
  };

  static DefectStatus parse(String? s) => switch (s) {
    'inprogress' => DefectStatus.inProgress,
    'rectified' => DefectStatus.rectified,
    'closed' => DefectStatus.closed,
    _ => DefectStatus.open,
  };
}
class AssignedUser {
  final String? userId;
  final String name;

  AssignedUser({
    this.userId,
    required this.name,
  });

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'name': name,
  };

  factory AssignedUser.fromJson(Map<String, dynamic> json) => AssignedUser(
    userId: json['userId'],
    name: json['name'] ?? '',
  );
}
class DefectProof {
  final String id;
  final String type; // image | video | pdf | other
  final String? url;
  final String? originalName;
  DefectProof({required this.id, required this.type, this.url, this.originalName});

  bool get isImage => type == 'image' && (url ?? '').isNotEmpty;

  factory DefectProof.fromJson(Map<String, dynamic> j) => DefectProof(
    id: (j['_id'] ?? j['id'] ?? '').toString(),
    type: (j['type'] ?? 'other').toString(),
    url: _str(j['url']),
    originalName: _str(j['originalName']),
  );
}

class DefectHistoryEntry {
  final DateTime? date;
  final String action;
  final String by;
  final String color; // red | amber | purple | green
  DefectHistoryEntry({this.date, required this.action, required this.by, required this.color});

  factory DefectHistoryEntry.fromJson(Map<String, dynamic> j) {
    final by = j['by'];
    return DefectHistoryEntry(
      date: DateTime.tryParse((j['date'] ?? '').toString()),
      action: (j['action'] ?? '').toString(),
      by: by is Map ? (by['actorName'] ?? '').toString() : '',
      color: (j['color'] ?? 'amber').toString(),
    );
  }
}

class DefectRecord {
  final String id;
  final String? defectNo;
  final String stage;
  final String location;
  final String description;
  final String govtCode;
  final String severity; // Critical | Major | Minor
  final DefectStatus status;
  final AssignedUser assignedTo; // Updated to use AssignedUser object
  final DateTime? dueDate;
  final DateTime? raisedOn;
  final DateTime? closedOn;
  final List<DefectProof> before;
  final List<DefectProof> after;
  final List<DefectHistoryEntry> history;

  DefectRecord({
    required this.id,
    this.defectNo,
    this.stage = '',
    this.location = '',
    this.description = '',
    this.govtCode = '',
    required this.severity,
    required this.status,
    required this.assignedTo,
    this.dueDate,
    this.raisedOn,
    this.closedOn,
    this.before = const [],
    this.after = const [],
    this.history = const [],
  });

  String get displayId =>
      defectNo ?? 'DEF-${id.length > 6 ? id.substring(id.length - 6).toUpperCase() : id}';

  int get photoCount => before.length + after.length;

  Color get severityColor => switch (severity) {
    'Critical' => const Color(0xFFC0432B),
    'Major' => const Color(0xFFD98A1F),
    _ => const Color(0xFF1F8A8A),
  };

  Map<String, dynamic> toJson() => {
    'stage': stage,
    'location': location,
    'description': description,
    'govtCode': govtCode,
    'severity': severity,
    'status': status.api,
    'assignedTo': assignedTo.toJson(), // Sends as {userId, name} object
    'dueDate': dueDate?.toIso8601String(),
  };

  factory DefectRecord.fromJson(Map<String, dynamic> j) {
    List<DefectProof> proofs(dynamic v) => v is List
        ? v.whereType<Map>().map((m) => DefectProof.fromJson(Map<String, dynamic>.from(m))).toList()
        : <DefectProof>[];

    final media = j['media'] is Map ? Map<String, dynamic>.from(j['media'] as Map) : <String, dynamic>{};

    // Safely parse assignedTo whether it comes back as a Map or fallback string
    AssignedUser parsedAssignedTo;
    final rawAssigned = j['assignedTo'];
    if (rawAssigned is Map) {
      parsedAssignedTo = AssignedUser.fromJson(Map<String, dynamic>.from(rawAssigned));
    } else {
      parsedAssignedTo = AssignedUser(name: _str(rawAssigned) ?? '');
    }

    return DefectRecord(
      id: (j['_id'] ?? j['id'] ?? '').toString(),
      defectNo: _str(j['defectNo']),
      stage: (j['stage'] ?? '').toString(),
      location: (j['location'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      govtCode: (j['govtCode'] ?? '').toString(),
      severity: (j['severity'] ?? 'Minor').toString(),
      status: DefectStatusX.parse(_str(j['status'])),
      assignedTo: parsedAssignedTo,
      dueDate: DateTime.tryParse((j['dueDate'] ?? '').toString()),
      raisedOn: DateTime.tryParse((j['raisedOn'] ?? '').toString()),
      closedOn: DateTime.tryParse((j['closedOn'] ?? '').toString()),
      before: proofs(media['before']),
      after: proofs(media['after']),
      history: (j['history'] is List)
          ? (j['history'] as List)
          .whereType<Map>()
          .map((m) => DefectHistoryEntry.fromJson(Map<String, dynamic>.from(m)))
          .toList()
          : [],
    );
  }
}