import '../../../models/journal_model.dart';
import '../../../models/transaction_model.dart';
import '../../../models/goal_model.dart';

class AiSummaryEngine {
  AiSummaryEngine._();

  // ══════════════════════════════════════════════════════════════════════════
  // MASTER SUMMARY — combines all insights
  // ══════════════════════════════════════════════════════════════════════════

  static String generateFullSummary({
    required List<JournalModel> journals,
    required List<TransactionModel> transactions,
    required List<GoalModel> goals,
  }) {
    final parts = <String>[];

    final moodInsight = _analyzeMood(journals);
    final financeInsight = _analyzeFinance(transactions);
    final goalInsight = _analyzeGoals(goals);
    final behaviorInsight = _analyzeBehavior(transactions, journals);

    if (moodInsight.isNotEmpty) parts.add(moodInsight);
    if (financeInsight.isNotEmpty) parts.add(financeInsight);
    if (goalInsight.isNotEmpty) parts.add(goalInsight);
    if (behaviorInsight.isNotEmpty) parts.add(behaviorInsight);

    if (parts.isEmpty) {
      return 'Start tracking your finances and journaling '
          'to receive personalized insights here. 💡';
    }

    return parts.join(' ');
  }

  // ══════════════════════════════════════════════════════════════════════════
  // MOOD ANALYSIS
  // ══════════════════════════════════════════════════════════════════════════

  static String _analyzeMood(List<JournalModel> journals) {
    if (journals.isEmpty) return '';

    // Count moods from recent 7 entries
    final recent = journals.take(7).toList();
    final moodCount = <String, int>{};
    for (final j in recent) {
      moodCount[j.moodLabel] = (moodCount[j.moodLabel] ?? 0) + 1;
    }

    final dominant = moodCount.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key
        .toLowerCase();

    // Positive moods
    if (['happy', 'calm'].contains(dominant)) {
      return 'You\'ve been feeling $dominant lately — '
          'that positive energy is a great foundation '
          'for smart financial decisions. 😊';
    }

    // Worry or concern
    if (['worried', 'frustrated'].contains(dominant)) {
      return 'Your journals suggest you\'ve been feeling '
          '$dominant recently. Consider reviewing your '
          'budget to ease financial stress. 💪';
    }

    // Sad
    if (dominant == 'sad') {
      return 'You\'ve had some tough days recently. '
          'Remember that small consistent savings '
          'build big results over time. Keep going! 🌱';
    }

    return 'Your mood has been neutral this week. '
        'Staying consistent with your goals is key. 🎯';
  }

  // ══════════════════════════════════════════════════════════════════════════
  // FINANCE ANALYSIS
  // ══════════════════════════════════════════════════════════════════════════

  static String _analyzeFinance(List<TransactionModel> transactions) {
    if (transactions.isEmpty) return '';

    final totalIncome = transactions
        .where((t) => t.isIncome)
        .fold(0.0, (s, t) => s + t.amount);

    final totalExpense = transactions
        .where((t) => t.isExpense)
        .fold(0.0, (s, t) => s + t.amount);

    if (totalIncome == 0) return '';

    final savingsRate =
        ((totalIncome - totalExpense) / totalIncome * 100);

    // Excellent savings
    if (savingsRate >= 50) {
      return 'Excellent! You\'re saving '
          '${savingsRate.toStringAsFixed(0)}% of your income '
          'this month — that\'s outstanding financial discipline! 🏆';
    }

    // Good savings
    if (savingsRate >= 20) {
      return 'You\'re saving ${savingsRate.toStringAsFixed(0)}% '
          'of your income this month. '
          'You\'re on the right track! Keep it up. ✅';
    }

    // Low savings
    if (savingsRate > 0) {
      return 'Your savings rate is ${savingsRate.toStringAsFixed(0)}% '
          'this month. Try reducing discretionary '
          'spending to boost your savings. 📉';
    }

    // Overspending
    return 'You\'ve spent more than you earned this month. '
        'Review your expenses and find areas to cut back. ⚠️';
  }

