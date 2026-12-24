import 'package:pdd_israel/core/layout/app_content_frame.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/data/models/achievement.dart';
import 'package:pdd_israel/data/models/user_profile.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/data/services/progress_sync_service.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_israel/presentation/widgets/inline_load_error.dart';
import 'package:pdd_israel/presentation/widgets/app_press_feedback.dart';
import 'package:pdd_israel/presentation/widgets/user_avatar.dart';
import 'package:pdd_israel/presentation/widgets/achievement_labels.dart';
import 'package:pdd_israel/presentation/screens/profile/widgets/achievement_badge.dart';
import 'package:pdd_israel/presentation/screens/profile/widgets/achievement_tier_style.dart';
import 'package:pdd_israel/presentation/screens/settings/settings_screen.dart';
import 'package:pdd_israel/presentation/widgets/notifications_bell_button.dart';
import 'package:pdd_israel/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_israel/presentation/widgets/app_tab_header.dart';
import 'package:pdd_israel/presentation/widgets/auth_modal_sheet.dart';
import 'package:pdd_israel/presentation/widgets/premium_banner_card.dart';
import 'package:pdd_israel/presentation/widgets/profile_notice_banner.dart';
import 'package:pdd_israel/presentation/widgets/profile_modal_sheet.dart';
import 'package:pdd_israel/presentation/widgets/streak_widgets.dart';
import 'package:pdd_israel/presentation/screens/statistics/statistics_style.dart';

