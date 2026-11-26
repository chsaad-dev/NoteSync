import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notesync/presentation/providers/media_limits_provider.dart';

void main() {
  group('MediaLimits', () {
    test('defaults when map is null or empty', () {
      final fromNull = MediaLimits.fromMap(null);
      expect(fromNull.uploadsEnabled, isTrue);
      expect(fromNull.videosEnabled, isFalse);
      expect(fromNull.maxFileBytes, equals(10485760));

      final fromEmpty = MediaLimits.fromMap({});
      expect(fromEmpty.uploadsEnabled, isTrue);
      expect(fromEmpty.videosEnabled, isFalse);
      expect(fromEmpty.maxFileBytes, equals(10485760));
    });

    test('parses explicit config values', () {
      final limits = MediaLimits.fromMap({
        'uploadsEnabled': false,
        'videosEnabled': true,
        'maxFileBytes': 5242880,
      });
      expect(limits.uploadsEnabled, isFalse);
      expect(limits.videosEnabled, isTrue);
      expect(limits.maxFileBytes, equals(5242880));
    });

    testWidgets('attach button is disabled with tooltip when uploadsEnabled is false', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaLimitsProvider.overrideWith(
              (ref) async => const MediaLimits(uploadsEnabled: false),
            ),
          ],
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) {
                final limits = ref.watch(mediaLimitsProvider).valueOrNull ?? MediaLimits.defaults;
                return Scaffold(
                  appBar: AppBar(
                    actions: [
                      IconButton(
                        icon: const Icon(Icons.attachment),
                        tooltip: limits.uploadsEnabled
                            ? 'Attach Media'
                            : 'Uploads are temporarily unavailable',
                        onPressed: limits.uploadsEnabled ? () {} : null,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final button = tester.widget<IconButton>(find.byType(IconButton));
      expect(button.onPressed, isNull);
      expect(button.tooltip, equals('Uploads are temporarily unavailable'));
    });
  });
}
