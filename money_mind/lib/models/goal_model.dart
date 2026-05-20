import 'package:cloud_firestore/cloud_firestore.dart';

class GoalModel {
  final String id;
  final String uid;
  final String title;
  final double targetAmount;
  final double savedAmount;
  final String goalImage;
  final DateTime deadline;
  final DateTime createdAt;

  const GoalModel({
    required this.id,
    required this.uid,
    required this.title,
    required this.targetAmount,
    required this.savedAmount,
    required this.goalImage,
    required this.deadline,
    required this.createdAt,
  });

  // Auto-calculated progress (0.0 to 1.0)
  double get progress {
    if (targetAmount <= 0) return 0.0;
    final p = savedAmount / targetAmount;
    return p.clamp(0.0, 1.0);
  }

  // Progress as percentage string
  String get progressPercent => '${(progress * 100).toStringAsFixed(1)}%';

  // Remaining amount
  double get remainingAmount => (targetAmount - savedAmount).clamp(0.0, double.infinity);

  // Is goal completed
  bool get isCompleted => savedAmount >= targetAmount;

  // Days remaining until deadline
  int get daysRemaining => deadline.difference(DateTime.now()).inDays;

  bool get isOverdue => daysRemaining < 0 && !isCompleted;

  factory GoalModel.fromMap(Map<String, dynamic> map, String docId) {
    return GoalModel(
      id: docId,
      uid: map['uid'] as String? ?? '',
      title: map['title'] as String? ?? '',
      targetAmount: (map['targetAmount'] as num?)?.toDouble() ?? 0.0,
      savedAmount: (map['savedAmount'] as num?)?.toDouble() ?? 0.0,
      goalImage: map['goalImage'] as String? ?? '',
      deadline: map['deadline'] is Timestamp
          ? (map['deadline'] as Timestamp).toDate()
          : DateTime.now().add(const Duration(days: 30)),
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'title': title,
      'targetAmount': targetAmount,
      'savedAmount': savedAmount,
      'goalImage': goalImage,
      'progress': progress,
      'deadline': Timestamp.fromDate(deadline),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  GoalModel copyWith({
    String? id,
    String? uid,
    String? title,
    double? targetAmount,
    double? savedAmount,
    String? goalImage,
    DateTime? deadline,
    DateTime? createdAt,
  }) {
    return GoalModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      title: title ?? this.title,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      goalImage: goalImage ?? this.goalImage,
      deadline: deadline ?? this.deadline,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() => 'GoalModel(id: $id, title: $title, progress: $progressPercent)';
}