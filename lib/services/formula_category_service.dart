import 'package:dio/dio.dart';
import 'package:civil_mind_pro/widgets/api_client.dart';
import 'package:civil_mind_pro/widgets/api_configuration.dart'; // adjust if needed

class FormulaCategoryService {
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

  Future<Map<String, dynamic>> init(String org) =>
      _run(() => _dio.post(ApiConfig.formulaCategoriesInitialize(org)));                    // 119
  Future<Map<String, dynamic>> fetchActive(String org) =>
      _run(() => _dio.get(ApiConfig.formulaCategories(org)));                               // 123
  Future<Map<String, dynamic>> fetchInactive(String org) =>
      _run(() => _dio.get(ApiConfig.formulaCategoriesInactive(org)));                       // 121
  Future<Map<String, dynamic>> create(String org, Map<String, dynamic> body) =>
      _run(() => _dio.post(ApiConfig.formulaCategories(org), data: body));                  // 122
  Future<Map<String, dynamic>> update(String org, String id, Map<String, dynamic> body) =>
      _run(() => _dio.patch(ApiConfig.formulaCategory(org, id), data: body));               // 125
  Future<Map<String, dynamic>> deactivate(String org, String id) =>
      _run(() => _dio.patch(ApiConfig.formulaCategoryDeactivate(org, id)));                 // 126
  Future<Map<String, dynamic>> recover(String org, String id) =>
      _run(() => _dio.patch(ApiConfig.formulaCategoryRecover(org, id)));                    // 127
  Future<Map<String, dynamic>> delete(String org, String id) =>
      _run(() => _dio.delete(ApiConfig.formulaCategory(org, id)));                          // 128
}