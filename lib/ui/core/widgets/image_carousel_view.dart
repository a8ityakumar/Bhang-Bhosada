import 'package:flutter/material.dart';

import 'frosted_glass.dart';

/// Swipeable Instagram-style slideshow for single or multi-image posts & composer previews.
class ImageSlideshowView extends StatefulWidget {
  /// Creates an [ImageSlideshowView].
  const ImageSlideshowView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.height = 280,
    this.borderRadius = 18,
    this.onTapSlide,
    this.onRemoveSlide,
    this.showSingleBadge = true,
  });

  /// Number of slides in the slideshow.
  final int itemCount;

  /// Builder returning the visual widget for slide `index`.
  final Widget Function(BuildContext context, int index) itemBuilder;

  /// Fixed height of the slideshow viewport.
  final double height;

  /// Outer corner radius.
  final double borderRadius;

  /// Called when the user taps the active slide `index`.
  final ValueChanged<int>? onTapSlide;

  /// Optional remove callback for editable composer previews.
  final ValueChanged<int>? onRemoveSlide;

  /// Whether to render the top-right photo badge when [itemCount] == 1.
  final bool showSingleBadge;

  @override
  State<ImageSlideshowView> createState() => _ImageSlideshowViewState();
}

class _ImageSlideshowViewState extends State<ImageSlideshowView> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void didUpdateWidget(covariant ImageSlideshowView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.itemCount > 0 && _currentIndex >= widget.itemCount) {
      _currentIndex = widget.itemCount - 1;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(_currentIndex);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.itemCount;
    if (count <= 0) return const SizedBox.shrink();

    final isMulti = count > 1;
    final badgeLabel = isMulti ? '${_currentIndex + 1}/$count' : '1';
    final motionDuration = frostedMotionDuration(
      context,
      const Duration(milliseconds: 180),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (isMulti)
              PageView.builder(
                controller: _pageController,
                itemCount: count,
                onPageChanged: (index) => setState(() => _currentIndex = index),
                itemBuilder: (context, index) => _wrapTap(
                  index,
                  widget.itemBuilder(context, index),
                ),
              )
            else
              _wrapTap(0, widget.itemBuilder(context, 0)),
            if (widget.onRemoveSlide != null)
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filled(
                  tooltip: isMulti ? 'Remove photo' : 'Remove attachment',
                  onPressed: () => widget.onRemoveSlide!(_currentIndex),
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              ),
            if (isMulti || (widget.showSingleBadge && widget.onRemoveSlide == null))
              Positioned(
                top: 10,
                left: widget.onRemoveSlide != null ? 10 : null,
                right: widget.onRemoveSlide == null ? 10 : null,
                child: IgnorePointer(
                  child: FrostedGlassSurface(
                    borderRadius: 12,
                    blurSigma: 12,
                    tintColor: const Color(0xFF0C0D10),
                    backgroundOpacity: 0.44,
                    borderColor: Colors.white.withValues(alpha: 0.22),
                    showShadow: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.photo_library_outlined,
                          size: 13,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          badgeLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (isMulti)
              Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: FrostedGlassSurface(
                      borderRadius: 999,
                      blurSigma: 10,
                      tintColor: const Color(0xFF0C0D10),
                      backgroundOpacity: 0.36,
                      borderColor: Colors.white.withValues(alpha: 0.16),
                      showShadow: false,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List<Widget>.generate(count, (index) {
                          final active = index == _currentIndex;
                          return AnimatedContainer(
                            duration: motionDuration,
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            width: active ? 14 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: active
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _wrapTap(int index, Widget child) {
    if (widget.onTapSlide == null) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => widget.onTapSlide!(index),
      child: child,
    );
  }
}
