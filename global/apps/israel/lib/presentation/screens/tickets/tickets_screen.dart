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
import 'package:pdd_israel/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_israel/presentation/widgets/app_loading_indicator.dart';

/// Две колонки — карточка шире, номер билета и «12/20» помещаются без обрезки.
int _ticketGridCrossAxisCount(double gridWidth) {
  if (gridWidth >= 960) return 4;
  if (gridWidth >= 680) return 3;
  return 2;
}

/// Ширина/высота ячейки: больше → ниже карточка (горизонтальная полоса).
double _ticketGridAspectRatio(int crossAxisCount) {
  switch (crossAxisCount) {
    case 2:
      return 2.05;
    case 3:
      return 1.88;
    default:
      return 1.72;
  }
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
              _buildAppBar(context),
              Expanded(
                child: ticketsAsync.when(
                  data: (tickets) {
                    final progress = _cachedProgress ?? {};
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final gridWidth = constraints.maxWidth;
                        final textScale =
                            MediaQuery.textScalerOf(context).scale(18) / 18;
                        final crossAxisCount = textScale > 1.3
                            ? (gridWidth < 600 ? 1 : 2)
                            : _ticketGridCrossAxisCount(gridWidth);
                        final gridPad = gridWidth < 400
                            ? AppDimensions.spacingS
                            : AppDimensions.screenPadding;
                        return GridView.builder(
                          padding: EdgeInsets.fromLTRB(
                            gridPad,
                            AppScrollFade.headerInset + gridPad,
                            gridPad,
                            gridPad,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                mainAxisSpacing: AppDimensions.spacingM,
                                crossAxisSpacing: AppDimensions.spacingM,
                                childAspectRatio: _ticketGridAspectRatio(
                                  crossAxisCount,
                                ),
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

  Widget _buildAppBar(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
      child: Row(
        children: [
          AppChromeIconButton(
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: () {
              HapticFeedbackHelper.tap();
              Navigator.pop(context);
            },
          ),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            child: Text(
              AppStrings.tickets,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w600,
                color: colors.primaryText,
              ),
            ),
          ),
        ],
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
    final isFailed = isCompleted && !isPassed;
    final hasCorrectProgress = correctCount > 0 && !isCompleted;

    final backgroundColor = isPassed
        ? colors.greenLight
        : isFailed
        ? colors.redLight
        : colors.cardBackground;
    final accentColor = isPassed
        ? colors.green
        : isFailed
        ? colors.red
        : hasCorrectProgress
        ? colors.accent
        : colors.secondaryText;
    final progressPillLabel = '$correctCount/$totalQuestions';

    return GestureDetector(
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
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(AppDimensions.smallRadius),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacingM,
          vertical: 6,
        ),
        child: Center(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '№$number',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryText,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  progressPillLabel,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
