import 'package:pdd_israel/presentation/widgets/study_topic_art.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/app_press_feedback.dart';
import 'package:pdd_israel/presentation/widgets/question_progress.dart';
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
import 'package:pdd_israel/presentation/widgets/app_section_header.dart';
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
              AppSectionHeader(title: AppStrings.topics),
              Expanded(
                child: topicsAsync.when(
                  data: (topics) {
                    Widget card(BuildContext context, int index) {
                      final topic = topics[index];
                      final questions = topic['questions'] as List;
                      return _buildTopicCard(
                        context: context,
                        name:
                            studyTopicTitle(
                              context.l10n,
                              topic['topicId'] as String?,
                            ) ??
                            topic['name'] as String,
                        topicId: topic['topicId'] as String?,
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

  Widget _buildTopicCard({
    required BuildContext context,
    required String name,
    required String? topicId,
    required int totalQuestions,
    required int correctCount,
    required List<Map<String, dynamic>> questions,
  }) {
    final colors = AppColors.of(context);
    final completed = totalQuestions > 0 && correctCount >= totalQuestions;
    final compact = MediaQuery.sizeOf(context).width < 360;
    return AppPressFeedback(
      pressedScale: .98,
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
                  title: name,
                  isExam: false,
                  usageFeature: UsageFeature.topics,
                ),
              ),
            );
            _refreshProgress();
          },
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spacingL),
            child: Row(
              children: [
                StudyTopicArt(topicId: topicId, size: compact ? 48 : 64),
                SizedBox(width: compact ? 10 : 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: TextStyle(
                                fontSize: 17,
                                height: 1.3,
                                fontWeight: FontWeight.w700,
                                color: colors.primaryText,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            completed
                                ? Icons.check_circle_rounded
                                : Icons.chevron_right_rounded,
                            size: 20,
                            color: completed
                                ? colors.green
                                : colors.secondaryText,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      QuestionProgress(
                        correct: correctCount,
                        total: totalQuestions,
                        color: completed ? colors.greenStroke : colors.accent,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
