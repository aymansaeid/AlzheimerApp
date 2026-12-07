import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/errors/error_handler.dart';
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

  @override
  Future<MemoryContentModel> createMemory(
    Map<String, dynamic> requestBody,
  ) async {
    // Swagger: POST /api/MemoryContent
    try {
      final response = await _dio.post('/api/MemoryContent', data: requestBody);
      return MemoryContentModel.fromJson(response.data);
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'MemoryRemoteDataSource.createMemory',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<List<MemoryContentModel>> getPatientMemories(
    String patientId,
    Map<String, dynamic> queryParams,
  ) async {
    // Swagger: GET /api/MemoryContent/patient/{patientId}
    try {
      final response = await _dio.get(
        '/api/MemoryContent/patient/$patientId',
        queryParameters: queryParams,
      );
      return (response.data as List)
          .map((e) => MemoryContentModel.fromJson(e))
          .toList();
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'MemoryRemoteDataSource.getPatientMemories',
        stackTrace: stack,
      );
    }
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
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'MemoryRemoteDataSource.updateMemory',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> deleteMemory(String id) async {
    // Swagger: DELETE /api/MemoryContent/{id}
    try {
      await _dio.delete('/api/MemoryContent/$id');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'MemoryRemoteDataSource.deleteMemory',
        stackTrace: stack,
      );
    }
  }
}
