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
}
