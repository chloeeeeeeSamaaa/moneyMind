import 'dart:async';
import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/currency_provider.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/transaction_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/goal_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../models/goal_model.dart';
import '../../services/storage_service.dart';
import '../../widgets/common/full_screen_image_viewer.dart';
import '../goals/goal_detail_screen.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<TransactionModel> _allTransactions = [];
  bool _isLoading = false;

  String? _selectedMonthKey;

  StreamSubscription? _txSub;
  StreamSubscription? _goalSub;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const List<Color> _pieColors = [
    Color(0xFF6C5CE7),
    Color(0xFF00B894),
    Color(0xFFFF7675),
    Color(0xFFFDAB01),
    Color(0xFF74B9FF),
    Color(0xFFFD79A8),
    Color(0xFF00CEC9),
    Color(0xFFE17055),
    Color(0xFFA29BFE),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadAll();
    _subscribeToUpdates();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _txSub?.cancel();
    _goalSub?.cancel();
    final txProvider = context.read<TransactionProvider>();
    final goalProvider = context.read<GoalProvider>();
    txProvider.removeListener(_onTransactionUpdate);
    goalProvider.removeListener(_onGoalUpdate);
    super.dispose();
  }

  void _subscribeToUpdates() {
    context.read<TransactionProvider>().addListener(_onTransactionUpdate);
    context.read<GoalProvider>().addListener(_onGoalUpdate);
  }

  void _onTransactionUpdate() {
    if (!mounted) return;
    _loadAll();
  }

  void _onGoalUpdate() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _loadAll() async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;
    if (_isLoading) return;
    setState(() => _isLoading = true);

    // Fetch transactions + goals in parallel
    final txFuture = context.read<TransactionProvider>().fetchAllTransactions(uid);
    final goalProvider = context.read<GoalProvider>();
    if (goalProvider.goals.isEmpty) {
      goalProvider.fetchGoals(uid);
    }

    final txs = await txFuture;
    if (!mounted) return;
    setState(() {
      _allTransactions = txs;
      _isLoading = false;
    });
  }

  // ── Filtered transactions ─────────────────────────────────────────────────

  List<TransactionModel> get _filtered {
    if (_selectedMonthKey == null) return _allTransactions;
    return _allTransactions.where((t) {
      final key =
          '${t.createdAt.year}-${t.createdAt.month.toString().padLeft(2, '0')}';
      return key == _selectedMonthKey;
    }).toList();
  }

  List<String> get _availableMonthKeys {
    final keys = _allTransactions.map((t) {
      return '${t.createdAt.year}-${t.createdAt.month.toString().padLeft(2, '0')}';
    }).toSet().toList();
    keys.sort((a, b) => b.compareTo(a));
    return keys;
  }

  Map<String, Map<String, double>> get _monthlySummary {
    final Map<String, Map<String, double>> summary = {};
    for (final t in _filtered) {
      final key =
          '${t.createdAt.year}-${t.createdAt.month.toString().padLeft(2, '0')}';
      summary[key] ??= {'income': 0, 'expense': 0};
      if (t.isIncome) {
        summary[key]!['income'] = (summary[key]!['income'] ?? 0) + t.amount;
      } else {
        summary[key]!['expense'] = (summary[key]!['expense'] ?? 0) + t.amount;
      }
    }
    return Map.fromEntries(
      summary.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    );
  }

  List<FlSpot> get _savingsSpots {
    final summary = _monthlySummary;
    final keys = summary.keys.toList();
    double cumulative = 0;
    return List.generate(keys.length, (i) {
      final data = summary[keys[i]]!;
      cumulative += (data['income'] ?? 0) - (data['expense'] ?? 0);
      return FlSpot(i.toDouble(), cumulative);
    });
  }

  Map<String, double> get _expenseByCategory {
    final map = <String, double>{};
    for (final t in _filtered.where((t) => t.isExpense)) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    return map;
  }

  String _monthLabel(String key) {
    final parts = key.split('-');
    final month = int.tryParse(parts[1]) ?? 1;
    return '${_months[month - 1]} ${parts[0]}';
  }

  String _monthShort(String key) {
    final parts = key.split('-');
    final month = int.tryParse(parts[1]) ?? 1;
    return _months[month - 1];
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    context.watch<CurrencyProvider>();

    return Scaffold(
      backgroundColor: colors.background,
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverAppBar(
            pinned: true,
            backgroundColor: colors.background,
            elevation: 0,
            title: Text(
              'Analytics',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
                fontSize: 20,
                color: colors.textDark,
              ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(108),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: _buildTabBar(colors),
                  ),
                  _buildMonthFilter(colors),
                ],
              ),
            ),
          ),
        ],
        body: _isLoading && _allTransactions.isEmpty
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.primary),
              )
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildOverviewTab(colors),
                  _buildSavingsTab(colors),
                  _buildExpensesTab(colors),
                  _buildGoalsTab(colors),
                ],
              ),
      ),
    );
  }

  // ── Month Filter Chips ────────────────────────────────────────────────────

  Widget _buildMonthFilter(AppColors colors) {
    final keys = _availableMonthKeys;
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        itemCount: keys.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final isAll = i == 0;
          final key = isAll ? null : keys[i - 1];
          final isSelected = _selectedMonthKey == key;
          final label = isAll ? 'All' : _monthLabel(keys[i - 1]);

          return GestureDetector(
            onTap: () => setState(() => _selectedMonthKey = key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primary
                    : AppTheme.primary.withOpacity(0.07),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.primary
                      : AppTheme.primary.withOpacity(0.2),
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : colors.textMedium,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Tab Bar ───────────────────────────────────────────────────────────────

  Widget _buildTabBar(AppColors colors) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: AppTheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: false,
        indicator: BoxDecoration(
          color: AppTheme.primary,
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.white,
        unselectedLabelColor: colors.textMedium,
        labelPadding: EdgeInsets.zero,
        labelStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
        ),
        tabs: const [
          Tab(text: 'Overview'),
          Tab(text: 'Savings'),
          Tab(text: 'Expenses'),
          Tab(text: 'Goals'),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // TAB 1 — OVERVIEW
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildOverviewTab(AppColors colors) {
    final summary = _monthlySummary;
    if (summary.isEmpty) return _buildEmptyState(colors);

    final keys = summary.keys.toList();
    final allValues = summary.values
        .expand((e) => [e['income'] ?? 0, e['expense'] ?? 0])
        .toList();
    final maxY = allValues.isEmpty
        ? 100.0
        : allValues.reduce((a, b) => a > b ? a : b) * 1.3;

    final totalIncome = _filtered
        .where((t) => t.isIncome)
        .fold(0.0, (s, t) => s + t.amount);
    final totalExpense = _filtered
        .where((t) => t.isExpense)
        .fold(0.0, (s, t) => s + t.amount);
    final netSavings = totalIncome - totalExpense;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      children: [
        if (_selectedMonthKey != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                const Icon(Icons.filter_list_rounded,
                    size: 14, color: AppTheme.primary),
                const SizedBox(width: 6),
                Text(
                  'Showing: ${_monthLabel(_selectedMonthKey!)}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => setState(() => _selectedMonthKey = null),
                  child: const Text(
                    'Clear',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: AppTheme.error,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Row(
          children: [
            Expanded(
              child: _summaryCard(
                colors: colors,
                label: 'Total Income',
                amount: totalIncome,
                color: AppTheme.success,
                icon: Icons.arrow_downward_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _summaryCard(
                colors: colors,
                label: 'Total Expense',
                amount: totalExpense,
                color: AppTheme.error,
                icon: Icons.arrow_upward_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _summaryCard(
          colors: colors,
          label: _selectedMonthKey == null
              ? 'Net Savings (All Time)'
              : 'Net Savings (${_monthLabel(_selectedMonthKey!)})',
          amount: netSavings,
          color: AppTheme.primary,
          icon: Icons.savings_rounded,
          fullWidth: true,
        ),
        const SizedBox(height: 28),
        _chartCard(
          colors: colors,
          title: 'Income vs Expense',
          subtitle: 'Monthly comparison',
          child: Column(
            children: [
              SizedBox(
                height: 220,
                child: BarChart(
                  BarChartData(
                    maxY: maxY == 0 ? 100 : maxY,
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) =>
                            colors.textDark.withValues(alpha: 0.9),
                        getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                            BarTooltipItem(
                          CurrencyFormatter.formatCompact(rod.toY),
                          const TextStyle(
                            fontFamily: 'Poppins',
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 52,
                          getTitlesWidget: (val, meta) => Text(
                            CurrencyFormatter.formatCompact(val),
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 9,
                              color: colors.textLight,
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (val, meta) {
                            final i = val.toInt();
                            if (i < 0 || i >= keys.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                _monthShort(keys[i]),
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 10,
                                  color: colors.textLight,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    gridData: FlGridData(
                      show: true,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: colors.divider,
                        strokeWidth: 1,
                      ),
                      drawVerticalLine: false,
                    ),
                    borderData: FlBorderData(show: false),
                    barGroups: List.generate(keys.length, (i) {
                      final data = summary[keys[i]]!;
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: data['income'] ?? 0,
                            color: AppTheme.success,
                            width: 10,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                          ),
                          BarChartRodData(
                            toY: data['expense'] ?? 0,
                            color: AppTheme.error,
                            width: 10,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _legendDot(colors, AppTheme.success, 'Income'),
                  const SizedBox(width: 20),
                  _legendDot(colors, AppTheme.error, 'Expense'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // TAB 2 — SAVINGS
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildSavingsTab(AppColors colors) {
    final spots = _savingsSpots;
    final summary = _monthlySummary;
    final keys = summary.keys.toList();

    if (spots.isEmpty) return _buildEmptyState(colors);

    final yValues = spots.map((s) => s.y).toList();
    final rawMax = yValues.reduce((a, b) => a > b ? a : b);
    final rawMin = yValues.reduce((a, b) => a < b ? a : b);
    final maxY = rawMax >= 0 ? rawMax * 1.3 : rawMax * 0.7;
    final minY = rawMin < 0 ? rawMin * 1.3 : 0.0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.primaryDark, AppTheme.primary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withOpacity(0.3),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Current Net Savings',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                CurrencyFormatter.format(spots.last.y),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Across ${spots.length} month${spots.length > 1 ? 's' : ''}',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.7),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _chartCard(
          colors: colors,
          title: 'Savings Growth',
          subtitle: 'Cumulative net savings over time',
          child: SizedBox(
            height: 240,
            child: spots.length == 1
                ? Center(
                    child: Text(
                      'Add more months of data\nto see your growth trend!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        color: colors.textLight,
                        height: 1.6,
                      ),
                    ),
                  )
                : LineChart(
                    LineChartData(
                      minY: minY,
                      maxY: maxY == 0 ? 100 : maxY,
                      clipData: const FlClipData.all(),
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (_) =>
                              colors.textDark.withValues(alpha: 0.9),
                          getTooltipItems: (touchedSpots) => touchedSpots
                              .map((s) => LineTooltipItem(
                                    CurrencyFormatter.formatCompact(s.y),
                                    const TextStyle(
                                      fontFamily: 'Poppins',
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ))
                              .toList(),
                        ),
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 52,
                            getTitlesWidget: (val, meta) => Text(
                              CurrencyFormatter.formatCompact(val),
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 9,
                                color: colors.textLight,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 1,
                            getTitlesWidget: (val, meta) {
                              final i = val.toInt();
                              if (i < 0 || i >= keys.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  _monthShort(keys[i]),
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 10,
                                    color: colors.textLight,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: colors.divider,
                          strokeWidth: 1,
                        ),
                        drawVerticalLine: false,
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          curveSmoothness: 0.3,
                          color: AppTheme.primary,
                          barWidth: 3,
                          isStrokeCapRound: true,
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (_, __, ___, ____) =>
                                FlDotCirclePainter(
                              radius: 5,
                              color: Colors.white,
                              strokeWidth: 2.5,
                              strokeColor: AppTheme.primary,
                            ),
                          ),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              colors: [
                                AppTheme.primary.withOpacity(0.2),
                                AppTheme.primary.withOpacity(0.0),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Monthly Breakdown',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: colors.textDark,
          ),
        ),
        const SizedBox(height: 12),
        ...keys.reversed.map((key) {
          final data = summary[key]!;
          final net = (data['income'] ?? 0) - (data['expense'] ?? 0);
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: colors.cardShadow,
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _monthLabel(key),
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.textDark,
                    ),
                  ),
                ),
                Text(
                  CurrencyFormatter.format(net),
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: net >= 0 ? AppTheme.success : AppTheme.error,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // TAB 3 — EXPENSES
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildExpensesTab(AppColors colors) {
    final categoryMap = _expenseByCategory;
    if (categoryMap.isEmpty) return _buildEmptyState(colors);

    final total = categoryMap.values.fold(0.0, (sum, v) => sum + v);
    final entries = categoryMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      children: [
        _chartCard(
          colors: colors,
          title: 'Expense Breakdown',
          subtitle: _selectedMonthKey == null
              ? 'By category — all time'
              : 'By category — ${_monthLabel(_selectedMonthKey!)}',
          child: SizedBox(
            height: 220,
            child: PieChart(
              PieChartData(
                sectionsSpace: 3,
                centerSpaceRadius: 50,
                sections: List.generate(entries.length, (i) {
                  final pct = (entries[i].value / total) * 100;
                  return PieChartSectionData(
                    color: _pieColors[i % _pieColors.length],
                    value: entries[i].value,
                    title: '${pct.toStringAsFixed(0)}%',
                    radius: 60,
                    titleStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        ...List.generate(entries.length, (i) {
          final entry = entries[i];
          final pct = (entry.value / total) * 100;
          final color = _pieColors[i % _pieColors.length];

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: colors.cardShadow,
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    entry.key,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: colors.textDark,
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      CurrencyFormatter.format(entry.value),
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                    Text(
                      '${pct.toStringAsFixed(1)}%',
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
        }),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // TAB 4 — GOALS
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildGoalsTab(AppColors colors) {
    final goalProvider = context.watch<GoalProvider>();
    final goals = goalProvider.goals;

    if (goalProvider.isLoading && goals.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    if (goals.isEmpty) return _buildEmptyState(colors);

    final totalTarget = goals.fold(0.0, (s, g) => s + g.targetAmount);
    final totalSaved = goals.fold(0.0, (s, g) => s + g.savedAmount);
    final overallProgress =
        totalTarget > 0 ? (totalSaved / totalTarget).clamp(0.0, 1.0) : 0.0;
    final completed = goals.where((g) => g.isCompleted).length;
    final active = goals.where((g) => !g.isCompleted).length;
    final overdue = goals.where((g) => g.isOverdue).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.primaryDark, AppTheme.primary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withOpacity(0.3),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Overall Goal Progress',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${(overallProgress * 100).toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: overallProgress,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(Colors.white),
                  minHeight: 10,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Saved: ${CurrencyFormatter.format(totalSaved)}',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                  Text(
                    'Target: ${CurrencyFormatter.format(totalTarget)}',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _statCard(
                colors: colors,
                label: 'Active',
                value: '$active',
                icon: Icons.flag_rounded,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                colors: colors,
                label: 'Completed',
                value: '$completed',
                icon: Icons.check_circle_rounded,
                color: AppTheme.success,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                colors: colors,
                label: 'Overdue',
                value: '$overdue',
                icon: Icons.warning_rounded,
                color: overdue > 0 ? AppTheme.error : colors.textLight,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'All Goals',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: colors.textDark,
          ),
        ),
        const SizedBox(height: 12),
        ...goals.map((goal) => _buildAnalyticsGoalCard(goal, colors)),
      ],
    );
  }

  // ── Analytics Goal Card ───────────────────────────────────────────────────

  Widget _buildAnalyticsGoalCard(GoalModel goal, AppColors colors) {
    final hasImage = goal.goalImage.isNotEmpty;
    final statusColor = goal.isCompleted
        ? AppTheme.success
        : goal.isOverdue
            ? AppTheme.error
            : AppTheme.primary;

    ImageProvider? imageProvider;
    if (hasImage) {
      if (StorageService.isLocalPath(goal.goalImage)) {
        final file = File(goal.goalImage);
        if (file.existsSync()) imageProvider = FileImage(file);
      } else {
        imageProvider = NetworkImage(goal.goalImage);
      }
    }

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => GoalDetailScreen(goalId: goal.id)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: colors.cardShadow, blurRadius: 8, offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner image
            if (hasImage)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: Stack(
                  children: [
                    GestureDetector(
                      onTap: imageProvider != null
                          ? () => FullScreenImageViewer.show(context, imageProvider!)
                          : null,
                      child: SizedBox(
                        height: 100,
                        width: double.infinity,
                        child: _buildGoalImage(goal.goalImage),
                      ),
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Colors.black.withValues(alpha: 0.32)],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: _analyticsStatusBadge(goal, statusColor),
                    ),
                  ],
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          goal.title,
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
                      if (!hasImage) _analyticsStatusBadge(goal, statusColor),
                      const SizedBox(width: 6),
                      Icon(Icons.chevron_right_rounded, color: colors.textLight, size: 18),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: goal.progress,
                      backgroundColor: statusColor.withValues(alpha: 0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                      minHeight: 7,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            CurrencyFormatter.format(goal.savedAmount),
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: goal.isCompleted ? AppTheme.success : colors.textDark,
                            ),
                          ),
                          Text(
                            'of ${CurrencyFormatter.format(goal.targetAmount)}',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 11,
                              color: colors.textLight,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Due date',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 11,
                              color: colors.textLight,
                            ),
                          ),
                          Text(
                            DateFormatter.formatShort(goal.deadline),
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: goal.isOverdue ? AppTheme.error : colors.textMedium,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _analyticsStatusBadge(GoalModel goal, Color statusColor) {
    final label = goal.isCompleted ? '✅ Done' : goal.isOverdue ? '⏰ Overdue' : goal.progressPercent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: statusColor,
        ),
      ),
    );
  }

  Widget _buildGoalImage(String imagePath) {
    if (StorageService.isLocalPath(imagePath)) {
      final file = File(imagePath);
      if (file.existsSync()) {
        return Image.file(file, fit: BoxFit.cover, width: double.infinity, height: 100);
      }
      return _goalImagePlaceholder();
    }
    return Image.network(
      imagePath,
      fit: BoxFit.cover,
      width: double.infinity,
      height: 100,
      errorBuilder: (_, __, _) => _goalImagePlaceholder(),
    );
  }

  Widget _goalImagePlaceholder() => Container(
        color: AppTheme.primary.withValues(alpha: 0.08),
        child: const Center(
          child: Icon(Icons.flag_rounded, color: AppTheme.primary, size: 32),
        ),
      );

  // ── Shared Helpers ────────────────────────────────────────────────────────

  Widget _chartCard({
    required AppColors colors,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colors.cardShadow,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: colors.textDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: colors.textLight,
            ),
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }

  Widget _summaryCard({
    required AppColors colors,
    required String label,
    required double amount,
    required Color color,
    required IconData icon,
    bool fullWidth = false,
  }) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: colors.textMedium,
                  ),
                ),
                Text(
                  CurrencyFormatter.format(amount),
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required AppColors colors,
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: colors.textMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(AppColors colors, Color color, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            color: colors.textMedium,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(AppColors colors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.bar_chart_rounded,
            size: 64,
            color: colors.textLight.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'No data yet.\nAdd transactions to see analytics!',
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
