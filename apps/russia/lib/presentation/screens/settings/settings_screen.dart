import 'package:pdd_app/data/services/onboarding_service.dart';
import 'package:pdd_app/core/config/school_pilot.dart';
import 'package:pdd_app/core/layout/app_content_frame.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_app/core/config/country_config.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/data/models/app_settings.dart';
import 'package:pdd_app/data/models/ticket_category.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/notification_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/core/config/build_info.dart';
import 'package:pdd_app/presentation/screens/onboarding/onboarding_screen.dart';
import 'package:pdd_app/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_app/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_app/presentation/widgets/app_toast.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pdd_app/presentation/screens/pdd/pdd_screen.dart';
import 'package:pdd_app/presentation/screens/school_group_screen.dart';
import 'package:pdd_app/presentation/screens/support/support_chat_screen.dart';
import 'package:pdd_app/presentation/widgets/referral_modal_sheet.dart';
import 'package:pdd_app/presentation/widgets/promo_code_sheet.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String? _appVersionText;
  String? _gitCommit;

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      final build = info.buildNumber.isNotEmpty ? ' (${info.buildNumber})' : '';
      final commit = await BuildInfo.getGitCommit(packageInfo: info);
      if (!mounted) return;
      setState(() {
        _appVersionText = '${info.version}$build';
        _gitCommit = commit.isNotEmpty ? commit : null;
      });
    } catch (_) {}
  }

  Future<void> _showPacePicker() async {
    HapticFeedbackHelper.tap();
    final service = OnboardingService.instance;
    final pace = await showModalBottomSheet<OnboardingPace>(
      context: context,
      backgroundColor: AppColors.of(context).cardBackground,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                appL10n.onboardingSetupPaceOnlyTitle,
                style: Theme.of(sheet).textTheme.titleMedium,
              ),
              const SizedBox(height: AppDimensions.spacingM),
              for (final option in OnboardingPace.values)
                _ThemeOptionTile(
                  icon: Icons.timer_outlined,
                  label: appL10n.onboardingPaceMinutes(option.minutesPerDay),
                  selected: service.pace == option,
                  onTap: () => Navigator.pop(sheet, option),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || pace == null || pace == service.pace) return;
    try {
      await service.setPace(pace);
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        AppToast.show(
          context,
          appL10n.onboardingPlanSaveFailed,
          type: AppToastType.error,
        );
      }
    }
  }

  Future<void> _showThemePicker(
    AppSettings settings,
    AppSettingsController controller,
  ) async {
    HapticFeedbackHelper.tap();
    final colors = AppColors.of(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.cardBackground,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.screenPadding,
            0,
            AppDimensions.screenPadding,
            AppDimensions.spacingL,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppDimensions.spacingM,
                ),
                child: Text(
                  appL10n.themeChoose,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryText,
                  ),
                ),
              ),
              _ThemeOptionTile(
                icon: Icons.brightness_auto_rounded,
                label: appL10n.themeSystem,
                selected: settings.themeMode == ThemeMode.system,
                onTap: () {
                  HapticFeedbackHelper.select();
                  controller.setThemeMode(ThemeMode.system);
                  Navigator.pop(sheetCtx);
                },
              ),
              const SizedBox(height: AppDimensions.spacingS),
              _ThemeOptionTile(
                icon: Icons.light_mode_outlined,
                label: appL10n.themeLight,
                selected: settings.themeMode == ThemeMode.light,
                onTap: () {
                  HapticFeedbackHelper.select();
                  controller.setThemeMode(ThemeMode.light);
                  Navigator.pop(sheetCtx);
                },
              ),
              const SizedBox(height: AppDimensions.spacingS),
              _ThemeOptionTile(
                icon: Icons.dark_mode_outlined,
                label: appL10n.themeDark,
                selected: settings.themeMode == ThemeMode.dark,
                onTap: () {
                  HapticFeedbackHelper.select();
                  controller.setThemeMode(ThemeMode.dark);
                  Navigator.pop(sheetCtx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showLanguagePicker(
    AppSettings settings,
    AppSettingsController controller,
  ) async {
    HapticFeedbackHelper.tap();
    final colors = AppColors.of(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.cardBackground,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.screenPadding,
            0,
            AppDimensions.screenPadding,
            AppDimensions.spacingL,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppDimensions.spacingM,
                ),
                child: Text(
                  appL10n.languageSetting,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryText,
                  ),
                ),
              ),
              _ThemeOptionTile(
                icon: Icons.brightness_auto_rounded,
                label: appL10n.languageSystem,
                selected: settings.languageCode == 'system',
                onTap: () {
                  HapticFeedbackHelper.select();
                  controller.setLanguageCode('system');
                  Navigator.pop(sheetCtx);
                },
              ),
              const SizedBox(height: AppDimensions.spacingS),
              _ThemeOptionTile(
                icon: Icons.language_rounded,
                label: 'Русский',
                selected: settings.languageCode == 'ru',
                onTap: () {
                  HapticFeedbackHelper.select();
                  controller.setLanguageCode('ru');
                  Navigator.pop(sheetCtx);
                },
              ),
              const SizedBox(height: AppDimensions.spacingS),
              _ThemeOptionTile(
                icon: Icons.language_rounded,
                label: 'English',
                selected: settings.languageCode == 'en',
                onTap: () {
                  HapticFeedbackHelper.select();
                  controller.setLanguageCode('en');
                  Navigator.pop(sheetCtx);
                },
              ),
              const SizedBox(height: AppDimensions.spacingS),
              _ThemeOptionTile(
                icon: Icons.language_rounded,
                label: 'Қазақша',
                selected: settings.languageCode == 'kk',
                onTap: () {
                  HapticFeedbackHelper.select();
                  controller.setLanguageCode('kk');
                  Navigator.pop(sheetCtx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSupportChat() {
    HapticFeedbackHelper.tap();
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const SupportChatScreen()),
    );
  }

  Future<void> _openPrivacyPolicy() async {
    final url = CountryConfig.current.privacyUrl;
    if (url.isEmpty) return;
    HapticFeedbackHelper.tap();
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      AppToast.show(context, appL10n.linkOpenFailed, type: AppToastType.error);
    }
  }

  Future<void> _openTermsOfUse() async {
    final url = CountryConfig.current.termsUrl;
    if (url.isEmpty) return;
    HapticFeedbackHelper.tap();
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      AppToast.show(context, appL10n.linkOpenFailed, type: AppToastType.error);
    }
  }

  Future<void> _toggleTicketCategory() async {
    HapticFeedbackHelper.select();
    final settings = ref.read(appSettingsProvider);
    final next = settings.ticketCategory == TicketCategory.ab
        ? TicketCategory.cd
        : TicketCategory.ab;
    await ref.read(appSettingsProvider.notifier).setTicketCategory(next);
  }

  Future<void> _handleResetStats() async {
    HapticFeedbackHelper.tap();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(appL10n.resetStats),
        scrollable: true,
        content: Text(appL10n.resetStatsDetail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(appL10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFED4621),
            ),
            child: Text(appL10n.reset),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final dataSource = ref.read(progressDataSourceProvider);
    await dataSource.resetAllProgress();
    unawaited(StreakNotifier.instance.cancelStreakReminder());
    if (!mounted) return;
    ref.read(appDataRefreshProvider.notifier).state++;
    ref.invalidate(statsProvider);
    ref.invalidate(favoriteQuestionsProvider);

    if (!mounted) return;

    HapticFeedbackHelper.success();
    AppToast.show(context, appL10n.statsReset, type: AppToastType.success);
  }

  void _showOnboardingPreview() {
    if (!kDebugMode) return;
    HapticFeedbackHelper.tap();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => OnboardingScreen(
          preview: true,
          onCompleted: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final settings = ref.watch(appSettingsProvider);
    final settingsController = ref.read(appSettingsProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
          child: AppHeaderColumn(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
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
                          appL10n.settings,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: colors.primaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.screenPadding,
                    AppScrollFade.headerInset,
                    AppDimensions.screenPadding,
                    32,
                  ),
                  children: [
                    _buildSectionTitle(appL10n.interfaceSection),
                    _buildSectionCard(
                      children: [
                        _buildSettingItem(
                          icon: Icons.language_rounded,
                          title: appL10n.languageSetting,
                          trailing: _buildLanguageBadge(settings),
                          onTap: () =>
                              _showLanguagePicker(settings, settingsController),
                        ),
                        _buildDivider(),
                        _buildSettingItem(
                          icon: Icons.palette_outlined,
                          title: appL10n.themeSetting,
                          trailing: _buildThemeBadge(settings),
                          onTap: () =>
                              _showThemePicker(settings, settingsController),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.spacingXL),

                    _buildSectionTitle(appL10n.preparation),
                    _buildSectionCard(
                      children: [
                        _buildSettingItem(
                          icon: Icons.timer_outlined,
                          title: appL10n.onboardingSetupPaceOnlyTitle,
                          subtitle: appL10n.onboardingPaceMinutes(
                            OnboardingService.instance.dailyGoalMinutes,
                          ),
                          onTap: _showPacePicker,
                        ),
                        _buildDivider(),
                        _buildSettingItem(
                          icon: Icons.gavel_outlined,
                          title: appL10n.pdd,
                          subtitle: appL10n.pddSettingsItem,
                          onTap: () {
                            HapticFeedbackHelper.tap();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => Scaffold(
                                  backgroundColor: AppColors.of(
                                    context,
                                  ).background,
                                  body: const PddScreen(),
                                ),
                              ),
                            );
                          },
                        ),
                        if (CountryConfig.current.hasCdCategory) ...[
                          _buildDivider(),
                          _buildSettingItem(
                            icon: Icons.badge_outlined,
                            title: appL10n.ticketCategorySetting,
                            trailing: _buildTicketCategoryBadge(settings),
                            onTap: _toggleTicketCategory,
                          ),
                        ],
                        if (schoolPilotEnabled) ...[
                          _buildDivider(),
                          _buildSettingItem(
                            key: const ValueKey('settings-school-tile'),
                            icon: Icons.school_outlined,
                            title: appL10n.studentSchoolTitle,
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: colors.secondaryText,
                            ),
                            onTap: () {
                              HapticFeedbackHelper.tap();
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const SchoolGroupScreen(),
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppDimensions.spacingXL),

                    _buildSectionTitle(appL10n.soundsAndNotificationsSection),
                    _buildSectionCard(
                      children: [
                        _buildSettingItem(
                          icon: Icons.volume_up_outlined,
                          title: appL10n.soundEffects,
                          trailing: Switch(
                            value: settings.soundEffectsEnabled,
                            onChanged: (value) {
                              HapticFeedbackHelper.select();
                              settingsController.setSoundEffectsEnabled(value);
                            },
                          ),
                        ),
                        if (!kIsWeb) ...[
                          _buildDivider(),
                          _buildSettingItem(
                            icon: Icons.notifications_none_rounded,
                            title: appL10n.notificationsSetting,
                            subtitle: appL10n.notificationsHint,
                            trailing: Switch(
                              value: settings.notificationsEnabled,
                              onChanged: (value) {
                                HapticFeedbackHelper.select();
                                settingsController.setNotificationsEnabled(
                                  value,
                                );
                              },
                            ),
                          ),
                          _buildDivider(),
                          _buildSettingItem(
                            icon: Icons.emoji_events_outlined,
                            title: appL10n.settingsRatingReminders,
                            subtitle: appL10n.settingsRatingRemindersHint,
                            trailing: Switch(
                              value: settings.ratingRemindersEnabled,
                              onChanged: (value) {
                                HapticFeedbackHelper.select();
                                settingsController.setRatingRemindersEnabled(
                                  value,
                                );
                              },
                            ),
                          ),
                        ],
                        if (const bool.fromEnvironment(
                          'ENABLE_REMOTE_PUSH',
                        )) ...[
                          _buildDivider(),
                          _buildSettingItem(
                            icon: Icons.campaign_outlined,
                            title: appL10n.pushMessagesSetting,
                            subtitle: appL10n.pushMessagesHint,
                            trailing: Switch(
                              value: settings.pushMessagesEnabled,
                              onChanged: (value) => settingsController
                                  .setPushMessagesEnabled(value),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppDimensions.spacingXL),

                    _buildSectionTitle(appL10n.dataSection),
                    _buildSectionCard(
                      children: [
                        _buildSettingItem(
                          icon: Icons.restart_alt_rounded,
                          title: appL10n.resetStats,
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: colors.secondaryText,
                          ),
                          onTap: _handleResetStats,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.spacingXL),
                    if (kDebugMode) ...[
                      _buildSectionTitle(appL10n.debugSection),
                      _buildSectionCard(
                        children: [
                          _buildSettingItem(
                            key: const ValueKey(
                              'settings-debug-restart-onboarding',
                            ),
                            icon: Icons.play_circle_outline_rounded,
                            title: appL10n.debugRestartOnboarding,
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: colors.secondaryText,
                            ),
                            onTap: _showOnboardingPreview,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.spacingXL),
                    ],

                    _buildSectionCard(
                      children: [
                        _buildSettingItem(
                          key: const ValueKey('settings-referral-tile'),
                          icon: Icons.card_giftcard_rounded,
                          title: appL10n.referralSettingsTitle,
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: colors.secondaryText,
                          ),
                          onTap: () => ReferralModalSheet.show(context),
                        ),
                        _buildSettingItem(
                          key: const ValueKey('settings-promo-tile'),
                          icon: Icons.confirmation_number_outlined,
                          title: appL10n.promoFieldTitle,
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: colors.secondaryText,
                          ),
                          onTap: () => PromoCodeSheet.show(context),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppDimensions.spacingXXL),
                    // Clean footer links: Tech Support, Terms of Use, and Privacy Policy
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        GestureDetector(
                          onTap: _openSupportChat,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.spacingS,
                              vertical: AppDimensions.spacingS,
                            ),
                            child: Text(
                              appL10n.techSupport,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: colors.secondaryText,
                                decoration: TextDecoration.underline,
                                decorationColor: colors.secondaryText
                                    .withValues(alpha: 0.4),
                              ),
                            ),
                          ),
                        ),
                        if (CountryConfig.current.termsUrl.isNotEmpty) ...[
                          Text(
                            '•',
                            style: TextStyle(
                              color: colors.secondaryText,
                              fontSize: 11,
                            ),
                          ),
                          GestureDetector(
                            onTap: _openTermsOfUse,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppDimensions.spacingS,
                                vertical: AppDimensions.spacingS,
                              ),
                              child: Text(
                                appL10n.termsOfUse,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: colors.secondaryText,
                                  decoration: TextDecoration.underline,
                                  decorationColor: colors.secondaryText
                                      .withValues(alpha: 0.4),
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (CountryConfig.current.privacyUrl.isNotEmpty) ...[
                          Text(
                            '•',
                            style: TextStyle(
                              color: colors.secondaryText,
                              fontSize: 11,
                            ),
                          ),
                          GestureDetector(
                            onTap: _openPrivacyPolicy,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppDimensions.spacingS,
                                vertical: AppDimensions.spacingS,
                              ),
                              child: Text(
                                appL10n.privacyPolicy,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: colors.secondaryText,
                                  decoration: TextDecoration.underline,
                                  decorationColor: colors.secondaryText
                                      .withValues(alpha: 0.4),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (_appVersionText != null) ...[
                      const SizedBox(height: AppDimensions.spacingM),
                      GestureDetector(
                        onLongPress: () {
                          final text = _gitCommit != null
                              ? '${appL10n.appVersion(_appVersionText!)} · $_gitCommit'
                              : appL10n.appVersion(_appVersionText!);
                          Clipboard.setData(ClipboardData(text: text));
                          HapticFeedbackHelper.tap();
                        },
                        child: Text(
                          _gitCommit != null
                              ? '${appL10n.appVersion(_appVersionText!)} · $_gitCommit'
                              : appL10n.appVersion(_appVersionText!),
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.secondaryText.withValues(alpha: 0.6),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ],
                ).withScrollFade(underHeader: true),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        left: AppDimensions.spacingXS,
        bottom: AppDimensions.spacingS,
      ),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: colors.secondaryText,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSectionCard({required List<Widget> children}) {
    final colors = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildSettingItem({
    Key? key,
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final colors = AppColors.of(context);
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacingM,
          vertical: 14,
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: colors.primaryText),
            const SizedBox(width: AppDimensions.spacingM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: colors.primaryText,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: colors.secondaryText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    final colors = AppColors.of(context);
    return Divider(height: 1, thickness: 1, indent: 52, color: colors.divider);
  }

  Widget _buildThemeBadge(AppSettings settings) {
    final colors = AppColors.of(context);
    String label;
    switch (settings.themeMode) {
      case ThemeMode.system:
        label = appL10n.themeSystem;
        break;
      case ThemeMode.light:
        label = appL10n.themeLight;
        break;
      case ThemeMode.dark:
        label = appL10n.themeDark;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.searchFieldFill,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 13, color: colors.secondaryText),
      ),
    );
  }

  Widget _buildLanguageBadge(AppSettings settings) {
    final colors = AppColors.of(context);
    String label;
    if (settings.languageCode == 'system') {
      final effective = settings.effectiveLanguageCode;
      final effectiveName = switch (effective) {
        'en' => 'English',
        'kk' => 'Қазақша',
        _ => 'Русский',
      };
      label = '${appL10n.themeSystem} ($effectiveName)';
    } else {
      switch (settings.languageCode) {
        case 'en':
          label = 'English';
          break;
        case 'kk':
          label = 'Қазақша';
          break;
        case 'ru':
        default:
          label = 'Русский';
          break;
      }
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.searchFieldFill,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 13, color: colors.secondaryText),
      ),
    );
  }

  Widget _buildTicketCategoryBadge(AppSettings settings) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.searchFieldFill,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        settings.ticketCategory.name.toUpperCase(),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: colors.secondaryText,
        ),
      ),
    );
  }
}

class _ThemeOptionTile extends StatelessWidget {
  const _ThemeOptionTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: selected ? colors.accentSurface10 : colors.background,
      borderRadius: BorderRadius.circular(AppDimensions.smallRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.smallRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacingM,
            vertical: 16,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: selected ? colors.accent : colors.secondaryText,
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? colors.accent : colors.primaryText,
                  ),
                ),
              ),
              if (selected)
                Icon(Icons.check_rounded, color: colors.accent, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
