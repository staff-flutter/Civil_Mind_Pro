String? _str(dynamic v) => v == null ? null : v.toString();

String? _idOf(dynamic v) {
  if (v == null) return null;
  if (v is Map) return (v['_id'] ?? v['id'])?.toString();
  return v.toString();
}

class EvidenceRecord {
  final String id;
  final String? proofType; // image | pdf | video | other
  final String? proofKey;
  final String? proofUrl;
  final String? originalName;
  final String sha256;
  final String? uploadedBy;
  final String uploadedByRole;
  final String contextKind; // gate | lot | control | form | general
  final String? contextRefId;
  final DateTime? createdAt;

  EvidenceRecord({
    required this.id,
    this.proofType,
    this.proofKey,
    this.proofUrl,
    this.originalName,
    required this.sha256,
    this.uploadedBy,
    required this.uploadedByRole,
    required this.contextKind,
    this.contextRefId,
    this.createdAt,
  });

  bool get isImage => proofType == 'image' && (proofUrl ?? '').isNotEmpty;

  factory EvidenceRecord.fromJson(Map<String, dynamic> j) {
    final proof = j['proof'] is Map ? Map<String, dynamic>.from(j['proof'] as Map) : <String, dynamic>{};
    final ctx = j['context'] is Map ? Map<String, dynamic>.from(j['context'] as Map) : <String, dynamic>{};
    return EvidenceRecord(
      id: (j['_id'] ?? j['id'] ?? '').toString(),
      proofType: _str(proof['type']),
      proofKey: _str(proof['key']),
      proofUrl: _str(proof['url']),
      originalName: _str(proof['originalName']),
      sha256: (j['sha256'] ?? '').toString(),
      uploadedBy: _idOf(j['uploadedBy']),
      uploadedByRole: (j['uploadedByRole'] ?? '').toString(),
      contextKind: (ctx['kind'] ?? 'general').toString(),
      contextRefId: _idOf(ctx['refId']),
      createdAt: DateTime.tryParse((j['createdAt'] ?? '').toString()),
    );
  }
}