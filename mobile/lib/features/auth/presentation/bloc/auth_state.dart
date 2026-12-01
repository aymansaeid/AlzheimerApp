import 'package:equatable/equatable.dart';
import '../../domain/entities/user.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthUnauthenticated extends AuthState {}

class AuthLoading extends AuthState {}

class AuthAuthenticated extends AuthState {
  final User user;
  final bool isSetupComplete;
  final bool isLoggingOut;

  const AuthAuthenticated(
    this.user, {
    required this.isSetupComplete,
    this.isLoggingOut = false,
  });

  @override
  List<Object?> get props => [user, isSetupComplete, isLoggingOut];
}

class AuthError extends AuthState {
  final String message;

  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}
