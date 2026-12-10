import 'package:dio/dio.dart';
import 'package:civil_mind_pro/widgets/api_client.dart';
import 'package:civil_mind_pro/widgets/api_configuration.dart'; // adjust if needed

class RateMasterService {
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

  // ── categories (101-110) ──
  Future<Map<String, dynamic>> initCategories(String org) =>
      _run(() => _dio.post(ApiConfig.rateMasterCategoriesInitialize(org)));
  Future<Map<String, dynamic>> fetchCategories(String org) =>
      _run(() => _dio.get(ApiConfig.rateMasterCategories(org)));
  Future<Map<String, dynamic>> fetchInactiveCategories(String org) =>
      _run(() => _dio.get(ApiConfig.rateMasterCategoriesInactive(org)));
  Future<Map<String, dynamic>> createCategory(String org, Map<String, dynamic> body) =>
      _run(() => _dio.post(ApiConfig.rateMasterCategories(org), data: body));
  Future<Map<String, dynamic>> updateCategory(String org, String id, Map<String, dynamic> body) =>
      _run(() => _dio.patch(ApiConfig.rateMasterCategory(org, id), data: body));
  Future<Map<String, dynamic>> deactivateCategory(String org, String id) =>
      _run(() => _dio.patch(ApiConfig.rateMasterCategoryDeactivate(org, id)));
  Future<Map<String, dynamic>> recoverCategory(String org, String id) =>
      _run(() => _dio.patch(ApiConfig.rateMasterCategoryRecover(org, id)));
  Future<Map<String, dynamic>> deleteCategory(String org, String id) =>
      _run(() => _dio.delete(ApiConfig.rateMasterCategory(org, id)));

  // ── items (111-118) ──
  Future<Map<String, dynamic>> fetchItems(String org, {String? categoryId, String? confidence}) =>
      _run(() => _dio.get(ApiConfig.rateMasterItems(org), queryParameters: {
        if (categoryId != null) 'categoryId': categoryId,
        if (confidence != null) 'confidence': confidence,
      }));
  Future<Map<String, dynamic>> fetchInactiveItems(String org) =>
      _run(() => _dio.get(ApiConfig.rateMasterItemsInactive(org)));
  Future<Map<String, dynamic>> createItem(String org, Map<String, dynamic> body) =>
      _run(() => _dio.post(ApiConfig.rateMasterItems(org), data: body));
  Future<Map<String, dynamic>> updateItem(String org, String id, Map<String, dynamic> body) =>
      _run(() => _dio.patch(ApiConfig.rateMasterItem(org, id), data: body));
  Future<Map<String, dynamic>> deactivateItem(String org, String id) =>
      _run(() => _dio.patch(ApiConfig.rateMasterItemDeactivate(org, id)));
  Future<Map<String, dynamic>> recoverItem(String org, String id) =>
      _run(() => _dio.patch(ApiConfig.rateMasterItemRecover(org, id)));
  Future<Map<String, dynamic>> deleteItem(String org, String id) =>
      _run(() => _dio.delete(ApiConfig.rateMasterItem(org, id)));

  // 112A
  Future<Map<String, dynamic>> uploadImage(String org, String id, String path, String name) async {
    final form = FormData.fromMap({'file': await MultipartFile.fromFile(path, filename: name)});
    return _run(() => _dio.put(
      ApiConfig.rateMasterItemImage(org, id),
      data: form,
      options: Options(sendTimeout: const Duration(minutes: 2), receiveTimeout: const Duration(minutes: 2)),
    ));
  }
}