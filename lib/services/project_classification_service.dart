import 'package:dio/dio.dart';
import 'package:civil_mind_pro/widgets/api_client.dart';
import 'package:civil_mind_pro/widgets/api_configuration.dart'; // adjust if ApiConfig lives elsewhere

class ProjectClassificationService {
  Dio get _dio => ApiClient.instance.dio;

  /// Because validateStatus allows <500, 4xx responses don't throw — convert them here.
  Map<String, dynamic> _unwrap(Response res) {
    final body = res.data;
    final code = res.statusCode ?? 0;
    final map = body is Map<String, dynamic> ? body : <String, dynamic>{};
    if (code >= 400 || map['ok'] == false) {
      throw ApiException(
        (map['message'] ?? 'Request failed ($code)').toString(),
        statusCode: code,
      );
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

  // 58 GET
  Future<Map<String, dynamic>> fetchClassification(String orgId, String projectId) =>
      _run(() => _dio.get(ApiConfig.projectClassification(orgId, projectId)));

  // 57 POST
  Future<Map<String, dynamic>> createClassification(
      String orgId, String projectId, Map<String, dynamic> body) =>
      _run(() => _dio.post(ApiConfig.projectClassification(orgId, projectId), data: body));

  // 59 PATCH
  Future<Map<String, dynamic>> updateClassification(
      String orgId, String projectId, Map<String, dynamic> body) =>
      _run(() => _dio.patch(ApiConfig.projectClassification(orgId, projectId), data: body));

  // 61 GET
  Future<Map<String, dynamic>> fetchAppointments(String orgId, String projectId) =>
      _run(() => _dio.get(ApiConfig.appointments(orgId, projectId)));

  // 60 POST
  Future<Map<String, dynamic>> createAppointment(
      String orgId, String projectId, Map<String, dynamic> body) {
    print(
        'appointment POST body: $body'); // needs: import 'package:flutter/foundation.dart';

   return _run(() => _dio.post(ApiConfig.appointments(orgId, projectId), data: body));
  }

  // 63 PATCH
  Future<Map<String, dynamic>> verifyAppointment(
      String orgId, String projectId, String appointmentId) =>
      _run(() => _dio.patch(ApiConfig.appointmentVerify(orgId, projectId, appointmentId)));
}