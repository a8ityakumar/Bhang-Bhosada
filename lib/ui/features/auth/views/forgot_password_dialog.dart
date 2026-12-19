import 'package:flutter/material.dart';

import '../view_models/auth_view_model.dart';

/// Shared modal dialog prompting for an email address and dispatching a
/// Supabase password-reset email via [AuthViewModel].
Future<void> showForgotPasswordDialog(
  BuildContext context, {
  required AuthViewModel viewModel,
  String initialEmail = '',
}) async {
  final controller = TextEditingController(text: initialEmail.trim());
  try {
    final submittedEmail = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Enter your account email and we will send you a password reset link.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: TextInputType.emailAddress,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Email address',
                hintText: 'you@example.com',
              ),
              onSubmitted: (value) =>
                  Navigator.of(dialogContext).pop(value.trim()),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Send link'),
          ),
        ],
      ),
    );

    if (submittedEmail != null && submittedEmail.isNotEmpty) {
      await viewModel.sendPasswordReset(submittedEmail);
    }
  } finally {
    controller.dispose();
  }
}
