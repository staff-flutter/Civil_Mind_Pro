import 'package:dio/dio.dart';
import 'package:civil_mind_pro/widgets/api_client.dart';
import 'package:civil_mind_pro/widgets/api_configuration.dart'; // adjust if needed

class InspectionService {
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

  // 73
  Future<Map<String, dynamic>> fetchLots(String org, String project, {String? gateId}) =>
      _run(() => _dio.get(
        ApiConfig.inspectionLots(org, project),
        queryParameters: {if (gateId != null && gateId.isNotEmpty) 'gateId': gateId},
      ));

  // 74
  Future<Map<String, dynamic>> fetchLot(String org, String project, String lotId) =>
      _run(() => _dio.get(ApiConfig.inspectionLot(org, project, lotId)));

  // 72
  Future<Map<String, dynamic>> createLot(String org, String project, Map<String, dynamic> body) =>
      _run(() => _dio.post(ApiConfig.inspectionLots(org, project), data: body));

  // 75
  Future<Map<String, dynamic>> updateLot(
      String org, String project, String lotId, Map<String, dynamic> body) =>
      _run(() => _dio.patch(ApiConfig.inspectionLot(org, project, lotId), data: body));

  // 76
  Future<Map<String, dynamic>> releaseLot(
      String org, String project, String lotId, Map<String, dynamic> body) =>
      _run(() => _dio.patch(ApiConfig.inspectionLotRelease(org, project, lotId), data: body));
}