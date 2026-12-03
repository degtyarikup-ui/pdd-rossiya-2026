import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pdd_ui/pdd_ui.dart' show AppDimensions;
import 'package:url_launcher/url_launcher.dart';

import '../exam.dart';
import '../l10n/gen/serbia_strings.dart';
import '../progress.dart';
import 'controller.dart';
import 'exam_hero.dart';
import 'quiz.dart';
import 'study_pages.dart';
import 'study_progress.dart';
import 'theme.dart';

class SerbiaStudyHome extends StatelessWidget {
  const SerbiaStudyHome({super.key, required this.controller});

  final SerbiaController controller;

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: controller, builder: _buildHome);

  Widget _buildHome(BuildContext context, Widget? child) {
    final strings = SerbiaStrings.of(context);
    final colors = context.colors;
    final catalog = controller.catalog;
    final progress = controller.progress;
    final session = progress.session;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040),
        child: LayoutBuilder(
          builder: (context, constraints) {
            const padding = AppDimensions.screenPadding;
            const gap = AppDimensions.spacingM;
            final topInset = MediaQuery.paddingOf(context).top;
            final textScale = MediaQuery.textScalerOf(context);
            final wide =
                constraints.maxWidth >= 720 && textScale.scale(18) <= 27;
            final minModeHeight = math.max(
              AppDimensions.topicButtonHeight,
              AppDimensions.spacingL * 2 +
                  AppDimensions.iconSize +
                  12 +
                  textScale.scale(18) * 1.1,
            );
            final progressHeight =
                64 +
                32 +
                16 +
                1 +
                12 +
                textScale.scale(15) * 1.1 +
                3 +
                textScale.scale(10) * 1.1;
            final footerGaps = gap * (session == null ? 4 : 5);
            final available =
                constraints.maxHeight -
                topInset -
                padding * 2 -
                progressHeight -
                footerGaps -
                (session == null ? 0 : 56);
            final double examHeight;
            final double modeHeight;
            if (wide && constraints.maxHeight >= 550) {
              examHeight = 220;
              modeHeight = math.max(minModeHeight, 128);
            } else if (available > 430) {
              examHeight = (available * .32).clamp(130, 220);
              modeHeight = math.max(
                minModeHeight,
                (available - examHeight) / 3,
              );
            } else {
              examHeight = 140;
              modeHeight = minModeHeight;
            }
            final main = [
              SerbiaStudyProgress(controller: controller),
              const SizedBox(height: gap),
              if (session != null) ...[
                _ContinueStudy(controller: controller, session: session),
                const SizedBox(height: gap),
              ],
              ExamHeroCard(
                height: examHeight,
                title: strings.practiceExam,
                questionsBadge: strings.questionCount(
                  SerbiaExam.practiceQuestionCount,
                ),
                timeBadge: strings.minutes(
                  SerbiaExam.standardDuration.inMinutes,
                ),
                categoryBadge: strings.categoryB,
                onTap: () {
                  controller.feedback();
                  openExamIntro(context, controller);
                },
              ),
            ];
            final modes = [
              _ModeCard(
                asset: 'topics.png',
                label: strings.topics,
                height: modeHeight,
                onTap: () =>
                    _open(context, SerbiaTopicsPage(controller: controller)),
              ),
              _ModeCard(
                asset: 'tickets.png',
                label: strings.tests,
                height: modeHeight,
                onTap: () =>
                    _open(context, SerbiaTestsPage(controller: controller)),
              ),
              _ModeCard(
                asset: 'errors.png',
                label: strings.mistakes,
                height: modeHeight,
                count: progress.mistakes
                    .where(catalog.questionById.containsKey)
                    .length,
                onTap: () => _open(
                  context,
                  SerbiaSavedQuestionsPage(
                    controller: controller,
                    favorites: false,
                  ),
                ),
              ),
              _ModeCard(
                asset: 'favorites.png',
                label: strings.favorites,
                height: modeHeight,
                count: progress.favorites
                    .where(catalog.questionById.containsKey)
                    .length,
                onTap: () => _open(
                  context,
                  SerbiaSavedQuestionsPage(
                    controller: controller,
                    favorites: true,
                  ),
                ),
              ),
              _ModeCard(
                asset: 'rate.svg',
                label: strings.rateApp,
                height: modeHeight,
                foreground: colors.gold,
                surface: colors.gold.withValues(alpha: 0.2),
                onTap: () => _rateApp(context),
              ),
              _ModeCard(
                asset: 'marathon.svg',
                label: strings.marathon,
                height: modeHeight,
                onTap: () => _startMarathon(context),
              ),
            ];
            final modeRows = [
              for (var index = 0; index < modes.length; index += 2) ...[
                if (index > 0) const SizedBox(height: gap),
                Row(
                  children: [
                    Expanded(child: modes[index]),
                    const SizedBox(width: gap),
                    Expanded(child: modes[index + 1]),
                  ],
                ),
              ],
            ];
            return SizedBox(
              width: constraints.maxWidth < 600
                  ? math.min(constraints.maxWidth, 480)
                  : constraints.maxWidth,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  padding,
                  topInset + padding,
                  padding,
                  padding,
                ),
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _column(main)),
                          const SizedBox(width: 24),
                          Expanded(child: _column(modeRows)),
                        ],
                      )
                    : _column([
                        ...main,
                        const SizedBox(height: gap),
                        ...modeRows,
                      ]),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _column(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  );

  void _open(BuildContext context, Widget page) {
    controller.feedback();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _startMarathon(BuildContext context) async {
    controller.feedback();
    final strings = SerbiaStrings.of(context);
    final questions = controller.catalog.questions
        .where(
          (question) =>
              !(controller.progress.questions[question.id]?.isCorrect ?? false),
        )
        .toList();
    if (questions.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.allPracticed)));
      return;
    }
    await openStudy(
      context,
      controller,
      title: strings.marathon,
      questions: questions,
    );
  }

  Future<void> _rateApp(BuildContext context) async {
    controller.feedback();
    const id = 'rs.pdd.pdd_app';
    for (final url in [
      'market://details?id=$id',
      'https://play.google.com/store/apps/details?id=$id',
    ]) {
      try {
        final opened = await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
        if (opened) return;
      } catch (_) {
        continue;
      }
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SerbiaStrings.of(context).sourceError)),
      );
    }
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.asset,
    required this.label,
    required this.height,
    required this.onTap,
    this.count = 0,
    this.foreground,
    this.surface,
  });

  final String asset;
  final String label;
  final double height;
  final VoidCallback onTap;
  final int count;
  final Color? foreground;
  final Color? surface;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final name = 'assets/images/home_icon_$asset';
    const radius = BorderRadius.all(Radius.circular(AppDimensions.cardRadius));
    return Material(
      color: surface ?? colors.accentSurface10,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          height: height,
          padding: const EdgeInsets.all(AppDimensions.spacingL),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (asset.endsWith('.svg'))
                    SvgPicture.asset(
                      name,
                      colorFilter: foreground == null
                          ? null
                          : ColorFilter.mode(foreground!, BlendMode.srcIn),
                      width: AppDimensions.iconSize,
                      height: AppDimensions.iconSize,
                      excludeFromSemantics: true,
                    )
                  else
                    Image.asset(
                      name,
                      width: AppDimensions.iconSize,
                      height: AppDimensions.iconSize,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      gaplessPlayback: true,
                      excludeFromSemantics: true,
                    ),
                  if (count > 0)
                    Badge.count(
                      count: count,
                      backgroundColor: colors.accent,
                      textColor: colors.white,
                    ),
                ],
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                    color: foreground ?? colors.accent,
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

class _ContinueStudy extends StatelessWidget {
  const _ContinueStudy({required this.controller, required this.session});

  final SerbiaController controller;
  final SerbiaSession session;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final colors = context.colors;
    final exam = session.kind == 'exam';
    final title = exam
        ? strings.practiceExam
        : session.title.isEmpty
        ? strings.study
        : session.title;
    const corners = BorderRadius.all(Radius.circular(AppDimensions.cardRadius));
    return Material(
      color: colors.accent,
      borderRadius: corners,
      child: InkWell(
        borderRadius: corners,
        onTap: () {
          controller.feedback();
          resumeStudy(context, controller, session);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.white.withValues(alpha: .22),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  size: 22,
                  color: colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exam ? strings.resume : strings.resumeSession,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: colors.white,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      strings.continueSubtitle(
                        title,
                        session.index + 1,
                        session.questionIds.length,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.white.withValues(alpha: .75),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: colors.white.withValues(alpha: .75),
                ),
                tooltip: strings.dismissSession,
                onPressed: () async {
                  controller.feedback();
                  try {
                    await controller.store.saveSession(null);
                    await controller.refresh();
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(strings.saveError)),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
