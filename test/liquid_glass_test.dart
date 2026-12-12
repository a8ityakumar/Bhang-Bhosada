import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_campus/ui/core/theme/app_theme.dart';
import 'package:open_campus/ui/core/widgets/liquid_glass.dart';

void main() {
  testWidgets(
      'LiquidGlassSurface and LiquidPillChip render over LiquidBackground and pass a11y checks',
      (WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    try {
      var selected = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          home: Scaffold(
            appBar: LiquidGlassAppBar(
              title: Semantics(
                header: true,
                child: const Text('OpenCampus'),
              ),
            ),
            body: LiquidBackground(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: LiquidGlassSurface(
                    padding: const EdgeInsets.all(16),
                    child: StatefulBuilder(
                      builder: (context, setState) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Frosted liquid glass card'),
                            const SizedBox(height: 12),
                            LiquidPillChip(
                              icon: Icons.upload_file_rounded,
                              label: 'Docs & Notes',
                              selected: selected,
                              onTap: () => setState(() => selected = !selected),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('OpenCampus'), findsOneWidget);
      expect(find.text('Frosted liquid glass card'), findsOneWidget);
      expect(find.text('Docs & Notes'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text('Docs & Notes'));
      await tester.pumpAndSettle();
    } finally {
      handle.dispose();
    }
  });
}
