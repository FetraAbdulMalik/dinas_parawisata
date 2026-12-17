import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guriang_garut/providers/app_state.dart';
import 'package:guriang_garut/screens/register_screen.dart';
import 'package:provider/provider.dart';

class _RegistrationAppState extends AppState {
  String? resentEmail;

  @override
  Future<RegistrationResult> register(
    String name,
    String email,
    String password,
  ) async =>
      const RegistrationResult.emailVerificationRequired();

  @override
  Future<String?> resendSignupVerification(String email) async {
    resentEmail = email;
    return null;
  }
}

void main() {
  testWidgets('offers verification instructions and email resend',
      (tester) async {
    final appState = _RegistrationAppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: appState,
        child: const MaterialApp(home: RegisterScreen()),
      ),
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Nama Pengguna');
    await tester.enterText(fields.at(1), 'pengguna@example.com');
    await tester.enterText(fields.at(2), 'password!');
    await tester.enterText(fields.at(3), 'password!');
    final submitButton = find.widgetWithText(ElevatedButton, 'Daftar');
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Periksa email Anda'), findsOneWidget);
    expect(
      find.text(
        'Tautan verifikasi akan dikirim ke pengguna@example.com. '
        'Periksa juga folder Spam atau Junk.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Kirim ulang email'));
    await tester.pumpAndSettle();

    expect(appState.resentEmail, 'pengguna@example.com');
    expect(
        find.textContaining('Permintaan kirim ulang berhasil'), findsOneWidget);
  });
}
