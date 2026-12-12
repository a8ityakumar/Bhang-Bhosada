import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../domain/models/app_profile.dart';
import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../../core/widgets/user_avatar.dart';

/// Filterable highlight item shown in the circular Instagram-style story strip.
@immutable
class ProfileHighlightItem {
  /// Creates a [ProfileHighlightItem].
  const ProfileHighlightItem({
    required this.label,
    required this.icon,
    this.kindFilter,
    this.isNewAction = false,
  });

  /// Short label rendered underneath the ring (e.g. `~all`, `photos`, `New`).
  final String label;

  /// Fallback icon shown when no image thumbnail exists for this format.
  final IconData icon;

  /// Media kind filtered when tapped, or `null` for all posts.
  final MediaKind? kindFilter;

  /// Whether tapping this circle opens quick upload instead of filtering.
  final bool isNewAction;
}

/// Instagram-inspired profile header featuring avatar + floating status note,
/// stats row (`posts`, `followers`, `following`), bio/link, and 2-button actions.
class InstagramProfileHeader extends StatelessWidget {
  /// Creates an [InstagramProfileHeader].
  const InstagramProfileHeader({
    super.key,
    required this.profile,
    required this.postCount,
    required this.followerCount,
    required this.followingCount,
    required this.isOwnProfile,
    this.isFollowing = false,
    this.followBusy = false,
    this.onTapFollowers,
    this.onTapFollowing,
    this.onTapStatusNote,
    this.onPrimaryAction,
    this.onSecondaryAction,
  });

  /// Member profile displayed in the header.
  final AppProfile profile;

  /// Total uploaded posts count.
  final int postCount;

  /// Total followers count.
  final int followerCount;

  /// Total following count.
  final int followingCount;

  /// Whether the signed-in user owns this profile.
  final bool isOwnProfile;

  /// Whether the signed-in user currently follows this member.
  final bool isFollowing;

  /// Whether a follow toggle request is currently in flight.
  final bool followBusy;

  /// Called when the followers stat is tapped.
  final VoidCallback? onTapFollowers;

  /// Called when the following stat is tapped.
  final VoidCallback? onTapFollowing;

  /// Called when the floating `"Note..."` bubble is tapped.
  final VoidCallback? onTapStatusNote;

  /// Called when the first action button (`Edit Profile` or `Follow`) is tapped.
  final VoidCallback? onPrimaryAction;

  /// Called when the second action button (`Share Profile` or `Message`) is tapped.
  final VoidCallback? onSecondaryAction;

