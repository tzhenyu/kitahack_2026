import 'dart:convert';
import 'package:firebase_storage/firebase_storage.dart';
import 'logger_service.dart';

class StorageService {
  final FirebaseStorage _storage;

  StorageService({FirebaseStorage? storage})
    : _storage = storage ?? FirebaseStorage.instance;

  /// Upload image to Firebase Storage
  /// Returns the download URL or null if upload fails
  Future<String?> uploadImage({
    required String childId,
    required String storyId,
    required int pageNumber,
    required String base64ImageData,
  }) async {
    try {
      Logger.info(
        'Uploading image to storage: story=$storyId, page=$pageNumber',
      );

      // Convert base64 to bytes
      final imageBytes = base64Decode(base64ImageData);

      final fileName =
          'stories/$childId/$storyId/page_${pageNumber}_${DateTime.now().millisecondsSinceEpoch}.png';

      final ref = _storage.ref(fileName);

      // Upload file
      await ref.putData(imageBytes, SettableMetadata(contentType: 'image/png'));

      // Get download URL
      final downloadUrl = await ref.getDownloadURL();
      Logger.info('Image uploaded successfully: $fileName');

      return downloadUrl;
    } catch (e) {
      Logger.error('Failed to upload image: $e');
      return null;
    }
  }

  /// Extract base64 data from a data URL
  static String? extractBase64FromDataUrl(String dataUrl) {
    try {
      if (!dataUrl.startsWith('data:image/')) {
        return null;
      }

      // Extract base64 part after comma
      final base64Part = dataUrl.split(',').last;
      return base64Part;
    } catch (e) {
      Logger.error('Failed to extract base64 from data URL: $e');
      return null;
    }
  }
}
