import 'dart:io';
import 'package:dio/dio.dart';

import '../widgets/api_client.dart';
import '../widgets/api_configuration.dart';


class AuthService {
  AuthService({ApiClient? client}) : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  Dio get _dio => _client.dio;

  /// 1. POST /register
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String role,
    required String organizationId,
  }) async {
    return _post(ApiConfig.register, {
      'name': name,
      'email': email,
      'password': password,
      'role': role,
      'organizationId': organizationId,
    });
  }

  /// 2. POST /login
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    return _post(ApiConfig.login, {'email': email, 'password': password});
  }

  /// 3. POST /forgot-password
  Future<Map<String, dynamic>> forgotPassword(String email) async {
    return _post(ApiConfig.forgotPassword, {'email': email});
  }

  /// 4. POST /reset-password/:userId/:token
  Future<Map<String, dynamic>> resetPassword({
    required String userId,
    required String token,
    required String newPassword,
  }) async {
    return _post(
      ApiConfig.resetPassword(userId, token),
      {'password': newPassword},
    );
  }

  /// 5. GET /isauthenticated
  Future<Map<String, dynamic>> isAuthenticated() async {
    return _get(ApiConfig.isAuthenticated);
  }

  /// 6. GET /me
  Future<Map<String, dynamic>> me() async {
    return _get(ApiConfig.me);
  }

  /// 7. POST /logout
  Future<void> logout() async {
    await _post(ApiConfig.logout, {});
    await _client.clearSession();
  }

  /// 8. PUT /:organizationId/:userId/profile-image
  Future<Map<String, dynamic>> updateProfileImage({
    required String organizationId,
    required String userId,
    required File file,
  }) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(file.path),
    });
    try {
      final res = await _dio.put(
        ApiConfig.profileImage(organizationId, userId),
        data: formData,
      );
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// 9. GET / — list users in the caller's organization.
  /// [page]/[limit] for pagination, [search]/[role]/[status] as optional
  /// filters — adjust these query param names to match your backend
  /// once you confirm them; they aren't spelled out in the doc.
  Future<Map<String, dynamic>> fetchUsers({
    int? page,
    int? limit,
    String? search,
    String? role,
    String? status,
  }) async {
    final query = <String, dynamic>{
      if (page != null) 'page': page,
      if (limit != null) 'limit': limit,
      if (search != null && search.isNotEmpty) 'search': search,
      if (role != null && role.isNotEmpty) 'role': role,
      if (status != null && status.isNotEmpty) 'status': status,
    };
    return _get(ApiConfig.users, query: query);
  }
  /// 9A. GET /drop-down — active/inactive users for pickers.
  Future<Map<String, dynamic>> fetchUsersDropdown({bool? isActive}) {
    return _get(ApiConfig.usersDropdown, query: {
      if (isActive != null) 'isActive': isActive,
    });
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