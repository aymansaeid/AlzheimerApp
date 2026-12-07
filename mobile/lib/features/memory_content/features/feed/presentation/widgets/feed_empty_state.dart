import 'package:material_ui/material_ui.dart';

class FeedEmptyState extends StatelessWidget {
  const FeedEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _emptyIcon(context),
                const SizedBox(height: 16),
                _emptyText(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyIcon(BuildContext context) {
    return Icon(
      Icons.photo_library_outlined,
      size: 64,
      color: Theme.of(
        context,
      ).colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
    );
  }

  Widget _emptyText(BuildContext context) {
    return Text(
      'Henüz bir anı paylaşılmamış.',
      style: Theme.of(context).textTheme.bodyMedium,
    );
  }
}
