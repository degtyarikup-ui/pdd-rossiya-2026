import 'package:pdd_israel/presentation/widgets/study_topic_art.dart';
import 'package:pdd_israel/core/layout/app_content_frame.dart';
import 'package:flutter/material.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/constants/app_strings.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/core/utils/safe_user_message.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/presentation/screens/signs/markup_category_screen.dart';
import 'package:pdd_israel/presentation/screens/signs/sign_detail_screen.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_israel/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_israel/presentation/widgets/app_loading_indicator.dart';
import 'package:pdd_israel/presentation/widgets/app_pill_search_field.dart';

/// Иконка для категории знаков по её названию; для неизвестной категории —
/// запасная иконка.
const Map<String, String> _kSignCategoryIcons = {
  'Предупреждающие знаки': 'warning.svg',
  'Знаки приоритета': 'priority.svg',
  'Запрещающие знаки': 'prohibitory.svg',
  'Предписывающие знаки': 'mandatory.svg',
  'Знаки особых предписаний': 'special_prescriptions.svg',
  'Информационные знаки': 'information.svg',
  'Знаки сервиса': 'service.svg',
  'Знаки дополнительной информации (таблички)': 'additional_info.svg',
  // Казахский и английский: названия категорий берутся из signs_kk/signs_en.
  'Ескерту белгілері': 'warning.svg',
  'Басымдық белгілері': 'priority.svg',
  'Тыйым салу белгілері': 'prohibitory.svg',
  'Міндетті белгілер': 'mandatory.svg',
  'Ерекше нұсқама белгілері': 'special_prescriptions.svg',
  'Ақпараттық белгілер': 'information.svg',
  'Қызмет көрсету белгілері': 'service.svg',
  'Қосымша ақпарат белгілері (тақталар)': 'additional_info.svg',
  'Warning sign': 'warning.svg',
  'Priority signs': 'priority.svg',
  'Prohibition signs': 'prohibitory.svg',
  'Prescriptive signs': 'mandatory.svg',
  'Signs of special regulations': 'special_prescriptions.svg',
  'Information signs': 'information.svg',
  'Service marks': 'service.svg',
  'Additional information signs (plates)': 'additional_info.svg',
};

const String _kSignCategoryFallbackIcon = 'information.svg';

class SignsScreen extends ConsumerStatefulWidget {
  final bool showHeader;
  const SignsScreen({super.key, this.showHeader = true});

  @override
  ConsumerState<SignsScreen> createState() => _SignsScreenState();
}

