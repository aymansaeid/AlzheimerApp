import 'package:material_ui/material_ui.dart';

class MedicineScrollRefreshPlaceholder extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final Widget child;

  const MedicineScrollRefreshPlaceholder({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: child,
          ),
        ),
      ),
    );
  }
}
