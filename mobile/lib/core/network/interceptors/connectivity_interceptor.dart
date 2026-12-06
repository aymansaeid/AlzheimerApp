import 'dart:async';

import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../connectivity_service.dart';

/// Triggers an immediate connectivity check when Dio encounters a network-level error.
@lazySingleton
class ConnectivityInterceptor extends Interceptor {
  final ConnectivityService _connectivityService;

  ConnectivityInterceptor(this._connectivityService);

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.type == DioExceptionType.connectionError ||
        err.type == DioExceptionType.connectionTimeout) {
      unawaited(
        Future<void>.microtask(_connectivityService.triggerImmediateCheck),
      );
    }
    super.onError(err, handler);
  }
}