class _SignsScreenState extends ConsumerState<SignsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  static String _normalize(String s) =>
      s.trim().toLowerCase().replaceAll('ё', 'е');

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  static const Map<String, String> _markupIcons = {
    'Горизонтальная разметка': 'markup_horizontal.svg',
    'Вертикальная разметка': 'markup_vertical.svg',
    'Көлденең таңбалау': 'markup_horizontal.svg',
    'Тік таңбалау': 'markup_vertical.svg',
    'Horizontal marking': 'markup_horizontal.svg',
    'Vertical marking': 'markup_vertical.svg',
  };

  @override
  Widget build(BuildContext context) {
    final signsAsync = ref.watch(signsProvider);
    final markup =
        ref.watch(markupProvider).valueOrNull ??
        const <String, List<Map<String, String>>>{};
    final colors = AppColors.of(context);

    final content = AppHeaderColumn(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppDimensions.screenPadding,
            widget.showHeader ? 16 : 0,
            AppDimensions.screenPadding,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.showHeader) ...[
                SizedBox(
                  width: double.infinity,
                  child: Text(
                    AppStrings.signs,
                    textAlign: TextAlign.start,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                      color: colors.primaryText,
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingS),
              ],
              AppPillSearchField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
              ),
            ],
          ),
        ),
        Expanded(
          child: signsAsync.when(
            data: (signs) {
              final signCategories = <_SignCategoryMeta>[];
              signs.forEach((title, value) {
                if (value is Map && value.isNotEmpty) {
                  final icon =
                      _kSignCategoryIcons[title] ?? _kSignCategoryFallbackIcon;
                  signCategories.add(
                    _SignCategoryMeta(
                      title: title,
                      assetPath: 'assets/images/category_icons/$icon',
                      signs: Map<String, dynamic>.from(value),
                    ),
                  );
                }
              });

              final markupCategories = <_SignCategoryMeta>[];
              markup.forEach((group, entries) {
                if (entries.isNotEmpty) {
                  final icon = _markupIcons[group] ?? 'markup_horizontal.svg';
                  markupCategories.add(
                    _SignCategoryMeta(
                      title: group,
                      assetPath: 'assets/images/category_icons/$icon',
                      markupEntries: entries
                          .map(
                            (e) => MarkupEntry(
                              number: e['number'] ?? '',
                              title: e['title'] ?? '',
                              image: e['image'] ?? '',
                              description: e['description'] ?? '',
                            ),
                          )
                          .toList(),
                    ),
                  );
                }
              });

              final categories = [...signCategories, ...markupCategories];

              final normalizedQuery = _normalize(_query);
              final List<_SignCategoryMeta> filteredCategories;
              if (normalizedQuery.isEmpty) {
                filteredCategories = categories;
              } else {
                filteredCategories = [];
                for (final cat in categories) {
                  final catTitleMatches = _normalize(
                    cat.title,
                  ).contains(normalizedQuery);
                  if (cat.markupEntries != null) {
                    final matchingEntries = cat.markupEntries!.where((e) {
                      return catTitleMatches ||
                          _normalize(e.number).contains(normalizedQuery) ||
                          _normalize(e.title).contains(normalizedQuery) ||
                          _normalize(e.description).contains(normalizedQuery);
                    }).toList();
                    if (matchingEntries.isNotEmpty) {
                      filteredCategories.add(
                        _SignCategoryMeta(
                          title: cat.title,
                          assetPath: cat.assetPath,
                          markupEntries: matchingEntries,
                        ),
                      );
                    }
                  } else {
                    final signsMap = cat.signs is Map
                        ? (cat.signs as Map).cast<String, dynamic>()
                        : <String, dynamic>{};
                    final matchingSigns = <String, dynamic>{};
                    signsMap.forEach((key, val) {
                      if (catTitleMatches) {
                        matchingSigns[key] = val;
                      } else if (val is Map) {
                        final title = _normalize(
                          val['title'] as String? ??
                              val['name'] as String? ??
                              '',
                        );
                        final desc = _normalize(
                          val['description'] as String? ?? '',
                        );
                        final folk = _normalize(
                          val['folkName'] as String? ?? '',
                        );
                        final num = _normalize(key);
                        if (title.contains(normalizedQuery) ||
                            desc.contains(normalizedQuery) ||
                            folk.contains(normalizedQuery) ||
                            num.contains(normalizedQuery)) {
                          matchingSigns[key] = val;
                        }
                      }
                    });
                    if (matchingSigns.isNotEmpty) {
                      filteredCategories.add(
                        _SignCategoryMeta(
                          title: cat.title,
                          assetPath: cat.assetPath,
                          signs: matchingSigns,
                        ),
                      );
                    }
                  }
                }
              }

              if (filteredCategories.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.screenPadding),
                    child: Text(
                      appL10n.nothingFoundTryAnother,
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

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.screenPadding,
                  AppScrollFade.headerInset + AppDimensions.screenPadding,
                  AppDimensions.screenPadding,
                  AppDimensions.screenPadding,
                ),
                itemCount: filteredCategories.length,
                itemBuilder: (context, index) {
                  final category = filteredCategories[index];
                  return Padding(
                    padding: const EdgeInsets.only(
                      bottom: AppDimensions.spacingM,
                    ),
                    child: _buildSignCategory(context, category),
                  );
                },
              ).withScrollFade(underHeader: true);
            },
            loading: () => const Center(child: AppLoadingIndicator()),
            error: (e, _) => Center(child: Text(dataLoadErrorMessage(e))),
          ),
        ),
      ],
    );

    if (!widget.showHeader) {
      return content;
    }

    return AppContentFrame(
      maxWidth: AppContentFrame.readingWidth,
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(child: content),
      ),
    );
  }

  Widget _buildSignCategory(BuildContext context, _SignCategoryMeta category) {
    final colors = AppColors.of(context);
    final signsMap = category.signs is Map<String, dynamic>
        ? category.signs as Map<String, dynamic>
        : <String, dynamic>{};
    final itemCount = category.markupEntries?.length ?? signsMap.length;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        onTap: () {
          HapticFeedbackHelper.tap();
          if (category.markupEntries != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MarkupCategoryScreen(
                  title: category.title,
                  iconAssetPath: category.assetPath,
                  entries: category.markupEntries!,
                ),
              ),
            );
            return;
          }

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SignCategoryScreen(
                categoryName: category.title,
                signs: signsMap,
              ),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(AppDimensions.spacingL),
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (category.markupEntries == null)
                const StudyTopicArt(topicId: 'signs', size: 52)
              else
                SizedBox.square(
                  dimension: 44,
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: SvgPicture.asset(category.assetPath),
                  ),
                ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Text(
                  category.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryText,
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colors.gray,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$itemCount',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.secondaryText,
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.spacingS),
              Icon(Icons.chevron_right_rounded, color: colors.secondaryText),
            ],
          ),
        ),
      ),
    );
  }
}

