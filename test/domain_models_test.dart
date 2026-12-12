import 'package:flutter_test/flutter_test.dart';
import 'package:open_campus/domain/models/app_profile.dart';
import 'package:open_campus/domain/models/direct_message.dart';
import 'package:open_campus/domain/models/media_kind.dart';
import 'package:open_campus/domain/models/post.dart';

void main() {
  group('MediaKind.infer', () {
    test('detects image, video, audio, document, and fallback extensions', () {
      expect(
        MediaKind.infer(mimeType: 'image/png', extension: '.png'),
        MediaKind.image,
      );
      expect(
        MediaKind.infer(extension: '.mp4'),
        MediaKind.video,
      );
      expect(
        MediaKind.infer(mimeType: 'audio/mpeg', extension: '.mp3'),
        MediaKind.audio,
      );
      expect(
        MediaKind.infer(mimeType: 'application/pdf', extension: '.pdf'),
        MediaKind.document,
      );
      expect(
        MediaKind.infer(mimeType: 'application/zip', extension: '.zip'),
        MediaKind.other,
      );
    });
  });

  group('Post.formattedFileSize', () {
    test('formats bytes, kilobytes, and megabytes', () {
      final base = Post(
        id: '1',
        authorId: 'u1',
        author: const AppProfile(id: 'u1', displayName: 'Alex'),
        caption: 'Notes',
        mediaKind: MediaKind.document,
        createdAt: DateTime(2026, 12, 12),
        fileSizeBytes: 512,
      );
      expect(base.formattedFileSize, '512 B');

      final kb = Post(
        id: '2',
        authorId: 'u1',
        author: const AppProfile(id: 'u1', displayName: 'Alex'),
        caption: 'Notes',
        mediaKind: MediaKind.document,
        createdAt: DateTime(2026, 12, 12),
        fileSizeBytes: 2048,
      );
      expect(kb.formattedFileSize, '2.0 KB');

      final mb = Post(
        id: '3',
        authorId: 'u1',
        author: const AppProfile(id: 'u1', displayName: 'Alex'),
        caption: 'Video',
        mediaKind: MediaKind.video,
        createdAt: DateTime(2026, 12, 12),
        fileSizeBytes: 3 * 1024 * 1024,
      );
      expect(mb.formattedFileSize, '3.0 MB');
    });
  });

  group('Social profile & direct message models', () {
    test('AppProfile.handleLabel and DirectMessage.isUnread behave cleanly',
        () {
      const profile = AppProfile(
        id: 'u1',
        displayName: 'Alex Kim',
        username: 'alexk',
        statusNote: 'On campus',
        websiteUrl: 'alexk.dev',
      );
      expect(profile.handleLabel, '@alexk');
      expect(profile.statusNote, 'On campus');

      final unreadMsg = DirectMessage(
        id: 'm1',
        senderId: 'u2',
        recipientId: 'u1',
        body: 'Hey!',
        createdAt: DateTime(2026, 12, 12),
      );
      expect(unreadMsg.isUnread, isTrue);

      final readMsg = unreadMsg.copyWith(readAt: DateTime(2026, 12, 12, 1));
      expect(readMsg.isUnread, isFalse);
    });
  });
}