  Future<void> _openWebsite(BuildContext context, String rawUrl) async {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return;
    final withScheme =
        trimmed.contains('://') ? trimmed : 'https://$trimmed';
    final uri = Uri.tryParse(withScheme);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open website link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasNote = profile.statusNote.trim().isNotEmpty;
    final showNoteBubble = hasNote || isOwnProfile;
    final hasDistinctDisplayName = profile.displayName.trim().isNotEmpty &&
        profile.username != null &&
        profile.username!.trim().isNotEmpty;

    final secondaryBtnBg = isDark
        ? Colors.white.withValues(alpha: 0.11)
        : Colors.black.withValues(alpha: 0.06);
    final secondaryBtnBorder = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.black.withValues(alpha: 0.10);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 96,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showNoteBubble)
                      _StatusNoteBubble(
                        noteText: hasNote ? profile.statusNote.trim() : 'Note...',
                        isPlaceholder: !hasNote,
                        onTap: isOwnProfile ? onTapStatusNote : null,
                      )
                    else
                      const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                          width: 1.5,
                        ),
                      ),
                      child: UserAvatar(
                        name: profile.primaryLabel,
                        avatarUrl: profile.avatarUrl,
                        radius: 37,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Semantics(
                            header: true,
                            child: Text(
                              profile.handleLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                        ),
                        if (profile.campusTag.trim().isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.verified_outlined,
                            size: 17,
                            color: theme.colorScheme.onSurface,
                            semanticLabel: 'Verified member badge',
                          ),
                        ],
                      ],
                    ),
                    if (hasDistinctDisplayName) ...[
                      const SizedBox(height: 2),
                      Text(
                        profile.displayName.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 14,
                      runSpacing: 2,
                      children: [
                        _StatChip(
                          count: postCount,
                          label: postCount == 1 ? 'post' : 'posts',
                        ),
                        _StatChip(
                          count: followerCount,
                          label: followerCount == 1 ? 'follower' : 'followers',
                          onTap: onTapFollowers,
                        ),
                        _StatChip(
                          count: followingCount,
                          label: 'following',
                          onTap: onTapFollowing,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (profile.bio.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              profile.bio.trim(),
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.38),
            ),
          ],
          if (profile.websiteUrl.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Semantics(
              link: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _openWebsite(context, profile.websiteUrl),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.link_rounded,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          profile.websiteUrl.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (profile.campusTag.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.school_outlined,
                  size: 15,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    profile.campusTag.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: isOwnProfile || isFollowing
                      ? OutlinedButton(
                          onPressed: followBusy ? null : onPrimaryAction,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            backgroundColor: secondaryBtnBg,
                            foregroundColor: theme.colorScheme.onSurface,
                            side: BorderSide(color: secondaryBtnBorder),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: Text(
                            isOwnProfile ? 'Edit Profile' : 'Following',
                          ),
                        )
                      : FilledButton(
                          onPressed: followBusy ? null : onPrimaryAction,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: const Text('Follow'),
                        ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: OutlinedButton(
                    onPressed: onSecondaryAction,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      backgroundColor: secondaryBtnBg,
                      foregroundColor: theme.colorScheme.onSurface,
                      side: BorderSide(color: secondaryBtnBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: Text(
                      isOwnProfile ? 'Share Profile' : 'Message',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusNoteBubble extends StatelessWidget {
  const _StatusNoteBubble({
    required this.noteText,
    required this.isPlaceholder,
    this.onTap,
  });

  final String noteText;
  final bool isPlaceholder;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bubbleColor =
        isDark ? const Color(0xFF23252C) : const Color(0xFFF3F4F6);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.black.withValues(alpha: 0.10);
    final textColor = isPlaceholder
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.onSurface;

    final pill = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 92),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            noteText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: 22),
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: bubbleColor,
                shape: BoxShape.circle,
                border: Border.all(color: borderColor, width: 0.8),
              ),
            ),
          ),
        ),
      ],
    );

    if (onTap == null) return pill;

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: isPlaceholder
          ? 'Add status note'
          : 'Edit status note: $noteText',
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(child: pill),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.count,
    required this.label,
    this.onTap,
  });

  final int count;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final child = Text.rich(
      TextSpan(
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurface,
        ),
        children: [
          TextSpan(
            text: '$count ',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
            ),
          ),
          TextSpan(
            text: label,
            style: TextStyle(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Align(alignment: Alignment.centerLeft, widthFactor: 1, child: child),
      );
    }

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: '$count $label',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(widthFactor: 1, child: child),
        ),
      ),
    );
  }
}

/// Circular story/format highlight strip matching Instagram's profile highlights row.
class InstagramHighlightsStrip extends StatelessWidget {
  /// Creates an [InstagramHighlightsStrip].
  const InstagramHighlightsStrip({
    super.key,
    required this.posts,
    required this.selectedFilter,
    required this.onSelectFilter,
    this.showNewAction = false,
    this.onNewTap,
  });

  /// Author's uploaded posts used to source circular thumbnail previews.
  final List<Post> posts;

  /// Currently selected highlight filter (`null` = All).
  final MediaKind? selectedFilter;

  /// Called when a format circle is tapped.
  final ValueChanged<MediaKind?> onSelectFilter;

  /// Whether to append the `+ New` quick-upload circle.
  final bool showNewAction;

  /// Called when `+ New` is tapped.
  final VoidCallback? onNewTap;

