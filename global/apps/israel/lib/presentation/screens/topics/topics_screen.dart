import 'package:pdd_israel/core/layout/app_content_frame.dart';
import 'package:pdd_israel/data/services/usage_reporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/constants/app_strings.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/core/utils/safe_user_message.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/presentation/screens/training/training_screen.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_israel/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_israel/presentation/widgets/app_loading_indicator.dart';

class TopicsScreen extends ConsumerStatefulWidget {
  const TopicsScreen({super.key});

  @override
  ConsumerState<TopicsScreen> createState() => _TopicsScreenState();
}

class _TopicsScreenState extends ConsumerState<TopicsScreen> {
  int _refreshGeneration = 0;
  Map<int, int> _progress = {};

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
      final topics = await ref.read(topicsProvider.future);
      if (!mounted ||
          generation != _refreshGeneration ||
          ref.read(appSettingsProvider).ticketCategory != category) {
        return;
      }
      final progressMap = await ref.read(
        trackedQuestionProgressProvider.future,
      );
      final Map<int, int> progress = {};
      for (int i = 0; i < topics.length; i++) {
        final questions = topics[i]['questions'] as List;
        var correctCount = 0;
        for (final q in questions) {
          final snap = progressMap[q.id];
          if (snap is Map && snap['isCorrect'] == true) {
            correctCount++;
          }
        }
        progress[i] = correctCount;
      }
      if (mounted &&
          generation == _refreshGeneration &&
          ref.read(appSettingsProvider).ticketCategory == category) {
        setState(() {
          _progress = progress;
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
    ref.listen(topicsProvider, (prev, next) {
      next.whenData((_) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _refreshProgress();
        });
      });
    });
    final colors = AppColors.of(context);
    final topicsAsync = ref.watch(topicsProvider);
    return AppContentFrame(
      maxWidth: AppContentFrame.catalogueWidth,
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: AppHeaderColumn(
            children: [
              _buildAppBar(context),
              Expanded(
                child: topicsAsync.when(
                  data: (topics) {
                    Widget card(BuildContext context, int index) {
                      final topic = topics[index];
                      final questions = topic['questions'] as List;
                      return _buildTopicCard(
                        context: context,
                        name: topic['name'] as String,
                        totalQuestions: questions.length,
                        correctCount: _progress[index] ?? 0,
                        questions: questions
                            .map((q) => q.toMap() as Map<String, dynamic>)
                            .toList(),
                      );
                    }

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final columns =
                            constraints.maxWidth >= 720 &&
                                MediaQuery.textScalerOf(context).scale(14) <= 19
                            ? 2
                            : 1;
                        return ListView.builder(
                          padding: const EdgeInsets.only(
                            top: AppScrollFade.headerInset,
                            right: AppDimensions.screenPadding,
                            left: AppDimensions.screenPadding,
                          ),
                          itemCount: (topics.length / columns).ceil(),
                          itemBuilder: (context, row) {
                            final index = row * columns;
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppDimensions.spacingM,
                              ),
                              child: columns == 1
                                  ? card(context, index)
                                  : Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(child: card(context, index)),
                                        const SizedBox(
                                          width: AppDimensions.spacingM,
                                        ),
                                        Expanded(
                                          child: index + 1 < topics.length
                                              ? card(context, index + 1)
                                              : const SizedBox.shrink(),
                                        ),
                                      ],
                                    ),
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
              AppStrings.topics,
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

  Widget _buildTopicCard({
    required BuildContext context,
    required String name,
    required int totalQuestions,
    required int correctCount,
    required List<Map<String, dynamic>> questions,
  }) {
    final colors = AppColors.of(context);
    final notStarted = totalQuestions == 0 || correctCount == 0;
    final completed = !notStarted && correctCount >= totalQuestions;

    late final Color pillBg;
    late final Color pillTextColor;
    late final String progressLabel;

    if (notStarted) {
      pillBg = colors.secondaryText.withValues(alpha: 0.12);
      pillTextColor = colors.secondaryText;
    } else if (completed) {
      pillBg = colors.greenLight;
      pillTextColor = colors.green;
    } else {
      pillBg = colors.accentSurface10;
      pillTextColor = colors.accent;
    }
    progressLabel = '$correctCount/$totalQuestions';

    return GestureDetector(
      onTap: () async {
        HapticFeedbackHelper.tap();
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TrainingScreen(
              questions: questions,
              title: name,
              isExam: false,
              usageFeature: UsageFeature.topics,
            ),
          ),
        );
        _refreshProgress();
      },
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.spacingL),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.smallRadius),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: colors.primaryText,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.spacingM),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: pillBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                progressLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: pillTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
