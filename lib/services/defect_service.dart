import 'package:dio/dio.dart';
import 'package:civil_mind_pro/widgets/api_client.dart';
import 'package:civil_mind_pro/widgets/api_configuration.dart'; // adjust if needed

class DefectService {
  Dio get _dio => ApiClient.instance.dio;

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

  static final _uploadOptions =
  Options(sendTimeout: const Duration(minutes: 3), receiveTimeout: const Duration(minutes: 3));

  Future<FormData> _form(Map<String, dynamic> fields, List<({String path, String name})> files) async {
    final form = FormData();
    fields.forEach((k, v) => form.fields.add(MapEntry(k, v)));
    for (final f in files) {
      form.files.add(MapEntry('files', await MultipartFile.fromFile(f.path, filename: f.name)));
    }
    return form;
  }

  // 92
  Future<Map<String, dynamic>> fetchDefects(String org, String project, {String? status, String? severity}) =>
      _run(() => _dio.get(ApiConfig.defects(org, project), queryParameters: {
        if (status != null) 'status': status,
        if (severity != null) 'severity': severity,
      }));

  // 93
  Future<Map<String, dynamic>> fetchDeleted(String org, String project) =>
      _run(() => _dio.get(ApiConfig.defectsDeleted(org, project)));

  // 94
  Future<Map<String, dynamic>> fetchDefect(String org, String project, String id) =>
      _run(() => _dio.get(ApiConfig.defect(org, project, id)));

  // 91 (multipart)
  Future<Map<String, dynamic>> create(String org, String project, Map<String, dynamic> fields,
      List<({String path, String name})> files) async {
    final form = await _form(fields, files);
    return _run(() => _dio.post(ApiConfig.defects(org, project), data: form, options: _uploadOptions));
  }

  // 95
  Future<Map<String, dynamic>> updateDetails(String org, String project, String id, Map<String, dynamic> body) =>
      _run(() => _dio.patch(ApiConfig.defectDetails(org, project, id), data: body));

  // 96
  Future<Map<String, dynamic>> updateStatus(String org, String project, String id, String status) =>
      _run(() => _dio.patch(ApiConfig.defectStatus(org, project, id), data: {'status': status}));

  // 97 (multipart)
  Future<Map<String, dynamic>> addMedia(String org, String project, String id, String stage,
      List<({String path, String name})> files) async {
    final form = await _form({'mediaStage': stage}, files);
    return _run(() => _dio.patch(ApiConfig.defectMedia(org, project, id), data: form, options: _uploadOptions));
  }

  // 98
  Future<Map<String, dynamic>> softDelete(String org, String project, String id) =>
      _run(() => _dio.delete(ApiConfig.defect(org, project, id)));

  // 99
  Future<Map<String, dynamic>> recover(String org, String project, String id) =>
      _run(() => _dio.patch(ApiConfig.defectRecover(org, project, id)));

  // 100
  Future<Map<String, dynamic>> hardDelete(String org, String project, String id) =>
      _run(() => _dio.delete(ApiConfig.defectHardDelete(org, project, id)));
}