class SignCategoryScreen extends StatelessWidget {
  final String categoryName;
  final Map<String, dynamic> signs;

  const SignCategoryScreen({
    super.key,
    required this.categoryName,
    required this.signs,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final entries = signs.entries.toList();

    return AppContentFrame(
      maxWidth: AppContentFrame.catalogueWidth,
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
                        categoryName,
                        style: TextStyle(
                          fontSize: 22,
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
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final textScale =
                        MediaQuery.textScalerOf(context).scale(14) / 14;
                    final crossAxisCount = textScale > 1.3
                        ? (width / (152 * textScale)).floor().clamp(1, 5)
                        : width >= 900
                        ? 5
                        : width >= 680
                        ? 4
                        : width >= 430
                        ? 3
                        : 2;

                    return GridView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        AppDimensions.screenPadding,
                        AppScrollFade.headerInset + AppDimensions.screenPadding,
                        AppDimensions.screenPadding,
                        AppDimensions.screenPadding,
                      ),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: AppDimensions.spacingM,
                        crossAxisSpacing: AppDimensions.spacingM,
                        // Reserve a real thumbnail and up to three label lines.
                        mainAxisExtent: 126 + 74 * textScale,
                      ),
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final signNumber = entry.key;
                        final signData = (entry.value is Map)
                            ? (entry.value as Map).cast<String, dynamic>()
                            : <String, dynamic>{};
                        final signName =
                            signData['title'] as String? ??
                            signData['name'] as String? ??
                            signNumber;
                        final rawImage = signData['image'] as String?;
                        final signImage =
                            rawImage != null && rawImage.isNotEmpty
                            ? rawImage.split('/').last
                            : null;

                        return Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              AppDimensions.cardRadius,
                            ),
                            onTap: () {
                              HapticFeedbackHelper.tap();
                              // Для ачивки «Знаток знаков».
                              ProviderScope.containerOf(context, listen: false)
                                  .read(progressDataSourceProvider)
                                  .recordSignViewed(signNumber);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SignDetailScreen(
                                    signNumber: signNumber,
                                    signName: signName,
                                    signImage: signImage,
                                    signDescription:
                                        signData['description'] as String?,
                                    signFolkName:
                                        signData['folkName'] as String?,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.all(
                                AppDimensions.spacingM,
                              ),
                              decoration: BoxDecoration(
                                color: colors.cardBackground,
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.cardRadius,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Center(
                                      child: signImage != null
                                          ? SizedBox(
                                              width: 88,
                                              height: 88,
                                              child: signImage.endsWith('.svg')
                                                  ? SvgPicture.asset(
                                                      '${CountryConfig.current.signImagesDir}/$signImage',
                                                      fit: BoxFit.contain,
                                                    )
                                                  : Image.asset(
                                                      '${CountryConfig.current.signImagesDir}/$signImage',
                                                      fit: BoxFit.contain,
                                                      errorBuilder:
                                                          (
                                                            context,
                                                            error,
                                                            stackTrace,
                                                          ) => Icon(
                                                            Icons.signpost,
                                                            size: 48,
                                                            color: colors
                                                                .secondaryText,
                                                          ),
                                                    ),
                                            )
                                          : Icon(
                                              Icons.signpost,
                                              size: 48,
                                              color: colors.secondaryText,
                                            ),
                                    ),
                                  ),
                                  const SizedBox(
                                    height: AppDimensions.spacingS,
                                  ),
                                  Text(
                                    signNumber,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: colors.accent,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    signName,
                                    textAlign: TextAlign.center,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      height: 1.3,
                                      color: colors.primaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ).withScrollFade(underHeader: true);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SignCategoryMeta {
  final String title;
  final String assetPath;
  final dynamic signs;
  final List<MarkupEntry>? markupEntries;

  const _SignCategoryMeta({
    required this.title,
    required this.assetPath,
    this.signs,
    this.markupEntries,
  });
}
