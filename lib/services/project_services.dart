import 'package:dio/dio.dart';

import '../widgets/api_client.dart';
import '../widgets/api_configuration.dart';


class ProjectService {
  ProjectService({ApiClient? client}) : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  Dio get _dio => _client.dio;

  /// 15. GET /api/projects/v1/:organizationId
  /// [query] can include any of: projectType, status, currentStage,
  /// basement, facingDirection, siteEngineerId, clientName, search,
  /// startDateFrom, startDateTo, isActive, page, limit, sortBy, sortOrder.
  Future<Map<String, dynamic>> fetchProjects(
      String organizationId, {
        Map<String, dynamic>? query,
      }) async {
    return _get(ApiConfig.projects(organizationId), query: query);
  }

  /// 16. POST /api/projects/v1/:organizationId
  /// [body] should match ICreateProjectInput fields.
  Future<Map<String, dynamic>> createProject(
      String organizationId,
      Map<String, dynamic> body,
      ) async {
    return _post(ApiConfig.projects(organizationId), body);
  }

  /// 17. GET /api/projects/v1/:organizationId/dropdown
  Future<Map<String, dynamic>> fetchProjectsDropdown(String organizationId) async {
    return _get(ApiConfig.projectsDropdown(organizationId));
  }

  /// 18. GET /api/projects/v1/:organizationId/:projectId
  Future<Map<String, dynamic>> fetchProject(String organizationId, String projectId) async {
    return _get(ApiConfig.project(organizationId, projectId));
  }

  /// 19. PATCH /api/projects/v1/:organizationId/:projectId
  /// [body] can include any creation field plus `isActive`.
  Future<Map<String, dynamic>> updateProject(
      String organizationId,
      String projectId,
      Map<String, dynamic> body,
      ) async {
    try {
      final res = await _dio.patch(ApiConfig.project(organizationId, projectId), data: body);
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// 20. DELETE /api/projects/v1/:organizationId/:projectId (soft delete)
  Future<Map<String, dynamic>> deleteProject(String organizationId, String projectId) async {
    try {
      final res = await _dio.delete(ApiConfig.project(organizationId, projectId));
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