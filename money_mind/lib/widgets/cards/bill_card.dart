import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/bill_model.dart';
import '../../screens/bills/add_bill_screen.dart';

class BillCard extends StatelessWidget {
  final BillModel bill;
  final VoidCallback? onMarkPaid;
  final VoidCallback? onNextCycle;

  const BillCard({
    super.key,
    required this.bill,
    this.onMarkPaid,
    this.onNextCycle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final billColor = Color(bill.colorValue);
    final meta = BillCategories.of(bill.category);

    Color borderColor = Colors.transparent;
    if (bill.isOverdue) borderColor = AppTheme.error;
    else if (bill.isDueSoon) borderColor = AppTheme.warning;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AddBillScreen(existingBill: bill)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: borderColor,
            width: borderColor == Colors.transparent ? 0 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.cardShadow,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // ── Category icon ───────────────────────────────────────────
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: billColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(meta.icon, color: billColor, size: 22),
              ),
              const SizedBox(width: 12),

              // ── Name + due date ─────────────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            bill.name,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: colors.textDark,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (bill.isRecurring)
                          Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: billColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _recurringLabel,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                color: billColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    _dueDateLine(colors),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // ── Amount + action ─────────────────────────────────────────
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.format(bill.amount),
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: bill.isPaid ? AppTheme.success : colors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _actionChip(context, colors),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dueDateLine(AppColors colors) {
    if (bill.isPaid && bill.paidAt != null) {
      return Text(
        'Paid ${_shortDate(bill.paidAt!)}',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          color: AppTheme.success,
          fontWeight: FontWeight.w500,
        ),
      );
    }
    if (bill.isOverdue) {
      return Text(
        'Overdue since ${_shortDate(bill.dueDate)}',
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          color: AppTheme.error,
          fontWeight: FontWeight.w500,
        ),
      );
    }
    if (bill.isDueSoon) {
      final days = bill.daysUntilDue;
      return Text(
        days == 0 ? 'Due today!' : 'Due in $days day${days == 1 ? '' : 's'}',
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          color: AppTheme.warning,
          fontWeight: FontWeight.w500,
        ),
      );
    }
    return Text(
      'Due ${_shortDate(bill.dueDate)}',
      style: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 11,
        color: colors.textLight,
      ),
    );
  }

  Widget _actionChip(BuildContext context, AppColors colors) {
    if (bill.isPaid) {
      if (bill.isRecurring && onNextCycle != null) {
        return GestureDetector(
          onTap: onNextCycle,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Next cycle',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppTheme.primary,
              ),
            ),
          ),
        );
      }
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.success.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          '✓ Paid',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppTheme.success,
          ),
        ),
      );
    }

    if (onMarkPaid != null) {
      return GestureDetector(
        onTap: onMarkPaid,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.success.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: AppTheme.success.withValues(alpha: 0.3), width: 1),
          ),
          child: const Text(
            'Mark Paid',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppTheme.success,
            ),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  String get _recurringLabel {
    switch (bill.recurringType) {
      case 'weekly':
        return 'Weekly';
      case 'yearly':
        return 'Yearly';
      default:
        return 'Monthly';
    }
  }

  String _shortDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[dt.month - 1]} ${dt.day}';
  }
}

// ── Category metadata ─────────────────────────────────────────────────────────

class BillCategoryMeta {
  final IconData icon;
  final String label;

  const BillCategoryMeta({required this.icon, required this.label});
}

class BillCategories {
  static const Map<String, BillCategoryMeta> _map = {
    'electricity': BillCategoryMeta(
        icon: Icons.bolt_rounded, label: 'Electricity'),
    'water': BillCategoryMeta(
        icon: Icons.water_drop_rounded, label: 'Water'),
    'internet': BillCategoryMeta(
        icon: Icons.wifi_rounded, label: 'Internet'),
    'phone': BillCategoryMeta(
        icon: Icons.phone_android_rounded, label: 'Phone'),
    'subscription': BillCategoryMeta(
        icon: Icons.subscriptions_rounded, label: 'Subscription'),
    'rent': BillCategoryMeta(
        icon: Icons.home_rounded, label: 'Rent'),
    'insurance': BillCategoryMeta(
        icon: Icons.shield_rounded, label: 'Insurance'),
    'groceries': BillCategoryMeta(
        icon: Icons.shopping_bag_rounded, label: 'Groceries'),
    'credit': BillCategoryMeta(
        icon: Icons.credit_card_rounded, label: 'Credit Card'),
    'loan': BillCategoryMeta(
        icon: Icons.account_balance_rounded, label: 'Loan'),
    'other': BillCategoryMeta(
        icon: Icons.receipt_rounded, label: 'Other'),
  };

  static BillCategoryMeta of(String category) =>
      _map[category] ?? _map['other']!;

  static List<MapEntry<String, BillCategoryMeta>> get all =>
      _map.entries.toList();
}
