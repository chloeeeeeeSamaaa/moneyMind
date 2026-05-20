import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/bill_model.dart';
import '../models/goal_model.dart';
import '../models/journal_model.dart';
import '../models/transaction_model.dart';

/// Hive-backed local database for offline-first data persistence.
/// All data is stored as JSON strings for maximum compatibility.
/// Every record tracks a `synced` flag; unsynced records are queued
/// for upload to Firestore when internet becomes available.
class LocalDatabaseService {
  static const _txBox = 'transactions';
  static const _goalBox = 'goals';
  static const _journalBox = 'journals';
  static const _billBox = 'bills';
  static const _syncQueueBox = 'sync_queue';
  static const _pendingOpsBox = 'pending_ops';

  // ── Initialization ────────────────────────────────────────────────────────

  static Future<void> initialize() async {
    await Hive.initFlutter();
    await Future.wait([
      Hive.openBox<String>(_txBox),
      Hive.openBox<String>(_goalBox),
      Hive.openBox<String>(_journalBox),
      Hive.openBox<String>(_billBox),
      Hive.openBox<String>(_syncQueueBox),
      Hive.openBox<String>(_pendingOpsBox),
    ]);
    debugPrint('✅ Hive local database initialized');
  }

  // ── Box accessors ─────────────────────────────────────────────────────────

  Box<String> get _transactions => Hive.box<String>(_txBox);
  Box<String> get _goals => Hive.box<String>(_goalBox);
  Box<String> get _journals => Hive.box<String>(_journalBox);
  Box<String> get _bills => Hive.box<String>(_billBox);
  Box<String> get _syncQueue => Hive.box<String>(_syncQueueBox);
  Box<String> get _pendingOps => Hive.box<String>(_pendingOpsBox);

  // ══════════════════════════════════════════════════════════════════════════
  // TRANSACTIONS
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> saveTransaction(TransactionModel t, {bool synced = false}) async {
    final map = _txToMap(t, synced: synced);
    await _transactions.put(t.id, jsonEncode(map));
  }

  Future<void> deleteTransaction(String id) async {
    await _transactions.delete(id);
  }

  Future<void> markTransactionSynced(String oldId, String newId) async {
    final raw = _transactions.get(oldId);
    if (raw == null) return;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    map['synced'] = true;
    map['id'] = newId;
    await _transactions.delete(oldId);
    await _transactions.put(newId, jsonEncode(map));
  }

