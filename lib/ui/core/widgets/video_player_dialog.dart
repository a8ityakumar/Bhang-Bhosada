import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../../core/utils/media_url_helper.dart';
import '../../../data/services/supabase_service.dart';
import '../../../domain/models/post.dart';
import 'frosted_glass.dart';

/// Callback resolving a Backblaze B2 playback URL for [storagePath].
typedef VideoPlayUrlResolver = Future<String> Function({
  required String storagePath,
  bool forceRefresh,
});

/// In-app video player dialog supporting Backblaze B2 signed URLs (with
/// automatic single 403 refresh retry) and legacy Supabase Storage videos.
class VideoPlayerDialog extends StatefulWidget {
  /// Creates a [VideoPlayerDialog].
  const VideoPlayerDialog({
    super.key,
    required this.post,
    this.resolveB2PlayUrl,
    this.controllerBuilder,
    @visibleForTesting this.videoViewBuilder,
  });

  /// Video post to play.
  final Post post;

  /// Optional resolver override (defaults to `SupabaseService().getVideoPlayUrl`).
  final VideoPlayUrlResolver? resolveB2PlayUrl;

  /// Optional `VideoPlayerController` factory override for widget tests.
  final VideoPlayerController Function(Uri uri)? controllerBuilder;

  /// Optional widget builder for rendering the active [VideoPlayerController] in tests.
  final Widget Function(VideoPlayerController controller)? videoViewBuilder;

  /// Presents the video player modal for [post].
  static Future<void> show(
    BuildContext context, {
    required Post post,
    VideoPlayUrlResolver? resolveB2PlayUrl,
    VideoPlayerController Function(Uri uri)? controllerBuilder,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => VideoPlayerDialog(
        post: post,
        resolveB2PlayUrl: resolveB2PlayUrl,
        controllerBuilder: controllerBuilder,
      ),
    );
  }

  @override
  State<VideoPlayerDialog> createState() => _VideoPlayerDialogState();
}

class _VideoPlayerDialogState extends State<VideoPlayerDialog> {
  VideoPlayerController? _controller;
  String? _activeUrl;
  String? _error;
  bool _isLoading = true;
  bool _hasRetried403 = false;
  bool _isDisposed = false;

  bool get _isB2Video =>
      MediaUrlHelper.isB2VideoStoragePath(widget.post.storagePath);

  @override
  void initState() {
    super.initState();
    _loadAndPlay(forceRefresh: false);
  }

  @override
  void dispose() {
    _isDisposed = true;
    _disposeController();
    super.dispose();
  }

  void _disposeController() {
    final existing = _controller;
    _controller = null;
    if (existing != null) {
      existing.removeListener(_onControllerUpdated);
      existing.dispose();
    }
  }

  bool _looksLike403(Object error) {
    final lower = error.toString().toLowerCase();
    return lower.contains('403') ||
        lower.contains('forbidden') ||
        lower.contains('unauthorized');
  }

  Future<String> _resolveUrl({required bool forceRefresh}) async {
    if (_isB2Video) {
      final storagePath = widget.post.storagePath!.trim();
      final resolver = widget.resolveB2PlayUrl ??
          ({required String storagePath, bool forceRefresh = false}) =>
              SupabaseService().getVideoPlayUrl(
                storagePath: storagePath,
                forceRefresh: forceRefresh,
              );
      return resolver(storagePath: storagePath, forceRefresh: forceRefresh);
    }

    final legacyUrl = widget.post.mediaUrl?.trim() ?? '';
    if (legacyUrl.isEmpty) {
      throw StateError('Video URL unavailable.');
    }
    return legacyUrl;
  }

