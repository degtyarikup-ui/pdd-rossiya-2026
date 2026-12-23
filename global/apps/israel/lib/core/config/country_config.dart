/// Конфигурация приложения: правила экзамена, названия, пути контента,
/// адреса сайта. Приложение для Израиля; всё, что зависит от
/// регламента и контента, живёт здесь, а не в экранах.
library;

import 'package:flutter/foundation.dart';
import 'package:pdd_israel/core/config/store_config.dart';

/// Правила теоретического экзамена.
class ExamRules {
  /// Вопросов в основном блоке билета.
  final int mainCount;

  /// Время на экзамен, секунд.
  final int totalSeconds;

  /// Максимум ошибок, при котором экзамен ещё может быть сдан.
  final int maxMistakes;

  /// Сколько доп. вопросов даётся за каждую ошибку (РФ: 5; 0 — механики нет).
  final int additionalPerMistake;

  /// Добавка времени за каждый доп. блок, секунд (РФ: 5 минут за блок из 5).
  final int additionalSecondsPerBlock;

  /// Размер тематического блока билета в вопросах (РФ: 5 — билет из 20
  /// вопросов делится на 4 блока по позиции: 1-5, 6-10, 11-15, 16-20).
  ///
  /// Ключевая деталь регламента ГИБДД: две ошибки допускаются ТОЛЬКО в разных
  /// блоках, а две ошибки внутри одного блока — немедленный провал. Без этого
  /// симулятор мягче реального экзамена и растит ложную уверенность.
  ///
  /// 0 — блочного правила нет.
  final int blockSize;

  /// Максимум ошибок внутри ОДНОГО тематического блока, после которого
  /// экзамен считается проваленным немедленно (РФ: 2).
  final int maxMistakesPerBlock;

  const ExamRules({
    required this.mainCount,
    required this.totalSeconds,
    required this.maxMistakes,
    required this.additionalPerMistake,
    required this.additionalSecondsPerBlock,
    this.blockSize = 0,
    this.maxMistakesPerBlock = 0,
  });

  /// Действует ли правило «две ошибки в одном блоке — провал».
  bool get hasBlockRule => blockSize > 0 && maxMistakesPerBlock > 0;

  /// Номер тематического блока (0-based) для вопроса основной части.
  /// Без блочного правила все вопросы считаются одним блоком.
  int blockIndexOf(int questionIndex) =>
      hasBlockRule ? questionIndex ~/ blockSize : 0;

  /// Есть ли механика дополнительных вопросов.
  bool get hasAdditionalPhase => additionalPerMistake > 0;

  /// Минут на основной блок — для бейджей на главной.
  int get totalMinutes => totalSeconds ~/ 60;

  /// Для последнего неполного билета и тематических наборов сохраняем
  /// допустимую долю ошибок экзамена, округляя число ошибок вниз.
  int passThreshold(int totalQuestions) =>
      totalQuestions - (totalQuestions * maxMistakes ~/ mainCount);
}

class CountryConfig {
  /// Код страны ('ru').
  final String code;

  /// Название приложения (заголовок, About).
  final String appTitle;

  /// Название экзаменующего органа («ГИБДД»).
  final String examOfficeName;

  /// Язык интерфейса (локаль), рантайм-переключателя нет.
  final String language;

  /// BCP-47 локаль для озвучки (TTS).
  String get ttsLocale => 'ru-RU';

  /// Корень контента страны в ассетах.
  final String assetsRoot;

  /// Есть ли раздельные наборы билетов A/B и C/D.
  final bool hasCdCategory;

  final ExamRules examRules;

  /// Публичный веб-адрес приложения страны (для шеринга результата и т.п.).
  final String webUrl;

  /// Адрес сайта, напечатанный на картинке результата для шеринга, — без
  /// протокола. Отдельно от [webUrl]: на картинке уже новый домен.
  final String shareCardHost;

  /// Ссылка в тексте «Поделиться» (экзамен, билеты, игры) — новый домен.
  String get shareUrl => 'https://$shareCardHost';

  /// Published store identities; dev builds must also link to these listings.
  final String androidPackageName;
  final String appStoreId;

  /// Страница политики конфиденциальности. App Store (Guideline 5.1.1(i))
  /// требует ссылку И в метаданных, И внутри приложения; Google Play — тоже.
  /// Пусто → пункт в настройках скрыт.
  final String privacyUrl;

  /// Страница пользовательского соглашения (Terms of Use / EULA).
  /// Требуется Apple (Guideline 3.1.2) и Google Play для платных подписок.
  final String termsUrl;

