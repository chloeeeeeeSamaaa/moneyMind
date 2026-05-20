import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/bill_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bill_provider.dart';
import '../../providers/currency_provider.dart';
import '../../widgets/cards/bill_card.dart';
import 'add_bill_screen.dart';

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid != null) await context.read<BillProvider>().fetchBills(uid);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    context.watch<CurrencyProvider>();
    final billProvider = context.watch<BillProvider>();

    return Scaffold(
      backgroundColor: colors.background,
      body: NestedScrollView(
        headerSliverBuilder: (ctx, _) => [
          SliverAppBar(
            pinned: true,
            backgroundColor: colors.background,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded,
                  color: colors.textDark, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'Bill Reminders',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: colors.textDark,
              ),
            ),
            actions: [
              IconButton(
                icon: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.add_rounded,
                      color: AppTheme.primary, size: 20),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AddBillScreen()),
                ).then((_) => _load()),
              ),
              const SizedBox(width: 6),
            ],
            bottom: TabBar(
              controller: _tabController,
              labelStyle: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600),
              unselectedLabelStyle: const TextStyle(
                  fontFamily: 'Poppins', fontSize: 13),
              labelColor: AppTheme.primary,
              unselectedLabelColor: colors.textLight,
              indicatorColor: AppTheme.primary,
              indicatorWeight: 2.5,
              tabs: const [
                Tab(text: 'Upcoming'),
                Tab(text: 'Paid'),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildUpcomingTab(context, billProvider, colors),
            _buildPaidTab(context, billProvider, colors),
          ],
        ),
      ),
    );
  }

  // ── Upcoming tab ──────────────────────────────────────────────────────────

  Widget _buildUpcomingTab(
      BuildContext context, BillProvider provider, AppColors colors) {
    return RefreshIndicator(
      color: AppTheme.primary,
      onRefresh: _load,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _buildStatsBar(provider, colors),
          ),
          if (provider.isLoading)
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(color: AppTheme.primary),
              ),
            )
          else if (provider.unpaidBills.isEmpty)
            SliverFillRemaining(
              child: _buildEmptyState(
                colors,
                icon: Icons.receipt_long_outlined,
                message: 'No upcoming bills.\nTap + to add one!',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    final bill = provider.unpaidBills[i];
                    return _dismissibleBill(ctx, bill, provider);
                  },
                  childCount: provider.unpaidBills.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Paid tab ──────────────────────────────────────────────────────────────

  Widget _buildPaidTab(
      BuildContext context, BillProvider provider, AppColors colors) {
    return RefreshIndicator(
      color: AppTheme.primary,
      onRefresh: _load,
      child: CustomScrollView(
        slivers: [
          if (provider.isLoading)
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(color: AppTheme.primary),
              ),
            )
          else if (provider.paidBills.isEmpty)
            SliverFillRemaining(
              child: _buildEmptyState(
                colors,
                icon: Icons.check_circle_outline_rounded,
                message: 'No paid bills yet.',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    final bill = provider.paidBills[i];
                    return _dismissibleBill(ctx, bill, provider);
                  },
                  childCount: provider.paidBills.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Stats bar ─────────────────────────────────────────────────────────────

  Widget _buildStatsBar(BillProvider provider, AppColors colors) {
    final overdueCount = provider.overdueBills.length;
    final dueSoonCount =
        provider.unpaidBills.where((b) => b.isDueSoon).length;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: colors.cardShadow, blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _statItem(
              label: 'Total Due',
              value: CurrencyFormatter.format(provider.totalDue),
              color: AppTheme.primary,
              colors: colors,
            ),
            VerticalDivider(color: colors.divider, width: 1),
            _statItem(
              label: 'Overdue',
              value: '$overdueCount bill${overdueCount == 1 ? '' : 's'}',
              color: overdueCount > 0 ? AppTheme.error : colors.textLight,
              colors: colors,
            ),
            VerticalDivider(color: colors.divider, width: 1),
            _statItem(
              label: 'Due Soon',
              value: '$dueSoonCount bill${dueSoonCount == 1 ? '' : 's'}',
              color: dueSoonCount > 0 ? AppTheme.warning : colors.textLight,
              colors: colors,
            ),
          ],
        ),
      ),
    );
  }

  Widget _statItem({
    required String label,
    required String value,
    required Color color,
    required AppColors colors,
  }) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              color: colors.textLight,
            ),
          ),
        ],
      ),
    );
  }

  // ── Dismissible bill card ─────────────────────────────────────────────────

  Widget _dismissibleBill(
      BuildContext context, BillModel bill, BillProvider provider) {
    return Dismissible(
      key: Key(bill.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppTheme.error,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white, size: 24),
      ),
      confirmDismiss: (_) => _confirmDelete(context, bill),
      onDismissed: (_) => provider.deleteBill(bill.id),
      child: BillCard(
        bill: bill,
        onMarkPaid: bill.isPaid ? null : () => provider.markPaid(bill.id),
        onNextCycle: (bill.isPaid && bill.isRecurring)
            ? () => provider.advanceToNextCycle(bill.id)
            : null,
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context, BillModel bill) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final colors = ctx.colors;
        return AlertDialog(
          backgroundColor: colors.surface,
          title: Text('Delete Bill',
              style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                  color: colors.textDark)),
          content: Text(
            'Delete "${bill.name}"? This cannot be undone.',
            style: TextStyle(fontFamily: 'Poppins', color: colors.textMedium),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel',
                  style: TextStyle(
                      fontFamily: 'Poppins', color: colors.textLight)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete',
                  style: TextStyle(
                      fontFamily: 'Poppins',
                      color: AppTheme.error,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  // ── Empty state ───────────────────────────────────────────────────────────

  Widget _buildEmptyState(AppColors colors,
      {required IconData icon, required String message}) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: colors.textLight),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              color: colors.textLight,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
