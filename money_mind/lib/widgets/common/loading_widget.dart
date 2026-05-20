import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'lottie_animation.dart';
import '../../core/theme/app_theme.dart';

// ── Shimmer skeleton for a single line ───────────────────────────────────────

class LoadingWidget extends StatelessWidget {
  final double height;
  final double width;
  final double borderRadius;

  const LoadingWidget({
    super.key,
    this.height = 60,
    this.width = double.infinity,
    this.borderRadius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE8E8F0),
      highlightColor: const Color(0xFFF5F5FF),
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

// ── Shimmer skeleton card (used in lists while fetching) ──────────────────────

// REPLACE the entire LoadingCard class:
class LoadingCard extends StatelessWidget {
  const LoadingCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const LottieLoader();
  }
}

// ── Full-screen Lottie loader ─────────────────────────────────────────────────
// Use this instead of CircularProgressIndicator for full-page loading states.

class LottieLoader extends StatelessWidget {
  const LottieLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: LottieAnimation(
        asset: AppAnimations.loading,
        width: 140,
        height: 140,
      ),
    );
  }
}

// ── Empty state with Lottie ───────────────────────────────────────────────────
// Replaces plain icon + text empty states across all screens.

class LottieEmptyState extends StatelessWidget {
  final String message;
  final String? subMessage;

  const LottieEmptyState({
    super.key,
    required this.message,
    this.subMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const LottieAnimation(
            asset: AppAnimations.empty,
            width: 200,
            height: 200,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.textDark,
            ),
          ),
          if (subMessage != null) ...[
            const SizedBox(height: 4),
            Text(
              subMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: AppTheme.textMedium,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Success dialog with Lottie ────────────────────────────────────────────────
// Call this helper anywhere to show a success animation then auto-dismiss.

Future<void> showSuccessDialog(
  BuildContext context, {
  required String message,
  String? subMessage,
  Duration dismissAfter = const Duration(milliseconds: 2200),
}) {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => _SuccessDialog(
      message: message,
      subMessage: subMessage,
      dismissAfter: dismissAfter,
    ),
  );
}

class _SuccessDialog extends StatelessWidget {
  final String message;
  final String? subMessage;
  final Duration dismissAfter;

  const _SuccessDialog({
    required this.message,
    this.subMessage,
    required this.dismissAfter,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LottieOnce(
            asset: AppAnimations.success,
            width: 130,
            height: 130,
            onComplete: () {
              Future.delayed(const Duration(milliseconds: 300), () {
                if (context.mounted) Navigator.of(context).pop();
              });
            },
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark,
            ),
          ),
          if (subMessage != null) ...[
            const SizedBox(height: 6),
            Text(
              subMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: AppTheme.textMedium,
              ),
            ),
          ],
        ],
      ),
    );
  }
}