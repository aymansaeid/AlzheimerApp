import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/errors/error_handler.dart';
import '../models/medicine_model.dart';

abstract class MedicineRemoteDataSource {
  Future<MedicineModel> addMedicine(MedicineModel medicine);
  Future<List<MedicineModel>> getMedicines(String patientId);
  Future<MedicineModel> getMedicineById(String id);
  Future<MedicineModel> updateMedicine(MedicineModel medicine);
  Future<void> deleteMedicine(String id);
}

@LazySingleton(as: MedicineRemoteDataSource)
class MedicineRemoteDataSourceImpl implements MedicineRemoteDataSource {
  final Dio dio;

  MedicineRemoteDataSourceImpl(this.dio);

  @override
  Future<MedicineModel> addMedicine(MedicineModel medicine) async {
    try {
      final response = await dio.post(
        '/api/Medicine',
        data: medicine.toCreateJson(),
      );
      return MedicineModel.fromJson(response.data as Map<String, dynamic>);
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'MedicineRemoteDataSource.addMedicine',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<List<MedicineModel>> getMedicines(String patientId) async {
    try {
      final response = await dio.get('/api/Medicine/patient/$patientId');
      if (response.data is List) {
        return (response.data as List)
            .map((json) => MedicineModel.fromJson(json as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'MedicineRemoteDataSource.getMedicines',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<MedicineModel> getMedicineById(String id) async {
    try {
      final response = await dio.get('/api/Medicine/$id');
      return MedicineModel.fromJson(response.data as Map<String, dynamic>);
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'MedicineRemoteDataSource.getMedicineById',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<MedicineModel> updateMedicine(MedicineModel medicine) async {
    try {
      final response = await dio.put(
        '/api/Medicine/${medicine.id}',
        data: medicine.toUpdateJson(),
      );
      if (response.data is Map<String, dynamic>) {
        return MedicineModel.fromJson(response.data as Map<String, dynamic>);
      }
      return medicine;
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'MedicineRemoteDataSource.updateMedicine',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> deleteMedicine(String id) async {
    try {
      await dio.delete('/api/Medicine/$id');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'MedicineRemoteDataSource.deleteMedicine',
        stackTrace: stack,
      );
    }
  }
}
