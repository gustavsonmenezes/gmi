import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gmi/core/models/user_profile.dart';
import 'package:gmi/core/theme/gmi_theme.dart';
import 'package:gmi/features/auth/presentation/login_page.dart';

void main() {
  testWidgets('PendingApprovalPage renders user details and sign out button', (
    WidgetTester tester,
  ) async {
    var signedOut = false;
    final profile = UserProfile(
      uid: 'uid-test-123',
      name: 'Administrador Teste',
      email: 'admin@municipio.gov.br',
      role: UserRole.pendente,
      entidadeId: 'all',
      active: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: GmiTheme.dark,
        home: PendingApprovalPage(
          profile: profile,
          onSignOut: () => signedOut = true,
        ),
      ),
    );

    expect(find.text('Acesso pendente de liberação'), findsOneWidget);
    expect(find.textContaining('Administrador Teste'), findsOneWidget);

    await tester.tap(find.text('Sair da conta'));
    expect(signedOut, isTrue);
  });
}
