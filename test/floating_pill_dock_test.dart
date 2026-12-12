import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_campus/ui/core/theme/app_theme.dart';
import 'package:open_campus/ui/core/widgets/floating_pill_dock.dart';

void main() {
  testWidgets(
      'FloatingPillDock switches tabs, expands quick upload tray, and passes a11y checks',
      (WidgetTester tester) async {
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
      expect(find.text('Any File'), findsNothing);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.byIcon(Icons.search_rounded));
      await tester.pumpAndSettle();
      expect(selected, 1);
      expect(find.text('Search'), findsOneWidget);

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
