import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../models/bill_model.dart';
import '../models/goal_model.dart';
import '../models/journal_model.dart';
import '../models/transaction_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ══════════════════════════════════════════════════════════════
  // TRANSACTIONS
  // ══════════════════════════════════════════════════════════════

  // ✅ Returns Firestore-generated doc ID
  Future<String> addTransaction(TransactionModel transaction) async {
    try {
      final ref = await _db
          .collection(AppConstants.transactionsCollection)
          .add(transaction.toMap());
      return ref.id;
    } catch (e) {
      debugPrint('Add transaction error: $e');
      throw Exception('Failed to save transaction.');
    }
  }

  Future<void> deleteTransaction(String id) async {
    try {
      await _db
          .collection(AppConstants.transactionsCollection)
          .doc(id)
          .delete();
    } catch (e) {
      debugPrint('Delete transaction error: $e');
      throw Exception('Failed to delete transaction.');
    }
  }

  Future<List<TransactionModel>> fetchMonthlyTransactions({
    required String uid,
    required DateTime month,
  }) async {
    try {
      final start = DateTime(month.year, month.month, 1);
      final end = DateTime(month.year, month.month + 1, 1);

      final snapshot = await _db
          .collection(AppConstants.transactionsCollection)
          .where('uid', isEqualTo: uid)
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('createdAt', isLessThan: Timestamp.fromDate(end))
          .orderBy('createdAt', descending: true)
          .limit(AppConstants.transactionPageSize)
          .get();

      return snapshot.docs
          .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Fetch transactions error: $e');
      return [];
    }
  }

  Future<List<TransactionModel>> fetchAllTransactions(String uid) async {
    try {
      final snapshot = await _db
          .collection(AppConstants.transactionsCollection)
          .where('uid', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Fetch all transactions error: $e');
      return [];
    }
  }

  // ══════════════════════════════════════════════════════════════
  // GOALS
  // ══════════════════════════════════════════════════════════════

  Future<String> addGoal(GoalModel goal) async {
    try {
      final ref = await _db
          .collection(AppConstants.goalsCollection)
          .add(goal.toMap());
      return ref.id;
    } catch (e) {
      debugPrint('Add goal error: $e');
      throw Exception('Failed to save goal.');
    }
  }

  Future<void> updateGoal(String id, Map<String, dynamic> data) async {
    try {
      await _db
          .collection(AppConstants.goalsCollection)
          .doc(id)
          .update(data);
    } catch (e) {
      debugPrint('Update goal error: $e');
      throw Exception('Failed to update goal.');
    }
  }

  Future<void> deleteGoal(String id) async {
    try {
      await _db
          .collection(AppConstants.goalsCollection)
          .doc(id)
          .delete();
    } catch (e) {
      debugPrint('Delete goal error: $e');
      throw Exception('Failed to delete goal.');
    }
  }

  Future<List<GoalModel>> fetchGoals(String uid) async {
    try {
      final snapshot = await _db
          .collection(AppConstants.goalsCollection)
          .where('uid', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => GoalModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Fetch goals error: $e');
      return [];
    }
  }

  // ══════════════════════════════════════════════════════════════
  // JOURNALS
  // ══════════════════════════════════════════════════════════════

  Future<String> addJournal(JournalModel journal) async {
    try {
      final ref = await _db
          .collection(AppConstants.journalsCollection)
          .add(journal.toMap());
      return ref.id;
    } catch (e) {
      debugPrint('Add journal error: $e');
      throw Exception('Failed to save journal.');
    }
  }

  Future<void> updateJournal(String id, Map<String, dynamic> data) async {
    try {
      await _db
          .collection(AppConstants.journalsCollection)
          .doc(id)
          .update(data);
    } catch (e) {
      debugPrint('Update journal error: $e');
      throw Exception('Failed to update journal.');
    }
  }

  Future<void> deleteJournal(String id) async {
    try {
      await _db
          .collection(AppConstants.journalsCollection)
          .doc(id)
          .delete();
    } catch (e) {
      debugPrint('Delete journal error: $e');
      throw Exception('Failed to delete journal.');
    }
  }

  Future<List<JournalModel>> fetchJournals({
    required String uid,
    DocumentSnapshot? lastDoc,
  }) async {
    try {
      Query query = _db
          .collection(AppConstants.journalsCollection)
          .where('uid', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .limit(AppConstants.journalPageSize);

      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc);
      }

      final snapshot = await query.get();

      return snapshot.docs
          .map((doc) =>
              JournalModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    } catch (e) {
      debugPrint('Fetch journals error: $e');
      return [];
    }
  }

  Future<List<JournalModel>> fetchAllJournals(String uid) async {
    try {
      final snapshot = await _db
          .collection(AppConstants.journalsCollection)
          .where('uid', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .get();
      return snapshot.docs
          .map((doc) => JournalModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Fetch all journals error: $e');
      return [];
    }
  }

  Future<List<JournalModel>> fetchRecentJournals(String uid) async {
    try {
      final snapshot = await _db
          .collection(AppConstants.journalsCollection)
          .where('uid', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .limit(3)
          .get();

      return snapshot.docs
          .map((doc) => JournalModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Fetch recent journals error: $e');
      return [];
    }
  }

  // ══════════════════════════════════════════════════════════════
  // BILLS
  // ══════════════════════════════════════════════════════════════

  Future<String> addBill(BillModel bill) async {
    try {
      final ref = await _db
          .collection(AppConstants.billsCollection)
          .add(bill.toMap());
      return ref.id;
    } catch (e) {
      debugPrint('Add bill error: $e');
      throw Exception('Failed to save bill.');
    }
  }

  Future<void> updateBill(String id, Map<String, dynamic> data) async {
    try {
      await _db
          .collection(AppConstants.billsCollection)
          .doc(id)
          .update(data);
    } catch (e) {
      debugPrint('Update bill error: $e');
      throw Exception('Failed to update bill.');
    }
  }

  Future<void> deleteBill(String id) async {
    try {
      await _db
          .collection(AppConstants.billsCollection)
          .doc(id)
          .delete();
    } catch (e) {
      debugPrint('Delete bill error: $e');
      throw Exception('Failed to delete bill.');
    }
  }

  Future<List<BillModel>> fetchBills(String uid) async {
    try {
      final snapshot = await _db
          .collection(AppConstants.billsCollection)
          .where('uid', isEqualTo: uid)
          .orderBy('dueDate')
          .get();

      return snapshot.docs
          .map((doc) => BillModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Fetch bills error: $e');
      return [];
    }
  }
}