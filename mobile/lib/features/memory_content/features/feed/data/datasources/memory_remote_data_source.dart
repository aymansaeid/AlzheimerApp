import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import '../models/memory_content_model.dart';

abstract class MemoryRemoteDataSource {
  Future<MemoryContentModel> createMemory(Map<String, dynamic> requestBody);
  Future<List<MemoryContentModel>> getPatientMemories(
    String patientId,
    Map<String, dynamic> queryParams,
  );
  Future<void> deleteMemory(String id);
  Future<MemoryContentModel> updateMemory(
    String id,
    Map<String, dynamic> requestBody,
  );
}

@LazySingleton(as: MemoryRemoteDataSource)
class MemoryRemoteDataSourceImpl implements MemoryRemoteDataSource {
  final Dio _dio;

  MemoryRemoteDataSourceImpl(this._dio);

  String _extractDioError(DioException e) {
    final data = e.response?.data;
    if (data is Map) {
      if (data.containsKey('errors')) return data['errors'].toString();
      if (data.containsKey('message')) return data['message'].toString();
      if (data.containsKey('title')) return data['title'].toString();
    } else if (data != null) {
      return data.toString();
    }
    return e.message ?? 'Bir hata oluştu.';
  }

  @override
  Future<MemoryContentModel> createMemory(
    Map<String, dynamic> requestBody,
  ) async {
    // Swagger: POST /api/MemoryContent
    try {
      final response = await _dio.post('/api/MemoryContent', data: requestBody);
      return MemoryContentModel.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(_extractDioError(e));
    }
  }

  @override
  Future<List<MemoryContentModel>> getPatientMemories(
    String patientId,
    Map<String, dynamic> queryParams,
  ) async {
    // Swagger: GET /api/MemoryContent/patient/{patientId}
    final response = await _dio.get(
      '/api/MemoryContent/patient/$patientId',
      queryParameters: queryParams,
    );
    return (response.data as List)
        .map((e) => MemoryContentModel.fromJson(e))
        .toList();
  }

  @override
  Future<MemoryContentModel> updateMemory(
    String id,
    Map<String, dynamic> requestBody,
  ) async {
    // Swagger: PUT /api/MemoryContent/{id}
    try {
      final response = await _dio.put(
        '/api/MemoryContent/$id',
        data: requestBody,
      );
      return MemoryContentModel.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(_extractDioError(e));
    }
  }

  @override
  Future<void> deleteMemory(String id) async {
    // Swagger: DELETE /api/MemoryContent/{id}
    await _dio.delete('/api/MemoryContent/$id');
  }
}
