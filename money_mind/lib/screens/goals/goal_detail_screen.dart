import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/goal_model.dart';
import '../../providers/currency_provider.dart';
import '../../providers/goal_provider.dart';
import '../../services/storage_service.dart';
import '../../widgets/common/full_screen_image_viewer.dart';
import '../../widgets/common/loading_widget.dart';
import 'add_goal_screen.dart';

class GoalDetailScreen extends StatelessWidget {
  final String goalId;

  const GoalDetailScreen({super.key, required this.goalId});

  @override
  Widget build(BuildContext context) {
    final goal = context.watch<GoalProvider>().goals.cast<GoalModel?>().firstWhere(
          (g) => g!.id == goalId,
          orElse: () => null,
        );

    if (goal == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Goal not found.')),
      );
    }

    return _GoalDetailView(goal: goal);
  }
}

class _GoalDetailView extends StatelessWidget {
  final GoalModel goal;
  const _GoalDetailView({required this.goal});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    context.watch<CurrencyProvider>();

    return Scaffold(
      backgroundColor: colors.background,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(context, colors),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStatusChip(colors),
                  const SizedBox(height: 12),
                  Text(
                    goal.title,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: colors.textDark,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildStatsRow(colors),
                  const SizedBox(height: 24),
                  _buildProgressSection(colors),
                  const SizedBox(height: 24),
                  _buildDeadlineCard(colors),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: goal.isCompleted ? null : _buildBottomBar(context, colors),
    );
  }

