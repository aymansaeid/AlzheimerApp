import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/user.dart';

abstract class AuthRepository {
  Future<Either<Failure, User>> login(String email, String password);

  Future<Either<Failure, User>> register(
    String email,
    String password,
    String fullName,
    String phone,
    int role, {
    String? profilePhotoUrl,
  });
  Future<Either<Failure, void>> updateFcmToken(String fcmToken);
  Future<Either<Failure, User>> checkAuthStatus();
  Future<Either<Failure, void>> logout();

  Future<Either<Failure, void>> forgotPassword(String email);

  Future<Either<Failure, bool>> verifyResetCode({
    required String email,
    required String code,
  });

  Future<Either<Failure, void>> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });
}