/// Подпись уровня «Покорителя рейтинга»: топ-100 / топ-10 / топ-3 / 1 место.
String _rankLevelLabel(int levelIndex) => switch (levelIndex) {
  0 => appL10n.achievementRankTop(100),
  1 => appL10n.achievementRankTop(10),
  2 => appL10n.achievementRankTop(3),
  _ => appL10n.achievementRankFirst,
};

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _showAchievementDetails(
    BuildContext context,
    AchievementProgress achievement,
  ) {
    final colors = AppColors.of(context);
    final title = achievementTitle(achievement.id);
    final description = achievementDescription(achievement.id);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.cardBackground,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 600),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.screenPadding,
            0,
            AppDimensions.screenPadding,
            AppDimensions.spacingXL,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppDimensions.spacingS),
              _AchievementSheetHero(achievement: achievement),
              const SizedBox(height: 18),
              Text(
                title,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: colors.primaryText,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: TextStyle(fontSize: 14, color: colors.secondaryText),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              LayoutBuilder(
                builder: (context, constraints) {
                  const spacing = 12.0;
                  final itemWidth = (constraints.maxWidth - spacing) / 2;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: 20.0,
                    children: [
                      for (int i = 0; i < achievement.levels.length; i++)
                        SizedBox(
                          width: itemWidth,
                          child: _AchievementLevelItem(
                            achievement: achievement,
                            levelIndex: i,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ).withScrollFade(backgroundColor: colors.cardBackground),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUser = ref.watch(currentUserProvider);
    final achievementsAsync = ref.watch(achievementsProvider);
    final streak = ref.watch(streakProvider).valueOrNull;

    final achievements = achievementsForDisplay(
      achievementsAsync.valueOrNull ?? const [],
    );
    final unlockedCount = achievements.where((a) => a.isUnlocked).length;
    final totalCount = achievements.length;

    final screen = Scaffold(
      backgroundColor: colors.background,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
          systemStatusBarContrastEnforced: false,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: isDark
              ? Brightness.light
              : Brightness.dark,
          systemNavigationBarDividerColor: Colors.transparent,
          systemNavigationBarContrastEnforced: false,
        ),
        child: AppTabBody(
          header: AppTabHeader(
            title: appL10n.profile,
            actions: [
              const NotificationsBellButton(),
              const SupportChatChromeButton(),
              Builder(
                builder: (context) {
                  void openSettings() {
                    HapticFeedbackHelper.tap();
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const SettingsScreen(),
                      ),
                    );
                  }

                  return Semantics(
                    button: true,
                    label: appL10n.settings,
                    onTap: openSettings,
                    excludeSemantics: true,
                    child: Tooltip(
                      message: appL10n.settings,
                      child: AppChromeIconButton(
                        icon: Icons.settings_outlined,
                        onTap: openSettings,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              AppDimensions.screenPadding,
              AppScrollFade.headerInset,
              AppDimensions.screenPadding,
              MediaQuery.paddingOf(context).bottom + AppDimensions.spacingXXXL,
            ),
            children: [
              _AccountCard(profile: currentUser),
              if (currentUser != null)
                ValueListenableBuilder<bool>(
                  valueListenable: ProgressSyncService.instance.waitingForSync,
                  builder: (context, waiting, _) => waiting
                      ? Padding(
                          padding: const EdgeInsets.only(
                            top: AppDimensions.spacingS,
                          ),
                          child: Text(
                            appL10n.progressSyncDeferred,
                            style: TextStyle(color: colors.secondaryText),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              const SizedBox(height: AppDimensions.spacingM),

              // Премиум-баннер
              if (CountryConfig.storeSales) const PremiumBannerCard(),
              const ProfileNoticeBanners(),
              if (streak != null) ...[
                const SizedBox(height: AppDimensions.spacingM),
                StreakCard(streak: streak),
              ],
              const SizedBox(height: AppDimensions.spacingXL),

              Wrap(
                spacing: AppDimensions.spacingS,
                runSpacing: AppDimensions.spacingXS,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      appL10n.achievements,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.3,
                        color: colors.primaryText,
                      ),
                    ),
                  ),
                  if (achievements.isNotEmpty)
                    Text(
                      appL10n.achievementsEarnedCount(
                        unlockedCount,
                        totalCount,
                      ),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: unlockedCount > 0
                            ? colors.accent
                            : colors.secondaryText,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppDimensions.spacingM),
              if (achievements.isEmpty && achievementsAsync.hasError)
                InlineLoadError(
                  message: appL10n.dataLoadError,
                  action: TextButton(
                    onPressed: () => ref.invalidate(achievementsProvider),
                    child: Text(appL10n.studyRetry),
                  ),
                )
              else if (achievements.isEmpty && achievementsAsync.isLoading)
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    semanticsLabel: appL10n.appLoading,
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    // Keep the labels readable on narrow phones and use the
                    // spare width on tablets for an extra column.
                    const gap = AppDimensions.spacingM;
                    final minWidth =
                        104 + MediaQuery.textScalerOf(context).scale(15) * 2;
                    final columns =
                        ((constraints.maxWidth + gap) / (minWidth + gap))
                            .floor()
                            .clamp(1, 3);
                    return Column(
                      spacing: gap,
                      children: [
                        for (
                          var row = 0;
                          row < achievements.length;
                          row += columns
                        )
                          IntrinsicHeight(
                            child: Row(
                              spacing: gap,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var col = 0; col < columns; col++)
                                  Expanded(
                                    child: row + col < achievements.length
                                        ? _AchievementGridCell(
                                            achievement:
                                                achievements[row + col],
                                            onTap: () {
                                              HapticFeedbackHelper.tap();
                                              _showAchievementDetails(
                                                context,
                                                achievements[row + col],
                                              );
                                            },
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
    return AppContentFrame(
      maxWidth: AppContentFrame.readingWidth,
      child: screen,
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.profile});

  final UserProfile? profile;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final user = profile;
    final subtitle = user?.email ?? appL10n.signInCardSubtitle;
    void open() {
      if (user == null) {
        AuthModalSheet.show(context);
      } else {
        ProfileModalSheet.show(context, user);
      }
    }

    return Semantics(
      button: true,
      child: AppPressFeedback(
        pressedScale: .975,
        child: Material(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: open,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  if (user != null)
                    UserAvatar.profile(user, size: 48)
                  else
                    const UserAvatar(useDefault: true, size: 48),
                  const SizedBox(width: AppDimensions.spacingM),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? appL10n.signInCardTitle,
                          maxLines: user != null ? 1 : null,
                          overflow: user != null ? TextOverflow.ellipsis : null,
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                            color: colors.primaryText,
                          ),
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            textDirection: user != null
                                ? TextDirection.ltr
                                : null,
                            maxLines: user != null ? 1 : null,
                            overflow: user != null
                                ? TextOverflow.ellipsis
                                : null,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              color: colors.secondaryText,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spacingS),
                  Icon(
                    user == null
                        ? Icons.arrow_forward_rounded
                        : Icons.edit_outlined,
                    size: 20,
                    color: colors.accent,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AchievementGridCell extends StatelessWidget {
  final AchievementProgress achievement;
  final VoidCallback onTap;

  const _AchievementGridCell({required this.achievement, required this.onTap});

  static const double _badgeSize = 116;
  static const double _badgeTop = 16;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final title = achievementTitle(achievement.id);
    final semanticsLabel = appL10n.achievementSemanticsLabel(
      title,
      achievement.level,
      achievement.levels.length,
    );
    final unlocked = achievement.isUnlocked;
    final metal = TierMetal.of(achievement.level);
    final next = achievement.nextTarget;
    final progress = achievement.nextLevelProgress;

    final Widget card = Material(
      color: unlocked ? Colors.transparent : colors.cardBackground,
      borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, _badgeTop, 12, 14),
          child: Column(
            children: [
              AchievementBadge(
                id: achievement.id,
                imageLevel: achievement.level == 0 ? 1 : achievement.level,
                unlocked: unlocked,
                size: _badgeSize,
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryText,
                ),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              const SizedBox(height: 10),
              // Сегменты — уровни; следующий заполняется по прогрессу.
              TierLevelBar(
                level: achievement.level,
                total: achievement.levels.length,
                progress: progress,
                fill: unlocked ? metal.ink(isDark) : colors.accent,
                track: colors.statisticsTrack,
              ),
              const SizedBox(height: 8),
              Text(
                unlocked
                    ? achievementMetalName(achievement.level)
                    // У «Покорителя рейтинга» цель — место, а не число.
                    : achievement.id == AchievementId.rank
                    ? _rankLevelLabel(0)
                    : appL10n.achievementProgressFormat(
                        achievement.value,
                        next ?? 0,
                      ),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: unlocked ? FontWeight.w600 : FontWeight.w400,
                  color: unlocked ? metal.ink(isDark) : colors.secondaryText,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
    return Semantics(
      label: semanticsLabel,
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      child: unlocked
          ? AchievementTierBackground(
              level: achievement.level,
              focus: achievementFocus(achievement.id),
              badgeSize: _badgeSize,
              badgeTop: _badgeTop,
              radius: AppDimensions.cardRadius,
              child: card,
            )
          : card,
    );
  }
}

/// Шапка листа деталей: крупный значок без рамки; у полученного — свет и
/// лучи цвета металла, уходящие в прозрачность.
class _AchievementSheetHero extends StatelessWidget {
  const _AchievementSheetHero({required this.achievement});

  final AchievementProgress achievement;

  static const double _badgeSize = 156;
  static const double _height = 188;

  @override
  Widget build(BuildContext context) {
    final badge = AchievementBadge(
      id: achievement.id,
      imageLevel: achievement.level == 0 ? 1 : achievement.level,
      unlocked: achievement.isUnlocked,
      size: _badgeSize,
    );
    if (!achievement.isUnlocked) {
      return SizedBox(
        height: _height,
        child: Center(child: badge),
      );
    }
    return AchievementTierAura(
      level: achievement.level,
      focus: achievementFocus(achievement.id),
      badgeSize: _badgeSize,
      height: _height,
      child: badge,
    );
  }
}

class _AchievementLevelItem extends StatelessWidget {
  final AchievementProgress achievement;
  final int levelIndex;

  const _AchievementLevelItem({
    required this.achievement,
    required this.levelIndex,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final levelNum = levelIndex + 1;
    final target = achievement.levels[levelIndex];
    final isLevelUnlocked = achievement.level >= levelNum;
    final current = math.min(achievement.value, target);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AchievementBadge(
          id: achievement.id,
          imageLevel: levelNum,
          unlocked: isLevelUnlocked,
          size: 72,
        ),
        const SizedBox(height: 8),
        Text(
          // У «Покорителя рейтинга» цель — место, а не число: «Топ-10».
          achievement.id == AchievementId.rank
              ? _rankLevelLabel(levelIndex)
              : appL10n.achievementProgressFormat(current, target),
          style: TextStyle(fontSize: 12, color: colors.secondaryText),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        // Короткая полоска под значком (его ширины), а не на всю колонку.
        SizedBox(
          width: 72,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0,
              minHeight: 4,
              color: isLevelUnlocked ? colors.greenStroke : colors.accent,
              backgroundColor: colors.statisticsTrack,
            ),
          ),
        ),
      ],
    );
  }
}
