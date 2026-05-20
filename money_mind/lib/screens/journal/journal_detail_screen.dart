import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/journal_model.dart';
import '../../providers/journal_provider.dart';
import 'add_journal_screen.dart';

class JournalDetailScreen extends StatefulWidget {
  final JournalModel journal;

  const JournalDetailScreen({super.key, required this.journal});

  @override
  State<JournalDetailScreen> createState() => _JournalDetailScreenState();
}

class _JournalDetailScreenState extends State<JournalDetailScreen> {
  late JournalModel _journal;

  @override
  void initState() {
    super.initState();
    _journal = widget.journal;
  }

  Future<void> _openEdit() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddJournalScreen(existingJournal: _journal),
      ),
    );
    if (!mounted) return;
    // Refresh from provider in case the journal was updated
    final updated = context
        .read<JournalProvider>()
        .journals
        .where((j) => j.id == _journal.id)
        .firstOrNull;
    if (updated != null) setState(() => _journal = updated);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: colors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Journal Entry',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            fontSize: 18,
            color: colors.textDark,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded, color: AppTheme.primary),
            onPressed: _openEdit,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Mood + Date ─────────────────────────────────────────────
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _journal.mood,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  DateFormatter.formatFull(_journal.createdAt),
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    color: colors.textLight,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ── Title ───────────────────────────────────────────────────
            Text(
              _journal.title,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: colors.textDark,
                height: 1.3,
              ),
            ),

            const SizedBox(height: 16),
            Divider(color: colors.divider),
            const SizedBox(height: 16),

            // ── Content ─────────────────────────────────────────────────
            Text(
              _journal.content,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 15,
                color: colors.textDark,
                height: 1.9,
              ),
            ),

            const SizedBox(height: 40),

            // ── Footer ──────────────────────────────────────────────────
            Center(
              child: Text(
                'Written at ${DateFormatter.formatTime(_journal.createdAt)}',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: colors.textLight,
                ),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