  static const List<ProfileHighlightItem> _items = <ProfileHighlightItem>[
    ProfileHighlightItem(
      label: '~all',
      icon: Icons.auto_awesome_mosaic_outlined,
    ),
    ProfileHighlightItem(
      label: 'photos',
      icon: Icons.photo_outlined,
      kindFilter: MediaKind.image,
    ),
    ProfileHighlightItem(
      label: 'videos',
      icon: Icons.play_circle_outline_rounded,
      kindFilter: MediaKind.video,
    ),
    ProfileHighlightItem(
      label: 'notes',
      icon: Icons.notes_rounded,
      kindFilter: MediaKind.text,
    ),
    ProfileHighlightItem(
      label: 'audio',
      icon: Icons.graphic_eq_rounded,
      kindFilter: MediaKind.audio,
    ),
    ProfileHighlightItem(
      label: 'files',
      icon: Icons.description_outlined,
      kindFilter: MediaKind.document,
    ),
  ];

  String? _thumbUrlFor(MediaKind? kind) {
    for (final post in posts) {
      if (post.mediaKind == MediaKind.image &&
          post.mediaUrl != null &&
          (kind == null || kind == MediaKind.image)) {
        return post.mediaUrl;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final list = <ProfileHighlightItem>[
      ..._items,
      if (showNewAction)
        const ProfileHighlightItem(
          label: 'New',
          icon: Icons.add_rounded,
          isNewAction: true,
        ),
    ];

    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final item = list[index];
          final selected =
              !item.isNewAction && selectedFilter == item.kindFilter;
          final thumbUrl = item.isNewAction ? null : _thumbUrlFor(item.kindFilter);

          final ringColor = selected
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant;
          final innerBg = isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.04);

          return Semantics(
            button: true,
            selected: selected,
            excludeSemantics: true,
            label: item.isNewAction ? 'Create new upload' : 'Filter ${item.label}',
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: item.isNewAction
                  ? onNewTap
                  : () => onSelectFilter(item.kindFilter),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 62, minHeight: 48),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: ringColor,
                          width: selected ? 2.2 : 1.4,
                        ),
                      ),
                      child: ClipOval(
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: innerBg),
                          child: thumbUrl != null
                              ? Image.network(
                                  thumbUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Icon(
                                    item.icon,
                                    size: 24,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                )
                              : Icon(
                                  item.icon,
                                  size: 24,
                                  color: selected
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurface,
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Descriptor for a profile content tab in [InstagramIconTabBar].
@immutable
class ProfileTabDescriptor {
  /// Creates a [ProfileTabDescriptor].
  const ProfileTabDescriptor({
    required this.icon,
    required this.label,
  });

  /// Icon displayed in the tab strip.
  final IconData icon;

  /// Semantic accessibility label.
  final String label;
}

/// Minimal Instagram-style icon tab strip above the 3-column media grid.
class InstagramIconTabBar extends StatelessWidget {
  /// Creates an [InstagramIconTabBar].
  const InstagramIconTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelect,
  });

  /// Tabs to display evenly across the strip.
  final List<ProfileTabDescriptor> tabs;

  /// Active tab index.
  final int selectedIndex;

  /// Called when a tab icon is tapped.
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selectedIndex,
                excludeSemantics: true,
                label: tabs[i].label,
                child: InkWell(
                  onTap: () => onSelect(i),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Icon(
                            tabs[i].icon,
                            size: 22,
                            color: i == selectedIndex
                                ? theme.colorScheme.onSurface
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          height: 2,
                          width: i == selectedIndex ? 44 : 0,
                          color: theme.colorScheme.onSurface,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 3-column Instagram-style grid supporting photos, videos, documents, audio, and notes.
class InstagramMediaGrid extends StatelessWidget {
  /// Creates an [InstagramMediaGrid].
  const InstagramMediaGrid({
    super.key,
    required this.posts,
    required this.onTapPost,
  });

  /// Posts rendered in the 3-column grid.
  final List<Post> posts;

  /// Called when a grid tile is tapped.
  final ValueChanged<Post> onTapPost;

  IconData _iconFor(MediaKind kind) {
    switch (kind) {
      case MediaKind.image:
        return Icons.photo_outlined;
      case MediaKind.video:
        return Icons.play_arrow_rounded;
      case MediaKind.audio:
        return Icons.graphic_eq_rounded;
      case MediaKind.document:
        return Icons.description_outlined;
      case MediaKind.text:
        return Icons.notes_rounded;
      case MediaKind.other:
        return Icons.folder_open_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tileBg = isDark
        ? Colors.white.withValues(alpha: 0.07)
        : Colors.black.withValues(alpha: 0.05);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: posts.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
        childAspectRatio: 0.92,
      ),
      itemBuilder: (context, index) {
        final post = posts[index];
        final isImage = post.mediaKind == MediaKind.image &&
            post.mediaUrl != null &&
            post.mediaUrl!.isNotEmpty;

        return Semantics(
          button: true,
          excludeSemantics: true,
          label: post.caption.isNotEmpty
              ? '${post.mediaKind.label} post: ${post.caption}'
              : '${post.mediaKind.label} upload',
          child: InkWell(
            onTap: () => onTapPost(post),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (isImage)
                  Image.network(
                    post.mediaUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _PlaceholderGridTile(
                      background: tileBg,
                      icon: _iconFor(post.mediaKind),
                      label: post.fileName ?? post.caption,
                    ),
                  )
                else
                  _PlaceholderGridTile(
                    background: tileBg,
                    icon: _iconFor(post.mediaKind),
                    label: (post.fileName != null &&
                            post.fileName!.trim().isNotEmpty)
                        ? post.fileName!
                        : post.caption,
                  ),
                if (isImage || post.mediaKind == MediaKind.video)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        post.mediaKind == MediaKind.video
                            ? Icons.play_arrow_rounded
                            : Icons.photo_library_outlined,
                        size: 13,
                        color: Colors.white,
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

class _PlaceholderGridTile extends StatelessWidget {
  const _PlaceholderGridTile({
    required this.background,
    required this.icon,
    required this.label,
  });

  final Color background;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      color: background,
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 26,
            color: theme.colorScheme.onSurface,
          ),
          if (label.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              label.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Modal bottom sheet displaying followers or following accounts with quick navigation.
class FollowListSheet extends StatelessWidget {
  /// Creates a [FollowListSheet].
  const FollowListSheet({
    super.key,
    required this.title,
    required this.futureProfiles,
    required this.onSelectProfile,
  });

  /// Sheet title (e.g. `Followers` or `Following`).
  final String title;

  /// Future resolving the list of member profiles.
  final Future<List<AppProfile>> futureProfiles;

  /// Called when a member row is tapped.
  final ValueChanged<AppProfile> onSelectProfile;

  /// Shows [FollowListSheet] modally.
  static Future<void> show(
    BuildContext context, {
    required String title,
    required Future<List<AppProfile>> futureProfiles,
    required ValueChanged<AppProfile> onSelectProfile,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => FollowListSheet(
        title: title,
        futureProfiles: futureProfiles,
        onSelectProfile: onSelectProfile,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.58,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: FutureBuilder<List<AppProfile>>(
              future: futureProfiles,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final profiles = snapshot.data ?? const <AppProfile>[];
                if (profiles.isEmpty) {
                  return Center(
                    child: Text(
                      'No members yet.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  itemCount: profiles.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 4),
                  itemBuilder: (context, index) {
                    final member = profiles[index];
                    return LiquidGlassSurface(
                      borderRadius: 16,
                      blurSigma: 12,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      onTap: () {
                        Navigator.of(context).pop();
                        onSelectProfile(member);
                      },
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 52),
                        child: Row(
                          children: [
                            UserAvatar(
                              name: member.primaryLabel,
                              avatarUrl: member.avatarUrl,
                              radius: 20,
                              decorative: true,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    member.primaryLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (member.username != null &&
                                      member.username!.trim().isNotEmpty)
                                    Text(
                                      '@${member.username}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (member.campusTag.trim().isNotEmpty)
                              Text(
                                member.campusTag.trim(),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