  // ══════════════════════════════════════════════════════════════════════════
  // GOAL ANALYSIS
  // ══════════════════════════════════════════════════════════════════════════

  static String _analyzeGoals(List<GoalModel> goals) {
    if (goals.isEmpty) return '';

    final active = goals.where((g) => !g.isCompleted).toList();
    final completed = goals.where((g) => g.isCompleted).toList();
    final overdue = active.where((g) => g.isOverdue).toList();
    final nearlyDone = active
        .where((g) => g.progress >= 0.8 && !g.isCompleted)
        .toList();

    // Completed goals
    if (completed.isNotEmpty && active.isEmpty) {
      return 'Amazing! You\'ve completed all your financial goals. '
          'Time to set new ones and keep the momentum! 🎉';
    }

    // Nearly done
    if (nearlyDone.isNotEmpty) {
      return 'You\'re almost there! '
          '"${nearlyDone.first.title}" is ${nearlyDone.first.progressPercent} '
          'complete. One final push! 🚀';
    }

    // Overdue goals
    if (overdue.isNotEmpty) {
      return '${overdue.length} goal${overdue.length > 1 ? 's are' : ' is'} '
          'past the deadline. Consider adjusting your '
          'timeline or increasing your savings. ⏰';
    }

    // Active goals with good progress
    if (active.isNotEmpty) {
      final avgProgress = active
              .map((g) => g.progress)
              .reduce((a, b) => a + b) /
          active.length;

      if (avgProgress >= 0.5) {
        return 'Your ${active.length} active goal${active.length > 1 ? 's are' : ' is'} '
            'averaging ${(avgProgress * 100).toStringAsFixed(0)}% progress. '
            'Keep saving consistently! 💰';
      }

      return 'You have ${active.length} active '
          'goal${active.length > 1 ? 's' : ''}. '
          'Try to allocate a fixed amount weekly '
          'to stay on track. 📅';
    }

    return '';
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BEHAVIOR PATTERN ANALYSIS
  // ══════════════════════════════════════════════════════════════════════════

  static String _analyzeBehavior(
    List<TransactionModel> transactions,
    List<JournalModel> journals,
  ) {
    if (transactions.isEmpty) return '';

    // Find top spending category
    final expenseMap = <String, double>{};
    for (final t in transactions.where((t) => t.isExpense)) {
      expenseMap[t.category] =
          (expenseMap[t.category] ?? 0) + t.amount;
    }

    if (expenseMap.isEmpty) return '';

    final topCategory = expenseMap.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;

    final topAmount = expenseMap[topCategory]!;
    final totalExpense = expenseMap.values.fold(0.0, (s, v) => s + v);
    final topPct = (topAmount / totalExpense * 100);

    // High concentration in one category
    if (topPct >= 50) {
      return 'Your top spending category is "$topCategory" '
          'at ${topPct.toStringAsFixed(0)}% of expenses. '
          'Consider if this aligns with your priorities. 🔍';
    }

    // Check if mood correlates with spending
    if (journals.isNotEmpty) {
      final negMoods = ['Worried', 'Sad', 'Frustrated'];
      final negJournals = journals
          .where((j) => negMoods.contains(j.moodLabel))
          .length;

      if (negJournals > journals.length ~/ 2 &&
          totalExpense > 0) {
        return 'Your spending tends to increase during '
            'stressful periods. Mindful spending can help '
            'you stay on budget even on tough days. 🧘';
      }
    }

    return '';
  }

  // ══════════════════════════════════════════════════════════════════════════
  // QUICK INSIGHT CARDS (short 1-liners for dashboard)
  // ══════════════════════════════════════════════════════════════════════════

  static List<Map<String, String>> generateQuickInsights({
    required List<TransactionModel> transactions,
    required List<GoalModel> goals,
    required List<JournalModel> journals,
  }) {
    final insights = <Map<String, String>>[];

    // Savings rate insight
    final income = transactions
        .where((t) => t.isIncome)
        .fold(0.0, (s, t) => s + t.amount);
    final expense = transactions
        .where((t) => t.isExpense)
        .fold(0.0, (s, t) => s + t.amount);

    if (income > 0) {
      final rate = ((income - expense) / income * 100);
      insights.add({
        'icon': rate >= 20 ? '🏆' : '📊',
        'title': 'Savings Rate',
        'body': '${rate.toStringAsFixed(0)}% this month',
        'color': rate >= 20 ? 'success' : 'warning',
      });
    }

    // Streak insight — consecutive days with journal
    final streak = _calculateJournalStreak(journals);
    if (streak > 0) {
      insights.add({
        'icon': '🔥',
        'title': 'Journal Streak',
        'body': '$streak day${streak > 1 ? 's' : ''} in a row',
        'color': 'primary',
      });
    }

    // Goals insight
    final nearDone = goals
        .where((g) => g.progress >= 0.8 && !g.isCompleted)
        .length;
    if (nearDone > 0) {
      insights.add({
        'icon': '🎯',
        'title': 'Almost There',
        'body':
            '$nearDone goal${nearDone > 1 ? 's' : ''} nearly complete',
        'color': 'success',
      });
    }

    // Overspending warning
    if (income > 0 && expense > income) {
      insights.add({
        'icon': '⚠️',
        'title': 'Over Budget',
        'body': 'Spending exceeds income',
        'color': 'error',
      });
    }

    return insights;
  }

  // ── Calculate consecutive journal days ───────────────────────────────────

  static int _calculateJournalStreak(List<JournalModel> journals) {
    if (journals.isEmpty) return 0;

    final today = DateTime.now();
    int streak = 0;
    DateTime checkDate = DateTime(today.year, today.month, today.day);

    final journalDates = journals
        .map((j) => DateTime(
              j.createdAt.year,
              j.createdAt.month,
              j.createdAt.day,
            ))
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));

