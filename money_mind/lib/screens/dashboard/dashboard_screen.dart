import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bill_provider.dart';
import '../../providers/currency_provider.dart';
import '../../providers/goal_provider.dart';
import '../../providers/journal_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../services/storage_service.dart';
import '../../widgets/cards/balance_card.dart';
import '../../widgets/cards/bill_card.dart';
import '../../widgets/cards/goal_card.dart';
import '../../widgets/cards/journal_card.dart';
import '../../widgets/cards/transaction_card.dart';
import '../../widgets/common/loading_widget.dart';
import '../analytics/analytics_screen.dart';
import '../bills/add_bill_screen.dart';
import '../bills/bills_screen.dart';
import '../finance/add_transaction_screen.dart';
import '../finance/finance_screen.dart';
import '../goals/goals_screen.dart';
import '../insights/insights_screen.dart';
import '../journal/journal_screen.dart';
import '../profile/profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _fabAnimController;

  final List<Widget> _screens = const [
    _DashboardHome(),
    FinanceScreen(),
    GoalsScreen(),
    JournalScreen(),
    AnalyticsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _fabAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void dispose() {
    _fabAnimController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;
    await Future.wait([
      context.read<TransactionProvider>().fetchTransactions(uid),
      context.read<GoalProvider>().fetchGoals(uid),
      context.read<JournalProvider>().fetchRecentJournals(uid),
      context.read<BillProvider>().fetchBills(uid),
    ]);
  }

  void switchTab(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: _buildBottomNav(colors),
    );
  }

  Widget _buildBottomNav(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Container(
        height: 70,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.15),
              blurRadius: 30,
              spreadRadius: 0,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(0, Icons.home_outlined, Icons.home_rounded, 'Home', colors),
              _navItem(1, Icons.account_balance_wallet_outlined,
                  Icons.account_balance_wallet_rounded, 'Finance', colors),
              GestureDetector(
                onTap: () => _showQuickActions(context),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.primaryDark, AppTheme.primaryLight],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
                ),
              ),
              _navItem(3, Icons.book_outlined, Icons.book_rounded, 'Journal', colors),
              _navItem(4, Icons.bar_chart_outlined, Icons.bar_chart_rounded, 'Analytics', colors),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, IconData activeIcon, String label,
      AppColors colors) {
    final isActive = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isActive
              ? AppTheme.primary.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                isActive ? activeIcon : icon,
                key: ValueKey(isActive),
                color: isActive ? AppTheme.primary : colors.textLight,
                size: 22,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                color: isActive ? AppTheme.primary : colors.textLight,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }

  void _showQuickActions(BuildContext context) {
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Quick Actions',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: c.textDark,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _quickActionTile(
                      icon: Icons.arrow_downward_rounded,
                      label: 'Add Income',
                      color: AppTheme.success,
                      onTap: () {
                        Navigator.pop(ctx);
                        Navigator.push(ctx, MaterialPageRoute(
                          builder: (_) => const AddTransactionScreen(type: 'income'),
                        ));
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _quickActionTile(
                      icon: Icons.arrow_upward_rounded,
                      label: 'Add Expense',
                      color: AppTheme.error,
                      onTap: () {
                        Navigator.pop(ctx);
                        Navigator.push(ctx, MaterialPageRoute(
                          builder: (_) => const AddTransactionScreen(type: 'expense'),
                        ));
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _quickActionTile(
                      icon: Icons.flag_rounded,
                      label: 'Add Goal',
                      color: AppTheme.primary,
                      onTap: () {
                        Navigator.pop(ctx);
                        switchTab(2);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _quickActionTile(
                      icon: Icons.edit_note_rounded,
                      label: 'Write Journal',
                      color: AppTheme.accent,
                      onTap: () {
                        Navigator.pop(ctx);
                        switchTab(3);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _quickActionTile(
                      icon: Icons.receipt_long_rounded,
                      label: 'Add Bill',
                      color: const Color(0xFFE17055),
                      onTap: () {
                        Navigator.pop(ctx);
                        Navigator.push(ctx, MaterialPageRoute(
                          builder: (_) => const AddBillScreen(),
                        ));
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _quickActionTile(
                      icon: Icons.calendar_today_rounded,
                      label: 'Bill Tracker',
                      color: const Color(0xFF0984E3),
                      onTap: () {
                        Navigator.pop(ctx);
                        Navigator.push(ctx, MaterialPageRoute(
                          builder: (_) => const BillsScreen(),
                        ));
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _quickActionTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Dashboard Home Tab ────────────────────────────────────────────────────────

class _DashboardHome extends StatelessWidget {
  const _DashboardHome();

  void _goToTab(BuildContext context, int index) {
    context.findAncestorStateOfType<_DashboardScreenState>()?.switchTab(index);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    context.watch<CurrencyProvider>();
    final auth = context.watch<AuthProvider>();
    final transactions = context.watch<TransactionProvider>();
    final goals = context.watch<GoalProvider>();
    final journals = context.watch<JournalProvider>();
    final bills = context.watch<BillProvider>();
    final user = auth.user;

    return RefreshIndicator(
      color: AppTheme.primary,
      onRefresh: () async {
        final uid = user?.uid;
        if (uid == null) return;
        await Future.wait([
          context.read<TransactionProvider>().fetchTransactions(uid),
          context.read<GoalProvider>().fetchGoals(uid),
          context.read<JournalProvider>().fetchRecentJournals(uid),
          context.read<BillProvider>().fetchBills(uid),
        ]);
      },
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 80,
            floating: true,
            snap: true,
            elevation: 0,
            flexibleSpace: FlexibleSpaceBar(
              background: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${DateFormatter.greetingByTime()} 👋',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 13,
                              color: colors.textMedium,
                            ),
                          ),
                          Text(
                            user?.fullName.split(' ').first ?? 'User',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: colors.textDark,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.push(context,
                                MaterialPageRoute(builder: (_) => const InsightsScreen())),
                            child: Container(
                              width: 40,
                              height: 40,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                color: AppTheme.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Center(
                                child: Text('🧠', style: TextStyle(fontSize: 20)),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.push(context,
                                MaterialPageRoute(builder: (_) => const ProfileScreen())),
                            child: Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppTheme.primary.withValues(alpha: 0.3),
                                  width: 2,
                                ),
                              ),
                              child: ClipOval(
                                child: _buildProfileAvatar(user?.profileImage ?? ''),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                transactions.isLoading
                    ? const LoadingWidget(height: 180, borderRadius: 28)
                    : BalanceCard(
                        balance: transactions.netSavings,
                        income: transactions.totalIncome,
                        expense: transactions.totalExpense,
                      ),
                const SizedBox(height: 28),

                // Active Goals
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Active Goals',
                        style: TextStyle(fontFamily: 'Poppins', fontSize: 16,
                            fontWeight: FontWeight.w700, color: colors.textDark)),
                    GestureDetector(
                      onTap: () => _goToTab(context, 2),
                      child: const Text('See All',
                          style: TextStyle(fontFamily: 'Poppins', fontSize: 13,
                              fontWeight: FontWeight.w600, color: AppTheme.primary)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (goals.isLoading)
                  const LoadingCard()
                else if (goals.previewGoals.isEmpty)
                  _buildEmptyState(context,
                      icon: Icons.flag_outlined,
                      message: 'No active goals yet.\nTap + to add one!')
                else
                  ...goals.previewGoals.map((g) => GoalCard(goal: g)),

                const SizedBox(height: 28),

                // Upcoming Bills
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Upcoming Bills',
                        style: TextStyle(fontFamily: 'Poppins', fontSize: 16,
                            fontWeight: FontWeight.w700, color: colors.textDark)),
                    GestureDetector(
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const BillsScreen())),
                      child: const Text('See All',
                          style: TextStyle(fontFamily: 'Poppins', fontSize: 13,
                              fontWeight: FontWeight.w600, color: AppTheme.primary)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (bills.upcomingPreview.isEmpty)
                  _buildEmptyState(context,
                      icon: Icons.receipt_long_outlined,
                      message: 'No upcoming bills.\nTap + to add one!')
                else
                  ...bills.upcomingPreview.map((b) => BillCard(
                        bill: b,
                        onMarkPaid: b.isPaid
                            ? null
                            : () => context.read<BillProvider>().markPaid(b.id),
                        onNextCycle: (b.isPaid && b.isRecurring)
                            ? () => context
                                .read<BillProvider>()
                                .advanceToNextCycle(b.id)
                            : null,
                      )),

                const SizedBox(height: 28),

                // Recent Transactions
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Recent Transactions',
                        style: TextStyle(fontFamily: 'Poppins', fontSize: 16,
                            fontWeight: FontWeight.w700, color: colors.textDark)),
                    GestureDetector(
                      onTap: () => _goToTab(context, 1),
                      child: const Text('See All',
                          style: TextStyle(fontFamily: 'Poppins', fontSize: 13,
                              fontWeight: FontWeight.w600, color: AppTheme.primary)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (transactions.isLoading)
                  ...List.generate(3, (_) => const LoadingCard())
                else if (transactions.recentTransactions.isEmpty)
                  _buildEmptyState(context,
                      icon: Icons.receipt_long_outlined,
                      message: 'No transactions yet.\nStart tracking!')
                else
                  ...transactions.recentTransactions.map((t) => TransactionCard(transaction: t)),

                const SizedBox(height: 28),

                // Recent Journals
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Recent Journal',
                        style: TextStyle(fontFamily: 'Poppins', fontSize: 16,
                            fontWeight: FontWeight.w700, color: colors.textDark)),
                    GestureDetector(
                      onTap: () => _goToTab(context, 3),
                      child: const Text('See All',
                          style: TextStyle(fontFamily: 'Poppins', fontSize: 13,
                              fontWeight: FontWeight.w600, color: AppTheme.primary)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (journals.recentJournals.isEmpty)
                  _buildEmptyState(context,
                      icon: Icons.book_outlined,
                      message: 'No journal entries yet.\nWrite your first!')
                else
                  ...journals.recentJournals.map((j) => JournalCard(journal: j)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileAvatar(String imagePath) {
    if (StorageService.isLocalPath(imagePath)) {
      final file = File(imagePath);
      if (file.existsSync()) {
        return Image.file(file, fit: BoxFit.cover, width: 46, height: 46);
      }
    } else if (imagePath.startsWith('http')) {
      return Image.network(imagePath, fit: BoxFit.cover, width: 46, height: 46,
          errorBuilder: (_, url, e) => const Icon(Icons.person_rounded, color: AppTheme.primary));
    }
    return Container(
      color: AppTheme.primary.withValues(alpha: 0.1),
      child: const Icon(Icons.person_rounded, color: AppTheme.primary),
    );
  }

  Widget _buildEmptyState(BuildContext context,
      {required IconData icon, required String message}) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Icon(icon, size: 40, color: colors.textLight),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: colors.textLight,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
