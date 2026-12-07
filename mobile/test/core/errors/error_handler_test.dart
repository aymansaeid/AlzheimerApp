import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/errors/error_handler.dart';
import 'package:mobile/core/errors/exceptions.dart';
import 'package:mobile/core/errors/failures.dart';

DioException _makeDioException({
  required DioExceptionType type,
  int? statusCode,
  dynamic data,
  String? message,
  Object? error,
}) {
  final requestOptions = RequestOptions(path: '/api/test');
  return DioException(
    requestOptions: requestOptions,
    type: type,
    message: message,
    error: error,
    response: statusCode != null
        ? Response(
            requestOptions: requestOptions,
            statusCode: statusCode,
            data: data,
          )
        : null,
  );
}

void main() {
  group('ErrorHandler.parseDioException', () {
    test('returns backend error field verbatim over long Dio MDN message', () {
      final err = _makeDioException(
        type: DioExceptionType.badResponse,
        statusCode: 401,
        data: {'error': 'Invalid email or password.'},
        message:
            'This exception was thrown because the response has a status code of 401...',
      );

      expect(
        ErrorHandler.parseDioException(err),
        'Invalid email or password.',
      );
    });

    test('parses JSON string response body with error field', () {
      final err = _makeDioException(
        type: DioExceptionType.badResponse,
        statusCode: 400,
        data: '{"error": "Invite code expired."}',
      );

      expect(ErrorHandler.parseDioException(err), 'Invite code expired.');
    });

    test('prioritizes error over detail, message, errors, and title', () {
      final err = _makeDioException(
        type: DioExceptionType.badResponse,
        statusCode: 400,
        data: {
          'title': 'Bad Request',
          'detail': 'Some detail',
          'message': 'Some message',
          'errors': {
            'Email': ['Email is invalid'],
          },
          'error': 'Primary error message',
        },
      );

      expect(ErrorHandler.parseDioException(err), 'Primary error message');
    });

    test('falls back to detail, message, errors, title when error absent', () {
      expect(
        ErrorHandler.parseDioException(
          _makeDioException(
            type: DioExceptionType.badResponse,
            statusCode: 400,
            data: {'detail': 'Detailed backend error', 'title': 'Bad Request'},
          ),
        ),
        'Detailed backend error',
      );

      expect(
        ErrorHandler.parseDioException(
          _makeDioException(
            type: DioExceptionType.badResponse,
            statusCode: 400,
            data: {'message': 'Message field error', 'title': 'Bad Request'},
          ),
        ),
        'Message field error',
      );

      expect(
        ErrorHandler.parseDioException(
          _makeDioException(
            type: DioExceptionType.badResponse,
            statusCode: 400,
            data: {
              'errors': {
                'Email': ['Required', 'Invalid'],
                'Password': 'Too short',
              },
              'title': 'One or more validation errors occurred.',
            },
          ),
        ),
        'Required, Invalid\nToo short',
      );

      expect(
        ErrorHandler.parseDioException(
          _makeDioException(
            type: DioExceptionType.badResponse,
            statusCode: 400,
            data: {
              'errors': ['Error 1', 'Error 2'],
            },
          ),
        ),
        'Error 1\nError 2',
      );

      expect(
        ErrorHandler.parseDioException(
          _makeDioException(
            type: DioExceptionType.badResponse,
            statusCode: 404,
            data: {'title': 'Not Found'},
          ),
        ),
        'Not Found',
      );

      expect(
        ErrorHandler.parseDioException(
          _makeDioException(
            type: DioExceptionType.badResponse,
            statusCode: 400,
            data: 'Plain text error from backend',
          ),
        ),
        'Plain text error from backend',
      );
    });

    test('never leaks MDN message or HTML on empty or HTML responses', () {
      const mdnMessage =
          'This exception was thrown because the response has a status code of 502...';

      expect(
        ErrorHandler.parseDioException(
          _makeDioException(
            type: DioExceptionType.badResponse,
            statusCode: 502,
            data: '<html><body>502 Bad Gateway</body></html>',
            message: mdnMessage,
          ),
        ),
        'Sunucu yanıtı işlenemedi. Lütfen tekrar deneyin.',
      );

      expect(
        ErrorHandler.parseDioException(
          _makeDioException(
            type: DioExceptionType.badResponse,
            statusCode: 500,
            data: '',
            message: mdnMessage,
          ),
        ),
        'Sunucu yanıtı işlenemedi. Lütfen tekrar deneyin.',
      );
    });

    test('maps network and timeout DioExceptionTypes to Turkish messages', () {
      expect(
        ErrorHandler.parseDioException(
          _makeDioException(type: DioExceptionType.connectionError),
        ),
        'İnternet bağlantınızı kontrol edin ve tekrar deneyin.',
      );

      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ]) {
        expect(
          ErrorHandler.parseDioException(_makeDioException(type: type)),
          'Bağlantı zaman aşımına uğradı. Lütfen tekrar deneyin.',
        );
      }

      expect(
        ErrorHandler.parseDioException(
          _makeDioException(type: DioExceptionType.badCertificate),
        ),
        'Sunucu ile güvenli bağlantı kurulamadı.',
      );

      expect(
        ErrorHandler.parseDioException(
          _makeDioException(type: DioExceptionType.cancel),
        ),
        'İstek iptal edildi.',
      );

      expect(
        ErrorHandler.parseDioException(
          _makeDioException(
            type: DioExceptionType.unknown,
            error: const SocketException('Failed host lookup'),
          ),
        ),
        'İnternet bağlantınızı kontrol edin ve tekrar deneyin.',
      );

      expect(
        ErrorHandler.parseDioException(
          _makeDioException(type: DioExceptionType.unknown),
        ),
        'Sunucuya ulaşılamadı. Lütfen tekrar deneyin.',
      );
    });
  });

  group('ErrorHandler.parseFirebaseException', () {
    test('maps FirebaseException codes cleanly', () {
      expect(
        ErrorHandler.parseFirebaseException(
          FirebaseException(plugin: 'firebase_storage', code: 'unauthorized'),
        ),
        'Bu işlem için yetkiniz bulunmuyor.',
      );
      expect(
        ErrorHandler.parseFirebaseException(
          FirebaseException(
            plugin: 'firebase_storage',
            code: 'object-not-found',
          ),
        ),
        'İstenen dosya bulunamadı.',
      );
      expect(
        ErrorHandler.parseFirebaseException(
          FirebaseException(
            plugin: 'firebase_storage',
            code: 'network-request-failed',
          ),
        ),
        'İnternet bağlantınızı kontrol edin ve tekrar deneyin.',
      );
      expect(
        ErrorHandler.parseFirebaseException(
          FirebaseException(plugin: 'firebase_storage', code: 'quota-exceeded'),
        ),
        'Depolama veya bağlantı limiti aşıldı. Lütfen daha sonra tekrar deneyin.',
      );
      expect(
        ErrorHandler.parseFirebaseException(
          FirebaseException(plugin: 'firebase_storage', code: 'canceled'),
        ),
        'İşlem iptal edildi.',
      );
      expect(
        ErrorHandler.parseFirebaseException(
          FirebaseException(plugin: 'firebase_storage', code: 'unknown'),
        ),
        'Dosya işlemi sırasında bir hata oluştu. Lütfen tekrar deneyin.',
      );
    });
  });

  group('ErrorHandler.getMessage and toFailure', () {
    test('handles ServerException, CacheException, Failure, and raw exceptions',
        () {
      expect(
        ErrorHandler.getMessage(ServerException(message: 'Backend message')),
        'Backend message',
      );
      expect(
        ErrorHandler.getMessage(CacheException('Cache read failed')),
        'Cache read failed',
      );
      expect(
        ErrorHandler.getMessage(const ServerFailure('Failure message')),
        'Failure message',
      );
      expect(
        ErrorHandler.getMessage(const SocketException('No route to host')),
        'İnternet bağlantınızı kontrol edin ve tekrar deneyin.',
      );
      expect(
        ErrorHandler.getMessage(TimeoutException('Timed out')),
        'İşlem zaman aşımına uğradı. Lütfen tekrar deneyin.',
      );

      final unexpectedMsg = ErrorHandler.getMessage(
        Exception('internal secret stack details'),
      );
      expect(unexpectedMsg, 'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.');
      expect(unexpectedMsg, isNot(contains('internal secret')));

      final failure = ErrorHandler.toFailure(
        Exception('internal secret'),
        source: 'Test',
      );
      expect(failure, isA<ServerFailure>());
      expect(
        failure.message,
        'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.',
      );
    });
  });
}
