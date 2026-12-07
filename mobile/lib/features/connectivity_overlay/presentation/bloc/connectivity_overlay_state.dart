import 'package:equatable/equatable.dart';

class ConnectivityOverlayState extends Equatable {
  final bool isOffline;
  final bool isChecking;
  final bool hasCheckedOnce;

  const ConnectivityOverlayState({
    this.isOffline = false,
    this.isChecking = false,
    this.hasCheckedOnce = false,
  });

  ConnectivityOverlayState copyWith({
    bool? isOffline,
    bool? isChecking,
    bool? hasCheckedOnce,
  }) {
    return ConnectivityOverlayState(
      isOffline: isOffline ?? this.isOffline,
      isChecking: isChecking ?? this.isChecking,
      hasCheckedOnce: hasCheckedOnce ?? this.hasCheckedOnce,
    );
  }

  @override
  List<Object?> get props => [isOffline, isChecking, hasCheckedOnce];
}
