import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/layout/app_content_frame.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/core/utils/safe_user_message.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_israel/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_israel/presentation/widgets/app_loading_indicator.dart';

import 'daily_answers_card.dart';
import 'study_statistics.dart';
import 'ticket_statistics_card.dart';
import 'topic_statistics_card.dart';

class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refreshDay);
    _scheduleMidnight();
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(tomorrow.difference(now), _refreshDay);
  }

  void _refreshDay() {
    ref.invalidate(dailyAnswerCountsProvider);
    _scheduleMidnight();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final category = ref.watch(
      appSettingsProvider.select((s) => s.ticketCategory),
    );
    final counts = ref.watch(dailyAnswerCountsProvider);
    final statistics = ref.watch(studyStatisticsProvider);
    return AppContentFrame(
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final inset = constraints.maxWidth <= 350
                  ? AppDimensions.spacingM
                  : constraints.maxWidth <= 375
                  ? AppDimensions.spacingL
                  : AppDimensions.screenPadding;
              final headerPadding = constraints.maxHeight < 420 ? 8.0 : 16.0;
              return AppHeaderColumn(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: inset,
                      vertical: headerPadding,
                    ),
                    child: Row(
                      children: [
                        Tooltip(
                          message: MaterialLocalizations.of(
                            context,
                          ).backButtonTooltip,
                          child: AppChromeIconButton(
                            icon: Icons.arrow_back_ios_new_rounded,
                            onTap: () {
                              HapticFeedbackHelper.tap();
                              Navigator.maybePop(context);
                            },
                          ),
                        ),
                        const SizedBox(width: AppDimensions.spacingM),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                appL10n.studyStatistics,
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w600,
                                  color: colors.primaryText,
                                  letterSpacing: -.6,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      clipBehavior: Clip.none,
                      key: ValueKey(category),
                      padding: EdgeInsets.fromLTRB(
                        inset,
                        0,
                        inset,
                        AppDimensions.spacingL,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DailyAnswersCard(
                            counts: counts,
                            today: DateTime.now(),
                          ),
                          const SizedBox(height: AppDimensions.spacingM),
                          statistics.when(
                            // Preserve the current ticket and expanded topics as
                            // each answer refreshes the progress snapshot.
                            skipLoadingOnReload: true,
                            loading: () =>
                                const Center(child: AppLoadingIndicator()),
                            error: (error, _) => Center(
                              child: Text(dataLoadErrorMessage(error)),
                            ),
                            data: (data) {
                              if (data.tickets.isEmpty) {
                                return Center(child: Text(appL10n.noQuestions));
                              }
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  TicketStatisticsCard(statistics: data),
                                  if (data.topics.isNotEmpty) ...[
                                    const SizedBox(
                                      height: AppDimensions.spacingM,
                                    ),
                                    TopicStatisticsCard(topics: data.topics),
                                  ],
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ).withScrollFade(underHeader: true),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
