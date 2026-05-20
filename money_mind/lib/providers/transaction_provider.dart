import 'package:flutter/foundation.dart';

import '../models/transaction_model.dart';
import '../services/connectivity_service.dart';
import '../services/firestore_service.dart';
import '../services/local_database_service.dart';
import '../services/sync_manager.dart';

enum TransactionStatus { initial, loading, loaded, error }

class TransactionProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final LocalDatabaseService _localDb = LocalDatabaseService();
  final ConnectivityService _connectivity = ConnectivityService();

  TransactionStatus _status = TransactionStatus.initial;
  List<TransactionModel> _transactions = [];
  String _errorMessage = '';
  DateTime _selectedMonth = DateTime.now();

  final Set<String> _deletingIds = {};

  // ── Getters ───────────────────────────────────────────────────────────────

  TransactionStatus get status => _status;
  List<TransactionModel> get transactions => _transactions;
  String get errorMessage => _errorMessage;
  DateTime get selectedMonth => _selectedMonth;
  bool get isLoading => _status == TransactionStatus.loading;

  double get totalIncome => _transactions
      .where((t) => t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get totalExpense => _transactions
      .where((t) => t.isExpense)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get netSavings => totalIncome - totalExpense;

  List<TransactionModel> get recentTransactions =>
      _transactions.take(5).toList();

  Map<String, double> get expenseByCategory {
    final Map<String, double> map = {};
    for (final t in _transactions.where((t) => t.isExpense)) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    return map;
  }

  // ── Fetch (Hive-first, then Firestore) ───────────────────────────────────

  Future<void> fetchTransactions(String uid, {DateTime? month}) async {
    _selectedMonth = month ?? DateTime.now();
    _status = TransactionStatus.loading;
    notifyListeners();

    // 1. Immediately serve cached Hive data (works offline)
    _transactions = _localDb.getTransactions(uid, _selectedMonth);
    _status = TransactionStatus.loaded;
    notifyListeners();

    // 2. Refresh from Firestore in background
    if (await _connectivity.checkNow()) {
      try {
        final fresh = await _firestoreService.fetchMonthlyTransactions(
          uid: uid,
          month: _selectedMonth,
        );
        for (final t in fresh) {
          await _localDb.saveTransaction(t, synced: true);
        }
        _transactions = _localDb.getTransactions(uid, _selectedMonth);
        notifyListeners();
      } catch (e) {
        debugPrint('Firestore fetch transactions error (using cache): $e');
      }
    }
  }

  // ── Add (Hive-first, queue Firestore sync) ────────────────────────────────

  Future<bool> addTransaction(TransactionModel transaction) async {
    try {
      // 1. Save to Hive immediately → UI updates instantly, works offline
      await _localDb.saveTransaction(transaction, synced: false);
      final isSameMonth = transaction.createdAt.year == _selectedMonth.year &&
          transaction.createdAt.month == _selectedMonth.month;
      if (isSameMonth) {
        _transactions.insert(0, transaction);
        notifyListeners();
      }

      // 2. Try to sync to Firestore right now if online
      if (await _connectivity.checkNow()) {
        try {
          final docId = await _firestoreService.addTransaction(transaction);
          await _localDb.markTransactionSynced(transaction.id, docId);
          // Update in-memory list with real Firestore ID
          final idx = _transactions.indexWhere((t) => t.id == transaction.id);
          if (idx != -1) {
            _transactions[idx] = transaction.copyWith(id: docId);
            notifyListeners();
          }
        } catch (e) {
          debugPrint('Transaction queued for sync later: $e');
          // SyncManager will retry when online
        }
      } else {
        // Trigger SyncManager for when connectivity returns
        SyncManager.instance.triggerSync();
      }

      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // ── Delete ────────────────────────────────────────────────────────────────

  Future<bool> deleteTransaction(String id) async {
    if (_deletingIds.contains(id)) return false;

    final tIdx = _transactions.indexWhere((t) => t.id == id);
    if (tIdx == -1) return false;
    final transaction = _transactions[tIdx];

    _deletingIds.add(id);
    try {
      final realId = _localDb.findCurrentTransactionId(
            id, transaction.uid, transaction.createdAt.millisecondsSinceEpoch) ??
          id;

      final isFirestoreSynced = _localDb.isTransactionSynced(realId);

      await _localDb.deleteTransaction(realId);
      _transactions.removeWhere((t) => t.id == id);
      notifyListeners();

      if (isFirestoreSynced) {
        if (await _connectivity.checkNow()) {
          await _firestoreService.deleteTransaction(realId);
        } else {
          await _localDb.enqueuePendingOp(
            collection: 'transactions',
            operation: 'delete',
            docId: realId,
          );
        }
      }

      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    } finally {
      _deletingIds.remove(id);
    }
  }

  // ── Change Month ──────────────────────────────────────────────────────────

  Future<void> changeMonth(String uid, DateTime month) async {
    await fetchTransactions(uid, month: month);
  }

  // ── Fetch All (Analytics) ─────────────────────────────────────────────────

  Future<List<TransactionModel>> fetchAllTransactions(String uid) async {
    // Serve local first
    final local = _localDb.getAllTransactions(uid);
    if (!await _connectivity.checkNow()) return local;
    try {
      return await _firestoreService.fetchAllTransactions(uid);
    } catch (e) {
      debugPrint('Fetch all transactions error: $e');
      return local;
    }
  }

  // ── Clear on Logout ───────────────────────────────────────────────────────

  void clear() {
    _transactions = [];
    _status = TransactionStatus.initial;
    _errorMessage = '';
    _deletingIds.clear();
    notifyListeners();
  }
}
