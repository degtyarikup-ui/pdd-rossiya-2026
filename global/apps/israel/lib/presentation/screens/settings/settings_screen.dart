import 'package:pdd_israel/core/config/school_pilot.dart';
import 'package:pdd_israel/core/layout/app_content_frame.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/data/models/app_settings.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/data/services/notification_service.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/core/config/build_info.dart';
import 'package:pdd_israel/presentation/screens/onboarding/onboarding_screen.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_israel/presentation/widgets/app_section_header.dart';
import 'package:pdd_israel/presentation/widgets/app_toast.dart';
import 'package:pdd_israel/presentation/widgets/license_category_grid.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pdd_israel/presentation/screens/pdd/pdd_screen.dart';
import 'package:pdd_israel/presentation/screens/school_group_screen.dart';
import 'package:pdd_israel/presentation/screens/support/support_chat_screen.dart';
import 'package:pdd_israel/presentation/widgets/referral_modal_sheet.dart';
import 'package:pdd_israel/presentation/widgets/promo_code_sheet.dart';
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

  Future<T?> _showPicker<T>(String title, WidgetBuilder content) {
    final colors = AppColors.of(context);
    return showModalBottomSheet<T>(
      context: context,
      backgroundColor: colors.cardBackground,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 600),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        top: false,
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
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.3,
                    color: colors.primaryText,
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spacingL),
              content(sheetCtx),
            ],
          ),
        ).withScrollFade(backgroundColor: colors.cardBackground),
      ),
    );
  }

  Future<void> _showThemePicker(
    AppSettings settings,
    AppSettingsController controller,
  ) async {
    HapticFeedbackHelper.tap();
    await _showPicker<void>(
      appL10n.themeChoose,
      (sheetCtx) => Column(
        spacing: AppDimensions.spacingS,
        children: [
          for (final mode in ThemeMode.values)
            _OptionTile(
              icon: switch (mode) {
                ThemeMode.system => Icons.brightness_auto_rounded,
                ThemeMode.light => Icons.light_mode_outlined,
                ThemeMode.dark => Icons.dark_mode_outlined,
              },
              label: _themeLabel(mode),
              selected: settings.themeMode == mode,
              onTap: () {
                HapticFeedbackHelper.select();
                controller.setThemeMode(mode);
                Navigator.pop(sheetCtx);
              },
            ),
        ],
      ),
    );
  }

  Future<void> _showLanguagePicker(
    AppSettings settings,
    AppSettingsController controller,
  ) async {
    HapticFeedbackHelper.tap();
    await _showPicker<void>(
      appL10n.languageSetting,
      (sheetCtx) => Column(
        spacing: AppDimensions.spacingS,
        children: [
          for (final code in const ['system', 'ru', 'en', 'he'])
            _OptionTile(
              icon: code == 'system'
                  ? Icons.brightness_auto_rounded
                  : Icons.language_rounded,
              label: code == 'system'
                  ? appL10n.languageSystem
                  : _languageName(code),
              selected: settings.languageCode == code,
              onTap: () {
                HapticFeedbackHelper.select();
                controller.setLanguageCode(code);
                Navigator.pop(sheetCtx);
              },
            ),
        ],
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
      CountryConfig.current.localizedPage(
        url,
        Localizations.localeOf(context).languageCode,
      ),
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
      CountryConfig.current.localizedPage(
        url,
        Localizations.localeOf(context).languageCode,
      ),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      AppToast.show(context, appL10n.linkOpenFailed, type: AppToastType.error);
    }
  }

  Future<void> _toggleTicketCategory() async {
    HapticFeedbackHelper.select();
    final settings = ref.read(appSettingsProvider);
    final next = await _showPicker<TicketCategory>(
      appL10n.ticketCategorySetting,
      (sheetCtx) => LicenseCategoryGrid(
        selected: settings.ticketCategory,
        onSelected: (category) => Navigator.pop(sheetCtx, category),
      ),
    );
    if (next == null || !mounted) return;
    await ref.read(appSettingsProvider.notifier).setTicketCategory(next);
  }

  Future<void> _handleResetStats() async {
    HapticFeedbackHelper.tap();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(appL10n.resetStats),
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
                child: AppSectionHeader(title: appL10n.settings),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    AppDimensions.screenPadding,
                    AppScrollFade.headerInset,
                    AppDimensions.screenPadding,
                    32 + MediaQuery.paddingOf(context).bottom,
                  ),
                  children: [
                    _buildSectionTitle(appL10n.interfaceSection),
                    _buildSectionCard(
                      children: [
                        _buildSettingItem(
                          icon: Icons.language_rounded,
                          title: appL10n.languageSetting,
                          subtitle: _languageLabel(settings),
                          onTap: () =>
                              _showLanguagePicker(settings, settingsController),
                        ),
                        _buildDivider(),
                        _buildSettingItem(
                          icon: Icons.palette_outlined,
                          title: appL10n.themeSetting,
                          subtitle: _themeLabel(settings.themeMode),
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
                          icon: Icons.menu_book_rounded,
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
                            category: settings.ticketCategory,
                            title: appL10n.ticketCategorySetting,
                            subtitle: licenseCategoryName(
                              context,
                              settings.ticketCategory,
                            ),
                            onTap: _toggleTicketCategory,
                          ),
                        ],
                        if (schoolPilotEnabled) ...[
                          _buildDivider(),
                          _buildSettingItem(
                            key: const ValueKey('settings-school-tile'),
                            icon: Icons.school_outlined,
                            title: appL10n.studentSchoolTitle,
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
                        _buildDivider(),
                        _buildSettingItem(
                          icon: Icons.notifications_none_rounded,
                          title: appL10n.notificationsSetting,
                          subtitle: appL10n.notificationsHint,
                          trailing: Switch(
                            value: settings.notificationsEnabled,
                            onChanged: (value) {
                              HapticFeedbackHelper.select();
                              settingsController.setNotificationsEnabled(value);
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
                          destructive: true,
                          title: appL10n.resetStats,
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
                          onTap: () => ReferralModalSheet.show(context),
                        ),
                        _buildSettingItem(
                          key: const ValueKey('settings-promo-tile'),
                          icon: Icons.confirmation_number_outlined,
                          title: appL10n.promoFieldTitle,
                          onTap: () => PromoCodeSheet.show(context),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppDimensions.spacingXXL),
                    _buildSectionCard(
                      children: [
                        _buildSettingItem(
                          icon: Icons.chat_bubble_outline_rounded,
                          title: appL10n.techSupport,
                          onTap: _openSupportChat,
                        ),
                        if (CountryConfig.current.termsUrl.isNotEmpty) ...[
                          _buildDivider(),
                          _buildSettingItem(
                            icon: Icons.description_outlined,
                            title: appL10n.termsOfUse,
                            onTap: _openTermsOfUse,
                            trailing: Icon(
                              Icons.open_in_new_rounded,
                              size: 18,
                              color: colors.secondaryText,
                            ),
                          ),
                        ],
                        if (CountryConfig.current.privacyUrl.isNotEmpty) ...[
                          _buildDivider(),
                          _buildSettingItem(
                            icon: Icons.privacy_tip_outlined,
                            title: appL10n.privacyPolicy,
                            onTap: _openPrivacyPolicy,
                            trailing: Icon(
                              Icons.open_in_new_rounded,
                              size: 18,
                              color: colors.secondaryText,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppDimensions.spacingXL),
                    Text(
                      appL10n.independentNotice,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.secondaryText,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    TextButton(
                      onPressed: () => launchUrl(
                        CountryConfig.current.localizedPage(
                          CountryConfig.current.sourceUrl,
                          Localizations.localeOf(context).languageCode,
                        ),
                        mode: LaunchMode.externalApplication,
                      ),
                      child: Text(
                        appL10n.ministrySource,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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
                            color: colors.secondaryText,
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

  Widget _buildSectionTitle(String title) => Padding(
    padding: const EdgeInsetsDirectional.only(
      start: AppDimensions.spacingXS,
      bottom: AppDimensions.spacingS,
    ),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -.2,
          color: context.colors.primaryText,
        ),
      ),
    ),
  );

  Widget _buildSectionCard({required List<Widget> children}) => Material(
    color: context.colors.cardBackground,
    borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
    clipBehavior: Clip.antiAlias,
    child: Column(children: children),
  );

  Widget _buildSettingItem({
    Key? key,
    IconData? icon,
    TicketCategory? category,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    bool destructive = false,
  }) {
    assert((icon == null) != (category == null));
    final colors = AppColors.of(context);
    final tint = destructive ? colors.red : colors.accent;
    final titleText = Text(
      title,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: destructive ? tint : colors.primaryText,
      ),
    );
    final labels = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        titleText,
        if (subtitle != null) ...[
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 13,
              height: 1.35,
              color: colors.secondaryText,
            ),
          ),
        ],
      ],
    );

    return InkWell(
      key: key,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: destructive ? colors.redLight : colors.accentSurface10,
                borderRadius: BorderRadius.circular(10),
              ),
              child: category == null
                  ? Icon(icon, size: 20, color: tint)
                  : Padding(
                      padding: const EdgeInsets.all(4),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          category.label,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: tint,
                          ),
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: AppDimensions.spacingM),
            Expanded(child: labels),
            const SizedBox(width: AppDimensions.spacingS),
            if (category != null &&
                MediaQuery.textScalerOf(context).scale(15) < 20)
              SizedBox(
                width: 64,
                child: LicenseVehicleArt(category: category, height: 50),
              ),
            trailing ??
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

  Widget _buildDivider() => Divider(
    height: 1,
    thickness: .75,
    indent: 60,
    color: context.colors.divider,
  );

  String _themeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.system => appL10n.themeSystem,
    ThemeMode.light => appL10n.themeLight,
    ThemeMode.dark => appL10n.themeDark,
  };

  String _languageName(String code) => switch (code) {
    'en' => 'English',
    'he' => 'עברית',
    _ => 'Русский',
  };

  String _languageLabel(AppSettings settings) =>
      settings.languageCode == 'system'
      ? '${appL10n.themeSystem} (${_languageName(settings.effectiveLanguageCode)})'
      : _languageName(settings.languageCode);
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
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
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? colors.accentSurface10 : colors.background,
        borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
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
      ),
    );
  }
}
