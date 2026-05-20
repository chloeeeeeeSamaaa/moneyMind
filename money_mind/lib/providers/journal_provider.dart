import 'package:flutter/foundation.dart';

import '../models/journal_model.dart';
import '../services/connectivity_service.dart';
import '../services/firestore_service.dart';
import '../services/local_database_service.dart';
import '../services/sync_manager.dart';

enum JournalStatus { initial, loading, loaded, error }

class JournalProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final LocalDatabaseService _localDb = LocalDatabaseService();
  final ConnectivityService _connectivity = ConnectivityService();

  JournalStatus _status = JournalStatus.initial;
  List<JournalModel> _journals = [];
  List<JournalModel> _recentJournals = [];
  String _errorMessage = '';
  bool _hasMore = true;
  int _localPage = 0;
  static const int _pageSize = 20;

  final Set<String> _deletingIds = {};

  // ── Getters ───────────────────────────────────────────────────────────────

  JournalStatus get status => _status;
  List<JournalModel> get journals => _journals;
  List<JournalModel> get recentJournals => _recentJournals;
  String get errorMessage => _errorMessage;
  bool get isLoading => _status == JournalStatus.loading;
  bool get hasMore => _hasMore;

  Map<String, int> get moodFrequency {
    final map = <String, int>{};
    for (final j in _journals) {
      map[j.moodLabel] = (map[j.moodLabel] ?? 0) + 1;
    }
    return map;
  }

  String get dominantMood {
    if (_journals.isEmpty) return 'Neutral';
    return moodFrequency.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;
  }

  // ── Fetch (Hive-first, paginated locally) ─────────────────────────────────

  Future<void> fetchJournals(String uid, {bool refresh = false}) async {
    if (refresh) {
      _journals = [];
      _localPage = 0;
      _hasMore = true;
    }
    if (!_hasMore) return;

    _status = JournalStatus.loading;
    notifyListeners();

    // Load from Hive (works offline)
    final all = _localDb.getJournals(uid);
    final start = _localPage * _pageSize;
    final end = start + _pageSize;
    final page = all.sublist(
      start.clamp(0, all.length),
      end.clamp(0, all.length),
    );

    if (page.length < _pageSize) _hasMore = false;
    _journals.addAll(page);
    _localPage++;
    _status = JournalStatus.loaded;
    notifyListeners();

    // Sync from Firestore in background (only on first page / refresh)
    if (refresh && await _connectivity.checkNow()) {
      try {
        final fresh = await _firestoreService.fetchAllJournals(uid);
        for (final j in fresh) {
          await _localDb.saveJournal(j, synced: true);
        }
        // Reload first page from updated Hive
        _journals = [];
        _localPage = 0;
        _hasMore = true;
        final updated = _localDb.getJournals(uid);
        final firstPage = updated.sublist(0, _pageSize.clamp(0, updated.length));
        _journals.addAll(firstPage);
        _localPage = 1;
        if (updated.length <= _pageSize) _hasMore = false;
        notifyListeners();
      } catch (e) {
        debugPrint('Journal Firestore refresh error (using cache): $e');
      }
    }
  }

  // ── Fetch Recent (Dashboard) ──────────────────────────────────────────────

  Future<void> fetchRecentJournals(String uid) async {
    // Show from Hive immediately
    _recentJournals = _localDb.getJournals(uid).take(3).toList();
    notifyListeners();

    if (await _connectivity.checkNow()) {
      try {
        final fresh = await _firestoreService.fetchRecentJournals(uid);
        _recentJournals = fresh;
        notifyListeners();
      } catch (e) {
        debugPrint('Fetch recent journals error: $e');
      }
    }
  }

  // ── Add Journal (Hive-first) ──────────────────────────────────────────────

  Future<bool> addJournal(JournalModel journal) async {
    try {
      // 1. Save to Hive immediately
      await _localDb.saveJournal(journal, synced: false);
      _journals.insert(0, journal);
      if (_recentJournals.length >= 3) _recentJournals.removeLast();
      _recentJournals.insert(0, journal);
      notifyListeners();

      // 2. Sync to Firestore if online
      if (await _connectivity.checkNow()) {
        try {
          final docId = await _firestoreService.addJournal(journal);
          await _localDb.markJournalSynced(journal.id, docId);
          final savedJournal = journal.copyWith(id: docId);
          final idx = _journals.indexWhere((j) => j.id == journal.id);
          if (idx != -1) { _journals[idx] = savedJournal; }
          final ridx = _recentJournals.indexWhere((j) => j.id == journal.id);
          if (ridx != -1) { _recentJournals[ridx] = savedJournal; }
          notifyListeners();
        } catch (e) {
          debugPrint('Journal queued for sync: $e');
          SyncManager.instance.triggerSync();
        }
      } else {
        SyncManager.instance.triggerSync();
      }

      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // ── Update Journal ────────────────────────────────────────────────────────

  Future<bool> updateJournal({
    required String id,
    required String title,
    required String content,
    required String mood,
  }) async {
    try {
      final index = _journals.indexWhere((j) => j.id == id);
      if (index == -1) return false;

      final existing = _journals[index];
      final realId = _localDb.findCurrentJournalId(
            id, existing.uid, existing.createdAt.millisecondsSinceEpoch) ??
          id;

      // If already in Firestore, keep synced:true so SyncManager won't re-add it.
      // If still unsynced (new offline record), keep synced:false so SyncManager adds it.
      final isFirestoreSynced = _localDb.isJournalSynced(realId);

      final updated = existing.copyWith(
          id: realId, title: title, content: content, mood: mood);

      await _localDb.saveJournal(updated, synced: isFirestoreSynced);
      _journals[index] = updated;
      final ridx = _recentJournals.indexWhere((j) => j.id == id);
      if (ridx != -1) _recentJournals[ridx] = updated;
      notifyListeners();

      if (isFirestoreSynced) {
        final data = {'title': title, 'content': content, 'mood': mood};
        if (await _connectivity.checkNow()) {
          await _firestoreService.updateJournal(realId, data);
        } else {
          await _localDb.enqueuePendingOp(
            collection: 'journals',
            operation: 'update',
            docId: realId,
            data: data,
          );
        }
      }
      // If not yet in Firestore: SyncManager will addJournal with the updated content.

      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // ── Delete Journal ────────────────────────────────────────────────────────

  Future<bool> deleteJournal(String id) async {
    if (_deletingIds.contains(id)) return false;

    final jIdx = _journals.indexWhere((j) => j.id == id);
    if (jIdx == -1) return false;
    final journal = _journals[jIdx];

    _deletingIds.add(id);
    try {
      // Resolve real Hive/Firestore key
      final realId = _localDb.findCurrentJournalId(
            id, journal.uid, journal.createdAt.millisecondsSinceEpoch) ??
          id;

      final isFirestoreSynced = _localDb.isJournalSynced(realId);

      // Delete from Hive and memory immediately
      await _localDb.deleteJournal(realId);
      _journals.removeWhere((j) => j.id == id);
      _recentJournals.removeWhere((j) => j.id == id);
      notifyListeners();

      if (isFirestoreSynced) {
        if (await _connectivity.checkNow()) {
          await _firestoreService.deleteJournal(realId);
        } else {
          await _localDb.enqueuePendingOp(
            collection: 'journals',
            operation: 'delete',
            docId: realId,
          );
        }
      }
      // If not yet in Firestore: Hive delete is enough — nothing to clean up remotely.

      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    } finally {
      _deletingIds.remove(id);
    }
  }

  // ── Clear on Logout ───────────────────────────────────────────────────────

  void clear() {
    _journals = [];
    _recentJournals = [];
    _localPage = 0;
    _hasMore = true;
    _status = JournalStatus.initial;
    _errorMessage = '';
    _deletingIds.clear();
    notifyListeners();
  }
}
