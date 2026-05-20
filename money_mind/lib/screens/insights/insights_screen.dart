import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/ai_summary_engine.dart';
import '../../providers/auth_provider.dart';
import '../../providers/goal_provider.dart';
import '../../providers/journal_provider.dart';
import '../../providers/transaction_provider.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  bool _isLoading = false;
  String _fullSummary = '';
  List<Map<String, String>> _quickInsights = [];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _generateInsights();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _generateInsights() async {
    setState(() => _isLoading = true);

    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;

    final transactions = await context
        .read<TransactionProvider>()
        .fetchAllTransactions(uid);

    final goals = context.read<GoalProvider>().goals;
    final journals = context.read<JournalProvider>().journals;

    final summary = AiSummaryEngine.generateFullSummary(
      journals: journals,
      transactions: transactions,
      goals: goals,
    );

    final quickInsights = AiSummaryEngine.generateQuickInsights(
      transactions: transactions,
      goals: goals,
      journals: journals,
    );

    if (mounted) {
      setState(() {
        _fullSummary = summary;
        _quickInsights = quickInsights;
        _isLoading = false;
      });
      _animController.forward();
    }
  }

  Color _insightColor(String colorKey) {
    switch (colorKey) {
      case 'success':
        return AppTheme.success;
      case 'error':
        return AppTheme.error;
      case 'warning':
        return AppTheme.warning;
      default:
        return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: colors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'My Insights',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            fontSize: 18,
            color: colors.textDark,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppTheme.primary,
            ),
            onPressed: () {
              _animController.reset();
              _generateInsights();
            },
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: AppTheme.primary),
                  const SizedBox(height: 16),
                  Text(
                    'Analyzing your data... 🧠',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      color: colors.textMedium,
                    ),
                  ),
                ],
              ),
            )
          : FadeTransition(
              opacity: _fadeAnim,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                children: [

                  // ── AI Brain Header ────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          AppTheme.primaryDark,
                          AppTheme.primary,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                '🧠',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 22),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'MoneyMind Insights',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  'Personalized analysis just for you',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 12,
                                    color: Colors.white.withValues(alpha: 0.8),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _fullSummary,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            color: Colors.white,
                            height: 1.7,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Quick Insight Cards ────────────────────────────
                  if (_quickInsights.isNotEmpty) ...[
                    Text(
                      'Quick Stats',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: colors.textDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 1.5,
                      children: _quickInsights.map((insight) {
                        final color =
                            _insightColor(insight['color'] ?? 'primary');
                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: color.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                insight['icon'] ?? '',
                                style: const TextStyle(fontSize: 24),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    insight['title'] ?? '',
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: color,
                                    ),
                                  ),
                                  Text(
                                    insight['body'] ?? '',
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 11,
                                      color: colors.textMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // ── Tips Section ───────────────────────────────────
                  Text(
                    'Financial Tips',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: colors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._buildTips(colors),
                ],
              ),
            ),
    );
  }

  List<Widget> _buildTips(AppColors colors) {
    final tips = [
      {
        'icon': '💡',
        'tip': 'Save at least 20% of your income each month '
            'using the 50/30/20 rule.',
      },
      {
        'icon': '📅',
        'tip': 'Review your budget every Sunday to stay '
            'on track for the week ahead.',
      },
      {
        'icon': '🎯',
        'tip': 'Break large goals into monthly milestones '
            'to make progress feel achievable.',
      },
      {
        'icon': '📝',
        'tip': 'Daily journaling improves self-awareness '
            'and leads to better financial decisions.',
      },
      {
        'icon': '🚫',
        'tip': 'Avoid impulse spending by waiting 24 hours '
            'before any non-essential purchase.',
      },
    ];

    return tips.map((tip) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tip['icon']!,
              style: const TextStyle(fontSize: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                tip['tip']!,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: colors.textDark,
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }
}
