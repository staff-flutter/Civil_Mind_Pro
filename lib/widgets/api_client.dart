import 'package:dio/dio.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:path_provider/path_provider.dart';


import 'api_configuration.dart';

/// Thin wrapper around a shared Dio instance.
///
/// Uses a PersistCookieJar (written to disk) so the auth cookie the
/// backend sets on login/register/org-register survives an app
/// restart — without this, isauthenticated() would never find a valid
/// session after the app is closed and reopened, since an in-memory
/// cookie jar resets to empty every launch.
///
/// pubspec.yaml additions needed:
///   dio: ^5.4.0
///   cookie_jar: ^4.0.8
///   dio_cookie_manager: ^3.1.1
///   path_provider: ^2.1.1
///
/// IMPORTANT: ensureInitialized() is async (it needs the app's
/// documents directory) and must be awaited once, early, before
/// anything calls .dio. The natural place is the very first line of
/// AppState.boot(), before it does anything else.
class ApiClient {
  ApiClient._internal();

  static final ApiClient instance = ApiClient._internal();

  Dio? _dio;
  PersistCookieJar? _cookieJar;
  bool get isReady => _dio != null;

  Future<void> ensureInitialized() async {
    if (isReady) return;

    final dir = await getApplicationDocumentsDirectory();
    final cookieJar = PersistCookieJar(
      ignoreExpires: true,
      storage: FileStorage('${dir.path}/.cookies/'),
    );

    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
        // Backend returns 200/201 with { ok: false, ... } for some
        // failures too, but treat non-2xx as errors normally.
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    dio.interceptors.add(CookieManager(cookieJar));
    dio.interceptors.add(LogInterceptor(requestHeader: true, requestBody: true, responseBody: true));
    _cookieJar = cookieJar;
    _dio = dio;
  }

  Dio get dio {
    final d = _dio;
    if (d == null) {
      throw StateError(
        'ApiClient.ensureInitialized() must be awaited before making '
            'any request — call it at the top of AppState.boot().',
      );
    }
    return d;
  }

  /// Call on logout to drop the stored auth cookie locally too.
  Future<void> clearSession() async {
    await _cookieJar?.deleteAll();
  }
}

/// Normalized exception so callers don't need to know about Dio.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});

  factory ApiException.fromDioException(DioException e) {
    final data = e.response?.data;
    final msg = (data is Map && data['message'] is String)
        ? data['message'] as String
        : e.message ?? 'Something went wrong. Please try again.';
    return ApiException(msg, statusCode: e.response?.statusCode);
  }

  @override
  String toString() => message;
}