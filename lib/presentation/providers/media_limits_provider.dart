import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MediaLimits {
  final bool uploadsEnabled;
  final bool videosEnabled;
  final int maxFileBytes;

  const MediaLimits({
    this.uploadsEnabled = true,
    this.videosEnabled = false,
    this.maxFileBytes = 10485760,
  });

  static const MediaLimits defaults = MediaLimits();

  factory MediaLimits.fromMap(Map<String, dynamic>? map) {
    if (map == null) return defaults;
    return MediaLimits(
      uploadsEnabled: map['uploadsEnabled'] as bool? ?? true,
      videosEnabled: map['videosEnabled'] as bool? ?? false,
      maxFileBytes: (map['maxFileBytes'] as num?)?.toInt() ?? 10485760,
    );
  }
}

/// Fetches `config/media_limits` once per session and fails open if offline or
/// missing.
final mediaLimitsProvider = FutureProvider<MediaLimits>((ref) async {
  try {
    final doc = await FirebaseFirestore.instance
        .collection('config')
        .doc('media_limits')
        .get();
    if (!doc.exists) return MediaLimits.defaults;
    return MediaLimits.fromMap(doc.data());
  } catch (_) {
    return MediaLimits.defaults;
  }
});
