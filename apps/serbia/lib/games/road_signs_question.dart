import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdd_ui/pdd_ui.dart';

/// The Russian quiz's height-aware composition. Fix the space for feedback
/// from the start so the signs stay under the player's finger after answering.
class RoadSignsQuestion extends StatelessWidget {
  const RoadSignsQuestion({
    super.key,
    required this.prompt,
    required this.grid,
    this.feedback,
  });

  final String prompt;
  final Widget grid;
  final Widget? feedback;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.5);
      final feedbackHeight = 64.0 * scale;
      if ((constraints.maxWidth >= 720 && scale <= 1.3) ||
          (constraints.maxWidth >= 480 && constraints.maxHeight < 400)) {
        final side = math.min(
          (constraints.maxWidth - 24) / 2,
          math.max(212.0, constraints.maxHeight - 16),
        );
        return SingleChildScrollView(
          child: SizedBox(
            height: math.max(side + 16, constraints.maxHeight),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    primary: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 16),
                        _RoadSignsPrompt(prompt: prompt, fontSize: 20),
                        SizedBox(height: feedbackHeight, child: feedback),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                SizedBox.square(dimension: side, child: grid),
              ],
            ),
          ),
        );
      }
      final compact = constraints.maxHeight < 520;
      final questionHeight = (compact ? 96.0 : 124.0) * scale;
      final gridSide = math.min(
        math.min(constraints.maxWidth, 420.0),
        math.max(
          240.0,
          constraints.maxHeight - questionHeight - feedbackHeight - 32,
        ),
      );
      return SingleChildScrollView(
        key: const ValueKey('road-signs-question-scroll'),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: questionHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: _RoadSignsPrompt(
                      prompt: prompt,
                      fontSize: compact ? 20 : 22,
                    ),
                  ),
                ),
              ),
              SizedBox(height: gridSide, child: grid),
              SizedBox(height: feedbackHeight, child: feedback),
              const SizedBox(height: 16),
            ],
          ),
        ),
      );
    },
  );
}

class _RoadSignsPrompt extends StatelessWidget {
  const _RoadSignsPrompt({required this.prompt, required this.fontSize});

  final String prompt;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final start = prompt.indexOf('„');
    final strong = TextStyle(
      fontWeight: FontWeight.w800,
      color: colors.primaryText,
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 7 * (1 - t)),
          child: child,
        ),
      ),
      child: Text.rich(
        start <= 0
            ? TextSpan(text: prompt, style: strong)
            : TextSpan(
                children: [
                  TextSpan(
                    text: prompt.substring(0, start),
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: colors.primaryText,
                    ),
                  ),
                  TextSpan(text: prompt.substring(start), style: strong),
                ],
              ),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: fontSize, height: 1.3, letterSpacing: -.2),
      ),
    );
  }
}
