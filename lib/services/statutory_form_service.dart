import 'package:dio/dio.dart';
import 'package:civil_mind_pro/widgets/api_client.dart';
import 'package:civil_mind_pro/widgets/api_configuration.dart'; // adjust if needed

class StatutoryFormService {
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

  // 86
  Future<Map<String, dynamic>> init(String org, String project) =>
      _run(() => _dio.post(ApiConfig.statutoryFormsInit(org, project)));

  // 87
  Future<Map<String, dynamic>> fetchForms(String org, String project, {String? gateId}) =>
      _run(() => _dio.get(
        ApiConfig.statutoryForms(org, project),
        queryParameters: {if (gateId != null && gateId.isNotEmpty) 'gateId': gateId},
      ));

  // 88
  Future<Map<String, dynamic>> fetchForm(String org, String project, String id) =>
      _run(() => _dio.get(ApiConfig.statutoryForm(org, project, id)));

  // 89
  Future<Map<String, dynamic>> updateForm(
      String org, String project, String id, Map<String, dynamic> body) =>
      _run(() => _dio.patch(ApiConfig.statutoryForm(org, project, id), data: body));

  // 90
  Future<Map<String, dynamic>> signForm(
      String org, String project, String id, Map<String, dynamic> body) =>
      _run(() => _dio.patch(ApiConfig.statutoryFormSign(org, project, id), data: body));
  // 90A — multipart, field name 'file' (same as endpoint 64)
  Future<Map<String, dynamic>> uploadProofs(
      String org, String project, String id,
      {required String filePath, required String fileName}) async {
    final form = FormData.fromMap({
      'files': await MultipartFile.fromFile(filePath, filename: fileName),
    });
    return _run(() => _dio.put(ApiConfig.statutoryFormProofs(org, project, id), data: form));
  }
}