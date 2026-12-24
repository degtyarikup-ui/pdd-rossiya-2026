import 'package:pdd_israel/core/layout/app_content_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/data/sources/questions_data_source.dart';
import 'package:pdd_israel/presentation/screens/signs/signs_screen.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_israel/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_israel/presentation/widgets/app_loading_indicator.dart';
import 'package:pdd_israel/presentation/widgets/app_pill_search_field.dart';
import 'package:pdd_israel/core/utils/safe_user_message.dart';

/// Вкладка «ПДД»: разделы правил из контента страны
/// (assets/countries/{code}/questions/pdd_sections.json) и знаки/разметка.
class PddScreen extends ConsumerStatefulWidget {
  const PddScreen({super.key});

  @override
  ConsumerState<PddScreen> createState() => _PddScreenState();
}

class _PddScreenState extends ConsumerState<PddScreen> {
  int _subTab = 0; // 0: Правила, 1: Знаки и разметка
  final TextEditingController _searchController = TextEditingController();
  late Future<List<Map<String, String>>> _sectionsFuture;
  String _query = '';

  @override
  void initState() {
    super.initState();
    final lang = ref.read(appSettingsProvider).effectiveLanguageCode;
    _sectionsFuture = QuestionsDataSource().loadPddSections(lang);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appSettingsProvider.select((s) => s.effectiveLanguageCode), (
      prev,
      next,
    ) {
      if (prev != next) {
        setState(() {
          _sectionsFuture = QuestionsDataSource().loadPddSections(next);
        });
      }
    });
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final double topInset = MediaQuery.paddingOf(context).top;

    return AppContentFrame(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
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
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppDimensions.screenPadding,
                topInset + 16,
                AppDimensions.screenPadding,
                8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (Navigator.of(context).canPop()) ...[
                        AppChromeIconButton(
                          icon: Icons.arrow_back_ios_new_rounded,
                          onTap: () {
                            HapticFeedbackHelper.tap();
                            Navigator.pop(context);
                          },
                        ),
                        const SizedBox(width: AppDimensions.spacingM),
                      ],
                      Expanded(
                        child: Text(
                          appL10n.pdd,
                          textAlign: TextAlign.start,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                            color: colors.primaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: colors.gray,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildSubTabButton(
                            index: 0,
                            title: appL10n.rules,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _buildSubTabButton(
                            index: 1,
                            title: appL10n.signsAndMarkup,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_subTab == 0) ...[
                    const SizedBox(height: AppDimensions.spacingS),
                    AppPillSearchField(
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      hintText: appL10n.search,
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: _subTab == 0
                  ? _buildRulesContent()
                  : const SignsScreen(showHeader: false),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubTabButton({required int index, required String title}) {
    final colors = AppColors.of(context);
    final isSelected = _subTab == index;
    return GestureDetector(
      onTap: () {
        HapticFeedbackHelper.tap();
        setState(() => _subTab = index);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? colors.cardBackground : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? colors.primaryText : colors.secondaryText,
          ),
        ),
      ),
    );
  }

  Widget _buildRulesContent() {
    final colors = AppColors.of(context);
    return FutureBuilder<List<Map<String, String>>>(
      future: _sectionsFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.screenPadding),
              child: Text(
                dataLoadErrorMessage(snapshot.error),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: colors.secondaryText,
                ),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: AppLoadingIndicator());
        }

        final normalizedQuery = _query.trim().toLowerCase().replaceAll(
          'ё',
          'е',
        );
        final filteredSections = snapshot.data!.where((section) {
          if (normalizedQuery.isEmpty) return true;
          final title = (section['title'] ?? '').toLowerCase().replaceAll(
            'ё',
            'е',
          );
          final content = (section['content'] ?? '').toLowerCase().replaceAll(
            'ё',
            'е',
          );
          return title.contains(normalizedQuery) ||
              content.contains(normalizedQuery);
        }).toList();

        if (filteredSections.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.screenPadding),
              child: Text(
                appL10n.pddSearchEmpty,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: colors.secondaryText,
                ),
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.screenPadding,
            AppScrollFade.headerInset + AppDimensions.screenPadding,
            AppDimensions.screenPadding,
            AppDimensions.screenPadding,
          ),
          children: [
            ...filteredSections.map((section) {
              return Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.spacingM),
                child: _buildPddSection(
                  context,
                  section['title']!,
                  section['content']!,
                ),
              );
            }),
          ],
        ).withScrollFade(underHeader: true);
      },
    );
  }

  Widget _buildPddSection(BuildContext context, String title, String content) {
    final colors = AppColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        onTap: () {
          HapticFeedbackHelper.tap();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PddDetailScreen(title: title, content: content),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacingL,
            vertical: 20,
          ),
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryText,
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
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

class PddDetailScreen extends StatefulWidget {
  final String title;
  final String content;

  /// Номер пункта, к которому нужно прокрутить и который надо выделить —
  /// когда экран открыт по ссылке из разбора вопроса. null — обычный вход
  /// из списка разделов, тогда открываем с начала.
  final String? highlightPoint;

  const PddDetailScreen({
    super.key,
    required this.title,
    required this.content,
    this.highlightPoint,
  });

  @override
  State<PddDetailScreen> createState() => _PddDetailScreenState();
}

class _PddDetailScreenState extends State<PddDetailScreen> {
  final GlobalKey _highlightKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.highlightPoint != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _highlightKey.currentContext;
        if (ctx == null) return;
        AppScrollFade.reveal(
          ctx,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      });
    }
  }

  /// Номер пункта в начале блока: «13.11.» → 13.11, «13.11.1.» → 13.11.1.
  static final RegExp _leadingPoint = RegExp(
    r'^(\d{1,2}(?:\.\d{1,2}){1,3})[.\s]',
  );

  bool _isTarget(String block) {
    final point = widget.highlightPoint;
    if (point == null) return false;
    return _leadingPoint.firstMatch(block)?.group(1) == point;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final title = widget.title;
    final blocks = widget.content
        .split('\n\n')
        .map((block) => block.trim())
        .where((block) => block.isNotEmpty)
        .toList();

    return AppContentFrame(
      maxWidth: AppContentFrame.readingWidth,
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: AppHeaderColumn(
            children: [
              Padding(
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
                        title,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          height: 1.0,
                          color: colors.primaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.screenPadding,
                    AppScrollFade.headerInset,
                    AppDimensions.screenPadding,
                    24,
                  ),
                  // ignore: deprecated_member_use
                  cacheExtent: 100000.0,
                  children: [
                    ...blocks.map((block) {
                      final target = _isTarget(block);
                      // The local study reference stores one Q&A per block.
                      final breakAt = block.indexOf('\n');
                      return Padding(
                        key: target ? _highlightKey : null,
                        padding: const EdgeInsets.only(
                          bottom: AppDimensions.spacingM,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(AppDimensions.spacingL),
                          decoration: BoxDecoration(
                            color: colors.cardBackground,
                            borderRadius: BorderRadius.circular(
                              AppDimensions.cardRadius,
                            ),
                            border: target
                                ? Border.all(color: colors.accent, width: 2)
                                : null,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (breakAt > 0) ...[
                                Text(
                                  block.substring(0, breakAt),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    height: 1.35,
                                    color: colors.primaryText,
                                  ),
                                ),
                                const SizedBox(height: AppDimensions.spacingS),
                              ],
                              Text(
                                breakAt > 0
                                    ? block.substring(breakAt + 1)
                                    : block,
                                style: TextStyle(
                                  fontSize: 15,
                                  height: 1.5,
                                  color: colors.primaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ).withScrollFade(underHeader: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
