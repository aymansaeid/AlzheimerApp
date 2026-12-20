import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/care_network/domain/entities/care_team_member.dart';
import 'package:mobile/features/care_network/presentation/widgets/user_detail_card.dart';

void main() {
  final member = CareTeamMember(
    id: 'u1',
    fullName: 'Ahmet Yılmaz',
    role: 'Admin',
    joinedAt: DateTime(2026, 12, 1),
    phoneNumber: '0555 123 45 67',
    email: 'ahmet@example.com',
    relationshipType: 'Oğlu',
  );

  testWidgets('patient view displays phone number card while keeping email hidden', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: UserDetailCard(
              user: member,
              isMe: false,
              isPatientView: true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Telefon'), findsOneWidget);
    expect(find.text('0555 123 45 67'), findsOneWidget);
    expect(find.text('E-posta'), findsNothing);
    expect(find.text('ahmet@example.com'), findsNothing);
  });

  testWidgets('shows plain relationship badge when editing is disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: UserDetailCard(
              user: member,
              isMe: false,
              canEditRelationship: false,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Oğlu'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
  });

  testWidgets(
    'shows editable relationship badge on second row and triggers callback',
    (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: UserDetailCard(
                user: member,
                isMe: true,
                canEditRelationship: true,
                onEditRelationship: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      final profileBadge = find.text('Bu sizin profiliniz');
      final relationshipBadge = find.text('Oğlu');
      expect(profileBadge, findsOneWidget);
      expect(relationshipBadge, findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);

      final profileY = tester.getTopLeft(profileBadge).dy;
      final relationshipY = tester.getTopLeft(relationshipBadge).dy;
      expect(relationshipY, greaterThan(profileY));

      await tester.tap(relationshipBadge);
      await tester.pump();
      expect(tapped, isTrue);
    },
  );

  testWidgets(
    'disables relationship badge tap and shows spinner while updating',
    (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: UserDetailCard(
                user: member,
                isMe: true,
                canEditRelationship: true,
                isUpdatingRelationship: true,
                onEditRelationship: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);

      await tester.tap(find.text('Oğlu'));
      await tester.pump();
      expect(tapped, isFalse);
    },
  );
}
