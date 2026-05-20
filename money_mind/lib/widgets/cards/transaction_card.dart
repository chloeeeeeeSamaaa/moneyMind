import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/transaction_model.dart';

class TransactionCard extends StatelessWidget {
  final TransactionModel transaction;

  const TransactionCard({super.key, required this.transaction});

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'food':          return Icons.restaurant_rounded;
      case 'transport':     return Icons.directions_car_rounded;
      case 'shopping':      return Icons.shopping_bag_rounded;
      case 'bills':         return Icons.receipt_long_rounded;
      case 'health':        return Icons.favorite_rounded;
      case 'education':     return Icons.school_rounded;
      case 'entertainment': return Icons.movie_rounded;
      case 'salary':        return Icons.work_rounded;
      case 'freelance':     return Icons.laptop_rounded;
      case 'business':      return Icons.business_rounded;
      case 'investment':    return Icons.trending_up_rounded;
      case 'savings':       return Icons.savings_rounded;
      default:              return Icons.attach_money_rounded;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'food':          return const Color(0xFFFF7675);
      case 'transport':     return const Color(0xFF74B9FF);
      case 'shopping':      return const Color(0xFFFD79A8);
      case 'bills':         return const Color(0xFFFDAB01);
      case 'health':        return const Color(0xFF00B894);
      case 'education':     return const Color(0xFF6C5CE7);
      case 'entertainment': return const Color(0xFFE17055);
      case 'salary':        return const Color(0xFF00B894);
      case 'freelance':     return const Color(0xFF0984E3);
      case 'investment':    return const Color(0xFF00CEC9);
      default:              return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = _getCategoryColor(transaction.category);
    final isIncome = transaction.isIncome;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colors.cardShadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(_getCategoryIcon(transaction.category), color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.category,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colors.textDark,
                  ),
                ),
                if (transaction.note.isNotEmpty)
                  Text(
                    transaction.note,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: colors.textMedium,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                else
                  Text(
                    DateFormatter.formatRelative(transaction.createdAt),
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: colors.textLight,
                    ),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIncome ? '+' : '-'}${CurrencyFormatter.format(transaction.amount)}',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isIncome ? AppTheme.success : AppTheme.error,
                ),
              ),
              Text(
                DateFormatter.formatRelative(transaction.createdAt),
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  color: colors.textLight,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
