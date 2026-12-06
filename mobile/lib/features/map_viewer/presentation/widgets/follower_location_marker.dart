import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_compass/flutter_compass.dart';

import '../../../../core/theme/app_theme.dart';

class FollowerLocationMarker extends StatefulWidget {
  const FollowerLocationMarker({super.key});

  @override
  State<FollowerLocationMarker> createState() => _FollowerLocationMarkerState();
}

class _FollowerLocationMarkerState extends State<FollowerLocationMarker>
    with WidgetsBindingObserver {
  StreamSubscription<CompassEvent>? _compassSub;
  double? _heading;
  bool _isTickerEnabled = true;
  bool _isAppResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tickerEnabled = TickerMode.valuesOf(context).enabled;
    if (_isTickerEnabled != tickerEnabled || _compassSub == null) {
      _isTickerEnabled = TickerMode.valuesOf(context).enabled;
      _syncCompassSubscription();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_isAppResumed != resumed) {
      _isAppResumed = resumed;
      _syncCompassSubscription();
    }
  }

  void _syncCompassSubscription() {
    final shouldListen = _isTickerEnabled && _isAppResumed;
    if (shouldListen) {
      if (_compassSub != null) return;
      _compassSub = FlutterCompass.events?.listen(
        (event) {
          final next = event.heading;
          if (next == null || next.isNaN) return;
          if (_heading == null || (next - _heading!).abs() >= 2.5) {
            if (mounted) {
              setState(() {
                _heading = next;
              });
            }
          }
        },
        onError: (_) {},
      );
    } else {
      _compassSub?.cancel();
      _compassSub = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _compassSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appColors = Theme.of(context).appColors;
    final infoColor = appColors.info;
    final borderRingColor = appColors.onOverlay;

    return RepaintBoundary(
      child: SizedBox(
        width: 64,
        height: 64,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: infoColor.withValues(alpha: 0.25),
              ),
            ),
            if (_heading != null)
              Transform.rotate(
                angle: _heading! * (math.pi / 180.0),
                child: CustomPaint(
                  size: const Size(64, 64),
                  painter: _HeadingArrowPainter(
                    fillColor: infoColor,
                    borderColor: borderRingColor,
                  ),
                ),
              ),
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: infoColor,
                border: Border.all(color: borderRingColor, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: appColors.softShadow,
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeadingArrowPainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;

  const _HeadingArrowPainter({
    required this.fillColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    const tipY = 4.0;
    const baseY = 17.0;
    const halfWidth = 7.5;

    final path = Path()
      ..moveTo(cx, tipY)
      ..lineTo(cx + halfWidth, baseY)
      ..lineTo(cx, baseY - 3.0)
      ..lineTo(cx - halfWidth, baseY)
      ..close();

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, borderPaint);
    canvas.drawPath(path, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _HeadingArrowPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.borderColor != borderColor;
}
