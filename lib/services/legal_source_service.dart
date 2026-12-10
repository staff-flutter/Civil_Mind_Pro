import 'package:dio/dio.dart';
import 'package:civil_mind_pro/widgets/api_client.dart';
import 'package:civil_mind_pro/widgets/api_configuration.dart'; // adjust if needed

class LegalSourceService {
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

  // 82
  Future<Map<String, dynamic>> fetchSources(String org, String project) =>
      _run(() => _dio.get(ApiConfig.legalSources(org, project)));

  // 83
  Future<Map<String, dynamic>> fetchSource(String org, String project, String id) =>
      _run(() => _dio.get(ApiConfig.legalSource(org, project, id)));

  // 81
  Future<Map<String, dynamic>> createSource(String org, String project, Map<String, dynamic> body) =>
      _run(() => _dio.post(ApiConfig.legalSources(org, project), data: body));

  // 84
  Future<Map<String, dynamic>> updateSource(
      String org, String project, String id, Map<String, dynamic> body) =>
      _run(() => _dio.patch(ApiConfig.legalSource(org, project, id), data: body));

  // 85
  Future<Map<String, dynamic>> verifySource(String org, String project, String id) =>
      _run(() => _dio.patch(ApiConfig.legalSourceVerify(org, project, id)));
}