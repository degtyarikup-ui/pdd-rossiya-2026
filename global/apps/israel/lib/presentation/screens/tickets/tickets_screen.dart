import 'package:pdd_israel/presentation/widgets/app_press_feedback.dart';
import 'package:pdd_israel/presentation/widgets/question_progress.dart';
import 'package:pdd_israel/core/layout/app_content_frame.dart';
import 'package:pdd_israel/data/services/usage_reporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/constants/app_strings.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/core/utils/safe_user_message.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/training/training_screen.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_israel/presentation/widgets/app_section_header.dart';
import 'package:pdd_israel/presentation/widgets/app_loading_indicator.dart';

/// Keep two columns on phones unless the accessibility setting needs more room.
int _ticketGridCrossAxisCount(double gridWidth) {
  if (gridWidth >= 960) return 4;
  if (gridWidth >= 680) return 3;
  return 2;
}

class TicketsScreen extends ConsumerStatefulWidget {
  const TicketsScreen({super.key});

  @override
  ConsumerState<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends ConsumerState<TicketsScreen> {
  int _refreshGeneration = 0;
  Map<int, ({int answered, int correct})>? _cachedProgress;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshProgress());
  }

  Future<void> _refreshProgress() async {
    if (!mounted) return;
    final generation = ++_refreshGeneration;
    final category = ref.read(appSettingsProvider).ticketCategory;
    try {
      final tickets = await ref.read(ticketsProvider.future);
      if (!mounted ||
          generation != _refreshGeneration ||
          ref.read(appSettingsProvider).ticketCategory != category) {
        return;
      }
      final progressMap = await ref.read(
        trackedQuestionProgressProvider.future,
      );
      final Map<int, ({int answered, int correct})> progress = {};

      for (final ticket in tickets) {
        final ticketNum = ticket['number'] as int;
        final questions = ticket['questions'] as List;
        int answeredCount = 0;
        int correctCount = 0;

        for (final q in questions) {
          final snapshot = progressMap[q.id as String];
          if (snapshot is Map<String, dynamic>) {
            answeredCount++;
            if (snapshot['isCorrect'] == true) {
              correctCount++;
            }
          }
        }

        progress[ticketNum] = (answered: answeredCount, correct: correctCount);
      }

      if (mounted &&
          generation == _refreshGeneration &&
          ref.read(appSettingsProvider).ticketCategory == category) {
        setState(() {
          _cachedProgress = progress;
        });
      }
    } catch (_) {
      // The provider renders its loading error; a background refresh must not
      // throw again or read a disposed widget's ref.
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(progressImportsProvider, (_, next) {
      if (next.hasValue) _refreshProgress();
    });
    ref.listen(ticketsProvider, (prev, next) {
      next.whenData((_) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _refreshProgress();
        });
      });
    });
    final ticketsAsync = ref.watch(ticketsProvider);
    final colors = AppColors.of(context);
    return AppContentFrame(
      maxWidth: AppContentFrame.catalogueWidth,
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: AppHeaderColumn(
            children: [
              AppSectionHeader(title: AppStrings.tickets),
              Expanded(
                child: ticketsAsync.when(
                  data: (tickets) {
                    final progress = _cachedProgress ?? {};
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final gridWidth = constraints.maxWidth;
                        final textScale =
                            MediaQuery.textScalerOf(context).scale(18) / 18;
                        final crossAxisCount =
                            gridWidth < 305 || textScale > 1.18
                            ? (gridWidth < 600 ? 1 : 2)
                            : _ticketGridCrossAxisCount(gridWidth);
                        const gridPad = AppDimensions.screenPadding;
                        return GridView.builder(
                          padding: EdgeInsets.fromLTRB(
                            gridPad,
                            AppScrollFade.headerInset,
                            gridPad,
                            gridPad,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                mainAxisSpacing: AppDimensions.spacingM,
                                crossAxisSpacing: AppDimensions.spacingM,
                                mainAxisExtent:
                                    44 + 48 * textScale.clamp(1.0, 3.0),
                              ),
                          itemCount: tickets.length,
                          itemBuilder: (context, index) {
                            final ticket = tickets[index];
                            final ticketNum = ticket['number'] as int;
                            final questions = ticket['questions'] as List;
                            final progressSnapshot =
                                progress[ticketNum] ??
                                (answered: 0, correct: 0);
                            final answeredCount = progressSnapshot.answered;
                            final correctCount = progressSnapshot.correct;
                            final isCompleted =
                                answeredCount == questions.length;
                            final isPassed =
                                isCompleted &&
                                correctCount >=
                                    CountryConfig.current.examRules
                                        .passThreshold(questions.length);
                            return _buildTicketCard(
                              context: context,
                              number: ticketNum,
                              totalQuestions: questions.length,
                              correctCount: correctCount,
                              isCompleted: isCompleted,
                              isPassed: isPassed,
                              questions: questions
                                  .map((q) => q.toMap() as Map<String, dynamic>)
                                  .toList(),
                            );
                          },
                        ).withScrollFade(underHeader: true);
                      },
                    );
                  },
                  loading: () => const Center(child: AppLoadingIndicator()),
                  error: (e, _) => Center(child: Text(dataLoadErrorMessage(e))),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTicketCard({
    required BuildContext context,
    required int number,
    required int totalQuestions,
    required int correctCount,
    required bool isCompleted,
    required bool isPassed,
    required List<Map<String, dynamic>> questions,
  }) {
    final colors = AppColors.of(context);
    final status = isPassed
        ? colors.greenStroke
        : isCompleted
        ? colors.red
        : colors.accent;
    return AppPressFeedback(
      pressedScale: .97,
      child: Material(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            HapticFeedbackHelper.tap();
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TrainingScreen(
                  questions: questions,
                  title: appL10n.ticketNumber(number),
                  isExam: false,
                  usageFeature: UsageFeature.tickets,
                ),
              ),
            );
            _refreshProgress();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            appL10n.ticketNumber(number),
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 17,
                              height: 1.25,
                              fontWeight: FontWeight.w700,
                              color: colors.primaryText,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    if (isCompleted)
                      Icon(
                        isPassed
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        color: status,
                        size: 20,
                      )
                    else
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: colors.secondaryText,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                QuestionProgress(
                  correct: correctCount,
                  total: totalQuestions,
                  color: status,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
