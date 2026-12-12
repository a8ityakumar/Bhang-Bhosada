import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_campus/ui/core/theme/app_theme.dart';
import 'package:open_campus/ui/core/widgets/floating_pill_dock.dart';

void main() {
  testWidgets(
      'FloatingPillDock supports 4 tabs with unread badge at 360px width, expands quick tray, and passes a11y checks',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final handle = tester.ensureSemantics();
    try {
      var selected = 0;
      var quickOpen = false;
      DockQuickAction? lastAction;

      const destinations = <DockDestination>[
        DockDestination(
          label: 'Home',
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
        ),
        DockDestination(
          label: 'Search',
          icon: Icons.search_rounded,
          selectedIcon: Icons.search_rounded,
        ),
        DockDestination(
          label: 'Chats',
          icon: Icons.chat_bubble_outline_rounded,
          selectedIcon: Icons.chat_bubble_rounded,
          badgeCount: 3,
        ),
        DockDestination(
          label: 'Space',
          icon: Icons.person_outline_rounded,
          selectedIcon: Icons.person_rounded,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: const SizedBox.expand(),
                bottomNavigationBar: FloatingPillDock(
                  destinations: destinations,
                  selectedIndex: selected,
                  onSelect: (index) => setState(() => selected = index),
                  quickMenuOpen: quickOpen,
                  onToggleQuickMenu: () =>
                      setState(() => quickOpen = !quickOpen),
                  onQuickAction: (action) =>
                      setState(() => lastAction = action),
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Search'), findsNothing);
      expect(find.text('Chats'), findsNothing);
      expect(find.text('3'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.byIcon(Icons.chat_bubble_outline_rounded));
      await tester.pumpAndSettle();
      expect(selected, 2);
      expect(find.text('Chats'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      expect(quickOpen, isTrue);
      expect(find.text('Note'), findsOneWidget);
      expect(find.text('Photo'), findsOneWidget);
      expect(find.text('Video'), findsOneWidget);
      expect(find.text('Any File'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text('Any File'));
      await tester.pumpAndSettle();
      expect(lastAction, DockQuickAction.file);
    } finally {
      handle.dispose();
    }
  });
}
