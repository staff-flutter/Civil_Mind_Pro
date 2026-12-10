import 'package:dio/dio.dart';

import '../widgets/api_client.dart';
import '../widgets/api_configuration.dart';


class MaterialCategoryService {
  MaterialCategoryService({ApiClient? client}) : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  Dio get _dio => _client.dio;

  /// 21. GET /api/material-category/v1/:organizationId
  Future<Map<String, dynamic>> fetchCategories(
      String organizationId, {
        String? search,
        bool? isActive,
        String? sortBy,
        String? sortOrder,
      }) async {
    return _get(ApiConfig.materialCategories(organizationId), query: {
      if (search != null && search.isNotEmpty) 'search': search,
      if (isActive != null) 'isActive': isActive,
      if (sortBy != null) 'sortBy': sortBy,
      if (sortOrder != null) 'sortOrder': sortOrder,
    });
  }

  /// 22. GET /api/material-category/v1/:organizationId/inactive
  Future<Map<String, dynamic>> fetchInactiveCategories(String organizationId) async {
    return _get(ApiConfig.materialCategoriesInactive(organizationId));
  }

  /// 23. GET /api/material-category/v1/:organizationId/dropdown
  Future<Map<String, dynamic>> fetchCategoriesDropdown(String organizationId) async {
    return _get(ApiConfig.materialCategoriesDropdown(organizationId));
  }

  /// 24. POST /api/material-category/v1/:organizationId
  Future<Map<String, dynamic>> createCategory(
      String organizationId, {
        required String categoryName,
        String? code,
        String? description,
        String? icon,
        String? color,
      }) async {
    return _post(ApiConfig.materialCategories(organizationId), {
      'categoryName': categoryName,
      if (code != null) 'code': code,
      if (description != null) 'description': description,
      if (icon != null) 'icon': icon,
      if (color != null) 'color': color,
    });
  }

  /// 25. GET /api/material-category/v1/:organizationId/:categoryId
  Future<Map<String, dynamic>> fetchCategory(String organizationId, String categoryId) async {
    return _get(ApiConfig.materialCategory(organizationId, categoryId));
  }

  /// 26. PATCH /api/material-category/v1/:organizationId/:categoryId
  Future<Map<String, dynamic>> updateCategory(
      String organizationId,
      String categoryId,
      Map<String, dynamic> fields,
      ) async {
    try {
      final res = await _dio.patch(ApiConfig.materialCategory(organizationId, categoryId), data: fields);
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// 27. DELETE /api/material-category/v1/:organizationId/:categoryId (soft)
  Future<Map<String, dynamic>> softDeleteCategory(String organizationId, String categoryId) async {
    try {
      final res = await _dio.delete(ApiConfig.materialCategory(organizationId, categoryId));
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// 28. DELETE /api/material-category/v1/:organizationId/:categoryId/hard-delete
  /// Permanently destroys the category AND its material items. No undo.
  Future<Map<String, dynamic>> hardDeleteCategory(String organizationId, String categoryId) async {
    try {
      final res = await _dio.delete(ApiConfig.materialCategoryHardDelete(organizationId, categoryId));
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// 29. PUT /api/material-category/v1/:organizationId/:categoryId/recover
  Future<Map<String, dynamic>> recoverCategory(String organizationId, String categoryId) async {
    try {
      final res = await _dio.put(ApiConfig.materialCategoryRecover(organizationId, categoryId));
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