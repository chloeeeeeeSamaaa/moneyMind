import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/currency_provider.dart';
import '../../providers/goal_provider.dart';
import '../../widgets/cards/goal_card.dart';
import '../../widgets/common/loading_widget.dart';
import 'add_goal_screen.dart';
import 'goal_detail_screen.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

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

  Future<void> _deleteGoal(String id) async {
    final colors = context.colors;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Goal',
            style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
        content: const Text('Are you sure you want to delete this goal?',
            style: TextStyle(fontFamily: 'Poppins')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel',
                style: TextStyle(fontFamily: 'Poppins', color: colors.textMedium)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete',
                style: TextStyle(fontFamily: 'Poppins', color: AppTheme.error,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await context.read<GoalProvider>().deleteGoal(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    context.watch<CurrencyProvider>();
    final goals = context.watch<GoalProvider>();

    return Scaffold(
      backgroundColor: colors.background,
      body: NestedScrollView(
        headerSliverBuilder: (_, _) => [
          SliverAppBar(
            pinned: true,
            backgroundColor: colors.background,
            elevation: 0,
            title: Text('My Goals',
                style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700,
                    fontSize: 20, color: colors.textDark)),
            actions: [
              IconButton(
                icon: const Icon(Icons.add_circle_rounded, color: AppTheme.primary, size: 28),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddGoalScreen()),
                ),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(136),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Row(
                      children: [
                        Expanded(child: _statTile(label: 'Total Goals',
                            value: '${goals.goals.length}', icon: Icons.flag_rounded,
                            color: AppTheme.primary)),
                        const SizedBox(width: 10),
                        Expanded(child: _statTile(label: 'Completed',
                            value: '${goals.completedGoals.length}', icon: Icons.check_circle_rounded,
                            color: AppTheme.success)),
                        const SizedBox(width: 10),
                        Expanded(child: _statTile(label: 'Total Saved',
                            value: CurrencyFormatter.formatCompact(goals.totalSaved),
                            icon: Icons.savings_rounded, color: AppTheme.warning)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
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
                        labelStyle: const TextStyle(fontFamily: 'Poppins',
                            fontSize: 13, fontWeight: FontWeight.w600),
                        unselectedLabelStyle: const TextStyle(
                            fontFamily: 'Poppins', fontSize: 13),
                        tabs: [
                          Tab(text: 'Active (${goals.activeGoals.length})'),
                          Tab(text: 'Done (${goals.completedGoals.length})'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        body: goals.isLoading
            ? const LottieLoader()
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildGoalList(
                      goals: goals.activeGoals,
                      emptyMessage: 'No active goals yet.',
                      emptySubMessage: 'Tap + to create one!'),
                  _buildGoalList(
                      goals: goals.completedGoals,
                      emptyMessage: 'No completed goals yet.',
                      emptySubMessage: 'Keep saving! 💪'),
                ],
              ),
      ),
    );
  }

  Widget _buildGoalList({required List goals, required String emptyMessage,
      required String emptySubMessage}) {
    if (goals.isEmpty) {
      return LottieEmptyState(message: emptyMessage, subMessage: emptySubMessage);
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
      itemCount: goals.length,
      itemBuilder: (_, i) {
        final goal = goals[i];
        return Dismissible(
          key: Key(goal.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppTheme.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.delete_rounded, color: AppTheme.error, size: 28),
          ),
          confirmDismiss: (_) async {
            await _deleteGoal(goal.id);
            return false;
          },
          child: GoalCard(
            goal: goal,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => GoalDetailScreen(goalId: goal.id),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _statTile({required String label, required String value,
      required IconData icon, required Color color}) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 5),
          Text(value,
              style: TextStyle(fontFamily: 'Poppins', fontSize: 14,
                  fontWeight: FontWeight.w700, color: color),
              overflow: TextOverflow.ellipsis),
          Text(label,
              style: TextStyle(fontFamily: 'Poppins', fontSize: 10, color: colors.textMedium),
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
