// ─────────────────────────────────────────────────────────────────────────────
// lib/widgets/common/lottie_animation.dart
//
// Drop-in widget for all 4 Lottie animations.
// Usage examples at the bottom of this file.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

// ── Animation paths (central constants so you never mistype) ─────────────────

class AppAnimations {
  AppAnimations._();

  static const String empty   = 'assets/animations/empty.json';
  static const String loading = 'assets/animations/loading.json';
  static const String piggy   = 'assets/animations/piggy.json';
  static const String success = 'assets/animations/success.json';
}

// ── Reusable widget ───────────────────────────────────────────────────────────

class LottieAnimation extends StatelessWidget {
  const LottieAnimation({
    super.key,
    required this.asset,
    this.width,
    this.height,
    this.repeat = true,
    this.fit = BoxFit.contain,
  });

  final String asset;
  final double? width;
  final double? height;
  final bool repeat;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Lottie.asset(
      asset,
      width: width,
      height: height,
      repeat: repeat,
      fit: fit,
    );
  }
}

// ── One-shot animation (plays once then stays on last frame) ──────────────────
// Perfect for "success" — shows the checkmark then freezes.

class LottieOnce extends StatefulWidget {
  const LottieOnce({
    super.key,
    required this.asset,
    this.width,
    this.height,
    this.onComplete,
  });

  final String asset;
  final double? width;
  final double? height;
  final VoidCallback? onComplete;

  @override
  State<LottieOnce> createState() => _LottieOnceState();
}

class _LottieOnceState extends State<LottieOnce>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete?.call();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Lottie.asset(
      widget.asset,
      controller: _controller,
      width: widget.width,
      height: widget.height,
      onLoaded: (composition) {
        _controller
          ..duration = composition.duration
          ..forward();
      },
    );
  }
}


// ─────────────────────────────────────────────────────────────────────────────
// USAGE EXAMPLES
// Copy-paste whichever you need into your screens.
// ─────────────────────────────────────────────────────────────────────────────

// ── 1. EMPTY STATE (loops) ────────────────────────────────────────────────────
//
// Use when a list has no items, e.g. no goals, no transactions.
//
// Center(
//   child: Column(
//     mainAxisAlignment: MainAxisAlignment.center,
//     children: [
//       LottieAnimation(
//         asset: AppAnimations.empty,
//         width: 200,
//         height: 200,
//       ),
//       const SizedBox(height: 16),
//       const Text(
//         'No goals yet!\nTap + to create one.',
//         textAlign: TextAlign.center,
//         style: TextStyle(
//           fontFamily: 'Poppins',
//           fontSize: 14,
//           color: AppTheme.textMedium,
//           height: 1.6,
//         ),
//       ),
//     ],
//   ),
// )


// ── 2. LOADING (loops) ────────────────────────────────────────────────────────
//
// Use as a full-screen loader or inside a card while data fetches.
//
// Center(
//   child: LottieAnimation(
//     asset: AppAnimations.loading,
//     width: 120,
//     height: 120,
//   ),
// )


// ── 3. PIGGY BANK (loops) ─────────────────────────────────────────────────────
//
// Great on the dashboard header, savings summary, or goals screen banner.
//
// LottieAnimation(
//   asset: AppAnimations.piggy,
//   width: 160,
//   height: 160,
// )


// ── 4. SUCCESS (plays ONCE then freezes) ─────────────────────────────────────
//
// Show in a dialog or overlay after a goal is completed or transaction saved.
// onComplete fires when the animation finishes so you can auto-dismiss.
//
// showDialog(
//   context: context,
//   builder: (_) => AlertDialog(
//     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
//     content: Column(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         LottieOnce(
//           asset: AppAnimations.success,
//           width: 140,
//           height: 140,
//           onComplete: () => Navigator.pop(context),
//         ),
//         const SizedBox(height: 12),
//         const Text(
//           'Goal Completed! 🎉',
//           style: TextStyle(
//             fontFamily: 'Poppins',
//             fontWeight: FontWeight.w700,
//             fontSize: 18,
//           ),
//         ),
//       ],
//     ),
//   ),
// );