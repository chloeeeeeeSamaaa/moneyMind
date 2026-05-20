class BillModel {
  final String id;
  final String uid;
  final String name;
  final double amount;
  final DateTime dueDate;
  final String category;
  final bool isRecurring;
  final String recurringType; // 'monthly', 'weekly', 'yearly'
  final bool isPaid;
  final DateTime? paidAt;
  final int reminderDays;
  final String notes;
  final int colorValue;
  final DateTime createdAt;

  const BillModel({
    required this.id,
    required this.uid,
    required this.name,
    required this.amount,
    required this.dueDate,
    required this.category,
    this.isRecurring = true,
    this.recurringType = 'monthly',
    this.isPaid = false,
    this.paidAt,
    this.reminderDays = 1,
    this.notes = '',
    this.colorValue = 0xFF6C5CE7,
    required this.createdAt,
  });

  bool get isOverdue =>
      !isPaid && dueDate.isBefore(DateTime.now());

  bool get isDueSoon =>
      !isPaid &&
      !isOverdue &&
      dueDate.difference(DateTime.now()).inDays <= 3;

  int get daysUntilDue =>
      dueDate.difference(DateTime.now()).inDays;

  DateTime get nextRecurringDate {
    switch (recurringType) {
      case 'weekly':
        return dueDate.add(const Duration(days: 7));
      case 'yearly':
        return DateTime(dueDate.year + 1, dueDate.month, dueDate.day);
      default:
        return DateTime(dueDate.year, dueDate.month + 1, dueDate.day);
    }
  }

  BillModel copyWith({
    String? id,
    String? uid,
    String? name,
    double? amount,
    DateTime? dueDate,
    String? category,
    bool? isRecurring,
    String? recurringType,
    bool? isPaid,
    DateTime? paidAt,
    bool clearPaidAt = false,
    int? reminderDays,
    String? notes,
    int? colorValue,
    DateTime? createdAt,
  }) =>
      BillModel(
        id: id ?? this.id,
        uid: uid ?? this.uid,
        name: name ?? this.name,
        amount: amount ?? this.amount,
        dueDate: dueDate ?? this.dueDate,
        category: category ?? this.category,
        isRecurring: isRecurring ?? this.isRecurring,
        recurringType: recurringType ?? this.recurringType,
        isPaid: isPaid ?? this.isPaid,
        paidAt: clearPaidAt ? null : (paidAt ?? this.paidAt),
        reminderDays: reminderDays ?? this.reminderDays,
        notes: notes ?? this.notes,
        colorValue: colorValue ?? this.colorValue,
        createdAt: createdAt ?? this.createdAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'uid': uid,
        'name': name,
        'amount': amount,
        'dueDate': dueDate.millisecondsSinceEpoch,
        'category': category,
        'isRecurring': isRecurring,
        'recurringType': recurringType,
        'isPaid': isPaid,
        'paidAt': paidAt?.millisecondsSinceEpoch,
        'reminderDays': reminderDays,
        'notes': notes,
        'colorValue': colorValue,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory BillModel.fromMap(Map<String, dynamic> m, String docId) => BillModel(
        id: docId,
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
