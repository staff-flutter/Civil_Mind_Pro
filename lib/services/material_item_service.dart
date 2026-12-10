import 'package:dio/dio.dart';

import '../widgets/api_client.dart';
import '../widgets/api_configuration.dart';


class MaterialItemService {
  MaterialItemService({ApiClient? client}) : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  Dio get _dio => _client.dio;

  /// 30. GET /api/material-items/v1/:organizationId
  Future<Map<String, dynamic>> fetchItems(
      String organizationId, {
        String? categoryId,
        String? status,
        String? search,
        bool? isActive,
        int? page,
        int? limit,
        String? sortBy,
        String? sortOrder,
      }) async {
    return _get(ApiConfig.materialItems(organizationId), query: {
      if (categoryId != null) 'categoryId': categoryId,
      if (status != null) 'status': status,
      if (search != null && search.isNotEmpty) 'search': search,
      if (isActive != null) 'isActive': isActive,
      if (page != null) 'page': page,
      if (limit != null) 'limit': limit,
      if (sortBy != null) 'sortBy': sortBy,
      if (sortOrder != null) 'sortOrder': sortOrder,
    });
  }

  /// 31. GET /api/material-items/v1/:organizationId/inactive
  Future<Map<String, dynamic>> fetchInactiveItems(String organizationId) async {
    return _get(ApiConfig.materialItemsInactive(organizationId));
  }

  /// 32. POST /api/material-items/v1/:organizationId
  Future<Map<String, dynamic>> createItem(
      String organizationId, {
        required String categoryId,
        required String productName,
        String? brand,
        required String unit,
        required double currentRate,
        String? status,
        String? source,
        String? notes,
      }) async {
    return _post(ApiConfig.materialItems(organizationId), {
      'categoryId': categoryId,
      'productName': productName,
      if (brand != null && brand.isNotEmpty) 'brand': brand,
      'unit': unit,
      'currentRate': currentRate,
      if (status != null) 'status': status,
      if (source != null && source.isNotEmpty) 'source': source,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });
  }

  /// 33. PATCH /api/material-items/v1/:organizationId/recover (bulk)
  /// Exactly one of itemIds/refNos/fromDate+toDate should be provided.
  Future<Map<String, dynamic>> recoverItemsBulk(
      String organizationId, {
        List<String>? itemIds,
        List<String>? refNos,
        DateTime? fromDate,
        DateTime? toDate,
      }) async {
    try {
      final res = await _dio.patch(ApiConfig.materialItemsRecoverBulk(organizationId), data: {
        if (itemIds != null) 'itemIds': itemIds,
        if (refNos != null) 'refNos': refNos,
        if (fromDate != null) 'fromDate': fromDate.toIso8601String(),
        if (toDate != null) 'toDate': toDate.toIso8601String(),
      });
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// 34. GET /api/material-items/v1/:organizationId/:categoryId/dropdown
  Future<Map<String, dynamic>> fetchItemsDropdown(String organizationId, String categoryId) async {
    return _get(ApiConfig.materialItemsDropdown(organizationId, categoryId));
  }

  /// 35. GET /api/material-items/v1/:organizationId/:itemId
  Future<Map<String, dynamic>> fetchItem(String organizationId, String itemId) async {
    return _get(ApiConfig.materialItem(organizationId, itemId));
  }

  /// 36. PATCH /api/material-items/v1/:organizationId/:itemId
  Future<Map<String, dynamic>> updateItem(
      String organizationId,
      String itemId,
      Map<String, dynamic> fields,
      ) async {
    try {
      final res = await _dio.patch(ApiConfig.materialItem(organizationId, itemId), data: fields);
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// 37. DELETE /api/material-items/v1/:organizationId/:itemId (soft)
  Future<Map<String, dynamic>> softDeleteItem(String organizationId, String itemId) async {
    try {
      final res = await _dio.delete(ApiConfig.materialItem(organizationId, itemId));
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// 38. DELETE /api/material-items/v1/:organizationId/:itemId/hard-delete
  Future<Map<String, dynamic>> hardDeleteItem(String organizationId, String itemId) async {
    try {
      final res = await _dio.delete(ApiConfig.materialItemHardDelete(organizationId, itemId));
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// 39. PUT /api/material-items/v1/:organizationId/:itemId/recover
  Future<Map<String, dynamic>> recoverItem(String organizationId, String itemId) async {
    try {
      final res = await _dio.put(ApiConfig.materialItemRecover(organizationId, itemId));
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