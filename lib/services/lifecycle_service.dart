import 'package:dio/dio.dart';
import 'package:civil_mind_pro/widgets/api_client.dart';
import 'package:civil_mind_pro/widgets/api_configuration.dart'; // adjust if needed

class LifecycleService {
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

  // 67
  Future<Map<String, dynamic>> init(String org, String project) =>
      _run(() => _dio.post(ApiConfig.lifeCycleInit(org, project)));

  // 68
  Future<Map<String, dynamic>> fetchGates(String org, String project) =>
      _run(() => _dio.get(ApiConfig.lifeCycleGates(org, project)));

  // 69
  Future<Map<String, dynamic>> fetchGate(String org, String project, String gate) =>
      _run(() => _dio.get(ApiConfig.lifeCycleGate(org, project, gate)));

  // 70
  Future<Map<String, dynamic>> updateGate(
      String org, String project, String gate, Map<String, dynamic> body) =>
      _run(() => _dio.patch(ApiConfig.lifeCycleGate(org, project, gate), data: body));

  // 71
  Future<Map<String, dynamic>> lockGate(
      String org, String project, String gate, Map<String, dynamic> body) =>
      _run(() => _dio.patch(ApiConfig.lifeCycleGateLock(org, project, gate), data: body));
}