  Widget _buildSliverAppBar(BuildContext context, AppColors colors) {
    return SliverAppBar(
      expandedHeight: 240,
      pinned: true,
      backgroundColor: colors.background,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.35),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 18),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.edit_rounded, color: Colors.white, size: 18),
          ),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AddGoalScreen(existingGoal: goal)),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: _buildHeroImage(context),
      ),
    );
  }

  Widget _buildHeroImage(BuildContext context) {
    ImageProvider? image;
    final path = goal.goalImage;

    if (path.isNotEmpty) {
      if (StorageService.isLocalPath(path)) {
        final file = File(path);
        if (file.existsSync()) image = FileImage(file);
      } else {
        image = NetworkImage(path);
      }
    }

    final content = Container(
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.12),
        image: image != null
            ? DecorationImage(image: image, fit: BoxFit.cover)
            : null,
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.black.withValues(alpha: 0.4),
            ],
          ),
        ),
        child: image == null
            ? Center(
                child: Icon(
                  Icons.flag_rounded,
                  size: 72,
                  color: AppTheme.primary.withValues(alpha: 0.4),
                ),
              )
            : Align(
                alignment: Alignment.bottomRight,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.zoom_in_rounded, color: Colors.white, size: 14),
                        SizedBox(width: 4),
                        Text('Tap to view',
                            style: TextStyle(fontFamily: 'Poppins',
                                fontSize: 11, color: Colors.white)),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );

    if (image == null) return content;
    return GestureDetector(
      onTap: () => FullScreenImageViewer.show(context, image!),
      child: content,
    );
  }

  Widget _buildStatusChip(AppColors colors) {
    if (goal.isCompleted) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: AppTheme.success.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          '✅ Goal Completed!',
          style: TextStyle(fontFamily: 'Poppins', fontSize: 12,
              fontWeight: FontWeight.w600, color: AppTheme.success),
        ),
      );
    }
    if (goal.isOverdue) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: AppTheme.error.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          '⚠️ Overdue',
          style: TextStyle(fontFamily: 'Poppins', fontSize: 12,
              fontWeight: FontWeight.w600, color: AppTheme.error),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '${goal.daysRemaining} days remaining',
        style: const TextStyle(fontFamily: 'Poppins', fontSize: 12,
            fontWeight: FontWeight.w600, color: AppTheme.primary),
      ),
    );
  }

  Widget _buildStatsRow(AppColors colors) {
    return Row(
      children: [
        Expanded(child: _statCard(
          colors,
          label: 'Saved',
          value: CurrencyFormatter.format(goal.savedAmount),
          icon: Icons.savings_rounded,
          color: AppTheme.success,
        )),
        const SizedBox(width: 12),
        Expanded(child: _statCard(
          colors,
          label: 'Remaining',
          value: CurrencyFormatter.format(goal.remainingAmount),
          icon: Icons.track_changes_rounded,
          color: AppTheme.warning,
        )),
        const SizedBox(width: 12),
        Expanded(child: _statCard(
          colors,
          label: 'Target',
          value: CurrencyFormatter.format(goal.targetAmount),
          icon: Icons.flag_rounded,
          color: AppTheme.primary,
        )),
      ],
    );
  }

  Widget _statCard(AppColors colors, {
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(fontFamily: 'Poppins', fontSize: 13,
                  fontWeight: FontWeight.w700, color: color),
              overflow: TextOverflow.ellipsis),
          Text(label,
              style: TextStyle(fontFamily: 'Poppins', fontSize: 10,
                  color: colors.textMedium)),
        ],
      ),
    );
  }

  Widget _buildProgressSection(AppColors colors) {
    final progressColor = goal.isCompleted ? AppTheme.success : AppTheme.primary;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: colors.cardShadow, blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Progress',
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 14,
                      fontWeight: FontWeight.w600, color: colors.textDark)),
              Text(goal.progressPercent,
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 18,
                      fontWeight: FontWeight.w700, color: progressColor)),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: goal.progress,
              backgroundColor: progressColor.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              minHeight: 14,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(CurrencyFormatter.format(goal.savedAmount),
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 12,
                      fontWeight: FontWeight.w500, color: colors.textMedium)),
              Text(CurrencyFormatter.format(goal.targetAmount),
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 12,
                      fontWeight: FontWeight.w500, color: colors.textMedium)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDeadlineCard(AppColors colors) {
    final deadlineColor = goal.isOverdue ? AppTheme.error : colors.textMedium;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: colors.cardShadow, blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: deadlineColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.calendar_month_rounded, color: deadlineColor, size: 20),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Deadline',
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 12,
                      color: colors.textLight)),
              Text(DateFormatter.formatFull(goal.deadline),
                  style: TextStyle(fontFamily: 'Poppins', fontSize: 14,
                      fontWeight: FontWeight.w600, color: deadlineColor)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, AppColors colors) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: const Text('Add Savings',
                style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600,
                    color: Colors.white, fontSize: 15)),
            onPressed: () => _showAddSavingsSheet(context, colors),
          ),
        ),
      ),
    );
  }

  Future<void> _showAddSavingsSheet(BuildContext ctx, AppColors colors) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final c = sheetCtx.colors;
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(28),
                topRight: Radius.circular(28),
              ),
            ),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40, height: 4,
                        decoration: BoxDecoration(
                          color: c.divider,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Add Savings to "${goal.title}"',
                      style: TextStyle(fontFamily: 'Poppins', fontSize: 16,
                          fontWeight: FontWeight.w700, color: c.textDark),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Current: ${CurrencyFormatter.format(goal.savedAmount)} / ${CurrencyFormatter.format(goal.targetAmount)}',
                      style: TextStyle(fontFamily: 'Poppins', fontSize: 13, color: c.textMedium),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: controller,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      autofocus: true,
                      style: TextStyle(fontFamily: 'Poppins', fontSize: 24,
                          fontWeight: FontWeight.w700, color: c.textDark),
                      decoration: InputDecoration(
                        hintText: '0.00',
                        labelText: 'Amount to Add (₱)',
                        prefixIcon: const Icon(Icons.add_rounded, color: AppTheme.primary),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: c.divider),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppTheme.primary, width: 2),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Enter amount';
                        final amount = double.tryParse(v);
                        if (amount == null || amount <= 0) return 'Enter a valid amount';
                        final newTotal = goal.savedAmount + amount;
                        if (newTotal > goal.targetAmount) {
                          return 'Exceeds target by ${CurrencyFormatter.format(newTotal - goal.targetAmount)}';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          final amount = double.parse(controller.text);
                          final newSaved = goal.savedAmount + amount;
                          Navigator.pop(sheetCtx);

                          final success = await ctx.read<GoalProvider>().updateGoalSavings(
                            goalId: goal.id,
                            newSavedAmount: newSaved,
                          );

                          if (success && ctx.mounted) {
                            final isNowComplete = newSaved >= goal.targetAmount;
                            await showSuccessDialog(
                              ctx,
                              message: isNowComplete ? 'Goal Completed! 🎉' : 'Savings Added! 💰',
                              subMessage: isNowComplete
                                  ? 'You reached your target!'
                                  : '${CurrencyFormatter.format(newSaved)} saved so far',
                            );
                          }
                        },
                        child: const Text('Add Savings 💰',
                            style: TextStyle(fontFamily: 'Poppins',
                                fontWeight: FontWeight.w600,
                                color: Colors.white, fontSize: 15)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
