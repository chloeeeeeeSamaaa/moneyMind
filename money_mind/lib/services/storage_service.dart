import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

/// Saves images to the device's local app-documents directory.
/// No cloud upload is performed here — the UploadQueueManager handles
/// async Firebase Storage uploads when the device is online.
class StorageService {
  // ── Save Profile Image ────────────────────────────────────────────────────

  Future<String> uploadProfileImage({
    required String uid,
    required File imageFile,
  }) async {
    return _saveImageLocally(
      imageFile: imageFile,
      folder: 'profiles',
      filename: '$uid.jpg',
    );
  }

  // ── Save Goal Image ───────────────────────────────────────────────────────

  Future<String> uploadGoalImage({
    required String uid,
    required String goalId,
    required File imageFile,
    String? oldImagePath,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final newPath = await _saveImageLocally(
      imageFile: imageFile,
      folder: path.join('goals', uid),
      filename: '${goalId}_$timestamp.jpg',
    );
    if (oldImagePath != null && oldImagePath.isNotEmpty) {
      await deleteLocalImage(oldImagePath);
    }
    return newPath;
  }

  // ── Core: save compressed image to app documents ──────────────────────────

  Future<String> _saveImageLocally({
    required File imageFile,
    required String folder,
    required String filename,
  }) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final targetDir = Directory(path.join(appDir.path, 'moneymind', folder));
      if (!targetDir.existsSync()) {
        targetDir.createSync(recursive: true);
      }

      final targetPath = path.join(targetDir.path, filename);
      final compressed = await _compressImage(imageFile, targetPath);
      return compressed;
    } catch (e) {
      debugPrint('Local image save error: $e');
      // Fallback: copy original without compression
      final appDir = await getApplicationDocumentsDirectory();
      final targetDir = Directory(path.join(appDir.path, 'moneymind', folder));
      targetDir.createSync(recursive: true);
      final dest = path.join(targetDir.path, filename);
      await imageFile.copy(dest);
      return dest;
    }
  }

  // ── Compress image before saving ──────────────────────────────────────────

  Future<String> _compressImage(File file, String targetPath) async {
    try {
      final result = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        quality: 75,
        minWidth: 800,
        minHeight: 800,
        format: CompressFormat.jpeg,
      );
      if (result != null) return result.path;
      // Compressor returned null — copy original to the permanent target path
      await file.copy(targetPath);
      return targetPath;
    } catch (e) {
      debugPrint('Compress image error: $e');
      await file.copy(targetPath);
      return targetPath;
    }
  }

  // ── Check if path is a local file ─────────────────────────────────────────

  static bool isLocalPath(String imagePath) =>
      imagePath.isNotEmpty && !imagePath.startsWith('http');

  // ── Delete local image file ────────────────────────────────────────────────

  static Future<void> deleteLocalImage(String localPath) async {
    try {
      if (isLocalPath(localPath)) {
        final file = File(localPath);
        if (file.existsSync()) await file.delete();
      }
    } catch (e) {
      debugPrint('Delete local image error: $e');
    }
  }
}