  Future<void> _loadAndPlay({required bool forceRefresh}) async {
    if (_isDisposed) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final url = await _resolveUrl(forceRefresh: forceRefresh);
      if (_isDisposed) return;

      final uri = Uri.tryParse(url);
      if (uri == null || !uri.hasScheme) {
        throw StateError('Invalid video playback link.');
      }

      _disposeController();
      final controller = widget.controllerBuilder != null
          ? widget.controllerBuilder!(uri)
          : VideoPlayerController.networkUrl(uri);
      _controller = controller;
      _activeUrl = url;
      controller.addListener(_onControllerUpdated);

      await controller.initialize();
      if (_isDisposed) {
        controller.removeListener(_onControllerUpdated);
        await controller.dispose();
        return;
      }

      await controller.play();
      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (error) {
      if (_isB2Video && !_hasRetried403 && _looksLike403(error)) {
        _hasRetried403 = true;
        await _loadAndPlay(forceRefresh: true);
        return;
      }
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Could not play this video.';
        });
      }
    }
  }

  void _onControllerUpdated() {
    if (!mounted || _isDisposed) return;
    final controller = _controller;
    if (controller == null) return;

    if (controller.value.hasError) {
      final errDesc = controller.value.errorDescription ?? '';
      if (_isB2Video && !_hasRetried403 && _looksLike403(errDesc)) {
        _hasRetried403 = true;
        _loadAndPlay(forceRefresh: true);
        return;
      }
      setState(() {
        _isLoading = false;
        _error ??= 'Playback failed.';
      });
      return;
    }

    setState(() {});
  }

  Future<void> _togglePlayPause() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      await controller.play();
    }
  }

  Future<void> _openExternally() async {
    final url = _activeUrl ?? widget.post.mediaUrl;
    if (url == null || url.trim().isEmpty) return;
    final uri = Uri.tryParse(url.trim());
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  String _formatDuration(Duration d) {
    final mins = d.inMinutes;
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final initialized = controller != null && controller.value.isInitialized;
    final isPlaying = initialized && controller.value.isPlaying;
    final position = initialized ? controller.value.position : Duration.zero;
    final duration = initialized ? controller.value.duration : Duration.zero;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540, maxHeight: 620),
        child: FrostedGlassSurface(
          borderRadius: 22,
          blurSigma: 18,
          tintColor: const Color(0xFF0E0F12),
          backgroundOpacity: 0.72,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.post.fileName?.trim().isNotEmpty == true
                          ? widget.post.fileName!.trim()
                          : 'Video',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (_activeUrl != null)
                    IconButton(
                      tooltip: 'Open externally',
                      onPressed: _openExternally,
                      icon: const Icon(
                        Icons.open_in_new_rounded,
                        color: Colors.white70,
                        size: 20,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Close video player',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: AspectRatio(
                aspectRatio:
                    initialized && controller.value.aspectRatio > 0
                        ? controller.value.aspectRatio
                        : 16 / 9,
                child: Container(
                  color: Colors.black,
                  alignment: Alignment.center,
                  child: _isLoading
                      ? const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(color: Colors.white),
                            SizedBox(height: 12),
                            Text(
                              'Loading video…',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ],
                        )
                      : _error != null
                          ? Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: Colors.white70,
                                    size: 36,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    _error!,
                                    textAlign: TextAlign.center,
                                    style:
                                        const TextStyle(color: Colors.white70),
                                  ),
                                  const SizedBox(height: 12),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      _hasRetried403 = false;
                                      _loadAndPlay(forceRefresh: _isB2Video);
                                    },
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: const Text('Retry'),
                                  ),
                                ],
                              ),
                            )
                          : GestureDetector(
                              onTap: _togglePlayPause,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  widget.videoViewBuilder != null
                                      ? widget.videoViewBuilder!(controller!)
                                      : VideoPlayer(controller!),
                                  if (!isPlaying)
                                    Container(
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(
                                        color: Colors.black
                                            .withValues(alpha: 0.62),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.35),
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.play_arrow_rounded,
                                        color: Colors.white,
                                        size: 34,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                ),
              ),
            ),
            if (initialized)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 14, 10),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: isPlaying ? 'Pause' : 'Play',
                      onPressed: _togglePlayPause,
                      icon: Icon(
                        isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                      ),
                    ),
                    Expanded(
                      child: VideoProgressIndicator(
                        controller,
                        allowScrubbing: true,
                        colors: const VideoProgressColors(
                          playedColor: Colors.white,
                          bufferedColor: Colors.white38,
                          backgroundColor: Colors.white12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${_formatDuration(position)} / ${_formatDuration(duration)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              )
            else
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
