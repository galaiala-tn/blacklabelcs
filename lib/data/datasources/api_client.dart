import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/constants/app_constants.dart';

class ApiClient {
  ApiClient._();
  static ApiClient? _instance;
  static ApiClient get instance => _instance ??= ApiClient._();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  late final Dio _dio;
  bool _initialized = false;

  Dio get dio {
    if (!_initialized) _init();
    return _dio;
  }

  void _init() {
    final baseUrl = dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000/api/v1';
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Content-Type': 'application/json'},
    ));

    _dio.interceptors.add(AuthInterceptor(_storage, _dio));
    // MUST be registered so every response gets unwrapped from the
    // backend's {success, error, data} envelope before repositories.dart
    // ever sees it. Without this, every `res.data as List` / `.fromJson`
    // call in repositories.dart throws a type cast error, because
    // res.data is the wrapper object, not the payload.
    _dio.interceptors.add(ResponseEnvelopeInterceptor());
    _dio.interceptors.add(LogInterceptor(
      requestBody: true, responseBody: true, logPrint: (o) => debugPrint(o.toString()),
    ));
    _initialized = true;
  }
}

// Injects the Bearer token and refreshes it on 401.
class AuthInterceptor extends Interceptor {
  final FlutterSecureStorage _storage;
  final Dio _dio;

  // Prevents concurrent refresh calls: if several requests 401 at the same
  // time, only the first one triggers a refresh; the others wait for it and
  // then retry with the fresh token.
  Future<String?>? _refreshFuture;

  AuthInterceptor(this._storage, this._dio);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    // Requests explicitly marked to skip this interceptor (e.g. the refresh
    // call itself) must NOT get the (possibly expired) access token injected,
    // and must NOT be intercepted again on error below.
    if (options.extra['skipInterceptor'] == true) {
      return handler.next(options);
    }

    final token = await _storage.read(key: AppConstants.kAccessToken);
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // Never intercept errors coming from a request that opted out
    // (this is what stops the refresh call from retriggering itself).
    if (err.requestOptions.extra['skipInterceptor'] == true) {
      return handler.next(err);
    }

    if (err.response?.statusCode == 401) {
      final refreshToken = await _storage.read(key: AppConstants.kRefreshToken);

      if (refreshToken == null) {
        // No refresh token stored at all -> genuinely logged out, nothing to do.
        return handler.next(err);
      }

      try {
        // Reuse an in-flight refresh instead of firing a new one per
        // concurrent 401. Avoids racing writes to secure storage and
        // avoids burning the refresh token on a race.
        _refreshFuture ??= _refresh(refreshToken);
        final newToken = await _refreshFuture;
        _refreshFuture = null;

        if (newToken == null) {
          throw DioException(requestOptions: err.requestOptions);
        }

        err.requestOptions.headers['Authorization'] = 'Bearer $newToken';
        final retried = await _dio.fetch(err.requestOptions);
        return handler.resolve(retried);
      } catch (_) {
        _refreshFuture = null;
        // Only wipe the session if the refresh call itself failed
        // (i.e. the refresh token is actually invalid/expired) --
        // not for unrelated network hiccups on the retried request.
        await _storage.deleteAll();
        return handler.next(err);
      }
    }

    handler.next(err);
  }

  Future<String?> _refresh(String refreshToken) async {
    final resp = await _dio.post(
      '/auth/refresh',
      data: {'refreshToken': refreshToken},
      options: Options(extra: {'skipInterceptor': true}),
    );
    // The refresh endpoint is also wrapped by ResponseEnvelopeInterceptor,
    // so resp.data is already unwrapped to {accessToken, refreshToken}
    // by the time it reaches here.
    final newToken = resp.data['accessToken'] as String;
    final newRefresh = resp.data['refreshToken'] as String;
    await _storage.write(key: AppConstants.kAccessToken, value: newToken);
    await _storage.write(key: AppConstants.kRefreshToken, value: newRefresh);
    return newToken;
  }
}

// Unwraps the backend's standard response envelope:
//   { "success": true,  "error": null,   "data": <payload> }
//   { "success": false, "error": "...",  "data": null }
//
// Without this, every repository method that does `res.data as List` or
// `Model.fromJson(res.data)` breaks, because res.data is actually the
// wrapper object, not the payload -- e.g. `{success, error, data}` instead
// of the list/map the code expects.
//
// After this interceptor runs, `response.data` IS the payload directly,
// so nothing in repositories.dart needs to know the envelope exists.
class ResponseEnvelopeInterceptor extends Interceptor {
  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final raw = response.data;

    if (raw is Map<String, dynamic> && raw.containsKey('success') && raw.containsKey('data')) {
      final success = raw['success'] == true;

      if (!success) {
        // HTTP status was 2xx but the app-level envelope says it failed.
        // Surface it the same way a 4xx/5xx would be surfaced, so
        // AuthInterceptor.onError / repository try-catch blocks handle
        // it uniformly instead of silently returning a malformed payload.
        return handler.reject(
          DioException(
            requestOptions: response.requestOptions,
            response: response,
            type: DioExceptionType.badResponse,
            error: raw['error'] ?? 'Request failed',
          ),
        );
      }

      response.data = raw['data'];
    }

    handler.next(response);
  }
}

void debugPrint(String msg) {
  // ignore: avoid_print
  print('[BlackLabel API] $msg');
}