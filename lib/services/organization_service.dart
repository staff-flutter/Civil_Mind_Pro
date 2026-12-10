import 'dart:io';

import 'package:dio/dio.dart';

import '../widgets/api_client.dart';
import '../widgets/api_configuration.dart';


class OrganizationService {
  OrganizationService({ApiClient? client}) : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  Dio get _dio => _client.dio;

  /// 10. POST /api/organization/v1/register
  /// Creates a new organization and its owner user together.
  /// NOTE: the documented response is { ok: true, data: user } with no
  /// `token` field (unlike auth register/login) — so this call likely
  /// does NOT establish a logged-in session by itself. Follow it with a
  /// real login() call using the same email/password if you need the
  /// person to be signed in afterward.
  Future<Map<String, dynamic>> registerOrganization({
    required String userName,
    required String email,
    required String password,
    required String organizationName,
    String? phone,
  }) async {
    return _post(ApiConfig.registerOrganization, {
      'userName': userName,
      'email': email,
      'password': password,
      'organizationName': organizationName,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    });
  }

  /// 11. GET /api/organization/v1/
  Future<Map<String, dynamic>> fetchOrganizations() async {
    return _get(ApiConfig.organizations);
  }

  /// 12. GET /api/organization/v1/:id
  Future<Map<String, dynamic>> fetchOrganization(String id) async {
    return _get(ApiConfig.organization(id));
  }

  /// 13. PATCH /api/organization/v1/:id
  Future<Map<String, dynamic>> updateOrganization({
    required String id,
    String? name,
    String? contactEmail,
    String? phone,
  }) async {
    try {
      final res = await _dio.patch(ApiConfig.organization(id), data: {
        if (name != null) 'name': name,
        if (contactEmail != null) 'contactEmail': contactEmail,
        if (phone != null) 'phone': phone,
      });
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
  /// 13A. PUT /api/organization/v1/:organizationId/image
  /// Body: multipart/form-data with a single field `file`.
  Future<Map<String, dynamic>> updateLogo(String organizationId, File file) async {
    try {
      final form = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          file.path,
          filename: file.path.split(Platform.pathSeparator).last,
        ),
      });
      final res = await _dio.put(
        ApiConfig.organizationImage(organizationId),
        data: form,
        options: Options(contentType: 'multipart/form-data'),
      );
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }  /// 14. DELETE /api/organization/v1/:id
  Future<Map<String, dynamic>> deleteOrganization(String id) async {
    try {
      final res = await _dio.delete(ApiConfig.organization(id));
      return _unwrap(res);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // --- helpers ---------------------------------------------------------

  Future<Map<String, dynamic>> _get(String path) async {
    try {
      final res = await _dio.get(path);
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