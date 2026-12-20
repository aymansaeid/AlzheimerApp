import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'exceptions.dart';
import 'failures.dart';

/// Uygulama genelinde backend, ağ, Firebase ve beklenmeyen hataları
/// kullanıcı dostu mesajlara dönüştüren merkezi hata çözümleyici.
abstract final class ErrorHandler {
  static const String _defaultUnexpectedMessage =
      'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.';
  static const String _defaultNetworkMessage =
      'İnternet bağlantınızı kontrol edin ve tekrar deneyin.';
  static const String _defaultTimeoutMessage =
      'Bağlantı zaman aşımına uğradı. Lütfen tekrar deneyin.';
  static const String _defaultBadResponseMessage =
      'Sunucu yanıtı işlenemedi. Lütfen tekrar deneyin.';

  /// DioException içinden öncelikli olarak backend'in döndürdüğü hata mesajını
  /// çıkarır; backend mesajı yoksa ağ/zaman aşımı türüne göre sade Türkçe mesaj döner.
  static String parseDioException(DioException e) {
    final backendMessage = _extractResponseMessage(e.response?.data);
    if (backendMessage != null && backendMessage.isNotEmpty) {
      return backendMessage;
    }

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return _defaultTimeoutMessage;
      case DioExceptionType.connectionError:
        return _defaultNetworkMessage;
      case DioExceptionType.badCertificate:
        return 'Sunucu ile güvenli bağlantı kurulamadı.';
      case DioExceptionType.cancel:
        return 'İstek iptal edildi.';
      case DioExceptionType.badResponse:
        return _defaultBadResponseMessage;
      case DioExceptionType.unknown:
        if (e.error is SocketException) {
          return _defaultNetworkMessage;
        }
        return 'Sunucuya ulaşılamadı. Lütfen tekrar deneyin.';
    }
  }

  /// Firebase istisnalarını sade Türkçe mesajlara dönüştürür.
  static String parseFirebaseException(FirebaseException e) {
    switch (e.code.toLowerCase()) {
      case 'unauthorized':
      case 'permission-denied':
      case 'unauthenticated':
        return 'Bu işlem için yetkiniz bulunmuyor.';
      case 'object-not-found':
      case 'not-found':
        return 'İstenen dosya bulunamadı.';
      case 'canceled':
      case 'cancelled':
        return 'İşlem iptal edildi.';
      case 'quota-exceeded':
      case 'retry-limit-exceeded':
        return 'Depolama veya bağlantı limiti aşıldı. Lütfen daha sonra tekrar deneyin.';
      case 'network-request-failed':
      case 'unavailable':
        return _defaultNetworkMessage;
      default:
        return 'Dosya işlemi sırasında bir hata oluştu. Lütfen tekrar deneyin.';
    }
  }

  /// Herhangi bir hata nesnesinden kullanıcıya gösterilecek temiz mesajı üretir.
  static String getMessage(Object error, {String? fallbackMessage}) {
    if (error is ServerException) return error.message;
    if (error is Failure) return error.message;
    if (error is CacheException) return error.message;
    if (error is DioException) return parseDioException(error);
    if (error is FirebaseException) return parseFirebaseException(error);
    if (error is SocketException) return _defaultNetworkMessage;
    if (error is TimeoutException) {
      return 'İşlem zaman aşımına uğradı. Lütfen tekrar deneyin.';
    }
    return fallbackMessage ?? _defaultUnexpectedMessage;
  }

  /// Hatanın sunucuya bağlanma / geçici erişim sorunu (timeout, ağ kopması,
  /// Render cold start 502/503/504 vb.) olup olmadığını belirler.
  static bool isTransientConnectionError(Object error) {
    if (error is ServerException) {
      return error.isConnectionError;
    }
    if (error is ServerFailure) {
      return error.isConnectionError;
    }
    if (error is SocketException || error is TimeoutException) {
      return true;
    }
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.transformTimeout:
        case DioExceptionType.connectionError:
          return true;
        case DioExceptionType.badResponse:
          final statusCode = error.response?.statusCode;
          return statusCode == 502 || statusCode == 503 || statusCode == 504;
        case DioExceptionType.unknown:
          return error.error is SocketException ||
              error.error is TimeoutException ||
              error.error is HandshakeException ||
              error.error is HttpException ||
              error.response == null;
        case DioExceptionType.badCertificate:
        case DioExceptionType.cancel:
          return false;
      }
    }
    return false;
  }

  /// Teknik ayrıntıyı yalnızca debug modda loglar ve temiz [ServerException] döner.
  static ServerException handle(
    Object error, {
    String? source,
    StackTrace? stackTrace,
    String? fallbackMessage,
  }) {
    if (error is ServerException) {
      return error;
    }

    final message = getMessage(error, fallbackMessage: fallbackMessage);
    _logDebugError(
      error,
      parsedMessage: message,
      source: source,
      stackTrace: stackTrace,
    );

    return ServerException(
      message: message,
      statusCode: error is DioException ? error.response?.statusCode : null,
      isConnectionError: isTransientConnectionError(error),
    );
  }

  /// Repository katmanı için hatayı uygun [Failure] nesnesine dönüştürür.
  static Failure toFailure(
    Object error, {
    String? source,
    StackTrace? stackTrace,
    String? fallbackMessage,
  }) {
    if (error is ServerException) {
      if (error.statusCode == 401) {
        return UnauthorizedFailure(error.message);
      }
      return ServerFailure(
        error.message,
        statusCode: error.statusCode,
        isConnectionError: error.isConnectionError,
      );
    }
    if (error is CacheException) {
      return CacheFailure(error.message);
    }
    if (error is Failure) {
      return error;
    }

    final handled = handle(
      error,
      source: source,
      stackTrace: stackTrace,
      fallbackMessage: fallbackMessage,
    );
    if (handled.statusCode == 401) {
      return UnauthorizedFailure(handled.message);
    }
    return ServerFailure(
      handled.message,
      statusCode: handled.statusCode,
      isConnectionError: handled.isConnectionError,
    );
  }

  static String? _extractResponseMessage(dynamic data) {
    if (data == null) return null;

    if (data is String) {
      final trimmed = data.trim();
      if (trimmed.isEmpty) return null;

      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map || decoded is List) {
          return _extractResponseMessage(decoded);
        }
      } catch (_) {
        // JSON olmayan düz metin yanıtları için aşağıdan devam et.
      }

      final lower = trimmed.toLowerCase();
      if (lower.startsWith('<!doctype') || lower.startsWith('<html')) {
        return null;
      }
      return trimmed;
    }

    if (data is Map) {
      const priorityKeys = ['error', 'detail', 'message'];
      for (final key in priorityKeys) {
        final value = data[key];
        if (value != null) {
          final text = value.toString().trim();
          if (text.isNotEmpty) {
            return text;
          }
        }
      }

      if (data.containsKey('errors') && data['errors'] != null) {
        final errorsValue = data['errors'];
        final messages = <String>[];

        if (errorsValue is Map) {
          errorsValue.forEach((_, value) {
            if (value is List) {
              final joined = value
                  .map((item) => item?.toString().trim() ?? '')
                  .where((item) => item.isNotEmpty)
                  .join(', ');
              if (joined.isNotEmpty) {
                messages.add(joined);
              }
            } else if (value is String) {
              final text = value.trim();
              if (text.isNotEmpty) {
                messages.add(text);
              }
            } else if (value != null) {
              final text = value.toString().trim();
              if (text.isNotEmpty) {
                messages.add(text);
              }
            }
          });
        } else if (errorsValue is List) {
          for (final item in errorsValue) {
            final text = item?.toString().trim() ?? '';
            if (text.isNotEmpty) {
              messages.add(text);
            }
          }
        } else if (errorsValue is String) {
          final text = errorsValue.trim();
          if (text.isNotEmpty) {
            messages.add(text);
          }
        }

        if (messages.isNotEmpty) {
          return messages.join('\n');
        }
      }

      final titleValue = data['title'];
      if (titleValue != null) {
        final text = titleValue.toString().trim();
        if (text.isNotEmpty) {
          return text;
        }
      }

      return null;
    }

    if (data is List) {
      final messages = data
          .map((item) => item?.toString().trim() ?? '')
          .where((item) => item.isNotEmpty)
          .toList();
      if (messages.isNotEmpty) {
        return messages.join('\n');
      }
    }

    return null;
  }

  static void _logDebugError(
    Object error, {
    required String parsedMessage,
    String? source,
    StackTrace? stackTrace,
  }) {
    if (!kDebugMode) return;
    final prefix = source != null && source.isNotEmpty
        ? '[$source]'
        : '[ErrorHandler]';

    if (error is DioException) {
      debugPrint(
        '$prefix DioException [${error.type}] status=${error.response?.statusCode} '
        'data=${error.response?.data} parsed=$parsedMessage',
      );
      return;
    }

    if (error is FirebaseException) {
      debugPrint(
        '$prefix FirebaseException [${error.plugin}/${error.code}] '
        '${error.message} parsed=$parsedMessage',
      );
      return;
    }

    debugPrint(
      '$prefix Unexpected error: $error'
      '${stackTrace != null ? '\n$stackTrace' : ''}',
    );
  }
}
