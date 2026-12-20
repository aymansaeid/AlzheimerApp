import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/di/injection.dart';
import 'package:mobile/core/network/interceptors/auth_interceptor.dart';

class _FakeSecureStorage implements FlutterSecureStorage {
  final Map<String, String> store = {'jwt_token': 'old-jwt-token'};
  int deleteAllCalls = 0;

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return store[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      store.remove(key);
    } else {
      store[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    store.remove(key);
  }

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    deleteAllCalls++;
    store.clear();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

typedef _AdapterHandler = Future<ResponseBody> Function(RequestOptions options);

class _MockHttpClientAdapter implements HttpClientAdapter {
  final _AdapterHandler handler;

  _MockHttpClientAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonBody(Object data, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  late _FakeSecureStorage storage;
  late Dio dio;

  setUp(() async {
    await getIt.reset();
    storage = _FakeSecureStorage();
    dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    dio.interceptors.add(AuthInterceptor(storage));
    getIt.registerSingleton<Dio>(dio);
  });

  tearDown(() async {
    await getIt.reset();
  });

  test('preserves patient session when refresh fails with connectionTimeout', () async {
    dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
      if (options.path == '/api/Auth/refresh-my-token') {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionTimeout,
          message: 'Timed out',
        );
      }
      return _jsonBody({'error': 'unauthorized'}, 401);
    });

    await expectLater(
      dio.post('/api/Location/log', data: {'latitude': 41.0, 'longitude': 29.0}),
      throwsA(isA<DioException>()),
    );

    expect(storage.deleteAllCalls, 0);
    expect(storage.store['jwt_token'], 'old-jwt-token');
  });

  test('preserves patient session when refresh returns 503', () async {
    dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
      if (options.path == '/api/Auth/refresh-my-token') {
        return _jsonBody({'error': 'service unavailable'}, 503);
      }
      return _jsonBody({'error': 'unauthorized'}, 401);
    });

    await expectLater(
      dio.post('/api/Location/log', data: {'latitude': 41.0, 'longitude': 29.0}),
      throwsA(isA<DioException>()),
    );

    expect(storage.deleteAllCalls, 0);
    expect(storage.store['jwt_token'], 'old-jwt-token');
  });

  test('clears session when refresh explicitly returns 401', () async {
    dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
      if (options.path == '/api/Auth/refresh-my-token') {
        return _jsonBody({'error': 'invalid refresh'}, 401);
      }
      return _jsonBody({'error': 'unauthorized'}, 401);
    });

    await expectLater(
      dio.post('/api/Location/log', data: {'latitude': 41.0, 'longitude': 29.0}),
      throwsA(isA<DioException>()),
    );

    expect(storage.deleteAllCalls, greaterThanOrEqualTo(1));
    expect(storage.store['jwt_token'], isNull);
  });

  test('retries original request with refreshed token on 200 refresh response', () async {
    int locationCalls = 0;
    String? retriedAuthHeader;

    dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
      if (options.path == '/api/Auth/refresh-my-token') {
        return _jsonBody({'token': 'new-jwt-token'}, 200);
      }
      locationCalls++;
      if (locationCalls == 1) {
        return _jsonBody({'error': 'expired'}, 401);
      }
      retriedAuthHeader = options.headers['Authorization']?.toString();
      return _jsonBody({'ok': true}, 200);
    });

    final response = await dio.post(
      '/api/Location/log',
      data: {'latitude': 41.0, 'longitude': 29.0},
    );

    expect(response.statusCode, 200);
    expect(locationCalls, 2);
    expect(retriedAuthHeader, 'Bearer new-jwt-token');
    expect(storage.deleteAllCalls, 0);
    expect(storage.store['jwt_token'], 'new-jwt-token');
  });

  for (final path in [
    '/api/Auth/forgot-password',
    '/api/Auth/verify-reset-code',
    '/api/Auth/reset-password',
  ]) {
    test(
      'skips auth header and does not refresh/logout on 401 for $path',
      () async {
        String? sentAuthHeader;
        int refreshCalls = 0;

        dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
          if (options.path == '/api/Auth/refresh-my-token') {
            refreshCalls++;
            return _jsonBody({'token': 'should-not-happen'}, 200);
          }
          sentAuthHeader = options.headers['Authorization']?.toString();
          return _jsonBody({'error': 'bad request'}, 401);
        });

        await expectLater(
          dio.post(path, data: {'email': 'test@example.com'}),
          throwsA(isA<DioException>()),
        );

        expect(sentAuthHeader, isNull);
        expect(refreshCalls, 0);
        expect(storage.deleteAllCalls, 0);
        expect(storage.store['jwt_token'], 'old-jwt-token');
      },
    );
  }
}
