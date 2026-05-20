import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../providers/auth_provider.dart';
import '../../providers/journal_provider.dart';
import '../../widgets/cards/journal_card.dart';
import '../../widgets/common/loading_widget.dart';
import 'add_journal_screen.dart';
import 'journal_detail_screen.dart';

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadInitial() async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;
    await context.read<JournalProvider>().fetchJournals(uid, refresh: true);
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore) return;
    final provider = context.read<JournalProvider>();
    if (!provider.hasMore) return;

    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;

    setState(() => _isLoadingMore = true);
    await provider.fetchJournals(uid);
    if (mounted) setState(() => _isLoadingMore = false);
  }

  Future<void> _deleteJournal(String id) async {
    final colors = context.colors;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Entry',
            style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
        content: const Text('Are you sure you want to delete this journal entry?',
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
      await context.read<JournalProvider>().deleteJournal(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final journals = context.watch<JournalProvider>();

    return Scaffold(
      backgroundColor: colors.background,
      body: NestedScrollView(
        headerSliverBuilder: (_, _) => [
          SliverAppBar(
            pinned: true,
            backgroundColor: colors.background,
            elevation: 0,
            title: Text('My Journal',
                style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700,
                    fontSize: 20, color: colors.textDark)),
            actions: [
              IconButton(
                icon: const Icon(Icons.add_circle_rounded, color: AppTheme.primary, size: 28),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddJournalScreen()),
                ),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(80),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Row(
                  children: [
                    Expanded(child: _statTile(label: 'Total Entries',
                        value: '${journals.journals.length}', icon: Icons.book_rounded,
                        color: AppTheme.primary)),
                    const SizedBox(width: 12),
                    Expanded(child: _statTile(label: 'Top Mood',
                        value: journals.dominantMood, icon: Icons.mood_rounded,
                        color: AppTheme.accent)),
                    const SizedBox(width: 12),
                    Expanded(child: _statTile(
                        label: 'This Month',
                        value: '${journals.journals.where((j) => j.createdAt.month == DateTime.now().month).length}',
                        icon: Icons.calendar_month_rounded, color: AppTheme.success)),
                  ],
                ),
              ),
            ),
          ),
        ],
        body: journals.isLoading && journals.journals.isEmpty
            ? const LottieLoader()
            : journals.journals.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.book_outlined, size: 64,
                            color: colors.textLight.withValues(alpha: 0.5)),
                        const SizedBox(height: 16),
                        Text(
                          'No journal entries yet.\nStart writing your first reflection!',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontFamily: 'Poppins', fontSize: 14,
                              color: colors.textLight, height: 1.6),
                        ),
                        const SizedBox(height: 20),
                        GestureDetector(
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const AddJournalScreen())),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Write now',
                                    style: TextStyle(fontFamily: 'Poppins', fontSize: 13,
                                        fontWeight: FontWeight.w600, color: AppTheme.primary)),
                                SizedBox(width: 6),
                                Icon(Icons.add_rounded, color: AppTheme.primary, size: 18),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    color: AppTheme.primary,
                    onRefresh: _loadInitial,
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (notification) {
                        if (notification.metrics.pixels >=
                            notification.metrics.maxScrollExtent - 200) {
                          _loadMore();
                        }
                        return false;
                      },
                      child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                      itemCount: journals.journals.length + (_isLoadingMore ? 1 : 0),
                      itemBuilder: (_, i) {
                        if (i == journals.journals.length) {
                          return const LottieLoader();
                        }

                        final journal = journals.journals[i];
                        final showDateHeader = i == 0 ||
                            journal.createdAt.month != journals.journals[i - 1].createdAt.month ||
                            journal.createdAt.year != journals.journals[i - 1].createdAt.year;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (showDateHeader)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Text(
                                  DateFormatter.formatMonthYear(journal.createdAt),
                                  style: const TextStyle(fontFamily: 'Poppins', fontSize: 13,
                                      fontWeight: FontWeight.w700, color: AppTheme.primary),
                                ),
                              ),
                            Dismissible(
                              key: Key(journal.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                margin: const EdgeInsets.only(bottom: 10),
                                decoration: BoxDecoration(
                                  color: AppTheme.error.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(Icons.delete_rounded,
                                    color: AppTheme.error, size: 26),
                              ),
                              confirmDismiss: (_) async {
                                await _deleteJournal(journal.id);
                                return false;
                              },
                              child: JournalCard(
                                journal: journal,
                                onTap: () => Navigator.push(context, MaterialPageRoute(
                                  builder: (_) => JournalDetailScreen(journal: journal),
                                )),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    ),
                  ),
      ),
    );
  }

  Widget _statTile({required String label, required String value,
      required IconData icon, required Color color}) {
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
          Icon(icon, color: color, size: 16),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(fontFamily: 'Poppins', fontSize: 13,
                  fontWeight: FontWeight.w700, color: color),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(label,
              style: TextStyle(fontFamily: 'Poppins', fontSize: 10, color: colors.textMedium)),
        ],
      ),
    );
  }
}
