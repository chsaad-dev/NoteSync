import 'package:flutter_test/flutter_test.dart';
import 'package:notesync/core/utils/cloudinary_url_helper.dart';

void main() {
  group('optimizeCloudinaryUrl', () {
    test('injects f_auto,q_auto,w_1200 by default for Cloudinary image URLs', () {
      const input = 'https://res.cloudinary.com/demo/image/upload/v1700000000/notesync/u1/pic.jpg';
      expect(
        optimizeCloudinaryUrl(input),
        equals('https://res.cloudinary.com/demo/image/upload/f_auto,q_auto,w_1200/v1700000000/notesync/u1/pic.jpg'),
      );
    });

    test('supports custom width for thumbnails', () {
      const input = 'https://res.cloudinary.com/demo/image/upload/v1700000000/notesync/u1/pic.jpg';
      expect(
        optimizeCloudinaryUrl(input, width: 400),
        equals('https://res.cloudinary.com/demo/image/upload/f_auto,q_auto,w_400/v1700000000/notesync/u1/pic.jpg'),
      );
    });

    test('leaves non-Cloudinary URLs untouched', () {
      const input = 'https://lh3.googleusercontent.com/a/ACg8ocK12345=s96-c';
      expect(optimizeCloudinaryUrl(input), equals(input));
    });

    test('leaves already-optimized URLs untouched', () {
      const input = 'https://res.cloudinary.com/demo/image/upload/f_auto,q_auto,w_800/v1/pic.jpg';
      expect(optimizeCloudinaryUrl(input), equals(input));
    });

    test('leaves Cloudinary video URLs untouched', () {
      const input = 'https://res.cloudinary.com/demo/video/upload/v1700000000/notesync/u1/clip.mp4';
      expect(optimizeCloudinaryUrl(input), equals(input));
    });
  });
}
