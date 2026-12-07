import 'package:pdd_app/core/layout/app_content_frame.dart';
import 'package:pdd_app/presentation/screens/school_group_screen.dart';
import 'dart:math' as math;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/data/models/achievement.dart';
import 'package:pdd_app/data/models/rating_models.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/progress_sync_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/rating/rating_screen.dart';
import 'package:pdd_app/presentation/widgets/league_badge.dart';
import 'package:pdd_app/presentation/widgets/user_avatar.dart';
import 'package:pdd_app/presentation/widgets/achievement_labels.dart';
import 'package:pdd_app/presentation/screens/profile/widgets/achievement_badge.dart';
import 'package:pdd_app/presentation/screens/profile/widgets/achievement_tier_style.dart';
import 'package:pdd_app/presentation/screens/settings/settings_screen.dart';
import 'package:pdd_app/presentation/screens/support/support_chat_screen.dart';
import 'package:pdd_app/presentation/widgets/notifications_bell_button.dart';
import 'package:pdd_app/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_app/presentation/widgets/auth_modal_sheet.dart';
import 'package:pdd_app/presentation/widgets/premium_banner_card.dart';
import 'package:pdd_app/presentation/widgets/profile_notice_banner.dart';
import 'package:pdd_app/presentation/widgets/profile_modal_sheet.dart';
import 'package:pdd_app/presentation/widgets/streak_widgets.dart';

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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final double topInset = MediaQuery.paddingOf(context).top;
    final currentUser = ref.watch(currentUserProvider);
    final achievementsAsync = ref.watch(achievementsProvider);
    final streak = ref.watch(streakProvider).valueOrNull;

    final achievements = achievementsForDisplay(
      achievementsAsync.valueOrNull ?? const [],
    );
    final unlockedCount = achievements.where((a) => a.isUnlocked).length;
    final totalCount = achievements.length;

    return AppContentFrame(
      maxWidth: AppContentFrame.readingWidth,
      child: Scaffold(
        backgroundColor: colors.background,
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
            statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
            systemStatusBarContrastEnforced: false,
            systemNavigationBarColor: colors.cardBackground,
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
          ),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              AppDimensions.screenPadding,
              topInset + 16,
              AppDimensions.screenPadding,
              32,
            ),
            children: [
              // Шапка: заголовок слева, кнопка-шестерёнка справа
              Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.spacingL),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        appL10n.profile,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: colors.primaryText,
                        ),
                      ),
                    ),
                    const NotificationsBellButton(),
                    const SizedBox(width: AppDimensions.spacingS),
                    AppChromeIconButton(
                      icon: Icons.chat_bubble_outline_rounded,
                      onTap: () {
                        HapticFeedbackHelper.tap();
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const SupportChatScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: AppDimensions.spacingS),
                    AppChromeIconButton(
                      icon: Icons.settings_outlined,
                      onTap: () {
                        HapticFeedbackHelper.tap();
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const SettingsScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              // Карточка аккаунта
              if (currentUser != null) ...[
                _UserProfileCard(
                  profile: currentUser,
                  leagueTier: ref.watch(ratingOverviewProvider)?.league.tier,
                ),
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
              ] else ...[
                const _SignInCard(),
                const SizedBox(height: AppDimensions.spacingM),
              ],

              // Премиум-баннер
              const PremiumBannerCard(),
              const ProfileNoticeBanners(),
              const SizedBox(height: AppDimensions.spacingS),
              Material(
                color: colors.cardBackground,
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: const Icon(Icons.school_outlined),
                  title: Text(appL10n.studentSchoolTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SchoolGroupScreen(),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spacingM),

              // Лига и трофеи
              _RatingProfileCard(
                overview: ref.watch(ratingOverviewProvider),
                isSignedIn: currentUser != null,
              ),
              const SizedBox(height: AppDimensions.spacingXL),

              // Серия дней — над достижениями: привычка рядом с наградами за неё.
              if (streak != null) ...[
                Padding(
                  padding: const EdgeInsets.only(
                    left: AppDimensions.spacingXS,
                    bottom: AppDimensions.spacingS,
                  ),
                  child: Text(
                    appL10n.streakTitle,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.secondaryText,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                StreakCard(streak: streak),
                const SizedBox(height: AppDimensions.spacingXL),
              ],

              // Раздел «Достижения»
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      left: AppDimensions.spacingXS,
                      bottom: AppDimensions.spacingS,
                    ),
                    child: Text(
                      appL10n.achievements,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colors.secondaryText,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(
                      right: AppDimensions.spacingXS,
                      bottom: AppDimensions.spacingS,
                    ),
                    child: Text(
                      appL10n.achievementsEarnedCount(
                        unlockedCount,
                        totalCount,
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: unlockedCount > 0
                            ? colors.accent
                            : colors.secondaryText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.spacingS),

              // Сетка значков: 2 колонки, карточки в ряду одной высоты
              // (IntrinsicHeight), без фиксированной высоты — крупный
              // системный шрифт просто делает ряд выше.
              for (var row = 0; row < achievements.length; row += 2) ...[
                if (row > 0) const SizedBox(height: 12),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var col = 0; col < 2; col++) ...[
                        if (col > 0) const SizedBox(width: 12),
                        Expanded(
                          child: row + col < achievements.length
                              ? _AchievementGridCell(
                                  achievement: achievements[row + col],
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
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _UserProfileCard extends StatelessWidget {
  final UserProfile profile;
  final int? leagueTier;

  const _UserProfileCard({required this.profile, this.leagueTier});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return GestureDetector(
      onTap: () => ProfileModalSheet.show(context, profile),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        ),
        child: Row(
          children: [
            UserAvatar(
              url: profile.avatarUrl,
              useDefault: profile.useDefaultAvatar,
              leagueTier: leagueTier,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: colors.primaryText,
                    ),
                  ),
                  if (profile.email.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(
                      profile.email,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: colors.secondaryText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: colors.secondaryText,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _SignInCard extends StatelessWidget {
  const _SignInCard();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return GestureDetector(
      onTap: () => AuthModalSheet.show(context),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.searchFieldFill,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.account_circle_outlined,
                color: colors.secondaryText,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appL10n.signInCardTitle,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    appL10n.signInCardSubtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: colors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: colors.secondaryText,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _RatingProfileCard extends StatelessWidget {
  const _RatingProfileCard({required this.overview, required this.isSignedIn});

  final RatingOverview? overview;
  final bool isSignedIn;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tier = isSignedIn ? (overview?.league.tier ?? 1) : 3;
    final style = LeagueStyle.of(tier);
    final leagueName = LeagueStyle.localizedName(tier);
    final fmt = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final medals = overview?.medals ?? const RatingMedals();
    final rank = overview?.cohort.me?.rank;
    final bestSeason = overview?.bestSeasonRank;

    return Material(
      color: colors.cardBackground,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: const ValueKey('profile-rating-card'),
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedbackHelper.tap();
          unawaited(RatingScreen.show(context));
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: style.primary.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              LeagueEmblem(tier: tier, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appL10n.ratingProfileCardTitle,
                      style: TextStyle(
                        fontFamily: 'Onest',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      !isSignedIn
                          ? appL10n.ratingGuestTitle
                          : rank != null && rank > 0
                          ? '${appL10n.ratingHomeLeaguePlace(leagueName, rank)} · ${fmt.format(overview!.weekScore)}'
                          : leagueName,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: style.primary,
                      ),
                    ),
                    if (isSignedIn &&
                        (medals.total > 0 || bestSeason != null)) ...[
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (medals.total > 0)
                            appL10n.ratingMedalsSummary(
                              medals.gold,
                              medals.silver,
                              medals.bronze,
                            ),
                          if (bestSeason != null)
                            appL10n.ratingBestSeasonRank(bestSeason),
                        ].join(' · '),
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.secondaryText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: colors.secondaryText,
                size: 20,
              ),
            ],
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
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              const SizedBox(height: 10),
              // Сегменты — уровни; следующий заполняется по прогрессу.
              TierLevelBar(
                level: achievement.level,
                total: achievement.levels.length,
                progress: progress,
                fill: unlocked ? metal.ink(isDark) : colors.accent,
                track: colors.searchFieldFill,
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
              color: isLevelUnlocked ? colors.green : colors.accent,
              backgroundColor: colors.searchFieldFill,
            ),
          ),
        ),
      ],
    );
  }
}
