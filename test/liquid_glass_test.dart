import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_campus/ui/core/theme/app_theme.dart';
import 'package:open_campus/ui/core/widgets/liquid_glass.dart';

void main() {
  testWidgets(
      'LiquidGlassSurface, LiquidPillChip, LiquidGlassCircleButton, and LiquidGlassSheet pass a11y checks in light and OLED dark themes',
      (WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    try {
      var selected = false;
      var circleTapped = false;

      for (final theme in <ThemeData>[AppTheme.light(), AppTheme.dark()]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              appBar: LiquidGlassAppBar(
                leading: LiquidGlassCircleButton(
                  tooltip: 'Back',
                  icon: Icons.arrow_back_ios_new_rounded,
                  onPressed: () => circleTapped = true,
                ),
                title: Semantics(
                  header: true,
                  child: const Text('OpenCampus'),
                ),
              ),
              body: LiquidBackground(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LiquidGlassSurface(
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
                                    onTap: () =>
                                        setState(() => selected = !selected),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                        const LiquidGlassSheet(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('Frosted glass sheet preview'),
                          ),
                        ),
                      ],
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
        expect(find.text('Frosted glass sheet preview'), findsOneWidget);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }

      await tester.tap(find.text('Docs & Notes'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();
      expect(circleTapped, isTrue);
    } finally {
      handle.dispose();
    }
  });
}
