import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_campus/domain/models/media_kind.dart';
import 'package:open_campus/ui/core/theme/app_theme.dart';
import 'package:open_campus/ui/core/widgets/file_attachment_card.dart';

void main() {
  testWidgets('FileAttachmentCard renders video banner and document card with a11y',
      (WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    try {
      var videoTapped = false;
      var pdfTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Column(
              children: [
                FileAttachmentCard(
                  fileName: 'campus_vlog.mp4',
                  mediaKind: MediaKind.video,
                  fileSizeLabel: '12.4 MB',
                  onTap: () => videoTapped = true,
                ),
                const SizedBox(height: 12),
                FileAttachmentCard(
                  fileName: 'algorithms_notes.pdf',
                  mediaKind: MediaKind.document,
                  fileSizeLabel: '1.8 MB',
                  onTap: () => pdfTapped = true,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('campus_vlog.mp4'), findsOneWidget);
      expect(find.text('MP4 • 12.4 MB • Tap to play'), findsOneWidget);
      expect(find.text('algorithms_notes.pdf'), findsOneWidget);
      expect(find.text('PDF • 1.8 MB'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text('campus_vlog.mp4'));
      await tester.pump();
      expect(videoTapped, isTrue);

      await tester.tap(find.text('algorithms_notes.pdf'));
      await tester.pump();
      expect(pdfTapped, isTrue);
    } finally {
      handle.dispose();
    }
  });
}
