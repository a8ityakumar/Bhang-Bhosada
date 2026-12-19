import 'package:flutter/material.dart';

import 'frosted_glass.dart';

/// Crisp X/Threads-style horizontal underline tab bar on OLED black or editorial light surfaces.
class UnderlineTabBar extends StatelessWidget {
  /// Creates an [UnderlineTabBar].
  const UnderlineTabBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelect,
    this.showBottomBorder = true,
  });

  /// Tab labels displayed horizontally in order.
  final List<String> labels;

  /// Index of the currently active tab.
  final int selectedIndex;

  /// Called when a tab is tapped.
  final ValueChanged<int> onSelect;

  /// Whether to draw a subtle bottom hairline under the tab bar.
  final bool showBottomBorder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: showBottomBorder
          ? BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: theme.colorScheme.outlineVariant,
                  width: 0.5,
                ),
              ),
            )
          : null,
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selectedIndex,
                excludeSemantics: true,
                label: labels[i],
                child: InkWell(
                  onTap: () => onSelect(i),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 12,
                          ),
                          child: Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: i == selectedIndex
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: i == selectedIndex
                                  ? theme.colorScheme.onSurface
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        AnimatedContainer(
                          duration: frostedMotionDuration(
                            context,
                            const Duration(milliseconds: 220),
                          ),
                          curve: Curves.easeOutCubic,
                          height: 2,
                          width: i == selectedIndex ? 58 : 0,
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
