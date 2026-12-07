import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/care_network/domain/entities/care_team_member.dart';
import 'package:mobile/features/care_network/presentation/widgets/team_member_list_item.dart';
import 'package:mobile/features/care_network/presentation/widgets/user_detail_card.dart';

void main() {
  final adminMember = CareTeamMember(
    id: 'u1',
    fullName: 'Ayşe Demir',
    role: 'Admin',
    joinedAt: DateTime(2026, 12, 1),
    phoneNumber: '05551112233',
    email: 'ayse@example.com',
    relationshipType: 'Kızı',
  );

  final viewerMember = CareTeamMember(
    id: 'u2',
    fullName: 'Mehmet Kaya',
    role: 'Viewer',
    joinedAt: DateTime(2026, 12, 2),
  );

  testWidgets('TeamMemberListItem uses clean Turkish role labels without English suffixes', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Column(
            children: [
              TeamMemberListItem(
                member: adminMember,
                isMe: true,
                isCurrentUserAdmin: true,
              ),
              TeamMemberListItem(
                member: viewerMember,
                isMe: false,
                isCurrentUserAdmin: true,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Yönetici'), findsOneWidget);
    expect(find.text('Takipçi'), findsOneWidget);
    expect(find.textContaining('(Admin)'), findsNothing);
    expect(find.textContaining('(Viewer)'), findsNothing);
    expect(find.text('Kızı'), findsOneWidget);
  });

  testWidgets('UserDetailCard shows Ara button when phone exists and !isMe, hides when isMe', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: UserDetailCard(
              user: adminMember,
              isMe: false,
              isPatientView: false,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Yönetici'), findsOneWidget);
    expect(find.text('Ara'), findsOneWidget);
    expect(find.text('05551112233'), findsOneWidget);
    expect(find.text('ayse@example.com'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: UserDetailCard(
              user: adminMember,
              isMe: true,
              isPatientView: false,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Ara'), findsNothing);
    expect(find.text('Bu sizin profiliniz'), findsOneWidget);
  });
}
