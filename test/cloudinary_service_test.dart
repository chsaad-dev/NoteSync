import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:notesync/data/remote/cloudinary_service.dart';

void main() {
  group('CloudinaryService', () {
    test('uploadMedia sends actual compressed file byte length in /sign-upload', () async {
      final tempDir = await Directory.systemTemp.createTemp('notesync_test_');
      final tempFile = File('${tempDir.path}/compressed.jpg');
      final bytes = List<int>.filled(4321, 42);
      await tempFile.writeAsBytes(bytes);

      int? signedFileSize;
      int? committedFileSize;

      final mockClient = MockClient((request) async {
        if (request.url.path == '/sign-upload') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          signedFileSize = body['fileSize'] as int?;
          return http.Response(
            jsonEncode({
              'signature': 'sig',
              'timestamp': 123456,
              'apiKey': 'key',
              'cloudName': 'demo',
              'folder': 'notesync/u1',
            }),
            200,
          );
        }
        if (request.url.host == 'api.cloudinary.com') {
          return http.Response(
            jsonEncode({'secure_url': 'https://res.cloudinary.com/demo/image/upload/v1/test.jpg'}),
            200,
          );
        }
        if (request.url.path == '/commit-upload') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          committedFileSize = body['fileSize'] as int?;
          return http.Response(jsonEncode({'success': true}), 200);
        }
        return http.Response('Not found', 404);
      });

      try {
        final service = CloudinaryService('https://worker.example.com', null, mockClient);
        final url = await service.uploadMedia(tempFile.path, 'token-123');
        expect(signedFileSize, equals(4321));
        expect(committedFileSize, equals(4321));
        expect(url, contains('res.cloudinary.com'));
      } finally {
        await tempDir.delete(recursive: true);
      }
    });
  });
}
