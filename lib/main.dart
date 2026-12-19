import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_settings_controller.dart';
import 'core/config/supabase_config.dart';
import 'data/repositories/account_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/chat_repository.dart';
import 'data/repositories/feed_repository.dart';
import 'data/repositories/profile_repository.dart';
import 'data/services/supabase_service.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/auth/views/welcome_auth_page.dart';
import 'ui/features/home/views/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );

  final supabaseService = SupabaseService();
  final authRepository = AuthRepository(supabaseService: supabaseService);
  final profileRepository = ProfileRepository(supabaseService: supabaseService);
  final feedRepository = FeedRepository(supabaseService: supabaseService);
  final chatRepository = ChatRepository(
    supabaseService: supabaseService,
    profileRepository: profileRepository,
  );
  final accountRepository = AccountRepository(
    supabaseService: supabaseService,
    profileRepository: profileRepository,
  );
  await accountRepository.initialize();
  await AppSettingsController.instance.load();

  runApp(
    OpenCampusApp(
      authRepository: authRepository,
      profileRepository: profileRepository,
      feedRepository: feedRepository,
      chatRepository: chatRepository,
      accountRepository: accountRepository,
    ),
  );
}

/// Root widget configuring OLED pitch-black dark mode, editorial light mode, and initial auth gate.
class OpenCampusApp extends StatefulWidget {
  /// Creates an [OpenCampusApp].
  const OpenCampusApp({
    super.key,
    required this.authRepository,
    required this.profileRepository,
    required this.feedRepository,
    this.chatRepository,
    this.accountRepository,
  });

  /// Repository handling user sessions.
  final AuthRepository authRepository;

  /// Repository handling profile reads and updates.
  final ProfileRepository profileRepository;

  /// Repository handling posts, universal uploads, likes, bookmarks, and comments.
  final FeedRepository feedRepository;

  /// Repository handling direct messages and live chat updates.
  final ChatRepository? chatRepository;

  /// Repository managing saved multi-account sessions on this device.
  final AccountRepository? accountRepository;

  @override
  State<OpenCampusApp> createState() => _OpenCampusAppState();
}

class _OpenCampusAppState extends State<OpenCampusApp> {
  StreamSubscription<AuthState>? _authSub;
  bool _browsingAsGuest = false;

  @override
  void initState() {
    super.initState();
    _authSub = widget.authRepository.authChanges.listen((event) {
      if (!mounted) return;
      if (event.event == AuthChangeEvent.signedOut) {
        setState(() => _browsingAsGuest = false);
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showAppShell = widget.authRepository.isSignedIn || _browsingAsGuest;

    return ListenableBuilder(
      listenable: AppSettingsController.instance,
      builder: (context, _) => MaterialApp(
        title: 'OpenCampus',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: AppSettingsController.instance.themeMode,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        child: showAppShell
            ? HomeShell(
                key: const ValueKey<String>('home-shell'),
                authRepository: widget.authRepository,
                profileRepository: widget.profileRepository,
                feedRepository: widget.feedRepository,
                chatRepository: widget.chatRepository,
                accountRepository: widget.accountRepository,
              )
            : WelcomeAuthPage(
                key: const ValueKey<String>('welcome-auth'),
                authRepository: widget.authRepository,
                onAuthenticated: () => setState(() {}),
                onContinueAsGuest: () {
                  setState(() => _browsingAsGuest = true);
                },
              ),
      ),
      ),
    );
  }
}
