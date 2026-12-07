import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:techstore_admin/core/services/cloudinary_service.dart';

void main() {
  group('CloudinaryService.validateImage', () {
    test('rejects empty image bytes', () {
      final err = CloudinaryService.validateImage(
        bytes: Uint8List(0),
        fileName: 'photo.png',
      );
      expect(err, isNotNull);
    });

    test('rejects image larger than 5 MB', () {
      final oversized = Uint8List(CloudinaryService.maxImageBytes + 1);
      final err = CloudinaryService.validateImage(
        bytes: oversized,
        fileName: 'large.jpg',
      );
      expect(err, contains('5 MB'));
    });

    test('rejects unsupported file extension', () {
      final err = CloudinaryService.validateImage(
        bytes: Uint8List.fromList([1, 2, 3, 4]),
        fileName: 'malware.exe',
      );
      expect(err, contains('.exe'));
    });

    test('accepts valid png and webp images within size limit', () {
      final bytes = Uint8List.fromList([137, 80, 78, 71]);
      expect(
        CloudinaryService.validateImage(bytes: bytes, fileName: 'product.png'),
        isNull,
      );
      expect(
        CloudinaryService.validateImage(bytes: bytes, fileName: 'variant.WEBP'),
        isNull,
      );
    });
  });
}
