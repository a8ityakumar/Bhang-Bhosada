import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_campus/data/repositories/auth_repository.dart';
import 'package:open_campus/ui/core/theme/app_theme.dart';
import 'package:open_campus/ui/features/auth/view_models/auth_view_model.dart';
import 'package:open_campus/ui/features/auth/views/welcome_auth_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Stream<AuthState> get authChanges => const Stream<AuthState>.empty();

  @override
  User? get currentUser => null;

  @override
  bool get isSignedIn => false;

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<void> resetPasswordForEmail(String email) async {}

  @override
  Future<void> deleteAccount() async {}

  @override
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
    String? campusTag,
    String? username,
  }) async =>
      true;
}

void main() {
  testWidgets(
      'WelcomeAuthPage switches Sign In / Create Account, validates, and passes a11y checks',
      (WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    try {
      final repo = _FakeAuthRepository();
      final vm = AuthViewModel(authRepository: repo);
      var guestTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          home: WelcomeAuthPage(
            authRepository: repo,
            viewModel: vm,
            onContinueAsGuest: () => guestTapped = true,
          ),
        ),
      );

      expect(find.text('OpenCampus'), findsOneWidget);
      expect(find.text('Continue with Google'), findsNothing);
      expect(find.text('Full name'), findsNothing);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text('Create Account').first);
      await tester.pump();

      expect(find.text('Full name'), findsOneWidget);
      expect(find.text('Username (optional, unique)'), findsOneWidget);
      expect(find.text('College or community (optional)'), findsOneWidget);

      final submitButton = find.widgetWithText(FilledButton, 'Create Account');
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pump();
      expect(
        find.text('Enter a valid email and a password of 6+ characters.'),
        findsOneWidget,
      );

      final guestButton = find.text('Browse public feed first');
      await tester.ensureVisible(guestButton);
      await tester.tap(guestButton);
      await tester.pump();
      expect(guestTapped, isTrue);

      vm.dispose();
    } finally {
      handle.dispose();
    }
  });
}
