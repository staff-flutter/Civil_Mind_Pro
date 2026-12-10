import 'package:dio/dio.dart';
import 'package:civil_mind_pro/widgets/api_client.dart';
import 'package:civil_mind_pro/widgets/api_configuration.dart'; // adjust if needed

class ControlService {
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

  // 78
  Future<Map<String, dynamic>> fetchControls(String org, String project, {String? status}) =>
      _run(() => _dio.get(
        ApiConfig.controls(org, project),
        queryParameters: {if (status != null && status.isNotEmpty) 'status': status},
      ));
  // 78A
  Future<Map<String, dynamic>> fetchControlsPaged(
      String org,
      String project, {
        String? status,
        String? type,
        String? gateId,
        String? search,
        int page = 1,
        int limit = 20,
      }) =>
      _run(() => _dio.get(
        ApiConfig.controlsPaginated(org, project),
        queryParameters: {
          if (status != null && status.isNotEmpty) 'status': status,
          if (type != null && type.isNotEmpty) 'type': type,
          if (gateId != null && gateId.isNotEmpty) 'gateId': gateId,
          if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
          'page': page,
          'limit': limit,
        },
      ));
  // 79
  Future<Map<String, dynamic>> fetchControl(String org, String project, String id) =>
      _run(() => _dio.get(ApiConfig.control(org, project, id)));

  // 77
  Future<Map<String, dynamic>> raise(String org, String project, Map<String, dynamic> body) =>
      _run(() => _dio.post(ApiConfig.controls(org, project), data: body));

  // 80
  Future<Map<String, dynamic>> close(
      String org, String project, String id, Map<String, dynamic> body) =>
      _run(() => _dio.patch(ApiConfig.controlClose(org, project, id), data: body));
}