  /// Страница тарифов оплаты на сайте (что и за сколько покупает клиент —
  /// требование банка). Пусто → оплаты на сайте нет, веб-пейвол
  /// показывает только «оплата скоро». РФ: СБП через агрегатора.
  final String tariffsUrl;

  String get supportEmail => 'degtyarik.up@gmail.com';
  String get supportTelegramHandle => 'sergei_degtyarik';

  /// Оплата премиума на сайте (веб-версия). Только веб: в приложениях из
  /// App Store / Google Play — покупки стора.
  bool get hasWebPayments => tariffsUrl.isNotEmpty;

  /// Как в разборе вопроса выглядит ссылка на пункт правил: регулярное
  /// выражение, где группа 1 — перечисление номеров («Пункт 13.11 ПДД»,
  /// «пункты 8.1, 8.2»). По ним номера становятся кликабельными.
  ///
  /// null — ссылки не подсвечиваются.
  final String? pddPointMarker;

  /// Количество тематических разделов для тренировки (РФ: 26).
  final int topicsCount;

  const CountryConfig({
    required this.code,
    required this.appTitle,
    required this.examOfficeName,
    required this.language,
    required this.assetsRoot,
    required this.hasCdCategory,
    required this.examRules,
    required this.webUrl,
    required this.shareCardHost,
    this.topicsCount = 26,
    this.androidPackageName = '',
    this.appStoreId = '',
    this.privacyUrl = '',
    this.termsUrl = '',
    this.tariffsUrl = '',
    this.pddPointMarker,
  });

  String? pddPointMarkerFor(String lang) => null;

  /// BCP-47 локаль для озвучки (TTS) с учётом текущего языка.
  String ttsLocaleFor([String? lang]) {
    switch (lang) {
      case 'en':
        return 'en-US';
      case 'he':
        return 'he-IL';
      case 'ru':
      default:
        return 'ru-RU';
    }
  }

  String get signImagesDir => '$assetsRoot/media';

  /// Каталог изображений дорожной разметки.
  String get markupImagesDir => '$assetsRoot/images/markup';

  /// Каталог фотографий выпускников с правами для экрана онбординга.
  String get onboardingImagesDir => '$assetsRoot/images/onboarding';

  /// Список путей к фотографиям выпускников для мозаики онбординга.
  List<String> get onboardingLearnerPhotos => [
    for (final n in [
      3774,
      3139,
      3627,
      3082,
      3531,
      3579,
      3012,
      3015,
      3907,
      3483,
    ])
      'assets/content/media/$n.jpg',
  ];
  static bool get storeSales =>
      !kIsWeb &&
      switch (defaultTargetPlatform) {
        TargetPlatform.iOS => const bool.fromEnvironment(
          'IL_APPSTORE_SALES',
          defaultValue: true,
        ),
        TargetPlatform.android =>
          StoreConfig.current == AppStore.googlePlay &&
              const bool.fromEnvironment('IL_STORE_SALES', defaultValue: true),
        _ => false,
      };
  static const host = 'pdd-israel-api.sergei-pdd.workers.dev';
  static const site = 'https://$host';
  String get sourceUrl => '$site/sources';
  Uri localizedPage(String url, String languageCode) {
    final uri = Uri.parse(url);
    if (uri.host != host) return uri;
    return uri.replace(
      queryParameters: {...uri.queryParameters, 'lang': languageCode},
    );
  }

  static const current = CountryConfig(
    code: 'il',
    appTitle: 'ПДД Израиль',
    examOfficeName: 'משרד התחבורה',
    language: 'he',
    assetsRoot: 'assets/content',
    hasCdCategory: true,
    topicsCount: 4,
    webUrl: site,
    shareCardHost: host,
    androidPackageName: 'online.pdddrive.israel',
    appStoreId: String.fromEnvironment(
      'IL_APP_STORE_ID',
      defaultValue: '6849475542',
    ),
    privacyUrl: String.fromEnvironment(
      'IL_PRIVACY_URL',
      defaultValue: '$site/privacy',
    ),
    termsUrl: String.fromEnvironment(
      'IL_TERMS_URL',
      defaultValue: '$site/terms',
    ),
    tariffsUrl: String.fromEnvironment('IL_TARIFFS_URL'),
    examRules: ExamRules(
      mainCount: 30,
      totalSeconds: 2400,
      maxMistakes: 4,
      additionalPerMistake: 0,
      additionalSecondsPerBlock: 0,
    ),
  );
}
