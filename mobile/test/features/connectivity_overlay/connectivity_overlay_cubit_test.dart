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

  bool isForeground = true;

  @override
  void triggerImmediateCheck() {
    unawaited(hasInternetConnection());
  }

  @override
  void setForeground(bool isForeground) {
    this.isForeground = isForeground;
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

    test('ignores offline stream events while app is backgrounded', () async {
      final service = _FakeConnectivityService(nextResult: true);
      final cubit = ConnectivityOverlayCubit(service);

      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.isOffline, isFalse);

      cubit.onAppBackgrounded();
      expect(service.isForeground, isFalse);

      service.emitStatus(false);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.isOffline, isFalse);

      service.nextResult = true;
      await cubit.onAppResumed();
      expect(service.isForeground, isTrue);
      expect(cubit.state.isOffline, isFalse);

      await cubit.close();
      service.dispose();
    });

    test('marks offline after resume grace recheck when still disconnected', () async {
      final service = _FakeConnectivityService(nextResult: true);
      final cubit = ConnectivityOverlayCubit(service);

      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.isOffline, isFalse);

      cubit.onAppBackgrounded();
      service.nextResult = false;

      await cubit.onAppResumed();
      expect(cubit.state.isOffline, isTrue);

      await cubit.close();
      service.dispose();
    });
  });
}
