import 'dart:io';

import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/goal_model.dart';
import '../../services/storage_service.dart';
import '../common/full_screen_image_viewer.dart';

class GoalCard extends StatelessWidget {
  final GoalModel goal;
  final VoidCallback? onTap;

  const GoalCard({super.key, required this.goal, this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasImage = goal.goalImage.isNotEmpty;
    final image = hasImage ? _resolveImage(goal.goalImage) : null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: colors.cardShadow, blurRadius: 8,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Banner image ───────────────────────────────────────────────
            if (hasImage)
              GestureDetector(
                onTap: image != null
                    ? () => FullScreenImageViewer.show(context, image)
                    : null,
                child: ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                  child: Container(
                    height: 110,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.08),
                      image: image != null
                          ? DecorationImage(image: image, fit: BoxFit.cover)
                          : null,
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.30),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (image == null)
                          const Center(
                            child: Icon(Icons.flag_rounded,
                                color: AppTheme.primary, size: 36),
                          ),
                        Positioned(
                          top: 10,
                          right: 10,
                          child: _statusBadge(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (!hasImage) ...[
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.flag_rounded,
                              color: AppTheme.primary, size: 22),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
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
                            Text(
                              'Due ${DateFormatter.formatShort(goal.deadline)}',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                color: goal.isOverdue
                                    ? AppTheme.error
                                    : colors.textLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!hasImage) _statusBadge(),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: goal.progress,
                      backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        goal.isCompleted ? AppTheme.success : AppTheme.primary,
                      ),
                      minHeight: 7,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Saved: ${CurrencyFormatter.format(goal.savedAmount)}',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: colors.textMedium,
                        ),
                      ),
                      Text(
                        'Goal: ${CurrencyFormatter.format(goal.targetAmount)}',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: colors.textMedium,
                        ),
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

  Widget _statusBadge() {
    if (goal.isCompleted) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.success.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text('✅ Done',
            style: TextStyle(fontFamily: 'Poppins', fontSize: 11,
                fontWeight: FontWeight.w600, color: AppTheme.success)),
      );
    }
    if (goal.isOverdue) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.error.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text('⏰ Overdue',
            style: TextStyle(fontFamily: 'Poppins', fontSize: 11,
                fontWeight: FontWeight.w600, color: AppTheme.error)),
      );
    }
    return Text(
      goal.progressPercent,
      style: const TextStyle(fontFamily: 'Poppins', fontSize: 13,
          fontWeight: FontWeight.w700, color: AppTheme.primary),
    );
  }

  /// Returns an [ImageProvider] for local file or remote URL, null if invalid.
  ImageProvider? _resolveImage(String path) {
    if (path.isEmpty) return null;
    if (StorageService.isLocalPath(path)) {
      final file = File(path);
      return file.existsSync() ? FileImage(file) : null;
    }
    return NetworkImage(path);
  }
}
