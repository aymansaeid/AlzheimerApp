class ServerException implements Exception {
  final String message;
  final int? statusCode;
  final bool isConnectionError;

  ServerException({
    required this.message,
    this.statusCode,
    this.isConnectionError = false,
  });

  @override
  String toString() => message;
}

class CacheException implements Exception {
  final String message;

  CacheException([this.message = 'Yerel depolama hatası oluştu.']);

  @override
  String toString() => message;
}
