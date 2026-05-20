import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/goal_model.dart';
import '../services/connectivity_service.dart';
import '../services/firestore_service.dart';
import '../services/local_database_service.dart';
import '../services/notification_service.dart';
import '../services/sync_manager.dart';

enum GoalStatus { initial, loading, loaded, error }

class GoalProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final LocalDatabaseService _localDb = LocalDatabaseService();
  final ConnectivityService _connectivity = ConnectivityService();
  final NotificationService _notificationService = NotificationService();

  GoalStatus _status = GoalStatus.initial;
  List<GoalModel> _goals = [];
  String _errorMessage = '';
  final Set<String> _deletingIds = {};

  // ── Getters ───────────────────────────────────────────────────────────────

  GoalStatus get status => _status;
  List<GoalModel> get goals => _goals;
  String get errorMessage => _errorMessage;
  bool get isLoading => _status == GoalStatus.loading;

  List<GoalModel> get activeGoals => _goals.where((g) => !g.isCompleted).toList();
  List<GoalModel> get completedGoals => _goals.where((g) => g.isCompleted).toList();
  List<GoalModel> get previewGoals => activeGoals.take(3).toList();
  double get totalSaved => _goals.fold(0.0, (sum, g) => sum + g.savedAmount);

  // ── Fetch (Hive-first) ────────────────────────────────────────────────────

  Future<void> fetchGoals(String uid) async {
    _status = GoalStatus.loading;
    notifyListeners();

    // Serve cached Hive data immediately
    _goals = _localDb.getGoals(uid);
    _status = GoalStatus.loaded;
    notifyListeners();

    // Refresh from Firestore in background
    if (await _connectivity.checkNow()) {
      try {
        final fresh = await _firestoreService.fetchGoals(uid);
        for (final g in fresh) {
          await _localDb.saveGoal(g, synced: true);
        }
        _goals = _localDb.getGoals(uid);
        notifyListeners();
      } catch (e) {
        debugPrint('Firestore fetch goals error (using cache): $e');
      }
    }
  }

  // ── Add Goal (Hive-first) ─────────────────────────────────────────────────

  Future<bool> addGoal(GoalModel goal) async {
    try {
      // 1. Save to Hive immediately
      await _localDb.saveGoal(goal, synced: false);
      _goals.insert(0, goal);
      notifyListeners();

      // 2. Schedule local alarm-based reminder (works fully offline)
      await _notificationService.scheduleGoalReminder(
        goalId: goal.id,
        goalTitle: goal.title,
        deadline: goal.deadline,
        savedAmount: goal.savedAmount,
        targetAmount: goal.targetAmount,
      );

      // 3. Sync to Firestore if online
      if (await _connectivity.checkNow()) {
        try {
          final docId = await _firestoreService.addGoal(goal);
          await _localDb.markGoalSynced(goal.id, docId);
          final idx = _goals.indexWhere((g) => g.id == goal.id);
          if (idx != -1) {
            _goals[idx] = goal.copyWith(id: docId);
            notifyListeners();
          }
        } catch (e) {
          debugPrint('Goal queued for sync: $e');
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

  // ── Update Goal Savings ───────────────────────────────────────────────────

  Future<bool> updateGoalSavings({
    required String goalId,
    required double newSavedAmount,
  }) async {
    try {
      final index = _goals.indexWhere((g) => g.id == goalId);
      if (index == -1) return false;

      final existing = _goals[index];
      final realId = _localDb.findCurrentGoalId(
            goalId, existing.uid, existing.createdAt.millisecondsSinceEpoch) ??
          goalId;

      final isFirestoreSynced = _localDb.isGoalSynced(realId);
      final updatedGoal = existing.copyWith(id: realId, savedAmount: newSavedAmount);

      await _localDb.saveGoal(updatedGoal, synced: isFirestoreSynced);
      _goals[index] = updatedGoal;
      notifyListeners();

      if (isFirestoreSynced) {
        final data = {'savedAmount': newSavedAmount, 'progress': updatedGoal.progress};
        if (await _connectivity.checkNow()) {
          await _firestoreService.updateGoal(realId, data);
          await _localDb.saveGoal(updatedGoal, synced: true);
        } else {
          await _localDb.enqueuePendingOp(
            collection: 'goals',
            operation: 'update',
            docId: realId,
            data: data,
          );
        }
      }

      // Update alarm
      if (updatedGoal.isCompleted) {
        await _notificationService.cancelGoalReminder(realId);
      } else {
        await _notificationService.scheduleGoalReminder(
          goalId: realId,
          goalTitle: updatedGoal.title,
          deadline: updatedGoal.deadline,
          savedAmount: updatedGoal.savedAmount,
          targetAmount: updatedGoal.targetAmount,
        );
      }

      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // ── Update Goal (full edit) ───────────────────────────────────────────────

  Future<bool> updateGoal(GoalModel goal) async {
    try {
      final index = _goals.indexWhere((g) => g.id == goal.id);
      if (index == -1) return false;

      final existing = _goals[index];
      final realId = _localDb.findCurrentGoalId(
            goal.id, existing.uid, existing.createdAt.millisecondsSinceEpoch) ??
          goal.id;

      final isFirestoreSynced = _localDb.isGoalSynced(realId);
      final updated = goal.copyWith(id: realId);

      await _localDb.saveGoal(updated, synced: isFirestoreSynced);
      _goals[index] = updated;
      notifyListeners();

      // Reschedule notification (title/deadline may have changed)
      await _notificationService.cancelGoalReminder(realId);
      if (!updated.isCompleted) {
        await _notificationService.scheduleGoalReminder(
          goalId: realId,
          goalTitle: updated.title,
          deadline: updated.deadline,
          savedAmount: updated.savedAmount,
          targetAmount: updated.targetAmount,
        );
      }

      if (isFirestoreSynced) {
        // Store deadline as ms (Timestamp is not JSON-serializable for the queue)
        final data = {
          'title': updated.title,
          'targetAmount': updated.targetAmount,
          'savedAmount': updated.savedAmount,
          'goalImage': updated.goalImage,
          'deadlineMs': updated.deadline.millisecondsSinceEpoch,
          'progress': updated.progress,
        };
        if (await _connectivity.checkNow()) {
          final firestoreData = Map<String, dynamic>.from(data)
            ..remove('deadlineMs')
            ..['deadline'] = Timestamp.fromDate(updated.deadline);
          await _firestoreService.updateGoal(realId, firestoreData);
          await _localDb.saveGoal(updated, synced: true);
        } else {
          await _localDb.enqueuePendingOp(
            collection: 'goals',
            operation: 'update',
            docId: realId,
            data: data,
          );
        }
      }

      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // ── Delete Goal ───────────────────────────────────────────────────────────

  Future<bool> deleteGoal(String id) async {
    if (_deletingIds.contains(id)) return false;

    final gIdx = _goals.indexWhere((g) => g.id == id);
    if (gIdx == -1) return false;
    final goal = _goals[gIdx];

    _deletingIds.add(id);
    try {
      final realId = _localDb.findCurrentGoalId(
            id, goal.uid, goal.createdAt.millisecondsSinceEpoch) ??
          id;

      final isFirestoreSynced = _localDb.isGoalSynced(realId);

      await _localDb.deleteGoal(realId);
      _goals.removeWhere((g) => g.id == id);
      notifyListeners();
      await _notificationService.cancelGoalReminder(realId);

      if (isFirestoreSynced) {
        if (await _connectivity.checkNow()) {
          await _firestoreService.deleteGoal(realId);
        } else {
          await _localDb.enqueuePendingOp(
            collection: 'goals',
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

  // ── Clear on Logout ───────────────────────────────────────────────────────

  void clear() {
    _goals = [];
    _status = GoalStatus.initial;
    _errorMessage = '';
    _deletingIds.clear();
    notifyListeners();
  }
}