  List<TransactionModel> getTransactions(String uid, DateTime month) {
    final start = DateTime(month.year, month.month, 1).millisecondsSinceEpoch;
    final end = DateTime(month.year, month.month + 1, 1).millisecondsSinceEpoch;

    return _transactions.values
        .map((raw) => jsonDecode(raw) as Map<String, dynamic>)
        .where((m) {
          final ts = m['createdAt'] as int? ?? 0;
          return m['uid'] == uid && ts >= start && ts < end;
        })
        .map(_mapToTransaction)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<TransactionModel> getAllTransactions(String uid) {
    return _transactions.values
        .map((raw) => jsonDecode(raw) as Map<String, dynamic>)
        .where((m) => m['uid'] == uid)
        .map(_mapToTransaction)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<TransactionModel> getPendingTransactions() {
    return _transactions.values
        .map((raw) => jsonDecode(raw) as Map<String, dynamic>)
        .where((m) => m['synced'] == false)
        .map(_mapToTransaction)
        .toList();
  }

  String? findCurrentTransactionId(String searchId, String uid, int createdAtMs) {
    if (_transactions.containsKey(searchId)) return searchId;
    for (final raw in _transactions.values) {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (m['uid'] == uid && m['createdAt'] == createdAtMs) {
        return m['id'] as String;
      }
    }
    return null;
  }

  bool isTransactionSynced(String id) {
    final raw = _transactions.get(id);
    if (raw == null) return false;
    return (jsonDecode(raw) as Map<String, dynamic>)['synced'] as bool? ?? false;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // GOALS
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> saveGoal(GoalModel g, {bool synced = false}) async {
    final map = _goalToMap(g, synced: synced);
    await _goals.put(g.id, jsonEncode(map));
  }

  Future<void> deleteGoal(String id) async {
    await _goals.delete(id);
  }

  Future<void> markGoalSynced(String oldId, String newId) async {
    final raw = _goals.get(oldId);
    if (raw == null) return;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    map['synced'] = true;
    map['id'] = newId;
    await _goals.delete(oldId);
    await _goals.put(newId, jsonEncode(map));
  }

  Future<void> updateGoalImage(String id, String imagePath) async {
    final raw = _goals.get(id);
    if (raw == null) return;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    map['goalImage'] = imagePath;
    await _goals.put(id, jsonEncode(map));
  }

  List<GoalModel> getGoals(String uid) {
    return _goals.values
        .map((raw) => jsonDecode(raw) as Map<String, dynamic>)
        .where((m) => m['uid'] == uid)
        .map(_mapToGoal)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<GoalModel> getPendingGoals() {
    return _goals.values
        .map((raw) => jsonDecode(raw) as Map<String, dynamic>)
        .where((m) => m['synced'] == false)
        .map(_mapToGoal)
        .toList();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // JOURNALS
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> saveJournal(JournalModel j, {bool synced = false}) async {
    final map = _journalToMap(j, synced: synced);
    await _journals.put(j.id, jsonEncode(map));
  }

  Future<void> deleteJournal(String id) async {
    await _journals.delete(id);
  }

  Future<void> markJournalSynced(String oldId, String newId) async {
    final raw = _journals.get(oldId);
    if (raw == null) return;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    map['synced'] = true;
    map['id'] = newId;
    await _journals.delete(oldId);
    await _journals.put(newId, jsonEncode(map));
  }

  List<JournalModel> getJournals(String uid) {
    return _journals.values
        .map((raw) => jsonDecode(raw) as Map<String, dynamic>)
        .where((m) => m['uid'] == uid)
        .map(_mapToJournal)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<JournalModel> getPendingJournals() {
    return _journals.values
        .map((raw) => jsonDecode(raw) as Map<String, dynamic>)
        .where((m) => m['synced'] == false)
        .map(_mapToJournal)
        .toList();
  }

  /// Returns the current Hive key for the journal with [searchId].
  /// If SyncManager renamed the key to a Firestore docId, scans by uid+createdAt.
  String? findCurrentJournalId(String searchId, String uid, int createdAtMs) {
    if (_journals.containsKey(searchId)) return searchId;
    for (final raw in _journals.values) {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (m['uid'] == uid && m['createdAt'] == createdAtMs) {
        return m['id'] as String;
      }
    }
    return null;
  }

  /// Returns the current Hive key for the goal with [searchId].
  /// If SyncManager renamed the key to a Firestore docId, scans by uid+createdAt.
  String? findCurrentGoalId(String searchId, String uid, int createdAtMs) {
    if (_goals.containsKey(searchId)) return searchId;
    for (final raw in _goals.values) {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (m['uid'] == uid && m['createdAt'] == createdAtMs) {
        return m['id'] as String;
      }
    }
    return null;
  }

  bool isGoalSynced(String id) {
    final raw = _goals.get(id);
    if (raw == null) return false;
    return (jsonDecode(raw) as Map<String, dynamic>)['synced'] as bool? ?? false;
  }

  bool isJournalSynced(String id) {
    final raw = _journals.get(id);
    if (raw == null) return false;
    return (jsonDecode(raw) as Map<String, dynamic>)['synced'] as bool? ?? false;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BILLS
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> saveBill(BillModel b, {required bool synced}) async {
    await _bills.put(b.id, jsonEncode(_billToMap(b, synced: synced)));
  }

  Future<void> deleteBill(String id) async {
    await _bills.delete(id);
  }

  Future<void> markBillSynced(String oldId, String newId) async {
    final raw = _bills.get(oldId);
    if (raw == null) return;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    map['synced'] = true;
    map['id'] = newId;
    await _bills.delete(oldId);
    await _bills.put(newId, jsonEncode(map));
  }

  List<BillModel> getBills(String uid) {
    return _bills.values
        .map((raw) => jsonDecode(raw) as Map<String, dynamic>)
        .where((m) => m['uid'] == uid)
        .map(_mapToBill)
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  List<BillModel> getPendingBills() {
    return _bills.values
        .map((raw) => jsonDecode(raw) as Map<String, dynamic>)
        .where((m) => m['synced'] == false)
        .map(_mapToBill)
        .toList();
  }

  bool isBillSynced(String id) {
    final raw = _bills.get(id);
    if (raw == null) return false;
    return (jsonDecode(raw) as Map<String, dynamic>)['synced'] as bool? ?? false;
  }

  /// Returns the current Hive key for the bill with [searchId].
  /// If SyncManager renamed the key (UUID → Firestore docId), scans by uid+createdAt.
  String? findCurrentBillId(String searchId, String uid, int createdAtMs) {
    if (_bills.containsKey(searchId)) return searchId;
    for (final raw in _bills.values) {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (m['uid'] == uid && m['createdAt'] == createdAtMs) {
        return m['id'] as String;
      }
    }
    return null;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PENDING OPS (offline update/delete queue for already-synced records)
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> enqueuePendingOp({
    required String collection,
    required String operation,
    required String docId,
    Map<String, dynamic>? data,
  }) async {
    final opId = '${operation}_${collection}_${docId}_${DateTime.now().millisecondsSinceEpoch}';
    final entry = <String, dynamic>{
      'id': opId,
      'collection': collection,
      'operation': operation,
      'docId': docId,
      'data': data,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
    await _pendingOps.put(opId, jsonEncode(entry));
    debugPrint('📋 Queued pending op: $operation $collection $docId');
  }

  List<Map<String, dynamic>> getPendingOps() {
    return _pendingOps.values
        .map((raw) => jsonDecode(raw) as Map<String, dynamic>)
        .toList()
      ..sort((a, b) =>
          (a['timestamp'] as int).compareTo(b['timestamp'] as int));
  }

  Future<void> removePendingOp(String id) async {
    await _pendingOps.delete(id);
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SYNC QUEUE (upload queue for images / retryable operations)
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> enqueueUpload({
    required String id,
    required String localPath,
    required String remoteStoragePath,
    required String type,
    required String itemId,
  }) async {
    final entry = {
      'id': id,
      'localPath': localPath,
      'remoteStoragePath': remoteStoragePath,
      'type': type,
      'itemId': itemId,
      'attempts': 0,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
    await _syncQueue.put(id, jsonEncode(entry));
  }

  List<Map<String, dynamic>> getPendingUploads() {
    return _syncQueue.values
        .map((raw) => jsonDecode(raw) as Map<String, dynamic>)
        .toList()
      ..sort((a, b) =>
          (a['timestamp'] as int).compareTo(b['timestamp'] as int));
  }

  Future<void> removeUploadQueue(String id) async {
    await _syncQueue.delete(id);
  }

  Future<void> incrementUploadAttempt(String id) async {
    final raw = _syncQueue.get(id);
    if (raw == null) return;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    map['attempts'] = (map['attempts'] as int) + 1;
    await _syncQueue.put(id, jsonEncode(map));
  }

  // ══════════════════════════════════════════════════════════════════════════
  // CLEAR ON LOGOUT
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> clearUserData(String uid) async {
    final txKeys = _transactions.keys.where((k) {
      final raw = _transactions.get(k as String);
      if (raw == null) return false;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return m['uid'] == uid;
    }).toList();
    await _transactions.deleteAll(txKeys);

    final goalKeys = _goals.keys.where((k) {
      final raw = _goals.get(k as String);
      if (raw == null) return false;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return m['uid'] == uid;
    }).toList();
    await _goals.deleteAll(goalKeys);

    final jKeys = _journals.keys.where((k) {
      final raw = _journals.get(k as String);
      if (raw == null) return false;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return m['uid'] == uid;
    }).toList();
    await _journals.deleteAll(jKeys);

    final billKeys = _bills.keys.where((k) {
      final raw = _bills.get(k as String);
      if (raw == null) return false;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return m['uid'] == uid;
    }).toList();
    await _bills.deleteAll(billKeys);

    // Clear all pending ops — they reference docIds for the logged-out user
    await _pendingOps.clear();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SERIALIZATION HELPERS
  // ══════════════════════════════════════════════════════════════════════════

  Map<String, dynamic> _txToMap(TransactionModel t, {required bool synced}) => {
        'id': t.id,
        'uid': t.uid,
        'type': t.type,
        'amount': t.amount,
        'category': t.category,
        'note': t.note,
        'createdAt': t.createdAt.millisecondsSinceEpoch,
        'synced': synced,
      };

  TransactionModel _mapToTransaction(Map<String, dynamic> m) =>
      TransactionModel(
        id: m['id'] as String,
        uid: m['uid'] as String,
        type: m['type'] as String,
        amount: (m['amount'] as num).toDouble(),
        category: m['category'] as String,
        note: m['note'] as String? ?? '',
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(m['createdAt'] as int),
      );

  Map<String, dynamic> _goalToMap(GoalModel g, {required bool synced}) => {
        'id': g.id,
        'uid': g.uid,
        'title': g.title,
        'targetAmount': g.targetAmount,
        'savedAmount': g.savedAmount,
        'goalImage': g.goalImage,
        'deadline': g.deadline.millisecondsSinceEpoch,
        'createdAt': g.createdAt.millisecondsSinceEpoch,
        'synced': synced,
      };

  GoalModel _mapToGoal(Map<String, dynamic> m) => GoalModel(
        id: m['id'] as String,
        uid: m['uid'] as String,
        title: m['title'] as String,
        targetAmount: (m['targetAmount'] as num).toDouble(),
        savedAmount: (m['savedAmount'] as num).toDouble(),
        goalImage: m['goalImage'] as String? ?? '',
        deadline: DateTime.fromMillisecondsSinceEpoch(m['deadline'] as int),
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['createdAt'] as int),
      );

  Map<String, dynamic> _journalToMap(JournalModel j, {required bool synced}) => {
        'id': j.id,
        'uid': j.uid,
        'title': j.title,
        'content': j.content,
        'mood': j.mood,
        'createdAt': j.createdAt.millisecondsSinceEpoch,
        'synced': synced,
      };

  JournalModel _mapToJournal(Map<String, dynamic> m) => JournalModel(
        id: m['id'] as String,
        uid: m['uid'] as String,
        title: m['title'] as String,
        content: m['content'] as String,
        mood: m['mood'] as String? ?? '😐 Neutral',
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['createdAt'] as int),
      );

  Map<String, dynamic> _billToMap(BillModel b, {required bool synced}) => {
        'id': b.id,
        'uid': b.uid,
        'name': b.name,
        'amount': b.amount,
        'dueDate': b.dueDate.millisecondsSinceEpoch,
        'category': b.category,
        'isRecurring': b.isRecurring,
        'recurringType': b.recurringType,
        'isPaid': b.isPaid,
        'paidAt': b.paidAt?.millisecondsSinceEpoch,
        'reminderDays': b.reminderDays,
        'notes': b.notes,
        'colorValue': b.colorValue,
        'createdAt': b.createdAt.millisecondsSinceEpoch,
        'synced': synced,
      };

  BillModel _mapToBill(Map<String, dynamic> m) => BillModel(
        id: m['id'] as String,
        uid: m['uid'] as String,
        name: m['name'] as String,
        amount: (m['amount'] as num).toDouble(),
        dueDate: DateTime.fromMillisecondsSinceEpoch(m['dueDate'] as int),
        category: m['category'] as String? ?? 'other',
        isRecurring: m['isRecurring'] as bool? ?? true,
        recurringType: m['recurringType'] as String? ?? 'monthly',
        isPaid: m['isPaid'] as bool? ?? false,
        paidAt: m['paidAt'] != null
            ? DateTime.fromMillisecondsSinceEpoch(m['paidAt'] as int)
            : null,
        reminderDays: m['reminderDays'] as int? ?? 1,
        notes: m['notes'] as String? ?? '',
        colorValue: m['colorValue'] as int? ?? 0xFF6C5CE7,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['createdAt'] as int),
      );
}
