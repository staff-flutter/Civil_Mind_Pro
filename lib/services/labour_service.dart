// lib/services/labour_service.dart
import 'package:dio/dio.dart';
import '../widgets/api_client.dart';
import '../widgets/api_configuration.dart'; // <-- adjust path

/// Pass the SAME Dio instance (with auth/cookies) that MaterialItemService uses.
class LabourService {

  Dio get _dio => ApiClient.instance.dio;

 // LabourService(this._dio);
 // final Dio _dio;

  String _u(String path) => '${ApiConfig.baseUrl}$path';
  Map<String, dynamic> _map(Response r) => Map<String, dynamic>.from(r.data as Map);

  Future<Map<String, dynamic>> createCategory(String orgId, Map<String, dynamic> body) async =>
      _map(await _dio.post(_u(ApiConfig.labourCategories(orgId)), data: body));
  Future<Map<String, dynamic>> getCategories(String orgId) async =>
      _map(await _dio.get(_u(ApiConfig.labourCategories(orgId))));

  Future<Map<String, dynamic>> getItems(String orgId) async =>
      _map(await _dio.get(_u(ApiConfig.labourItems(orgId))));

  Future<Map<String, dynamic>> createItem(String orgId, Map<String, dynamic> body) async {
    print('labour create org=$orgId body=$body');
    final r = await _dio.post(_u(ApiConfig.labourItems(orgId)), data: body);
    print('labour create status=${r.statusCode} raw=${r.data}');
    return _map(r);
  }

  // PATCH assumed; switch to _dio.put if the backend expects PUT.
  Future<Map<String, dynamic>> updateItem(String orgId, String id, Map<String, dynamic> body) async =>
      _map(await _dio.patch(_u(ApiConfig.labourItem(orgId, id)), data: body));

  Future<Map<String, dynamic>> deleteItem(String orgId, String id) async =>
      _map(await _dio.delete(_u(ApiConfig.labourItem(orgId, id))));

  /// Pulls the list out of {ok, data: {<key>: [...]}} (or data: [...]).
  static List<Map<String, dynamic>> listOf(Map<String, dynamic> res, List<String> keys) {
    final data = res['data'];
    dynamic list;
    if (data is List) {
      list = data;
    } else if (data is Map) {
      for (final k in keys) {
        if (data[k] is List) {
          list = data[k];
          break;
        }
      }
      list ??= data.values.whereType<List>().firstOrNull;
    }
    return (list as List? ?? const []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
  }
}