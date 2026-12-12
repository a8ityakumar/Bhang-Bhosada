import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/supabase_config.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/feed_repository.dart';
import 'data/repositories/profile_repository.dart';
import 'data/services/supabase_service.dart';
import 'ui/core/theme/app_theme.dart';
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

  runApp(
    OpenCampusApp(
      authRepository: authRepository,
      profileRepository: profileRepository,
      feedRepository: feedRepository,
    ),
  );
}

/// Root widget configuring the minimal light/dark themes and [HomeShell].
class OpenCampusApp extends StatelessWidget {
  /// Creates an [OpenCampusApp].
  const OpenCampusApp({
    super.key,
    required this.authRepository,
    required this.profileRepository,
    required this.feedRepository,
  });

  /// Repository handling user sessions.
  final AuthRepository authRepository;

  /// Repository handling profile reads and updates.
  final ProfileRepository profileRepository;

  /// Repository handling posts, universal uploads, likes, bookmarks, and comments.
  final FeedRepository feedRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OpenCampus',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: HomeShell(
        authRepository: authRepository,
        profileRepository: profileRepository,
        feedRepository: feedRepository,
      ),
    );
  }
}
