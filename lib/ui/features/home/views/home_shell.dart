import 'package:flutter/material.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../core/widgets/floating_pill_dock.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../auth/views/auth_sheet.dart';
import '../../explore/views/explore_page.dart';
import '../../feed/view_models/feed_view_model.dart';
import '../../feed/views/feed_page.dart';
import '../../profile/views/profile_page.dart';

/// Root shell with pitch-black OLED liquid-glass canvas, swipeable pages, and floating pill dock.
class HomeShell extends StatefulWidget {
  /// Creates a [HomeShell].
  const HomeShell({
    super.key,
    required this.authRepository,
    required this.profileRepository,
    required this.feedRepository,
  });

  /// Repository managing auth sessions.
  final AuthRepository authRepository;

  /// Repository managing user profiles and followers.
  final ProfileRepository profileRepository;

  /// Repository managing posts, uploads, likes, bookmarks, and comments.
  final FeedRepository feedRepository;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final FeedViewModel _feedViewModel;
  late final PageController _pageController;
  int _selectedIndex = 0;

  static const List<DockDestination> _destinations = <DockDestination>[
    DockDestination(
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    DockDestination(
      label: 'Space',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  static const DockDestination _searchDestination = DockDestination(
    label: 'Search',
    icon: Icons.search_rounded,
    selectedIcon: Icons.search_rounded,
  );

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
    _feedViewModel = FeedViewModel(
      feedRepository: widget.feedRepository,
      authRepository: widget.authRepository,
      profileRepository: widget.profileRepository,
    )..initialize();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _feedViewModel.dispose();
    super.dispose();
  }

  Future<bool> _ensureSignedIn() async {
    if (widget.authRepository.isSignedIn) return true;
    return AuthSheet.show(
      context,
      authRepository: widget.authRepository,
    );
  }

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      FeedPage(
        viewModel: _feedViewModel,
        feedRepository: widget.feedRepository,
        authRepository: widget.authRepository,
        profileRepository: widget.profileRepository,
        onEnsureSignedIn: _ensureSignedIn,
      ),
      ProfilePage(
        authRepository: widget.authRepository,
        profileRepository: widget.profileRepository,
        feedRepository: widget.feedRepository,
        feedViewModel: _feedViewModel,
      ),
      ExplorePage(
        viewModel: _feedViewModel,
        feedRepository: widget.feedRepository,
        authRepository: widget.authRepository,
        profileRepository: widget.profileRepository,
        onEnsureSignedIn: _ensureSignedIn,
      ),
    ];

    return Scaffold(
      extendBody: true,
      body: LiquidBackground(
        child: Stack(
          children: [
            PageView(
              controller: _pageController,
              onPageChanged: (index) {
                if (_selectedIndex != index) {
                  setState(() => _selectedIndex = index);
                }
              },
              children: pages,
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FloatingPillDock(
                destinations: _destinations,
                trailingDestination: _searchDestination,
                selectedIndex: _selectedIndex,
                onSelect: _selectTab,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
