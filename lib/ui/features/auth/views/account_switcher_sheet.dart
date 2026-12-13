import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/account_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../domain/models/saved_account.dart';
import '../../../core/widgets/role_badge.dart';
import '../../../core/widgets/user_avatar.dart';
import 'auth_sheet.dart';

/// Modal bottom sheet triggered by long-pressing the top-right DP avatar button.
/// Displays all signed-in accounts on this device, allowing instant 1-tap switching,
/// removal, or adding another account.
class AccountSwitcherSheet extends StatefulWidget {
  /// Creates an [AccountSwitcherSheet].
  const AccountSwitcherSheet({
    super.key,
    required this.accountRepository,
    required this.authRepository,
  });

  /// Multi-account persistence & switching repository.
  final AccountRepository accountRepository;

  /// Authentication repository forwarded to [AuthSheet] when adding an account.
  final AuthRepository authRepository;

  /// Presents [AccountSwitcherSheet] and returns `true` when the active session changed.
  static Future<bool> show(
    BuildContext context, {
    required AccountRepository accountRepository,
    required AuthRepository authRepository,
  }) async {
    accountRepository.clearError();
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF0A0A0D)
          : null,
      builder: (_) => AccountSwitcherSheet(
        accountRepository: accountRepository,
        authRepository: authRepository,
      ),
    );
    return changed ?? false;
  }

  @override
  State<AccountSwitcherSheet> createState() => _AccountSwitcherSheetState();
}

class _AccountSwitcherSheetState extends State<AccountSwitcherSheet> {
  String? _switchingUserId;

  Future<void> _selectAccount(SavedAccount account) async {
    if (widget.accountRepository.isSwitching) return;
    if (account.id == widget.accountRepository.activeUserId) {
      Navigator.of(context).pop(false);
      return;
    }

    HapticFeedback.selectionClick();
    setState(() => _switchingUserId = account.id);
    final ok = await widget.accountRepository.switchToAccount(account.id);
    if (!mounted) return;
    setState(() => _switchingUserId = null);
    if (ok) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _removeAccount(SavedAccount account) async {
    HapticFeedback.lightImpact();
    await widget.accountRepository.removeAccount(account.id);
    if (!mounted) return;
    if (widget.accountRepository.accounts.isEmpty) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _addAccount() async {
    await widget.accountRepository.recordActiveSession();
    if (!mounted) return;
    final signedIn = await AuthSheet.show(
      context,
      authRepository: widget.authRepository,
    );
    if (signedIn && mounted) {
      await widget.accountRepository.recordActiveSession();
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg =
        isDark ? const Color(0xFF141418) : theme.colorScheme.surfaceContainerLow;
    final cardBorder = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : theme.colorScheme.outlineVariant;

    return ListenableBuilder(
      listenable: widget.accountRepository,
      builder: (context, _) {
        final accounts = widget.accountRepository.accounts;
        final activeId = widget.accountRepository.activeUserId;
        final error = widget.accountRepository.errorMessage;
        final isBusy = widget.accountRepository.isSwitching;

        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Accounts',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tap an account to switch instantly, or add another.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                if (error != null) ...[
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.errorContainer
                            .withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: theme.colorScheme.error.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        error,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
                if (accounts.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: cardBorder),
                    ),
                    child: Text(
                      'No saved accounts on this device yet. Add an account to switch cleanly without signing out.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: cardBorder),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < accounts.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              color: cardBorder,
                            ),
                          _AccountRow(
                            account: accounts[i],
                            isActive: accounts[i].id == activeId,
                            isSwitchingThis: _switchingUserId == accounts[i].id,
                            disableInteractions: isBusy,
                            onTap: () => _selectAccount(accounts[i]),
                            onRemove: () => _removeAccount(accounts[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: isBusy ? null : _addAccount,
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
                    label: Text(
                      accounts.isEmpty
                          ? 'Sign In / Add Account'
                          : 'Add another account',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.account,
    required this.isActive,
    required this.isSwitchingThis,
    required this.disableInteractions,
    required this.onTap,
    required this.onRemove,
  });

  final SavedAccount account;
  final bool isActive;
  final bool isSwitchingThis;
  final bool disableInteractions;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeAccent = isDark ? Colors.white : theme.colorScheme.primary;

    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            selected: isActive,
            excludeSemantics: true,
            label: isActive
                ? '${account.primaryLabel}, ${account.handleLabel}, currently active account'
                : 'Switch to ${account.primaryLabel}, ${account.handleLabel}',
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: disableInteractions ? null : onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                  child: Row(
                    children: [
                      UserAvatar(
                        name: account.primaryLabel,
                        avatarUrl: account.avatarUrl,
                        radius: 22,
                        decorative: true,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 2,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  account.primaryLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                RoleBadge.fromRole(
                                  role: account.role,
                                  isVerified: account.isVerified,
                                  compact: true,
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              account.handleLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isSwitchingThis)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else if (isActive)
                        Icon(
                          Icons.check_circle_rounded,
                          size: 22,
                          color: activeAccent,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: isActive
              ? 'Sign out of ${account.handleLabel}'
              : 'Remove ${account.handleLabel}',
          onPressed: disableInteractions ? null : onRemove,
          icon: Icon(
            Icons.close_rounded,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}
