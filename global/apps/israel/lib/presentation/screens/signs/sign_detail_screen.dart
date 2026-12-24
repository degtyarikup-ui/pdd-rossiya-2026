import 'package:pdd_israel/core/layout/app_content_frame.dart';
import 'package:flutter/material.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_israel/presentation/widgets/app_chrome_icon_button.dart';

class SignDetailScreen extends StatelessWidget {
  final String signNumber;
  final String signName;
  final String? signImage;
  final String? signDescription;

  /// Разговорное имя знака («кирпич», «лежачий полицейский»). Есть далеко
  /// не у всех — показывается только когда оно действительно в ходу.
  final String? signFolkName;

  const SignDetailScreen({
    super.key,
    required this.signNumber,
    required this.signName,
    this.signImage,
    this.signDescription,
    this.signFolkName,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final description = signDescription?.trim();
    final folkName = signFolkName?.trim();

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
                        signNumber,
                        textDirection: TextDirection.ltr,
                        textAlign:
                            Directionality.of(context) == TextDirection.rtl
                            ? TextAlign.right
                            : TextAlign.left,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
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
                  children: [
                    // Israeli titles are full exam questions and can span many lines.
                    Text(
                      signName,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                        color: colors.primaryText,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingL),
                    Container(
                      width: double.infinity,
                      height: 240,
                      decoration: BoxDecoration(
                        color: colors.cardBackground,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.cardRadius,
                        ),
                      ),
                      child: Center(
                        child: signImage != null
                            ? (signImage!.endsWith('.svg')
                                  ? SvgPicture.asset(
                                      '${CountryConfig.current.signImagesDir}/$signImage',
                                      fit: BoxFit.contain,
                                      height: 180,
                                    )
                                  : Image.asset(
                                      '${CountryConfig.current.signImagesDir}/$signImage',
                                      fit: BoxFit.contain,
                                      height: 180,
                                      errorBuilder:
                                          (context, error, stackTrace) => Icon(
                                            Icons.signpost,
                                            size: 88,
                                            color: colors.secondaryText,
                                          ),
                                    ))
                            : Icon(
                                Icons.signpost,
                                size: 88,
                                color: colors.secondaryText,
                              ),
                      ),
                    ),
                    // Народное имя — отдельной плашкой и с явной подписью, а не
                    // рядом с официальным названием: человек должен видеть, что
                    // на экзамене так знак не называют.
                    if (folkName != null && folkName.isNotEmpty) ...[
                      const SizedBox(height: AppDimensions.spacingL),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.spacingL,
                          vertical: AppDimensions.spacingM,
                        ),
                        decoration: BoxDecoration(
                          color: colors.cardBackground,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.cardRadius,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.forum_outlined,
                              size: 20,
                              color: colors.secondaryText,
                            ),
                            const SizedBox(width: AppDimensions.spacingM),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    appL10n.folkNameLabel,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: colors.secondaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '«$folkName»',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      height: 1.2,
                                      color: colors.primaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (description != null && description.isNotEmpty) ...[
                      const SizedBox(height: AppDimensions.spacingL),
                      Container(
                        padding: const EdgeInsets.all(AppDimensions.spacingL),
                        decoration: BoxDecoration(
                          color: colors.cardBackground,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.cardRadius,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appL10n.description,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                height: 1.0,
                                color: colors.primaryText,
                              ),
                            ),
                            const SizedBox(height: AppDimensions.spacingS),
                            Text(
                              description,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.6,
                                color: colors.primaryText,
                              ),
                            ),
                          ],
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
}
