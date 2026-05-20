import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import 'connectivity_service.dart';
import 'local_database_service.dart';

/// Manages a persistent queue of local image files that need to be
/// uploaded to Firebase Storage when internet is available.
///
/// Flow:
///   1. User picks image → saved locally → path stored in Hive.
///   2. UploadQueueManager.enqueue() adds to Hive sync_queue.
///   3. When online, processQueue() uploads to Storage and returns the URL.
///   4. Caller updates Firestore doc with the returned remote URL.
class UploadQueueManager {
  UploadQueueManager._();
  static final UploadQueueManager instance = UploadQueueManager._();

  final _localDb = LocalDatabaseService();
  final _connectivity = ConnectivityService();
  static const int _maxAttempts = 5;

  /// Add an image to the upload queue.
  Future<void> enqueue({
    required String queueId,
    required String localPath,
    required String remoteStoragePath,
    required String type,   // 'profile' | 'goal'
    required String itemId, // uid or goalId
  }) async {
    await _localDb.enqueueUpload(
      id: queueId,
      localPath: localPath,
      remoteStoragePath: remoteStoragePath,
      type: type,
      itemId: itemId,
    );
    debugPrint('📥 Queued upload: $localPath → $remoteStoragePath');
  }

  /// Process all pending uploads. Call this when connectivity is restored
  /// or after the app resumes. Returns a map of itemId → remote URL.
  Future<Map<String, String>> processQueue() async {
    final result = <String, String>{};
    if (!await _connectivity.checkNow()) return result;

    final pending = _localDb.getPendingUploads();
    for (final entry in pending) {
      final id = entry['id'] as String;
      final localPath = entry['localPath'] as String;
      final remotePath = entry['remoteStoragePath'] as String;
      final itemId = entry['itemId'] as String;
      final attempts = entry['attempts'] as int;

      if (attempts >= _maxAttempts) {
        debugPrint('⚠️  Skipping upload $id after $_maxAttempts attempts');
        await _localDb.removeUploadQueue(id);
        continue;
      }

      try {
        final file = File(localPath);
        if (!file.existsSync()) {
          await _localDb.removeUploadQueue(id);
          continue;
        }

        final ref = FirebaseStorage.instance.ref(remotePath);
        await ref.putFile(file);
        final url = await ref.getDownloadURL();

        result[itemId] = url;
        await _localDb.removeUploadQueue(id);
        debugPrint('✅ Uploaded $localPath → $url');
      } catch (e) {
        await _localDb.incrementUploadAttempt(id);
        debugPrint('⚠️  Upload failed (attempt ${attempts + 1}): $e');
      }
    }
    return result;
  }
}
