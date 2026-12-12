import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/supabase_config.dart';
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
  final chatRepository = ChatRepository(supabaseService: supabaseService);

  runApp(
    OpenCampusApp(
      authRepository: authRepository,
      profileRepository: profileRepository,
      feedRepository: feedRepository,
      chatRepository: chatRepository,
    ),
  );
}

/// Root widget configuring minimal light/dark themes and initial auth gate.
class OpenCampusApp extends StatefulWidget {
  /// Creates an [OpenCampusApp].
  const OpenCampusApp({
    super.key,
    required this.authRepository,
    required this.profileRepository,
    required this.feedRepository,
    required this.chatRepository,
  });

  /// Repository handling user sessions.
  final AuthRepository authRepository;

  /// Repository handling profile reads and updates.
  final ProfileRepository profileRepository;

  /// Repository handling posts, universal uploads, likes, bookmarks, and comments.
  final FeedRepository feedRepository;

  /// Repository handling real-time direct messages.
  final ChatRepository chatRepository;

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

    return MaterialApp(
      title: 'OpenCampus',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        child: showAppShell
            ? HomeShell(
                key: const ValueKey<String>('home-shell'),
                authRepository: widget.authRepository,
                profileRepository: widget.profileRepository,
                feedRepository: widget.feedRepository,
                chatRepository: widget.chatRepository,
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
    );
  }
}