    for (final date in journalDates) {
      if (date == checkDate ||
          date == checkDate.subtract(const Duration(days: 1))) {
        streak++;
        checkDate = date.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    return streak;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // JOURNAL CONTENT ANALYZER
  // ══════════════════════════════════════════════════════════════════════════

  static String analyzeJournalContent(String content) {
    final lower = content.toLowerCase();

    // Keyword groups
    final motivated = [
      'motivated', 'excited', 'productive', 'focused',
      'achieved', 'accomplished', 'proud', 'happy', 'grateful'
    ];
    final stressed = [
      'stressed', 'worried', 'anxious', 'overwhelmed',
      'difficult', 'hard', 'struggle', 'tired', 'exhausted'
    ];
    final financial = [
      'money', 'budget', 'spend', 'save', 'expensive',
      'broke', 'debt', 'invest', 'income', 'salary'
    ];
    final growth = [
      'learn', 'improve', 'better', 'goal', 'plan',
      'future', 'dream', 'progress', 'growth', 'develop'
    ];

    final motivatedCount =
        motivated.where((w) => lower.contains(w)).length;
    final stressedCount =
        stressed.where((w) => lower.contains(w)).length;
    final financialCount =
        financial.where((w) => lower.contains(w)).length;
    final growthCount = growth.where((w) => lower.contains(w)).length;

    // Build summary
    final parts = <String>[];

    if (motivatedCount >= 2) {
      parts.add('You sound motivated and energized');
    } else if (stressedCount >= 2) {
      parts.add('You seem to be under some stress');
    }

    if (financialCount >= 2) {
      parts.add('money matters are on your mind');
    }

    if (growthCount >= 2) {
      parts.add('you\'re focused on personal growth');
    }

    if (parts.isEmpty) return '';

    final summary = parts.join(', ');
    return '${summary[0].toUpperCase()}${summary.substring(1)}. '
        'Keep reflecting and stay intentional! ✨';
  }
}