import 'package:dio/dio.dart';

import '../widgets/api_client.dart';
import '../widgets/api_configuration.dart';

class LabourCategoryService {
  LabourCategoryService({ApiClient? client}) : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  Dio get _dio => _client.dio;

  /// 40. GET /api/labour-category/v1/:organizationId
  Future<Map<String, dynamic>> fetchCategories(String organizationId) async {
    return _get(ApiConfig.labourCategories(organizationId));
  }

  /// 41. GET /api/labour-category/v1/:organizationId/dropdown
  Future<Map<String, dynamic>> fetchCategoriesDropdown(String organizationId) async {
    return _get(ApiConfig.labourCategoriesDropdown(organizationId));
  }

  /// 42. GET /api/labour-category/v1/:organizationId/inactive
  Future<Map<String, dynamic>> fetchInactiveCategories(String organizationId) async {
    return _get(ApiConfig.labourCategoriesInactive(organizationId));
  }

  /// 43. POST /api/labour-category/v1/:organizationId
  Future<Map<String, dynamic>> createCategory(
      String organizationId, {
        required String categoryName,
        String? description,
      }) async {
    return _post(ApiConfig.labourCategories(organizationId), {
      'categoryName': categoryName,
      if (description != null) 'description': description,
    });
  }

  /// 44. GET /api/labour-category/v1/:organizationId/:categoryId
  Future<Map<String, dynamic>> fetchCategory(String organizationId, String categoryId) async {
    return _get(ApiConfig.labourCategory(organizationId, categoryId));
  }

  /// 45. PATCH /api/labour-category/v1/:organizationId/:categoryId
  Future<Map<String, dynamic>> updateCategory(
      String organizationId,
      String categoryId,
      Map<String, dynamic> fields,
      ) async {
    try {
      final res = await _dio.patch(ApiConfig.labourCategory(organizationId, categoryId), data: fields);
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// 46. PATCH /api/labour-category/v1/:organizationId/:categoryId/recover
  Future<Map<String, dynamic>> recoverCategory(String organizationId, String categoryId) async {
    try {
      final res = await _dio.patch(ApiConfig.labourCategoryRecover(organizationId, categoryId));
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// 47. DELETE /api/labour-category/v1/:organizationId/:categoryId (soft)
  Future<Map<String, dynamic>> softDeleteCategory(String organizationId, String categoryId) async {
    try {
      final res = await _dio.delete(ApiConfig.labourCategory(organizationId, categoryId));
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// 48. DELETE /api/labour-category/v1/:organizationId/:categoryId/force
  /// Permanently destroys the category AND its labour items. No undo.
  Future<Map<String, dynamic>> forceDeleteCategory(String organizationId, String categoryId) async {
    try {
      final res = await _dio.delete(ApiConfig.labourCategoryForceDelete(organizationId, categoryId));
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // --- helpers ---------------------------------------------------------

  Future<Map<String, dynamic>> _get(String path, {Map<String, dynamic>? query}) async {
    try {
      final res = await _dio.get(path, queryParameters: query);
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    try {
      final res = await _dio.post(path, data: body);
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Map<String, dynamic> _unwrap(Response res) {
    final data = res.data;
    if (data is Map<String, dynamic> && data['ok'] == true) {
      return data;
    }
    final message = (data is Map && data['message'] is String)
        ? data['message'] as String
        : 'Request failed (${res.statusCode})';
    throw ApiException(message, statusCode: res.statusCode);
  }
}