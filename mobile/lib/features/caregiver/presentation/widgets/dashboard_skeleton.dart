import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

class DashboardSkeleton extends StatefulWidget {
  const DashboardSkeleton({super.key});

  @override
  State<DashboardSkeleton> createState() => _DashboardSkeletonState();
}

class _DashboardSkeletonState extends State<DashboardSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      lowerBound: 0.35,
      upperBound: 0.75,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = Theme.of(context).colorScheme.surfaceContainerHighest;

    return FadeTransition(
      opacity: _controller,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _box(width: 120, height: 42, radius: AppRadius.full, color: baseColor),
              const SizedBox(width: 8),
              _box(width: 120, height: 42, radius: AppRadius.full, color: baseColor),
            ],
          ),
          const SizedBox(height: 16),
          _box(
            width: double.infinity,
            height: 224,
            radius: AppRadius.xl,
            color: baseColor,
          ),
          const SizedBox(height: 16),
          _box(
            width: double.infinity,
            height: 168,
            radius: AppRadius.xl,
            color: baseColor,
          ),
        ],
      ),
    );
  }

  Widget _box({
    required double width,
    required double height,
    required BorderRadiusGeometry radius,
    required Color color,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: radius,
      ),
    );
  }
}
