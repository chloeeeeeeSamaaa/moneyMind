import 'package:flutter/foundation.dart';

import '../models/bill_model.dart';
import '../services/connectivity_service.dart';
import '../services/firestore_service.dart';
import '../services/local_database_service.dart';
import '../services/notification_service.dart';

class BillProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final LocalDatabaseService _localDb = LocalDatabaseService();
  final ConnectivityService _connectivity = ConnectivityService();
  final NotificationService _notificationService = NotificationService();

  List<BillModel> _bills = [];
  bool _isLoading = false;
  String _errorMessage = '';

  List<BillModel> get bills => _bills;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;

  List<BillModel> get unpaidBills =>
      _bills.where((b) => !b.isPaid).toList()
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

  List<BillModel> get paidBills =>
      _bills.where((b) => b.isPaid).toList()
        ..sort((a, b) => (b.paidAt ?? b.dueDate).compareTo(a.paidAt ?? a.dueDate));

  List<BillModel> get overdueBills =>
      _bills.where((b) => b.isOverdue).toList();

  List<BillModel> get upcomingPreview =>
      unpaidBills.take(3).toList();

  double get totalDue =>
      unpaidBills.fold(0.0, (sum, b) => sum + b.amount);

  // ── Fetch ─────────────────────────────────────────────────────────────────

  Future<void> fetchBills(String uid) async {
    _isLoading = true;
    notifyListeners();

    _bills = _localDb.getBills(uid);
    _isLoading = false;
    notifyListeners();

    if (await _connectivity.checkNow()) {
      try {
        final fresh = await _firestoreService.fetchBills(uid);
        for (final b in fresh) {
          await _localDb.saveBill(b, synced: true);
        }
        _bills = _localDb.getBills(uid);
        notifyListeners();
      } catch (e) {
        debugPrint('Firestore fetch bills error (using cache): $e');
      }
    }
  }

  // ── Add ───────────────────────────────────────────────────────────────────

  Future<bool> addBill(BillModel bill) async {
    try {
      await _localDb.saveBill(bill, synced: false);
      _bills.insert(0, bill);
      notifyListeners();

      await _scheduleBillReminder(bill);

      if (await _connectivity.checkNow()) {
        try {
          final docId = await _firestoreService.addBill(bill);
          await _localDb.markBillSynced(bill.id, docId);
          final idx = _bills.indexWhere((b) => b.id == bill.id);
          if (idx != -1) {
            _bills[idx] = bill.copyWith(id: docId);
            notifyListeners();
          }
        } catch (e) {
          debugPrint('Bill queued for sync: $e');
        }
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ── Update ────────────────────────────────────────────────────────────────

  Future<bool> updateBill(BillModel bill) async {
    try {
      final idx = _bills.indexWhere((b) => b.id == bill.id);
      if (idx == -1) return false;

      // Resolve the real Hive/Firestore id — SyncManager may have renamed
      // UUID → Firestore docId without updating the in-memory list
      final currentId = _localDb.findCurrentBillId(
            bill.id, bill.uid, bill.createdAt.millisecondsSinceEpoch,
          ) ??
          bill.id;
      final resolved = currentId != bill.id ? bill.copyWith(id: currentId) : bill;

      final wasSynced = _localDb.isBillSynced(currentId);

      await _localDb.saveBill(resolved, synced: wasSynced);
      _bills[idx] = resolved;
      notifyListeners();

      await _cancelBillReminder(bill.id);
      if (!resolved.isPaid) await _scheduleBillReminder(resolved);

      if (await _connectivity.checkNow()) {
        try {
          await _firestoreService.updateBill(currentId, resolved.toMap());
          await _localDb.saveBill(resolved, synced: true);
        } catch (e) {
          debugPrint('Bill update queued: $e');
          if (wasSynced) {
            await _localDb.enqueuePendingOp(
              collection: 'bill_reminders',
              operation: 'update',
              docId: currentId,
              data: resolved.toMap(),
            );
          }
        }
      } else if (wasSynced) {
        await _localDb.enqueuePendingOp(
          collection: 'bill_reminders',
          operation: 'update',
          docId: currentId,
          data: resolved.toMap(),
        );
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ── Mark Paid ─────────────────────────────────────────────────────────────

  Future<bool> markPaid(String id) async {
    final idx = _bills.indexWhere((b) => b.id == id);
    if (idx == -1) return false;
    final updated = _bills[idx].copyWith(isPaid: true, paidAt: DateTime.now());
    return updateBill(updated);
  }

  // ── Advance recurring to next cycle ───────────────────────────────────────

  Future<bool> advanceToNextCycle(String id) async {
    final idx = _bills.indexWhere((b) => b.id == id);
    if (idx == -1) return false;
    final bill = _bills[idx];
    final updated = bill.copyWith(
      dueDate: bill.nextRecurringDate,
      isPaid: false,
      clearPaidAt: true,
    );
    return updateBill(updated);
  }

  // ── Delete ────────────────────────────────────────────────────────────────

  Future<bool> deleteBill(String id) async {
    try {
      final idx = _bills.indexWhere((b) => b.id == id);
      if (idx == -1) return false;
      final bill = _bills[idx];

      final currentId = _localDb.findCurrentBillId(
            id, bill.uid, bill.createdAt.millisecondsSinceEpoch,
          ) ??
          id;

      final wasSynced = _localDb.isBillSynced(currentId);
      await _cancelBillReminder(id);
      await _localDb.deleteBill(currentId);
      _bills.removeAt(idx);
      notifyListeners();

      if (await _connectivity.checkNow()) {
        if (wasSynced) {
          try {
            await _firestoreService.deleteBill(currentId);
          } catch (e) {
            debugPrint('Bill delete queued: $e');
            await _localDb.enqueuePendingOp(
              collection: 'bill_reminders',
              operation: 'delete',
              docId: currentId,
            );
          }
        }
      } else if (wasSynced) {
        await _localDb.enqueuePendingOp(
          collection: 'bill_reminders',
          operation: 'delete',
          docId: currentId,
        );
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ── Notification helpers ──────────────────────────────────────────────────

  Future<void> _scheduleBillReminder(BillModel bill) async {
    try {
      await _notificationService.scheduleBillReminder(
        billId: bill.id,
        billName: bill.name,
        dueDate: bill.dueDate,
        reminderDays: bill.reminderDays,
      );
    } catch (e) {
      debugPrint('Schedule bill reminder error: $e');
    }
  }

  Future<void> _cancelBillReminder(String billId) async {
    try {
      await _notificationService.cancelBillReminder(billId);
    } catch (e) {
      debugPrint('Cancel bill reminder error: $e');
    }
  }

  void clear() {
    _bills = [];
    _isLoading = false;
    _errorMessage = '';
    notifyListeners();
  }
}
