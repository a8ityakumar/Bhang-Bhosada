import 'package:flutter/material.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../core/widgets/floating_pill_dock.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../auth/views/auth_sheet.dart';
import '../../chats/view_models/chats_view_model.dart';
import '../../chats/views/chats_page.dart';
import '../../composer/views/composer_sheet.dart';
import '../../explore/views/explore_page.dart';
import '../../feed/view_models/feed_view_model.dart';
import '../../feed/views/feed_page.dart';
import '../../profile/views/profile_page.dart';

/// Root shell with ambient liquid-glass canvas, swipeable pages, and floating pill dock.
class HomeShell extends StatefulWidget {
  /// Creates a [HomeShell].
  const HomeShell({
    super.key,
    required this.authRepository,
    required this.profileRepository,
    required this.feedRepository,
    required this.chatRepository,
  });

  /// Repository managing auth sessions.
  final AuthRepository authRepository;

  /// Repository managing user profiles and followers.
  final ProfileRepository profileRepository;

  /// Repository managing posts, uploads, likes, bookmarks, and comments.
  final FeedRepository feedRepository;

  /// Repository managing direct message conversations.
  final ChatRepository chatRepository;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final FeedViewModel _feedViewModel;
  late final ChatsViewModel _chatsViewModel;
  late final PageController _pageController;
  int _selectedIndex = 0;
  bool _quickMenuOpen = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
    _feedViewModel = FeedViewModel(
      feedRepository: widget.feedRepository,
      authRepository: widget.authRepository,
      profileRepository: widget.profileRepository,
    )..initialize();
    _chatsViewModel = ChatsViewModel(
      chatRepository: widget.chatRepository,
      profileRepository: widget.profileRepository,
      authRepository: widget.authRepository,
    )..initialize();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _feedViewModel.dispose();
    _chatsViewModel.dispose();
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
    if (_quickMenuOpen) {
      setState(() => _quickMenuOpen = false);
    }
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _handleQuickAction(DockQuickAction action) async {
    setState(() => _quickMenuOpen = false);
    if (!await _ensureSignedIn() || !mounted) return;

    final created = await ComposerSheet.show(
      context,
      feedRepository: widget.feedRepository,
      initialPickPhoto: action == DockQuickAction.photo,
      initialPickVideo: action == DockQuickAction.video,
      initialPickAnyFile: action == DockQuickAction.file,
    );
    if (created != null && mounted) {
      _feedViewModel.prependPost(created);
      _selectTab(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      FeedPage(
        viewModel: _feedViewModel,
        feedRepository: widget.feedRepository,
        authRepository: widget.authRepository,
        profileRepository: widget.profileRepository,
        chatRepository: widget.chatRepository,
        onEnsureSignedIn: _ensureSignedIn,
        onOpenExplore: () => _selectTab(1),
        onOpenProfileTab: () => _selectTab(3),
      ),
      ExplorePage(
        viewModel: _feedViewModel,
        feedRepository: widget.feedRepository,
        authRepository: widget.authRepository,
        profileRepository: widget.profileRepository,
        chatRepository: widget.chatRepository,
        onEnsureSignedIn: _ensureSignedIn,
      ),
      ChatsPage(
        viewModel: _chatsViewModel,
        chatRepository: widget.chatRepository,
        authRepository: widget.authRepository,
        profileRepository: widget.profileRepository,
        feedRepository: widget.feedRepository,
        feedViewModel: _feedViewModel,
        onEnsureSignedIn: _ensureSignedIn,
      ),
      ProfilePage(
        authRepository: widget.authRepository,
        profileRepository: widget.profileRepository,
        feedRepository: widget.feedRepository,
        feedViewModel: _feedViewModel,
        chatRepository: widget.chatRepository,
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
                if (_selectedIndex != index || _quickMenuOpen) {
                  setState(() {
                    _selectedIndex = index;
                    _quickMenuOpen = false;
                  });
                }
              },
              children: pages,
            ),
            if (_quickMenuOpen)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => setState(() => _quickMenuOpen = false),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ListenableBuilder(
                listenable: _chatsViewModel,
                builder: (context, _) {
                  final destinations = <DockDestination>[
                    const DockDestination(
                      label: 'Home',
                      icon: Icons.home_outlined,
                      selectedIcon: Icons.home_rounded,
                    ),
                    const DockDestination(
                      label: 'Search',
                      icon: Icons.search_rounded,
                      selectedIcon: Icons.search_rounded,
                    ),
                    DockDestination(
                      label: 'Chats',
                      icon: Icons.chat_bubble_outline_rounded,
                      selectedIcon: Icons.chat_bubble_rounded,
                      badgeCount: _chatsViewModel.totalUnreadCount,
                    ),
                    const DockDestination(
                      label: 'Space',
                      icon: Icons.person_outline_rounded,
                      selectedIcon: Icons.person_rounded,
                    ),
                  ];
                  return FloatingPillDock(
                    destinations: destinations,
                    selectedIndex: _selectedIndex,
                    onSelect: _selectTab,
                    quickMenuOpen: _quickMenuOpen,
                    onToggleQuickMenu: () {
                      setState(() => _quickMenuOpen = !_quickMenuOpen);
                    },
                    onQuickAction: _handleQuickAction,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
