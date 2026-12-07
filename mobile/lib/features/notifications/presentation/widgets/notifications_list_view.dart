import 'package:material_ui/material_ui.dart';
import '../../domain/entities/alert_entity.dart';
import 'alert_list_tile.dart';

class NotificationsListView extends StatelessWidget {
  final List<AlertEntity> alerts;
  final Set<String> markingReadIds;
  final bool hasUnread;
  final ValueNotifier<String?> openSwipeAlertId;
  final void Function(AlertEntity alert) onMarkAsRead;
  final void Function(AlertEntity alert) onDelete;
  final void Function(AlertEntity alert) onTap;

  const NotificationsListView({
    super.key,
    required this.alerts,
    required this.markingReadIds,
    required this.hasUnread,
    required this.openSwipeAlertId,
    required this.onMarkAsRead,
    required this.onDelete,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollStartNotification>(
      onNotification: (_) {
        if (openSwipeAlertId.value != null) {
          openSwipeAlertId.value = null;
        }
        return false;
      },
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 16, 16, hasUnread ? 76 : 16),
        itemCount: alerts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final alert = alerts[index];
          return AlertListTile(
            key: ValueKey(alert.id),
            alert: alert,
            isMarkingRead: markingReadIds.contains(alert.id),
            openSwipeAlertId: openSwipeAlertId,
            onMarkAsRead: () => onMarkAsRead(alert),
            onDelete: () => onDelete(alert),
            onTap: () => onTap(alert),
          );
        },
      ),
    );
  }
}
