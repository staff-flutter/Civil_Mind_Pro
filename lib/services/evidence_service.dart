import 'package:dio/dio.dart';
import 'package:civil_mind_pro/widgets/api_client.dart';
import 'package:civil_mind_pro/widgets/api_configuration.dart';

class EvidenceService {
  Dio get _dio => ApiClient.instance.dio;

  // validateStatus is < 500, so 4xx responses don't throw; convert them here.
  Map<String, dynamic> _unwrap(Response res) {
    final body = res.data;
    final code = res.statusCode ?? 0;
    final map = body is Map<String, dynamic> ? body : <String, dynamic>{};
    if (code >= 400 || map['ok'] == false) {
      throw ApiException((map['message'] ?? 'Request failed ($code)').toString(), statusCode: code);
    }
    return map;
  }

  Future<Map<String, dynamic>> _run(Future<Response> Function() call) async {
    try {
      return _unwrap(await call());
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // 65 GET
  Future<Map<String, dynamic>> fetchEvidence(String orgId, String projectId) =>
      _run(() => _dio.get(ApiConfig.evidences(orgId, projectId)));

  // 66 GET
  Future<Map<String, dynamic>> fetchEvidenceById(String orgId, String projectId, String evidenceId) =>
      _run(() => _dio.get(ApiConfig.evidence(orgId, projectId, evidenceId)));

  // 64 POST (multipart: file, contextKind?, contextRefId?)
  Future<Map<String, dynamic>> uploadEvidence(
      String orgId,
      String projectId, {
        required String filePath,
        required String fileName,
        String? contextKind,
        String? contextRefId,
      }) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
      if (contextKind != null && contextKind.isNotEmpty) 'contextKind': contextKind,
      if (contextRefId != null && contextRefId.isNotEmpty) 'contextRefId': contextRefId,
    });
    return _run(() => _dio.post(
      ApiConfig.evidences(orgId, projectId),
      data: form,
      options: Options(sendTimeout: const Duration(minutes: 2), receiveTimeout: const Duration(minutes: 2)),
    ));
  }

  // 66A POST (multipart: files[], contextKind, contextRefId?)
  Future<Map<String, dynamic>> uploadEvidenceBulk(
      String orgId,
      String projectId, {
        required List<({String path, String name})> files,
        String contextKind = 'general',
        String? contextRefId,
      }) async {
    final form = FormData();
    for (final f in files) {
      form.files.add(MapEntry('files', await MultipartFile.fromFile(f.path, filename: f.name)));
    }
    form.fields.add(MapEntry('contextKind', contextKind));
    if (contextRefId != null && contextRefId.isNotEmpty) {
      form.fields.add(MapEntry('contextRefId', contextRefId));
    }
    return _run(() => _dio.post(
      ApiConfig.evidencesBulk(orgId, projectId),
      data: form,
      // Several files can take longer than a single upload.
      options: Options(sendTimeout: const Duration(minutes: 5), receiveTimeout: const Duration(minutes: 5)),
    ));
  }
}