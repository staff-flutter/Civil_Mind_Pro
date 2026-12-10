import 'package:dio/dio.dart';

import '../widgets/api_client.dart';
import '../widgets/api_configuration.dart';

class LabourItemService {
  LabourItemService({ApiClient? client}) : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  Dio get _dio => _client.dio;

  /// 49. GET /api/labour-items/v1/:organizationId
  Future<Map<String, dynamic>> fetchItems(
      String organizationId, {
        String? categoryId,
        String? status,
        String? skillLevel,
        String? search,
        bool? isActive,
        int? page,
        int? limit,
      }) async {
    return _get(ApiConfig.labourItems(organizationId), query: {
      if (categoryId != null) 'categoryId': categoryId,
      if (status != null) 'status': status,
      if (skillLevel != null) 'skillLevel': skillLevel,
      if (search != null && search.isNotEmpty) 'search': search,
      if (isActive != null) 'isActive': isActive,
      if (page != null) 'page': page,
      if (limit != null) 'limit': limit,
    });
  }

  /// 50. GET /api/labour-items/v1/:organizationId/inactive
  Future<Map<String, dynamic>> fetchInactiveItems(String organizationId) async {
    return _get(ApiConfig.labourItemsInactive(organizationId));
  }

  /// 51. POST /api/labour-items/v1/:organizationId
  Future<Map<String, dynamic>> createItem(
      String organizationId, {
        required String categoryId,
        required String role,
        required String skillLevel,
        required double rate,
        required double halfDayRate,
        required double otPerHour,
        String? status,
        String? notes,
      }) async {
    return _post(ApiConfig.labourItems(organizationId), {
      'categoryId': categoryId,
      'role': role,
      'skillLevel': skillLevel,
      'rate': rate,
      'halfDayRate': halfDayRate,
      'otPerHour': otPerHour,
      if (status != null) 'status': status,
      if (notes != null) 'notes': notes,
    });
  }

  /// 52. GET /api/labour-items/v1/:organizationId/:itemId
  Future<Map<String, dynamic>> fetchItem(String organizationId, String itemId) async {
    return _get(ApiConfig.labourItem(organizationId, itemId));
  }

  /// 53. PATCH /api/labour-items/v1/:organizationId/:itemId
  Future<Map<String, dynamic>> updateItem(
      String organizationId,
      String itemId,
      Map<String, dynamic> fields,
      ) async {
    try {
      final res = await _dio.patch(ApiConfig.labourItem(organizationId, itemId), data: fields);
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// 54. DELETE /api/labour-items/v1/:organizationId/:itemId (soft)
  Future<Map<String, dynamic>> softDeleteItem(String organizationId, String itemId) async {
    try {
      final res = await _dio.delete(ApiConfig.labourItem(organizationId, itemId));
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// 55. DELETE /api/labour-items/v1/:organizationId/:itemId/force
  /// Permanently destroys the item. No undo.
  Future<Map<String, dynamic>> forceDeleteItem(String organizationId, String itemId) async {
    try {
      final res = await _dio.delete(ApiConfig.labourItemForceDelete(organizationId, itemId));
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// 56. PUT /api/labour-items/v1/:organizationId/:itemId/recover
  Future<Map<String, dynamic>> recoverItem(String organizationId, String itemId) async {
    try {
      final res = await _dio.put(ApiConfig.labourItemRecover(organizationId, itemId));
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