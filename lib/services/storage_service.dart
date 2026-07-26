import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final Uuid _uuid = const Uuid();

  /// Uploads a file to `folder/` with a generated unique name and
  /// returns the public download URL.
  Future<String> uploadFile({
    required File file,
    required String folder,
  }) async {
    if (!await file.exists()) {
      throw Exception('Selected image file no longer exists on device. Please pick it again.');
    }

    final ext = file.path.split('.').last;
    final fileName = '${_uuid.v4()}.$ext';
    final ref = _storage.ref().child('$folder/$fileName');

    final task = await ref.putFile(file);
    if (task.state != TaskState.success) {
      throw Exception('Upload did not complete (state: ${task.state}).');
    }

    // getDownloadURL() can occasionally race with the object becoming
    // visible on the backend right after putFile() resolves. Retry a
    // couple of times with a short backoff instead of failing outright.
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        return await ref.getDownloadURL();
      } on FirebaseException catch (e) {
        if (e.code == 'object-not-found' && attempt < 2) {
          await Future.delayed(Duration(milliseconds: 500 * (attempt + 1)));
          continue;
        }
        rethrow;
      }
    }
    throw Exception('Failed to get download URL after upload.');
  }

  Future<String> uploadBytes({
    required List<int> bytes,
    required String folder,
    required String fileName,
    String contentType = 'application/octet-stream',
  }) async {
    final ref = _storage.ref().child('$folder/$fileName');
    final task = await ref.putData(
      Uint8List.fromList(bytes),
      SettableMetadata(contentType: contentType),
    );
    return task.ref.getDownloadURL();
  }

  Future<void> deleteFile(String downloadUrl) async {
    try {
      final ref = _storage.refFromURL(downloadUrl);
      await ref.delete();
    } catch (_) {
      // Non-fatal — file may already be gone.
    }
  }
}