import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'connectivity_service.dart';
import 'firestore_service.dart';
import 'local_database_service.dart';

/// Watches connectivity and automatically syncs Hive-queued records
/// (transactions, goals, journals) to Firestore when internet returns.
///
/// Call [SyncManager.instance.initialize()] once in main(), then
/// providers call [triggerSync()] after every offline write.
class SyncManager {
  SyncManager._();
  static final SyncManager instance = SyncManager._();

  final _connectivity = ConnectivityService();
  final _localDb = LocalDatabaseService();
  final _firestore = FirestoreService();

  StreamSubscription<bool>? _sub;
  bool _syncing = false;

  void initialize() {
    _sub = _connectivity.onStatusChanged.listen((isOnline) {
      if (isOnline) triggerSync();
    });
    // Run once on startup in case we're already online
    _connectivity.checkNow().then((online) {
      if (online) triggerSync();
    });
  }

  /// Public entry point — call after any offline write.
  Future<void> triggerSync() async {
    if (_syncing) return;
    _syncing = true;
    try {
      // Phase 1: sync new adds (may rename local UUIDs to Firestore IDs)
      await Future.wait([
        _syncTransactions(),
        _syncGoals(),
        _syncJournals(),
        _syncBills(),
      ]);
      // Phase 2: sync offline updates/deletes (use Firestore docIds)
      await _syncPendingOps();
    } catch (e) {
      debugPrint('SyncManager error: $e');
    } finally {
      _syncing = false;
    }
  }

  // ── Transactions ──────────────────────────────────────────────────────────

  Future<void> _syncTransactions() async {
    final pending = _localDb.getPendingTransactions();
    for (final t in pending) {
      try {
        final docId = await _firestore.addTransaction(t);
        await _localDb.markTransactionSynced(t.id, docId);
        debugPrint('✅ Synced transaction ${t.id} → $docId');
      } catch (e) {
        debugPrint('⚠️  Failed to sync transaction ${t.id}: $e');
      }
    }
  }

  // ── Goals ─────────────────────────────────────────────────────────────────

  Future<void> _syncGoals() async {
    final pending = _localDb.getPendingGoals();
    for (final g in pending) {
      try {
        final docId = await _firestore.addGoal(g);
        await _localDb.markGoalSynced(g.id, docId);
        debugPrint('✅ Synced goal ${g.id} → $docId');
      } catch (e) {
        debugPrint('⚠️  Failed to sync goal ${g.id}: $e');
      }
    }
  }

  // ── Journals ──────────────────────────────────────────────────────────────

  Future<void> _syncJournals() async {
    final pending = _localDb.getPendingJournals();
    for (final j in pending) {
      try {
        final docId = await _firestore.addJournal(j);
        await _localDb.markJournalSynced(j.id, docId);
        debugPrint('✅ Synced journal ${j.id} → $docId');
      } catch (e) {
        debugPrint('⚠️  Failed to sync journal ${j.id}: $e');
      }
    }
  }

  // ── Bills ─────────────────────────────────────────────────────────────────

  Future<void> _syncBills() async {
    final pending = _localDb.getPendingBills();
    for (final b in pending) {
      try {
        final docId = await _firestore.addBill(b);
        await _localDb.markBillSynced(b.id, docId);
        debugPrint('✅ Synced bill ${b.id} → $docId');
      } catch (e) {
        debugPrint('⚠️  Failed to sync bill ${b.id}: $e');
      }
    }
  }

  // ── Pending ops (offline updates/deletes) ────────────────────────────────

  Future<void> _syncPendingOps() async {
    final ops = _localDb.getPendingOps();
    for (final op in ops) {
      try {
        final collection = op['collection'] as String;
        final operation = op['operation'] as String;
        final docId = op['docId'] as String;
        final rawData = op['data'] as Map<String, dynamic>?;
        final opId = op['id'] as String;

        if (operation == 'delete') {
          switch (collection) {
            case 'journals':
              await _firestore.deleteJournal(docId);
            case 'goals':
              await _firestore.deleteGoal(docId);
            case 'transactions':
              await _firestore.deleteTransaction(docId);
            case 'bill_reminders':
              await _firestore.deleteBill(docId);
          }
        } else if (operation == 'update' && rawData != null) {
          final data = Map<String, dynamic>.from(rawData);
          // Goals store deadline as ms; convert back to Timestamp for Firestore
          if (collection == 'goals' && data.containsKey('deadlineMs')) {
            data['deadline'] = Timestamp.fromDate(
              DateTime.fromMillisecondsSinceEpoch((data['deadlineMs'] as num).toInt()),
            );
            data.remove('deadlineMs');
          }
          switch (collection) {
            case 'journals':
              await _firestore.updateJournal(docId, data);
            case 'goals':
              await _firestore.updateGoal(docId, data);
            case 'bill_reminders':
              await _firestore.updateBill(docId, data);
          }
        }

        await _localDb.removePendingOp(opId);
        debugPrint('✅ Synced pending op: $operation $collection $docId');
      } catch (e) {
        debugPrint('⚠️ Failed pending op: $e');
      }
    }
  }

  void dispose() {
    _sub?.cancel();
  }
}
