import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../providers/auth_provider.dart';
import '../../providers/currency_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/cards/transaction_card.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/loading_widget.dart';
import 'add_transaction_screen.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _selectedMonth = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _changeMonth(int delta) async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + delta,
      );
    });
    await context.read<TransactionProvider>().changeMonth(uid, _selectedMonth);
  }

  Future<void> _deleteTransaction(String id) async {
    final colors = context.colors;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Transaction',
            style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
        content: const Text('Are you sure you want to delete this transaction?',
            style: TextStyle(fontFamily: 'Poppins')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: TextStyle(fontFamily: 'Poppins', color: colors.textMedium)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(fontFamily: 'Poppins', color: AppTheme.error,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await context.read<TransactionProvider>().deleteTransaction(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    context.watch<CurrencyProvider>();
    final transactions = context.watch<TransactionProvider>();
    final incomeList = transactions.transactions.where((t) => t.isIncome).toList();
    final expenseList = transactions.transactions.where((t) => t.isExpense).toList();

    return Scaffold(
      backgroundColor: colors.background,
      body: NestedScrollView(
        headerSliverBuilder: (_, _) => [
          SliverAppBar(
            pinned: true,
            backgroundColor: colors.background,
            elevation: 0,
            title: Text(
              'Finance Tracker',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
                fontSize: 20,
                color: colors.textDark,
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.add_circle_rounded, color: AppTheme.primary, size: 28),
                onPressed: () => _showAddOptions(context),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(180),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: Icon(Icons.chevron_left_rounded, color: colors.textDark),
                          onPressed: () => _changeMonth(-1),
                        ),
                        Text(
                          DateFormatter.formatMonthYear(_selectedMonth),
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: colors.textDark,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.chevron_right_rounded, color: colors.textDark),
                          onPressed: _selectedMonth.month == DateTime.now().month &&
                                  _selectedMonth.year == DateTime.now().year
                              ? null
                              : () => _changeMonth(1),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: Row(
                      children: [
                        Expanded(child: _summaryTile(label: 'Income',
                            amount: transactions.totalIncome, color: AppTheme.success,
                            icon: Icons.arrow_downward_rounded)),
                        const SizedBox(width: 12),
                        Expanded(child: _summaryTile(label: 'Expense',
                            amount: transactions.totalExpense, color: AppTheme.error,
                            icon: Icons.arrow_upward_rounded)),
                        const SizedBox(width: 12),
                        Expanded(child: _summaryTile(label: 'Savings',
                            amount: transactions.netSavings, color: AppTheme.primary,
                            icon: Icons.savings_rounded)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: TabBar(
                        controller: _tabController,
                        indicator: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        indicatorSize: TabBarIndicatorSize.tab,
                        dividerColor: Colors.transparent,
                        labelColor: Colors.white,
                        unselectedLabelColor: colors.textMedium,
                        labelStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 13,
                            fontWeight: FontWeight.w600),
                        unselectedLabelStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
                        tabs: [
                          Tab(text: 'Income (${incomeList.length})'),
                          Tab(text: 'Expense (${expenseList.length})'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
        body: transactions.isLoading
            ? ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: 5,
                itemBuilder: (_, i) => const LoadingCard(),
              )
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildList(list: incomeList,
                      emptyMessage: 'No income this month.\nAdd your first income!',
                      emptyIcon: Icons.arrow_downward_rounded),
                  _buildList(list: expenseList,
                      emptyMessage: 'No expenses this month.\nLooking great!',
                      emptyIcon: Icons.arrow_upward_rounded),
                ],
              ),
      ),
    );
  }

  Widget _buildList({required List list, required String emptyMessage, required IconData emptyIcon}) {
    final colors = context.colors;
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(emptyIcon, size: 48, color: colors.textLight),
            const SizedBox(height: 12),
            Text(emptyMessage,
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Poppins', fontSize: 14,
                    color: colors.textLight, height: 1.6)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
      itemCount: list.length,
      itemBuilder: (_, i) {
        final transaction = list[i];
        return Dismissible(
          key: Key(transaction.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: AppTheme.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.delete_rounded, color: AppTheme.error, size: 26),
          ),
          confirmDismiss: (_) async {
            await _deleteTransaction(transaction.id);
            return false;
          },
          child: TransactionCard(transaction: transaction),
        );
      },
    );
  }

  Widget _summaryTile({required String label, required double amount,
      required Color color, required IconData icon}) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(CurrencyFormatter.formatCompact(amount),
              style: TextStyle(fontFamily: 'Poppins', fontSize: 14,
                  fontWeight: FontWeight.w700, color: color)),
          Text(label,
              style: TextStyle(fontFamily: 'Poppins', fontSize: 11, color: colors.textMedium)),
        ],
      ),
    );
  }

  void _showAddOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final c = ctx.colors;
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.circular(28),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: c.divider, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 20),
              CustomButton(
                label: 'Add Income',
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.push(ctx, MaterialPageRoute(
                    builder: (_) => const AddTransactionScreen(type: 'income'),
                  ));
                },
                color: AppTheme.success,
                icon: Icons.arrow_downward_rounded,
              ),
              const SizedBox(height: 12),
              CustomButton(
                label: 'Add Expense',
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.push(ctx, MaterialPageRoute(
                    builder: (_) => const AddTransactionScreen(type: 'expense'),
                  ));
                },
                color: AppTheme.error,
                icon: Icons.arrow_upward_rounded,
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}
