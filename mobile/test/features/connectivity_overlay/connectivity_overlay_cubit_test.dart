import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/features/connectivity_overlay/presentation/bloc/connectivity_overlay_cubit.dart';

class _FakeConnectivityService implements ConnectivityService {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  bool nextResult;
  int checkCount = 0;

  _FakeConnectivityService({this.nextResult = true});

  @override
  Stream<bool> get onStatusChanged => _controller.stream;

  @override
  bool? get lastKnownStatus => nextResult;

  @override
  Future<bool> hasInternetConnection() async {
    checkCount++;
    return nextResult;
  }

  @override
  void triggerImmediateCheck() {
    unawaited(hasInternetConnection());
  }

  void emitStatus(bool isConnected) {
    nextResult = isConnected;
    _controller.add(isConnected);
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}

void main() {
  group('ConnectivityOverlayCubit', () {
    test('marks state offline when initial check returns false', () async {
      final service = _FakeConnectivityService(nextResult: false);
      final cubit = ConnectivityOverlayCubit(service);

      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.isOffline, isTrue);
      expect(cubit.state.hasCheckedOnce, isTrue);
      expect(cubit.state.isChecking, isFalse);

      await cubit.close();
      service.dispose();
    });

    test('updates isOffline reactively from connectivity stream', () async {
      final service = _FakeConnectivityService(nextResult: true);
      final cubit = ConnectivityOverlayCubit(service);

      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.isOffline, isFalse);

      service.emitStatus(false);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.isOffline, isTrue);

      service.emitStatus(true);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.isOffline, isFalse);

      await cubit.close();
      service.dispose();
    });

    test('recheck updates state when connectivity returns', () async {
      final service = _FakeConnectivityService(nextResult: false);
      final cubit = ConnectivityOverlayCubit(service);

      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.isOffline, isTrue);

      service.nextResult = true;
      await cubit.recheck();

      expect(cubit.state.isOffline, isFalse);
      expect(service.checkCount, greaterThanOrEqualTo(2));

      await cubit.close();
      service.dispose();
    });
  });
}
