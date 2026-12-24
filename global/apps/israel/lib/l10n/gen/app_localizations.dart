import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_he.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('he'),
    Locale('ru'),
  ];

  /// No description provided for @premiumOfferChanged.
  ///
  /// In ru, this message translates to:
  /// **'Условия изменились. Проверьте цену и подтвердите ещё раз.'**
  String get premiumOfferChanged;

  /// No description provided for @premiumExistingOrder.
  ///
  /// In ru, this message translates to:
  /// **'Ранее созданный заказ: {plan} · {price}'**
  String premiumExistingOrder(String plan, String price);

  /// No description provided for @exam.
  ///
  /// In ru, this message translates to:
  /// **'Экзамен'**
  String get exam;

  /// No description provided for @topics.
  ///
  /// In ru, this message translates to:
  /// **'Темы'**
  String get topics;

  /// No description provided for @tickets.
  ///
  /// In ru, this message translates to:
  /// **'Билеты'**
  String get tickets;

  /// No description provided for @passedQuestions.
  ///
  /// In ru, this message translates to:
  /// **'пройдено вопросов'**
  String get passedQuestions;

  /// No description provided for @passedTickets.
  ///
  /// In ru, this message translates to:
  /// **'билетов пройдено'**
  String get passedTickets;

  /// No description provided for @examReadiness.
  ///
  /// In ru, this message translates to:
  /// **'Готовность к экзамену'**
  String get examReadiness;

  /// No description provided for @training.
  ///
  /// In ru, this message translates to:
  /// **'Обучение'**
  String get training;

  /// No description provided for @pdd.
  ///
  /// In ru, this message translates to:
  /// **'Теория'**
  String get pdd;

  /// No description provided for @signs.
  ///
  /// In ru, this message translates to:
  /// **'Знаки'**
  String get signs;

  /// No description provided for @video.
  ///
  /// In ru, this message translates to:
  /// **'Лента'**
  String get video;

  /// No description provided for @rules.
  ///
  /// In ru, this message translates to:
  /// **'Справочник'**
  String get rules;

  /// No description provided for @signsAndMarkup.
  ///
  /// In ru, this message translates to:
  /// **'Знаки и разметка'**
  String get signsAndMarkup;

  /// No description provided for @settings.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get settings;

  /// No description provided for @showHint.
  ///
  /// In ru, this message translates to:
  /// **'Показать подсказку'**
  String get showHint;

  /// No description provided for @comment.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий'**
  String get comment;

  /// No description provided for @pddPoints.
  ///
  /// In ru, this message translates to:
  /// **'Теория'**
  String get pddPoints;

  /// No description provided for @myAnswers.
  ///
  /// In ru, this message translates to:
  /// **'Мои ответы'**
  String get myAnswers;

  /// No description provided for @favorites.
  ///
  /// In ru, this message translates to:
  /// **'Избранное'**
  String get favorites;

  /// No description provided for @questionAddedToFavorites.
  ///
  /// In ru, this message translates to:
  /// **'Вопрос добавлен в Избранное'**
  String get questionAddedToFavorites;

  /// No description provided for @correctAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Правильный ответ'**
  String get correctAnswer;

  /// No description provided for @yourAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Ваш ответ'**
  String get yourAnswer;

  /// No description provided for @ticket.
  ///
  /// In ru, this message translates to:
  /// **'билет'**
  String get ticket;

  /// No description provided for @question.
  ///
  /// In ru, this message translates to:
  /// **'вопрос'**
  String get question;

  /// No description provided for @goalText.
  ///
  /// In ru, this message translates to:
  /// **'По мере обучения ваш прогресс будет заполняться. Ваша цель – все билеты должны быть заполнены!'**
  String get goalText;

  /// No description provided for @goalTextTopics.
  ///
  /// In ru, this message translates to:
  /// **'По мере обучения ваш прогресс будет заполняться. Ваша цель – все темы должны быть заполнены!'**
  String get goalTextTopics;

  /// No description provided for @confirmAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Ответить'**
  String get confirmAnswer;

  /// No description provided for @nextQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Следующий вопрос'**
  String get nextQuestion;

  /// No description provided for @resetStats.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить статистику'**
  String get resetStats;

  /// No description provided for @resetStatsConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Вы уверены, что хотите сбросить всю статистику?'**
  String get resetStatsConfirm;

  /// No description provided for @yes.
  ///
  /// In ru, this message translates to:
  /// **'Да'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In ru, this message translates to:
  /// **'Нет'**
  String get no;

  /// No description provided for @cancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get cancel;

  /// No description provided for @back.
  ///
  /// In ru, this message translates to:
  /// **'Назад'**
  String get back;

  /// No description provided for @category.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get category;

  /// No description provided for @categoryAB.
  ///
  /// In ru, this message translates to:
  /// **'B'**
  String get categoryAB;

  /// No description provided for @categoryCD.
  ///
  /// In ru, this message translates to:
  /// **'C'**
  String get categoryCD;

  /// No description provided for @sound.
  ///
  /// In ru, this message translates to:
  /// **'Звук'**
  String get sound;

  /// No description provided for @examPassed.
  ///
  /// In ru, this message translates to:
  /// **'Экзамен сдан!'**
  String get examPassed;

  /// No description provided for @examFailed.
  ///
  /// In ru, this message translates to:
  /// **'Экзамен не сдан'**
  String get examFailed;

  /// No description provided for @continueSession.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить'**
  String get continueSession;

  /// No description provided for @continueSessionSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'{title} · вопрос {index} из {total}'**
  String continueSessionSubtitle(String title, int index, int total);

  /// No description provided for @continueSessionDismiss.
  ///
  /// In ru, this message translates to:
  /// **'Убрать'**
  String get continueSessionDismiss;

  /// No description provided for @reportQuestionTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Сообщить об ошибке'**
  String get reportQuestionTooltip;

  /// No description provided for @reportQuestionBody.
  ///
  /// In ru, this message translates to:
  /// **'Что не так с этим вопросом? Опечатка, неверный ответ, не та картинка — напишите своими словами.'**
  String get reportQuestionBody;

  /// No description provided for @reportQuestionHint.
  ///
  /// In ru, this message translates to:
  /// **'Например: в ответе Б опечатка'**
  String get reportQuestionHint;

  /// No description provided for @reportSend.
  ///
  /// In ru, this message translates to:
  /// **'Отправить'**
  String get reportSend;

  /// No description provided for @reportSent.
  ///
  /// In ru, this message translates to:
  /// **'Спасибо! Сообщение отправлено'**
  String get reportSent;

  /// No description provided for @reportFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось отправить. Проверьте интернет и попробуйте ещё раз'**
  String get reportFailed;

  /// No description provided for @correctAnswers.
  ///
  /// In ru, this message translates to:
  /// **'Правильных ответов'**
  String get correctAnswers;

  /// No description provided for @wrongAnswers.
  ///
  /// In ru, this message translates to:
  /// **'Неправильных ответов'**
  String get wrongAnswers;

  /// No description provided for @shareCardCorrectWord.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{правильный} few{правильных} many{правильных} other{правильных}}'**
  String shareCardCorrectWord(int count);

  /// No description provided for @shareCardWrongWord.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{ошибка} few{ошибки} many{ошибок} other{ошибок}}'**
  String shareCardWrongWord(int count);

  /// No description provided for @timeLeft.
  ///
  /// In ru, this message translates to:
  /// **'Осталось времени'**
  String get timeLeft;

  /// No description provided for @minutes.
  ///
  /// In ru, this message translates to:
  /// **'мин'**
  String get minutes;

  /// No description provided for @search.
  ///
  /// In ru, this message translates to:
  /// **'Поиск'**
  String get search;

  /// No description provided for @noImage.
  ///
  /// In ru, this message translates to:
  /// **'Без картинки'**
  String get noImage;

  /// No description provided for @mistakes.
  ///
  /// In ru, this message translates to:
  /// **'Ошибки'**
  String get mistakes;

  /// No description provided for @progressRemaining.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{До экзамена остался {count} вопрос} few{До экзамена осталось {count} вопроса} many{До экзамена осталось {count} вопросов} other{До экзамена осталось {count} вопросов}}'**
  String progressRemaining(int count);

  /// No description provided for @progressDone.
  ///
  /// In ru, this message translates to:
  /// **'пройдено'**
  String get progressDone;

  /// No description provided for @progressCorrect.
  ///
  /// In ru, this message translates to:
  /// **'верно'**
  String get progressCorrect;

  /// No description provided for @progressWrong.
  ///
  /// In ru, this message translates to:
  /// **'ошибок'**
  String get progressWrong;

  /// No description provided for @progressTickets.
  ///
  /// In ru, this message translates to:
  /// **'билетов'**
  String get progressTickets;

  /// No description provided for @progressStreakDays.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} день} few{{count} дня} many{{count} дней} other{{count} дней}}'**
  String progressStreakDays(int count);

  /// No description provided for @progressAllDone.
  ///
  /// In ru, this message translates to:
  /// **'Все вопросы пройдены верно'**
  String get progressAllDone;

  /// No description provided for @examQuestionsBadge.
  ///
  /// In ru, this message translates to:
  /// **'{count} вопросов'**
  String examQuestionsBadge(int count);

  /// No description provided for @examMinutesBadge.
  ///
  /// In ru, this message translates to:
  /// **'{count} минут'**
  String examMinutesBadge(int count);

  /// No description provided for @streakStartHint.
  ///
  /// In ru, this message translates to:
  /// **'Начните тренировку сегодня, чтобы зажечь огонёк'**
  String get streakStartHint;

  /// No description provided for @streakDaysWord.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{день подряд} few{дня подряд} many{дней подряд} other{дней подряд}}'**
  String streakDaysWord(num count);

  /// No description provided for @studentSchoolTitle.
  ///
  /// In ru, this message translates to:
  /// **'Моя автошкола'**
  String get studentSchoolTitle;

  /// No description provided for @studentSchoolJoinTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вступление в группу'**
  String get studentSchoolJoinTitle;

  /// No description provided for @studentSchoolTeacher.
  ///
  /// In ru, this message translates to:
  /// **'Преподаватель'**
  String get studentSchoolTeacher;

  /// No description provided for @studentSchoolName.
  ///
  /// In ru, this message translates to:
  /// **'Ваше имя в группе'**
  String get studentSchoolName;

  /// No description provided for @studentSchoolCode.
  ///
  /// In ru, this message translates to:
  /// **'Код группы'**
  String get studentSchoolCode;

  /// No description provided for @studentSchoolFind.
  ///
  /// In ru, this message translates to:
  /// **'Найти группу'**
  String get studentSchoolFind;

  /// No description provided for @studentSchoolCodeHint.
  ///
  /// In ru, this message translates to:
  /// **'Код из приглашения'**
  String get studentSchoolCodeHint;

  /// No description provided for @studentSchoolJoin.
  ///
  /// In ru, this message translates to:
  /// **'Вступить в группу'**
  String get studentSchoolJoin;

  /// No description provided for @studentSchoolTransfer.
  ///
  /// In ru, this message translates to:
  /// **'Перейти в эту группу'**
  String get studentSchoolTransfer;

  /// No description provided for @studentSchoolTransferNote.
  ///
  /// In ru, this message translates to:
  /// **'Вы выйдете из группы «{group}».'**
  String studentSchoolTransferNote(String group);

  /// No description provided for @studentSchoolConsent.
  ///
  /// In ru, this message translates to:
  /// **'Разрешаю школе видеть мою историю занятий, включая ответы и пробные экзамены до вступления.'**
  String get studentSchoolConsent;

  /// No description provided for @studentSchoolJoined.
  ///
  /// In ru, this message translates to:
  /// **'Вы в группе'**
  String get studentSchoolJoined;

  /// No description provided for @studentSchoolStudy.
  ///
  /// In ru, this message translates to:
  /// **'Перейти к занятиям'**
  String get studentSchoolStudy;

  /// No description provided for @studentSchoolLeave.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из группы'**
  String get studentSchoolLeave;

  /// No description provided for @studentSchoolLeaveTitle.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из группы «{group}»?'**
  String studentSchoolLeaveTitle(String group);

  /// No description provided for @studentSchoolLeaveNote.
  ///
  /// In ru, this message translates to:
  /// **'Школа потеряет доступ к вашей статистике.'**
  String get studentSchoolLeaveNote;

  /// No description provided for @studentSchoolAnother.
  ///
  /// In ru, this message translates to:
  /// **'Ввести другой код'**
  String get studentSchoolAnother;

  /// No description provided for @studentSchoolUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Приглашение недействительно. Проверьте код или попросите у преподавателя новую ссылку.'**
  String get studentSchoolUnavailable;

  /// No description provided for @studentSchoolConflict.
  ///
  /// In ru, this message translates to:
  /// **'Состав групп изменился. Проверьте группу и подтвердите ещё раз.'**
  String get studentSchoolConflict;

  /// No description provided for @studentSchoolLimit.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много попыток. Попробуйте через пять минут.'**
  String get studentSchoolLimit;

  /// No description provided for @studentSchoolAccount.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт ПДД Израиль'**
  String get studentSchoolAccount;

  /// No description provided for @studentSchoolNameRequired.
  ///
  /// In ru, this message translates to:
  /// **'Укажите имя для списка группы.'**
  String get studentSchoolNameRequired;

  /// No description provided for @schoolPortalLogin.
  ///
  /// In ru, this message translates to:
  /// **'Кабинет автошколы'**
  String get schoolPortalLogin;

  /// No description provided for @schoolPortalBrand.
  ///
  /// In ru, this message translates to:
  /// **'ПДД Израиль'**
  String get schoolPortalBrand;

  /// No description provided for @schoolPortalEnter.
  ///
  /// In ru, this message translates to:
  /// **'Войти в кабинет'**
  String get schoolPortalEnter;

  /// No description provided for @schoolPortalSwitch.
  ///
  /// In ru, this message translates to:
  /// **'Сменить аккаунт'**
  String get schoolPortalSwitch;

  /// No description provided for @continueButton.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить'**
  String get continueButton;

  /// No description provided for @personalRecord.
  ///
  /// In ru, this message translates to:
  /// **'Личный рекорд'**
  String get personalRecord;

  /// No description provided for @streakTitle.
  ///
  /// In ru, this message translates to:
  /// **'Серия дней'**
  String get streakTitle;

  /// No description provided for @streakToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня засчитано'**
  String get streakToday;

  /// No description provided for @streakTodayPending.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня ещё не занимались'**
  String get streakTodayPending;

  /// No description provided for @streakNewRecord.
  ///
  /// In ru, this message translates to:
  /// **'Новый рекорд'**
  String get streakNewRecord;

  /// No description provided for @streakNextGoal.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Ещё {count} день до {goal}} few{Ещё {count} дня до {goal}} many{Ещё {count} дней до {goal}} other{Ещё {count} дня до {goal}}}'**
  String streakNextGoal(int count, int goal);

  /// No description provided for @streakGoalReached.
  ///
  /// In ru, this message translates to:
  /// **'Все цели взяты — держите темп'**
  String get streakGoalReached;

  /// No description provided for @streakCalendarMonthActiveDays.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} день с занятиями} few{{count} дня с занятиями} many{{count} дней с занятиями} other{{count} дней с занятиями}}'**
  String streakCalendarMonthActiveDays(int count);

  /// No description provided for @streakCalendarPrevMonth.
  ///
  /// In ru, this message translates to:
  /// **'Предыдущий месяц'**
  String get streakCalendarPrevMonth;

  /// No description provided for @streakCalendarNextMonth.
  ///
  /// In ru, this message translates to:
  /// **'Следующий месяц'**
  String get streakCalendarNextMonth;

  /// No description provided for @streakCalendarToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get streakCalendarToday;

  /// No description provided for @streakCalendarStudied.
  ///
  /// In ru, this message translates to:
  /// **'День с занятием'**
  String get streakCalendarStudied;

  /// No description provided for @weekdayMon.
  ///
  /// In ru, this message translates to:
  /// **'Пн'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In ru, this message translates to:
  /// **'Вт'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In ru, this message translates to:
  /// **'Ср'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In ru, this message translates to:
  /// **'Чт'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In ru, this message translates to:
  /// **'Пт'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In ru, this message translates to:
  /// **'Сб'**
  String get weekdaySat;

  /// No description provided for @weekdaySun.
  ///
  /// In ru, this message translates to:
  /// **'Вс'**
  String get weekdaySun;

  /// No description provided for @linkOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть ссылку'**
  String get linkOpenFailed;

  /// No description provided for @telegramOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть Telegram'**
  String get telegramOpenFailed;

  /// No description provided for @techSupport.
  ///
  /// In ru, this message translates to:
  /// **'Тех. поддержка'**
  String get techSupport;

  /// No description provided for @termsOfUse.
  ///
  /// In ru, this message translates to:
  /// **'Условия использования'**
  String get termsOfUse;

  /// No description provided for @privacyPolicy.
  ///
  /// In ru, this message translates to:
  /// **'Политика конфиденциальности'**
  String get privacyPolicy;

  /// No description provided for @preparation.
  ///
  /// In ru, this message translates to:
  /// **'Подготовка'**
  String get preparation;

  /// No description provided for @soundsAndNotificationsSection.
  ///
  /// In ru, this message translates to:
  /// **'Звуки и уведомления'**
  String get soundsAndNotificationsSection;

  /// No description provided for @soundEffects.
  ///
  /// In ru, this message translates to:
  /// **'Звуки'**
  String get soundEffects;

  /// No description provided for @voicePremium.
  ///
  /// In ru, this message translates to:
  /// **'Озвучка с Премиумом'**
  String get voicePremium;

  /// No description provided for @voicePremiumRequired.
  ///
  /// In ru, this message translates to:
  /// **'Озвучка доступна с Премиумом'**
  String get voicePremiumRequired;

  /// No description provided for @voiceSpeed.
  ///
  /// In ru, this message translates to:
  /// **'Скорость озвучки'**
  String get voiceSpeed;

  /// No description provided for @voiceSpeedHint.
  ///
  /// In ru, this message translates to:
  /// **'Удерживайте, чтобы изменить скорость'**
  String get voiceSpeedHint;

  /// No description provided for @voiceSpeedValue.
  ///
  /// In ru, this message translates to:
  /// **'Скорость {speed}x'**
  String voiceSpeedValue(String speed);

  /// No description provided for @voicePlaybackUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось воспроизвести озвучку. Попробуйте ещё раз.'**
  String get voicePlaybackUnavailable;

  /// No description provided for @ticketCategorySetting.
  ///
  /// In ru, this message translates to:
  /// **'Категория прав'**
  String get ticketCategorySetting;

  /// No description provided for @dataSection.
  ///
  /// In ru, this message translates to:
  /// **'Данные'**
  String get dataSection;

  /// No description provided for @resetStatsDetail.
  ///
  /// In ru, this message translates to:
  /// **'Будут очищены прогресс по вопросам, результаты экзаменов и избранные вопросы.'**
  String get resetStatsDetail;

  /// No description provided for @reset.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить'**
  String get reset;

  /// No description provided for @statsReset.
  ///
  /// In ru, this message translates to:
  /// **'Статистика сброшена'**
  String get statsReset;

  /// No description provided for @searchByQuestionOrTopic.
  ///
  /// In ru, this message translates to:
  /// **'Поиск по вопросу или теме'**
  String get searchByQuestionOrTopic;

  /// No description provided for @emptyHere.
  ///
  /// In ru, this message translates to:
  /// **'Пока здесь пусто'**
  String get emptyHere;

  /// No description provided for @favoritesEmptyHint.
  ///
  /// In ru, this message translates to:
  /// **'Отмечай сложные вопросы звёздочкой, и они будут собираться в одном месте для быстрого повторения.'**
  String get favoritesEmptyHint;

  /// No description provided for @favoritesSearchEmpty.
  ///
  /// In ru, this message translates to:
  /// **'По этому запросу ничего не найдено. Попробуй часть формулировки вопроса или название темы.'**
  String get favoritesSearchEmpty;

  /// No description provided for @practiceAllFavorites.
  ///
  /// In ru, this message translates to:
  /// **'Пройти всё избранное'**
  String get practiceAllFavorites;

  /// No description provided for @noTopic.
  ///
  /// In ru, this message translates to:
  /// **'Без темы'**
  String get noTopic;

  /// No description provided for @favoriteQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Избранный вопрос'**
  String get favoriteQuestion;

  /// No description provided for @ticketNumber.
  ///
  /// In ru, this message translates to:
  /// **'Билет {number}'**
  String ticketNumber(Object number);

  /// No description provided for @mistakesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Работа над ошибками'**
  String get mistakesTitle;

  /// No description provided for @noMistakesYet.
  ///
  /// In ru, this message translates to:
  /// **'Ошибок пока нет'**
  String get noMistakesYet;

  /// No description provided for @mistakesEmptyHint.
  ///
  /// In ru, this message translates to:
  /// **'Когда появятся неверные ответы, здесь можно будет повторить ошибки и пройти общие тесты по слабым темам.'**
  String get mistakesEmptyHint;

  /// No description provided for @repeatAllMistakes.
  ///
  /// In ru, this message translates to:
  /// **'Повторить все ошибки'**
  String get repeatAllMistakes;

  /// No description provided for @mistakeReview.
  ///
  /// In ru, this message translates to:
  /// **'Разбор ошибки'**
  String get mistakeReview;

  /// No description provided for @mistakeLabel.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка'**
  String get mistakeLabel;

  /// No description provided for @mistakesSmartSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Тренировки по частым ошибкам'**
  String get mistakesSmartSectionTitle;

  /// No description provided for @frequentMistakesTestTitle.
  ///
  /// In ru, this message translates to:
  /// **'Общий тест по частым ошибкам'**
  String get frequentMistakesTestTitle;

  /// No description provided for @frequentMistakesTestSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} вопрос} few{{count} вопроса} many{{count} вопросов} other{{count} вопросов}} — слабые темы и похожие ситуации'**
  String frequentMistakesTestSubtitle(int count);

  /// No description provided for @frequentMistakesDrillTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сложные вопросы за всё время'**
  String get frequentMistakesDrillTitle;

  /// No description provided for @frequentMistakesDrillSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} вопрос} few{{count} вопроса} many{{count} вопросов} other{{count} вопросов}}, в которых вы ошибались чаще всего'**
  String frequentMistakesDrillSubtitle(int count);

  /// No description provided for @weakTopicsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Слабые темы'**
  String get weakTopicsTitle;

  /// No description provided for @weakTopicsSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Общие тесты по проблемным правилам'**
  String get weakTopicsSubtitle;

  /// No description provided for @weakTopicMistakeCount.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} ошибка} few{{count} ошибки} many{{count} ошибок} other{{count} ошибок}}'**
  String weakTopicMistakeCount(int count);

  /// No description provided for @weakTopicTestMeta.
  ///
  /// In ru, this message translates to:
  /// **'Тест: {testCount} из {totalCount}'**
  String weakTopicTestMeta(int testCount, int totalCount);

  /// No description provided for @weakTopicFullTestMeta.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Тест: {count} вопрос} few{Тест: {count} вопроса} many{Тест: {count} вопросов} other{Тест: {count} вопросов}}'**
  String weakTopicFullTestMeta(int count);

  /// No description provided for @showAllWeakTopics.
  ///
  /// In ru, this message translates to:
  /// **'Показать все темы ({count})'**
  String showAllWeakTopics(int count);

  /// No description provided for @hideExtraWeakTopics.
  ///
  /// In ru, this message translates to:
  /// **'Свернуть'**
  String get hideExtraWeakTopics;

  /// No description provided for @currentMistakesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Текущие ошибки'**
  String get currentMistakesTitle;

  /// No description provided for @activeMistakesClearedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Текущие ошибки исправлены'**
  String get activeMistakesClearedTitle;

  /// No description provided for @activeMistakesClearedHint.
  ///
  /// In ru, this message translates to:
  /// **'Закрепите проблемные темы в общих тестах выше.'**
  String get activeMistakesClearedHint;

  /// No description provided for @mistakeRepeatCount.
  ///
  /// In ru, this message translates to:
  /// **'Ошибок: {count}'**
  String mistakeRepeatCount(int count);

  /// No description provided for @nothingFoundTryAnother.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не найдено. Попробуйте другое слово.'**
  String get nothingFoundTryAnother;

  /// No description provided for @pddSearchEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не найдено. Попробуйте номер раздела или ключевое слово.'**
  String get pddSearchEmpty;

  /// No description provided for @noQuestions.
  ///
  /// In ru, this message translates to:
  /// **'Нет вопросов'**
  String get noQuestions;

  /// No description provided for @hint.
  ///
  /// In ru, this message translates to:
  /// **'Подсказка'**
  String get hint;

  /// No description provided for @questionOfTotal.
  ///
  /// In ru, this message translates to:
  /// **'Вопрос {current} из {total}'**
  String questionOfTotal(int current, int total);

  /// No description provided for @finishButton.
  ///
  /// In ru, this message translates to:
  /// **'Завершить'**
  String get finishButton;

  /// No description provided for @hideHint.
  ///
  /// In ru, this message translates to:
  /// **'Скрыть подсказку'**
  String get hideHint;

  /// No description provided for @myMistakes.
  ///
  /// In ru, this message translates to:
  /// **'Мои ошибки'**
  String get myMistakes;

  /// No description provided for @noQuestionsToReview.
  ///
  /// In ru, this message translates to:
  /// **'Нет вопросов для разбора'**
  String get noQuestionsToReview;

  /// No description provided for @zoomIn.
  ///
  /// In ru, this message translates to:
  /// **'Увеличить'**
  String get zoomIn;

  /// No description provided for @trainingRepeatMistakes.
  ///
  /// In ru, this message translates to:
  /// **'Повторить ошибки'**
  String get trainingRepeatMistakes;

  /// No description provided for @done.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get done;

  /// No description provided for @close.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get close;

  /// No description provided for @next.
  ///
  /// In ru, this message translates to:
  /// **'Следующий'**
  String get next;

  /// No description provided for @notAnsweredThisQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Вы не ответили на этот вопрос'**
  String get notAnsweredThisQuestion;

  /// No description provided for @description.
  ///
  /// In ru, this message translates to:
  /// **'Описание'**
  String get description;

  /// No description provided for @folkNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Народное название'**
  String get folkNameLabel;

  /// No description provided for @examAdditionalTitle.
  ///
  /// In ru, this message translates to:
  /// **'Дополнительные вопросы'**
  String get examAdditionalTitle;

  /// No description provided for @examAdditionalQuestionOfTotal.
  ///
  /// In ru, this message translates to:
  /// **'Доп. вопрос {current} из {total}'**
  String examAdditionalQuestionOfTotal(int current, int total);

  /// No description provided for @examResultTimeout.
  ///
  /// In ru, this message translates to:
  /// **'Время вышло. Попробуйте снова в спокойном темпе.'**
  String get examResultTimeout;

  /// No description provided for @valueOfTotal.
  ///
  /// In ru, this message translates to:
  /// **'{value} из {total}'**
  String valueOfTotal(int value, int total);

  /// No description provided for @examAdditionalBlock.
  ///
  /// In ru, this message translates to:
  /// **'Дополнительный блок'**
  String get examAdditionalBlock;

  /// No description provided for @examTimeSpent.
  ///
  /// In ru, this message translates to:
  /// **'Затраченное время'**
  String get examTimeSpent;

  /// No description provided for @examMainBlockErrors.
  ///
  /// In ru, this message translates to:
  /// **'Ошибок'**
  String get examMainBlockErrors;

  /// No description provided for @backToTraining.
  ///
  /// In ru, this message translates to:
  /// **'Вернуться к обучению'**
  String get backToTraining;

  /// No description provided for @share.
  ///
  /// In ru, this message translates to:
  /// **'Поделиться'**
  String get share;

  /// No description provided for @copiedToClipboard.
  ///
  /// In ru, this message translates to:
  /// **'Скопировано в буфер обмена'**
  String get copiedToClipboard;

  /// No description provided for @examShareText.
  ///
  /// In ru, this message translates to:
  /// **'{result}\nВерных ответов: {correct} из {total}\n\n{title}\n{url}'**
  String examShareText(
    String result,
    int correct,
    int total,
    String title,
    String url,
  );

  /// No description provided for @notifStreakTitle1.
  ///
  /// In ru, this message translates to:
  /// **'Серия под угрозой'**
  String get notifStreakTitle1;

  /// No description provided for @notifStreakBody1.
  ///
  /// In ru, this message translates to:
  /// **'Потренируйся и сохрани огонёк 🔥'**
  String get notifStreakBody1;

  /// No description provided for @notifStreakTitle2.
  ///
  /// In ru, this message translates to:
  /// **'Ты слишком близко, чтобы бросать'**
  String get notifStreakTitle2;

  /// No description provided for @notifStreakBody2.
  ///
  /// In ru, this message translates to:
  /// **'Каждый день приближает к экзамену'**
  String get notifStreakBody2;

  /// No description provided for @notifStreakTitle3.
  ///
  /// In ru, this message translates to:
  /// **'🔥 Огонёк вот-вот погаснет'**
  String get notifStreakTitle3;

  /// No description provided for @notifStreakBody3.
  ///
  /// In ru, this message translates to:
  /// **'Зайди и ответь на пару вопросов'**
  String get notifStreakBody3;

  /// No description provided for @notifStreakTitle4.
  ///
  /// In ru, this message translates to:
  /// **'День почти прошёл'**
  String get notifStreakTitle4;

  /// No description provided for @notifStreakBody4.
  ///
  /// In ru, this message translates to:
  /// **'А тренировки сегодня не было'**
  String get notifStreakBody4;

  /// No description provided for @notifStreakTitle5.
  ///
  /// In ru, this message translates to:
  /// **'Твой рекорд под угрозой'**
  String get notifStreakTitle5;

  /// No description provided for @notifStreakBody5.
  ///
  /// In ru, this message translates to:
  /// **'Сохрани его одним заходом'**
  String get notifStreakBody5;

  /// No description provided for @notifStreakTitle6.
  ///
  /// In ru, this message translates to:
  /// **'Экзамен ближе, чем кажется'**
  String get notifStreakTitle6;

  /// No description provided for @notifStreakBody6.
  ///
  /// In ru, this message translates to:
  /// **'Потренируйся сегодня'**
  String get notifStreakBody6;

  /// No description provided for @notifChannelName.
  ///
  /// In ru, this message translates to:
  /// **'Напоминания о серии'**
  String get notifChannelName;

  /// No description provided for @notifChannelDesc.
  ///
  /// In ru, this message translates to:
  /// **'Чтобы вы не теряли серию тренировок'**
  String get notifChannelDesc;

  /// No description provided for @dataLoadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить данные. Проверьте подключение и попробуйте снова.'**
  String get dataLoadError;

  /// No description provided for @themeSetting.
  ///
  /// In ru, this message translates to:
  /// **'Тема оформления'**
  String get themeSetting;

  /// No description provided for @themeSystem.
  ///
  /// In ru, this message translates to:
  /// **'Как на устройстве'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In ru, this message translates to:
  /// **'Светлая'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ru, this message translates to:
  /// **'Тёмная'**
  String get themeDark;

  /// No description provided for @themeChoose.
  ///
  /// In ru, this message translates to:
  /// **'Тема оформления'**
  String get themeChoose;

  /// No description provided for @notificationsSetting.
  ///
  /// In ru, this message translates to:
  /// **'Напоминания о серии'**
  String get notificationsSetting;

  /// No description provided for @notificationsHint.
  ///
  /// In ru, this message translates to:
  /// **'Каждый день в 20:00, если вы ещё не занимались'**
  String get notificationsHint;

  /// No description provided for @studyVoiceOn.
  ///
  /// In ru, this message translates to:
  /// **'Выключить озвучку вопросов'**
  String get studyVoiceOn;

  /// No description provided for @studyVoiceOff.
  ///
  /// In ru, this message translates to:
  /// **'Включить озвучку вопросов'**
  String get studyVoiceOff;

  /// No description provided for @studyVoiceUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Для этого языка нет системного голоса. Установите голос в настройках устройства.'**
  String get studyVoiceUnavailable;

  /// No description provided for @feedSignIn.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get feedSignIn;

  /// No description provided for @studyRatingUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить рейтинг. Проверьте подключение к интернету.'**
  String get studyRatingUnavailable;

  /// No description provided for @studyRatingStaleAt.
  ///
  /// In ru, this message translates to:
  /// **'Нет связи. Показан рейтинг на {time}.'**
  String studyRatingStaleAt(String time);

  /// No description provided for @studyRatingYou.
  ///
  /// In ru, this message translates to:
  /// **'Вы'**
  String get studyRatingYou;

  /// No description provided for @pddSettingsItem.
  ///
  /// In ru, this message translates to:
  /// **'Вопросы и ответы, знаки и разметка'**
  String get pddSettingsItem;

  /// No description provided for @appLoading.
  ///
  /// In ru, this message translates to:
  /// **'Загрузка…'**
  String get appLoading;

  /// No description provided for @appLoadingFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть приложение'**
  String get appLoadingFailed;

  /// No description provided for @authSuccess.
  ///
  /// In ru, this message translates to:
  /// **'Вход выполнен успешно'**
  String get authSuccess;

  /// No description provided for @authFailed.
  ///
  /// In ru, this message translates to:
  /// **'Вход не удался. Попробуйте ещё раз.'**
  String get authFailed;

  /// No description provided for @authErrorCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Вход не завершён. Выберите аккаунт ещё раз.'**
  String get authErrorCancelled;

  /// No description provided for @authErrorApple.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось войти через Apple. Проверьте вход в Аккаунт Apple в настройках.'**
  String get authErrorApple;

  /// No description provided for @authErrorProvider.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось войти. Попробуйте ещё раз.'**
  String get authErrorProvider;

  /// No description provided for @authErrorGoogleServices.
  ///
  /// In ru, this message translates to:
  /// **'Вход через Google недоступен. Проверьте сервисы Google Play.'**
  String get authErrorGoogleServices;

  /// No description provided for @authErrorNetwork.
  ///
  /// In ru, this message translates to:
  /// **'Нет связи, попробуйте другую сеть'**
  String get authErrorNetwork;

  /// No description provided for @authErrorTimeout.
  ///
  /// In ru, this message translates to:
  /// **'Ответ не пришёл вовремя. Попробуйте ещё раз.'**
  String get authErrorTimeout;

  /// No description provided for @authErrorAppKey.
  ///
  /// In ru, this message translates to:
  /// **'Эта версия приложения устарела. Обновите её в магазине и войдите снова.'**
  String get authErrorAppKey;

  /// No description provided for @authErrorCredential.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось подтвердить вход. Выберите свой аккаунт ещё раз.'**
  String get authErrorCredential;

  /// No description provided for @authErrorServer.
  ///
  /// In ru, this message translates to:
  /// **'Вход временно недоступен. Попробуйте через пару минут.'**
  String get authErrorServer;

  /// No description provided for @authErrorResponse.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось завершить вход. Попробуйте ещё раз.'**
  String get authErrorResponse;

  /// No description provided for @authRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get authRetry;

  /// No description provided for @payRestoreSuccess.
  ///
  /// In ru, this message translates to:
  /// **'Покупки восстановлены.'**
  String get payRestoreSuccess;

  /// No description provided for @payRestoreNone.
  ///
  /// In ru, this message translates to:
  /// **'Подходящих покупок не нашлось. Войдите в тот аккаунт магазина, с которого платили.'**
  String get payRestoreNone;

  /// No description provided for @payErrorStoreUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'{store} сейчас недоступен. Попробуйте позже.'**
  String payErrorStoreUnavailable(String store);

  /// No description provided for @payErrorStoreRefused.
  ///
  /// In ru, this message translates to:
  /// **'Оплата не прошла. Проверьте способ оплаты в {store}.'**
  String payErrorStoreRefused(String store);

  /// No description provided for @payErrorSwitchedToSbp.
  ///
  /// In ru, this message translates to:
  /// **'Google Play не смог провести оплату. Мы переключили на оплату через СБП — нажмите кнопку ещё раз.'**
  String get payErrorSwitchedToSbp;

  /// No description provided for @purchaseStorePending.
  ///
  /// In ru, this message translates to:
  /// **'Магазин ожидает завершения предыдущей покупки. Завершите её в Google Play или дождитесь подтверждения платежа.'**
  String get purchaseStorePending;

  /// No description provided for @purchaseAccountMismatch.
  ///
  /// In ru, this message translates to:
  /// **'Эта покупка связана с другим аккаунтом ПДД. Войдите в аккаунт, с которого совершали покупку, и восстановите её.'**
  String get purchaseAccountMismatch;

  /// No description provided for @payErrorGeneric.
  ///
  /// In ru, this message translates to:
  /// **'Покупка не завершилась. Если деньги списались, нажмите «Восстановить».'**
  String get payErrorGeneric;

  /// No description provided for @payErrorUnexpected.
  ///
  /// In ru, this message translates to:
  /// **'Что-то пошло не так. Попробуйте ещё раз.'**
  String get payErrorUnexpected;

  /// No description provided for @authSessionTemporary.
  ///
  /// In ru, this message translates to:
  /// **'Вход выполнен. Телефон не смог сохранить сессию: после перезапуска потребуется войти снова.'**
  String get authSessionTemporary;

  /// No description provided for @authTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вход в аккаунт'**
  String get authTitle;

  /// No description provided for @authDescription.
  ///
  /// In ru, this message translates to:
  /// **'Сохраните премиум-доступ и статистику при смене или переустановке устройства'**
  String get authDescription;

  /// No description provided for @authAppleSafariHint.
  ///
  /// In ru, this message translates to:
  /// **'Чтобы войти с Face ID без ввода данных, откройте сайт в Safari через меню браузера. Встроенный браузер может попросить email и пароль Apple.'**
  String get authAppleSafariHint;

  /// No description provided for @authApple.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить с Apple ID'**
  String get authApple;

  /// No description provided for @reviewAccount.
  ///
  /// In ru, this message translates to:
  /// **'Вход для проверки'**
  String get reviewAccount;

  /// No description provided for @reviewCode.
  ///
  /// In ru, this message translates to:
  /// **'Код доступа'**
  String get reviewCode;

  /// No description provided for @authGoogle.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить с Google'**
  String get authGoogle;

  /// No description provided for @authTelegram.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить с Telegram'**
  String get authTelegram;

  /// No description provided for @authTelegramWaitingTitle.
  ///
  /// In ru, this message translates to:
  /// **'Подтверждение в Telegram'**
  String get authTelegramWaitingTitle;

  /// No description provided for @authTelegramWaitingDesc.
  ///
  /// In ru, this message translates to:
  /// **'Открываем Telegram... Нажмите кнопку «Запустить» в боте @{botName}, чтобы войти в аккаунт.'**
  String authTelegramWaitingDesc(String botName);

  /// No description provided for @authTelegramOpenAgain.
  ///
  /// In ru, this message translates to:
  /// **'Открыть Telegram ещё раз'**
  String get authTelegramOpenAgain;

  /// No description provided for @authDevQuickLogin.
  ///
  /// In ru, this message translates to:
  /// **'Быстрый вход для тестов'**
  String get authDevQuickLogin;

  /// No description provided for @authDevSelectAccount.
  ///
  /// In ru, this message translates to:
  /// **'Выберите тестовый аккаунт'**
  String get authDevSelectAccount;

  /// No description provided for @authDevTester1.
  ///
  /// In ru, this message translates to:
  /// **'Тестировщик 1 (код: DEVTEST1)'**
  String get authDevTester1;

  /// No description provided for @authDevTester2.
  ///
  /// In ru, this message translates to:
  /// **'Тестировщик 2 (код: DEVTEST2)'**
  String get authDevTester2;

  /// No description provided for @authDevTester1Name.
  ///
  /// In ru, this message translates to:
  /// **'Тестировщик 1'**
  String get authDevTester1Name;

  /// No description provided for @authDevTester2Name.
  ///
  /// In ru, this message translates to:
  /// **'Тестировщик 2'**
  String get authDevTester2Name;

  /// No description provided for @accountDeleted.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт и данные удалены'**
  String get accountDeleted;

  /// No description provided for @accountDeleteFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось удалить аккаунт. Проверьте подключение и попробуйте ещё раз.'**
  String get accountDeleteFailed;

  /// No description provided for @studyCorrectShort.
  ///
  /// In ru, this message translates to:
  /// **'Верно'**
  String get studyCorrectShort;

  /// No description provided for @purchaseVerificationPending.
  ///
  /// In ru, this message translates to:
  /// **'Оплата прошла, но доступ ещё не подтверждён. Не платите повторно: нажмите «Восстановить» при включённом интернете.'**
  String get purchaseVerificationPending;

  /// No description provided for @notifAdminChannelName.
  ///
  /// In ru, this message translates to:
  /// **'Сообщения приложения'**
  String get notifAdminChannelName;

  /// No description provided for @noticeImageBanner.
  ///
  /// In ru, this message translates to:
  /// **'Информационный баннер'**
  String get noticeImageBanner;

  /// No description provided for @noticeAcknowledge.
  ///
  /// In ru, this message translates to:
  /// **'Понятно'**
  String get noticeAcknowledge;

  /// No description provided for @noticeOpen.
  ///
  /// In ru, this message translates to:
  /// **'Открыть'**
  String get noticeOpen;

  /// No description provided for @pushMessagesSetting.
  ///
  /// In ru, this message translates to:
  /// **'Новости приложения'**
  String get pushMessagesSetting;

  /// No description provided for @pushMessagesHint.
  ///
  /// In ru, this message translates to:
  /// **'Пуши об обновлениях и важных событиях'**
  String get pushMessagesHint;

  /// No description provided for @webQuarter.
  ///
  /// In ru, this message translates to:
  /// **'6 месяцев'**
  String get webQuarter;

  /// No description provided for @webPaymentSoon.
  ///
  /// In ru, this message translates to:
  /// **'Оплата скоро появится'**
  String get webPaymentSoon;

  /// No description provided for @webPaymentInfo.
  ///
  /// In ru, this message translates to:
  /// **'Оплата на сайте пока недоступна.'**
  String get webPaymentInfo;

  /// No description provided for @webWeek.
  ///
  /// In ru, this message translates to:
  /// **'1 месяц'**
  String get webWeek;

  /// No description provided for @webPayButton.
  ///
  /// In ru, this message translates to:
  /// **'Оплатить через СБП'**
  String get webPayButton;

  /// No description provided for @webPayInfo.
  ///
  /// In ru, this message translates to:
  /// **'Разовая оплата без автопродления. Премиум откроется и в приложении на телефоне — войдите в нём тем же аккаунтом.'**
  String get webPayInfo;

  /// No description provided for @sbpPayInfoApp.
  ///
  /// In ru, this message translates to:
  /// **'Разовая оплата без автопродления. Премиум включится сразу после оплаты и будет работать на всех ваших устройствах с этим аккаунтом.'**
  String get sbpPayInfoApp;

  /// No description provided for @webPayTariffs.
  ///
  /// In ru, this message translates to:
  /// **'Тарифы'**
  String get webPayTariffs;

  /// No description provided for @webPayEmailTitle.
  ///
  /// In ru, this message translates to:
  /// **'Оплата через СБП'**
  String get webPayEmailTitle;

  /// No description provided for @webPayEmailBody.
  ///
  /// In ru, this message translates to:
  /// **'Оплату через СБП подключаем в ближайшие дни. Оставьте почту — напишем, как только она заработает. На неё же придёт чек.'**
  String get webPayEmailBody;

  /// No description provided for @webPayEmailHint.
  ///
  /// In ru, this message translates to:
  /// **'Электронная почта'**
  String get webPayEmailHint;

  /// No description provided for @webPayEmailInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте адрес почты'**
  String get webPayEmailInvalid;

  /// No description provided for @webPayNotify.
  ///
  /// In ru, this message translates to:
  /// **'Сообщить мне'**
  String get webPayNotify;

  /// No description provided for @webPayFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не получилось открыть оплату. Проверьте интернет и попробуйте ещё раз.'**
  String get webPayFailed;

  /// No description provided for @webPayNoConnection.
  ///
  /// In ru, this message translates to:
  /// **'Нет связи, попробуйте другую сеть'**
  String get webPayNoConnection;

  /// No description provided for @webPayCheckUnreachable.
  ///
  /// In ru, this message translates to:
  /// **'Нет связи — не удалось проверить оплату. Если вы оплатили, Премиум включится сам'**
  String get webPayCheckUnreachable;

  /// No description provided for @webPayNeedsAccount.
  ///
  /// In ru, this message translates to:
  /// **'Для оплаты войдите через Google или Apple: тестовый вход оплату не принимает.'**
  String get webPayNeedsAccount;

  /// No description provided for @webPayLiveBody.
  ///
  /// In ru, this message translates to:
  /// **'Укажите почту для чека. Дальше откроется оплата через СБП — по QR-коду или в приложении банка. Премиум включится сразу после оплаты.'**
  String get webPayLiveBody;

  /// No description provided for @webPayProceed.
  ///
  /// In ru, this message translates to:
  /// **'Перейти к оплате'**
  String get webPayProceed;

  /// No description provided for @webPayPending.
  ///
  /// In ru, this message translates to:
  /// **'Платёж обрабатывается. Премиум включится сам в течение нескольких минут — платить повторно не нужно.'**
  String get webPayPending;

  /// No description provided for @webPayCanceled.
  ///
  /// In ru, this message translates to:
  /// **'Оплата не завершена. Деньги не списаны.'**
  String get webPayCanceled;

  /// No description provided for @webPaySaved.
  ///
  /// In ru, this message translates to:
  /// **'Спасибо! Напишем на {email}, как только оплата заработает'**
  String webPaySaved(String email);

  /// No description provided for @appUpdateTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вышло обновление'**
  String get appUpdateTitle;

  /// No description provided for @appUpdateBody.
  ///
  /// In ru, this message translates to:
  /// **'В новой версии — улучшения и исправления. Обновите приложение, чтобы пользоваться ими.'**
  String get appUpdateBody;

  /// No description provided for @appUpdateVersion.
  ///
  /// In ru, this message translates to:
  /// **'Версия {version}'**
  String appUpdateVersion(String version);

  /// No description provided for @appUpdateAction.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get appUpdateAction;

  /// No description provided for @appUpdateLater.
  ///
  /// In ru, this message translates to:
  /// **'Позже'**
  String get appUpdateLater;

  /// No description provided for @appUpdateReadyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Обновление готово'**
  String get appUpdateReadyTitle;

  /// No description provided for @appUpdateReadyBody.
  ///
  /// In ru, this message translates to:
  /// **'Новая версия уже скачана. Перезапустите приложение, чтобы установить её.'**
  String get appUpdateReadyBody;

  /// No description provided for @appUpdateRestart.
  ///
  /// In ru, this message translates to:
  /// **'Перезапустить'**
  String get appUpdateRestart;

  /// No description provided for @appUpdateOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть обновление. Попробуйте позже.'**
  String get appUpdateOpenFailed;

  /// No description provided for @profile.
  ///
  /// In ru, this message translates to:
  /// **'Профиль'**
  String get profile;

  /// No description provided for @signInCardTitle.
  ///
  /// In ru, this message translates to:
  /// **'Войти в аккаунт'**
  String get signInCardTitle;

  /// No description provided for @signInCardSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить прогресс и премиум'**
  String get signInCardSubtitle;

  /// No description provided for @achievementAwardTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новое достижение'**
  String get achievementAwardTitle;

  /// No description provided for @achievementAwardPosition.
  ///
  /// In ru, this message translates to:
  /// **'{position} из {total}'**
  String achievementAwardPosition(int position, int total);

  /// No description provided for @achievements.
  ///
  /// In ru, this message translates to:
  /// **'Достижения'**
  String get achievements;

  /// No description provided for @achievementsEarnedCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} из {total}'**
  String achievementsEarnedCount(int count, int total);

  /// No description provided for @achievementLevelFormat.
  ///
  /// In ru, this message translates to:
  /// **'Ур. {level} из {total}'**
  String achievementLevelFormat(int level, int total);

  /// No description provided for @achievementSemanticsLabel.
  ///
  /// In ru, this message translates to:
  /// **'{title}, уровень {level} из {total}'**
  String achievementSemanticsLabel(String title, int level, int total);

  /// No description provided for @achievementProgressFormat.
  ///
  /// In ru, this message translates to:
  /// **'{current} из {target}'**
  String achievementProgressFormat(int current, int target);

  /// No description provided for @achievementTitleStreak.
  ///
  /// In ru, this message translates to:
  /// **'Без пропусков'**
  String get achievementTitleStreak;

  /// No description provided for @achievementTitleCoverage.
  ///
  /// In ru, this message translates to:
  /// **'Эрудит'**
  String get achievementTitleCoverage;

  /// No description provided for @achievementTitleTickets.
  ///
  /// In ru, this message translates to:
  /// **'Билет за билетом'**
  String get achievementTitleTickets;

  /// No description provided for @achievementTitleAttempts.
  ///
  /// In ru, this message translates to:
  /// **'Неутомимый'**
  String get achievementTitleAttempts;

  /// No description provided for @achievementTitleExams.
  ///
  /// In ru, this message translates to:
  /// **'Экзаменатор'**
  String get achievementTitleExams;

  /// No description provided for @achievementTitleFlawless.
  ///
  /// In ru, this message translates to:
  /// **'Без единой ошибки'**
  String get achievementTitleFlawless;

  /// No description provided for @achievementTitleMistakes.
  ///
  /// In ru, this message translates to:
  /// **'Работа над ошибками'**
  String get achievementTitleMistakes;

  /// No description provided for @achievementDescStreak.
  ///
  /// In ru, this message translates to:
  /// **'Лучшая серия дней подряд с занятиями'**
  String get achievementDescStreak;

  /// No description provided for @achievementDescCoverage.
  ///
  /// In ru, this message translates to:
  /// **'Решено разных вопросов из базы'**
  String get achievementDescCoverage;

  /// No description provided for @achievementDescTickets.
  ///
  /// In ru, this message translates to:
  /// **'Билеты, решённые на «сдал»'**
  String get achievementDescTickets;

  /// No description provided for @achievementDescAttempts.
  ///
  /// In ru, this message translates to:
  /// **'Всего ответов, включая повторные'**
  String get achievementDescAttempts;

  /// No description provided for @achievementDescExams.
  ///
  /// In ru, this message translates to:
  /// **'Сданные пробные экзамены'**
  String get achievementDescExams;

  /// No description provided for @achievementDescFlawless.
  ///
  /// In ru, this message translates to:
  /// **'Экзамены, сданные без ошибок'**
  String get achievementDescFlawless;

  /// No description provided for @achievementDescMistakes.
  ///
  /// In ru, this message translates to:
  /// **'Вопросы, в которых ошибался, а потом ответил верно'**
  String get achievementDescMistakes;

  /// No description provided for @achievementTitleRank.
  ///
  /// In ru, this message translates to:
  /// **'Покоритель рейтинга'**
  String get achievementTitleRank;

  /// No description provided for @achievementDescRank.
  ///
  /// In ru, this message translates to:
  /// **'Лучшее место в недельном рейтинге'**
  String get achievementDescRank;

  /// No description provided for @achievementRankTop.
  ///
  /// In ru, this message translates to:
  /// **'Топ-{count}'**
  String achievementRankTop(int count);

  /// No description provided for @achievementRankFirst.
  ///
  /// In ru, this message translates to:
  /// **'1 место'**
  String get achievementRankFirst;

  /// No description provided for @achievementMetalBronze.
  ///
  /// In ru, this message translates to:
  /// **'Бронза'**
  String get achievementMetalBronze;

  /// No description provided for @achievementMetalSilver.
  ///
  /// In ru, this message translates to:
  /// **'Серебро'**
  String get achievementMetalSilver;

  /// No description provided for @achievementMetalGold.
  ///
  /// In ru, this message translates to:
  /// **'Золото'**
  String get achievementMetalGold;

  /// No description provided for @achievementMetalPlatinum.
  ///
  /// In ru, this message translates to:
  /// **'Платина'**
  String get achievementMetalPlatinum;

  /// No description provided for @paywallPriceUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить цену'**
  String get paywallPriceUnavailable;

  /// No description provided for @paywallLoadingPrice.
  ///
  /// In ru, this message translates to:
  /// **'Загружаем цену…'**
  String get paywallLoadingPrice;

  /// No description provided for @paywallReloadPrice.
  ///
  /// In ru, this message translates to:
  /// **'Обновить цену'**
  String get paywallReloadPrice;

  /// No description provided for @paywallLava.
  ///
  /// In ru, this message translates to:
  /// **'Оплатить через Lava.top'**
  String get paywallLava;

  /// No description provided for @paywallLink.
  ///
  /// In ru, this message translates to:
  /// **'Открыть ссылку'**
  String get paywallLink;

  /// No description provided for @paywallPlatega.
  ///
  /// In ru, this message translates to:
  /// **'Оплатить через Platega'**
  String get paywallPlatega;

  /// No description provided for @paywallSubscribe.
  ///
  /// In ru, this message translates to:
  /// **'Оформить подписку'**
  String get paywallSubscribe;

  /// No description provided for @paywallStoreGoogle.
  ///
  /// In ru, this message translates to:
  /// **'Google Play'**
  String get paywallStoreGoogle;

  /// No description provided for @paywallMethodSbp.
  ///
  /// In ru, this message translates to:
  /// **'СБП'**
  String get paywallMethodSbp;

  /// No description provided for @paywallStoreApple.
  ///
  /// In ru, this message translates to:
  /// **'настройках Apple ID'**
  String get paywallStoreApple;

  /// No description provided for @paywallTitle.
  ///
  /// In ru, this message translates to:
  /// **'Готовьтесь\nбез ограничений'**
  String get paywallTitle;

  /// No description provided for @paywallPlanHalfYear.
  ///
  /// In ru, this message translates to:
  /// **'6 месяцев'**
  String get paywallPlanHalfYear;

  /// No description provided for @paywallPlanMonth.
  ///
  /// In ru, this message translates to:
  /// **'1 месяц'**
  String get paywallPlanMonth;

  /// No description provided for @paywallEveryHalfYear.
  ///
  /// In ru, this message translates to:
  /// **'каждые 6 месяцев'**
  String get paywallEveryHalfYear;

  /// No description provided for @paywallEveryMonth.
  ///
  /// In ru, this message translates to:
  /// **'каждый месяц'**
  String get paywallEveryMonth;

  /// No description provided for @paywallBadgeBest.
  ///
  /// In ru, this message translates to:
  /// **'Выгодно'**
  String get paywallBadgeBest;

  /// No description provided for @paywallRenewal.
  ///
  /// In ru, this message translates to:
  /// **'Продлевается автоматически. Отменить можно в любой момент в {store}.'**
  String paywallRenewal(String store);

  /// No description provided for @paywallTerms.
  ///
  /// In ru, this message translates to:
  /// **'Условия'**
  String get paywallTerms;

  /// No description provided for @paywallPrivacy.
  ///
  /// In ru, this message translates to:
  /// **'Конфиденциальность'**
  String get paywallPrivacy;

  /// No description provided for @paywallRestore.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить'**
  String get paywallRestore;

  /// No description provided for @studySecondsLeft.
  ///
  /// In ru, this message translates to:
  /// **'{seconds} с'**
  String studySecondsLeft(int seconds);

  /// No description provided for @studyRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get studyRetry;

  /// No description provided for @achievementTitleMarathon.
  ///
  /// In ru, this message translates to:
  /// **'Марафонец'**
  String get achievementTitleMarathon;

  /// No description provided for @achievementDescMarathon.
  ///
  /// In ru, this message translates to:
  /// **'Ответьте на 50, 150, 400 и 800 вопросов за один марафон.'**
  String get achievementDescMarathon;

  /// No description provided for @achievementTitlePerfect.
  ///
  /// In ru, this message translates to:
  /// **'Отличник ПДД'**
  String get achievementTitlePerfect;

  /// No description provided for @achievementDescPerfect.
  ///
  /// In ru, this message translates to:
  /// **'Билеты, решённые без единой ошибки. Последний уровень — все билеты.'**
  String get achievementDescPerfect;

  /// No description provided for @achievementTitleExamReady.
  ///
  /// In ru, this message translates to:
  /// **'Готов к экзамену'**
  String get achievementTitleExamReady;

  /// No description provided for @achievementDescExamReady.
  ///
  /// In ru, this message translates to:
  /// **'Сдайте 3, 5, 10 и 20 пробных экзаменов подряд без провала.'**
  String get achievementDescExamReady;

  /// No description provided for @achievementTitleSignsExpert.
  ///
  /// In ru, this message translates to:
  /// **'Ходячий справочник'**
  String get achievementTitleSignsExpert;

  /// No description provided for @achievementDescSignsExpert.
  ///
  /// In ru, this message translates to:
  /// **'Откройте 20, 60, 150 и 300 разных знаков в справочнике.'**
  String get achievementDescSignsExpert;

  /// No description provided for @achievementTitleEarlyBird.
  ///
  /// In ru, this message translates to:
  /// **'Ранняя пташка'**
  String get achievementTitleEarlyBird;

  /// No description provided for @achievementDescEarlyBird.
  ///
  /// In ru, this message translates to:
  /// **'Дни, когда вы занимались с 5 до 9 утра.'**
  String get achievementDescEarlyBird;

  /// No description provided for @achievementTitleNightDriver.
  ///
  /// In ru, this message translates to:
  /// **'Ночной водитель'**
  String get achievementTitleNightDriver;

  /// No description provided for @achievementDescNightDriver.
  ///
  /// In ru, this message translates to:
  /// **'Дни, когда вы занимались с 22:00 до 4:00.'**
  String get achievementDescNightDriver;

  /// No description provided for @achievementTitleComeback.
  ///
  /// In ru, this message translates to:
  /// **'Возвращение'**
  String get achievementTitleComeback;

  /// No description provided for @achievementDescComeback.
  ///
  /// In ru, this message translates to:
  /// **'Вернитесь к учёбе после перерыва в неделю и больше.'**
  String get achievementDescComeback;

  /// Accessible label for the weekly leaderboard button.
  ///
  /// In ru, this message translates to:
  /// **'Очки за неделю: {score}'**
  String studyWeeklyScore(int score);

  /// No description provided for @avatarOwnPhoto.
  ///
  /// In ru, this message translates to:
  /// **'Моё фото'**
  String get avatarOwnPhoto;

  /// No description provided for @avatarCone.
  ///
  /// In ru, this message translates to:
  /// **'Дорожный конус'**
  String get avatarCone;

  /// No description provided for @paymentRegionUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Оплата недоступна в вашем регионе'**
  String get paymentRegionUnavailable;

  /// Пункт настроек выбора языка интерфейса
  ///
  /// In ru, this message translates to:
  /// **'Язык'**
  String get languageSetting;

  /// Выбор системного языка по умолчанию
  ///
  /// In ru, this message translates to:
  /// **'По умолчанию (системный)'**
  String get languageSystem;

  /// Заголовок секции настроек интерфейса
  ///
  /// In ru, this message translates to:
  /// **'Интерфейс'**
  String get interfaceSection;

  /// No description provided for @premiumAccessTitle.
  ///
  /// In ru, this message translates to:
  /// **'Премиум-доступ'**
  String get premiumAccessTitle;

  /// No description provided for @premiumBannerValidUntil.
  ///
  /// In ru, this message translates to:
  /// **'Действует\nдо {date}'**
  String premiumBannerValidUntil(String date);

  /// No description provided for @premiumBannerActive.
  ///
  /// In ru, this message translates to:
  /// **'АКТИВЕН'**
  String get premiumBannerActive;

  /// No description provided for @profileProviderGoogle.
  ///
  /// In ru, this message translates to:
  /// **'Google Аккаунт'**
  String get profileProviderGoogle;

  /// No description provided for @profileSignedOut.
  ///
  /// In ru, this message translates to:
  /// **'Вы вышли из аккаунта'**
  String get profileSignedOut;

  /// No description provided for @profileDeleteConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Удалить аккаунт?'**
  String get profileDeleteConfirmTitle;

  /// No description provided for @profileDeleteConfirmBody.
  ///
  /// In ru, this message translates to:
  /// **'Профиль и привязка Premium к нему будут удалены навсегда. Чтобы остановить списания, отдельно отмените подписку в Google Play или App Store, где вы её оформили.'**
  String get profileDeleteConfirmBody;

  /// No description provided for @profileDeleteConfirmAction.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get profileDeleteConfirmAction;

  /// No description provided for @profileSignOutAction.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из аккаунта'**
  String get profileSignOutAction;

  /// No description provided for @profileDeleteAccountAction.
  ///
  /// In ru, this message translates to:
  /// **'Удалить аккаунт и данные'**
  String get profileDeleteAccountAction;

  /// No description provided for @subscriptionNoExpiry.
  ///
  /// In ru, this message translates to:
  /// **'Бессрочно'**
  String get subscriptionNoExpiry;

  /// No description provided for @subscriptionManageAppStore.
  ///
  /// In ru, this message translates to:
  /// **'Управлять в App Store'**
  String get subscriptionManageAppStore;

  /// No description provided for @subscriptionManageGooglePlay.
  ///
  /// In ru, this message translates to:
  /// **'Управлять в Google Play'**
  String get subscriptionManageGooglePlay;

  /// No description provided for @restorePurchases.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить покупки'**
  String get restorePurchases;

  /// No description provided for @feedLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить вопросы'**
  String get feedLoadFailed;

  /// No description provided for @feedEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Нет вопросов для отображения'**
  String get feedEmpty;

  /// No description provided for @feedSwipeHint.
  ///
  /// In ru, this message translates to:
  /// **'Свайпай'**
  String get feedSwipeHint;

  /// No description provided for @feedLimitRemaining.
  ///
  /// In ru, this message translates to:
  /// **'{remaining} из {limit}'**
  String feedLimitRemaining(int remaining, int limit);

  /// No description provided for @streakBadge.
  ///
  /// In ru, this message translates to:
  /// **'{count} ПОДРЯД'**
  String streakBadge(int count);

  /// No description provided for @streakTitle5.
  ///
  /// In ru, this message translates to:
  /// **'Старт идеальный!'**
  String get streakTitle5;

  /// No description provided for @streakSubtitle5.
  ///
  /// In ru, this message translates to:
  /// **'Мотор прогрет, жми дальше!'**
  String get streakSubtitle5;

  /// No description provided for @streakTitle10.
  ///
  /// In ru, this message translates to:
  /// **'В потоке без ошибок!'**
  String get streakTitle10;

  /// No description provided for @streakSubtitle10.
  ///
  /// In ru, this message translates to:
  /// **'Ты отлично чувствуешь дорогу!'**
  String get streakSubtitle10;

  /// No description provided for @streakTitle20.
  ///
  /// In ru, this message translates to:
  /// **'Огненный форсаж!'**
  String get streakTitle20;

  /// No description provided for @streakSubtitle20.
  ///
  /// In ru, this message translates to:
  /// **'Билет за билетом! Инспектор в шоке!'**
  String get streakSubtitle20;

  /// No description provided for @streakTitle50.
  ///
  /// In ru, this message translates to:
  /// **'Легенда автошколы!'**
  String get streakTitle50;

  /// No description provided for @streakSubtitle50.
  ///
  /// In ru, this message translates to:
  /// **'Тебя уже ничто не остановит на дороге!'**
  String get streakSubtitle50;

  /// No description provided for @streakTitle100.
  ///
  /// In ru, this message translates to:
  /// **'Космический уровень!'**
  String get streakTitle100;

  /// No description provided for @streakSubtitle100.
  ///
  /// In ru, this message translates to:
  /// **'Экзамен сдашь даже с закрытыми глазами!'**
  String get streakSubtitle100;

  /// No description provided for @premiumCelebrationPurchasedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Премиум открыт!'**
  String get premiumCelebrationPurchasedTitle;

  /// No description provided for @premiumCelebrationGrantedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вам выдан Премиум!'**
  String get premiumCelebrationGrantedTitle;

  /// No description provided for @premiumCelebrationPurchasedBody.
  ///
  /// In ru, this message translates to:
  /// **'Спасибо за поддержку! Все возможности уже открыты.'**
  String get premiumCelebrationPurchasedBody;

  /// No description provided for @premiumCelebrationGrantedBody.
  ///
  /// In ru, this message translates to:
  /// **'Все возможности уже открыты — пользуйтесь!'**
  String get premiumCelebrationGrantedBody;

  /// No description provided for @premiumCelebrationUntil.
  ///
  /// In ru, this message translates to:
  /// **'Доступ до {date}'**
  String premiumCelebrationUntil(String date);

  /// No description provided for @premiumCelebrationLifetime.
  ///
  /// In ru, this message translates to:
  /// **'Доступ навсегда'**
  String get premiumCelebrationLifetime;

  /// No description provided for @premiumCelebrationAction.
  ///
  /// In ru, this message translates to:
  /// **'Отлично!'**
  String get premiumCelebrationAction;

  /// No description provided for @aiSheetTitle.
  ///
  /// In ru, this message translates to:
  /// **'ИИ-Автоинструктор'**
  String get aiSheetTitle;

  /// No description provided for @aiLoadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось получить ответ. Проверьте интернет-соединение и попробуйте еще раз.'**
  String get aiLoadError;

  /// No description provided for @aiLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить ответ'**
  String get aiLoadFailed;

  /// No description provided for @aiThinking.
  ///
  /// In ru, this message translates to:
  /// **'ИИ анализирует ситуацию на дороге...'**
  String get aiThinking;

  /// No description provided for @aiTyping.
  ///
  /// In ru, this message translates to:
  /// **'Нейросеть печатает ответ...'**
  String get aiTyping;

  /// No description provided for @aiInputHint.
  ///
  /// In ru, this message translates to:
  /// **'Задайте вопрос нейросети...'**
  String get aiInputHint;

  /// No description provided for @aiLimitExhausted.
  ///
  /// In ru, this message translates to:
  /// **'Лимит {limit} вопросов исчерпан'**
  String aiLimitExhausted(int limit);

  /// No description provided for @aiGoPremium.
  ///
  /// In ru, this message translates to:
  /// **'С Premium можно задать ИИ больше вопросов в день'**
  String get aiGoPremium;

  /// No description provided for @supportChatTitle.
  ///
  /// In ru, this message translates to:
  /// **'Поддержка'**
  String get supportChatTitle;

  /// No description provided for @supportChatSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Поддержка ПДД Израиль'**
  String get supportChatSubtitle;

  /// No description provided for @supportChatTelegramNotice.
  ///
  /// In ru, this message translates to:
  /// **'Отправляя сообщение, вы разрешаете передать текст и фото в закрытую группу поддержки в Telegram для ответа.'**
  String get supportChatTelegramNotice;

  /// No description provided for @supportChatTelegramSend.
  ///
  /// In ru, this message translates to:
  /// **'Отправить в поддержку через Telegram'**
  String get supportChatTelegramSend;

  /// No description provided for @supportChatPlaceholder.
  ///
  /// In ru, this message translates to:
  /// **'Напишите сообщение...'**
  String get supportChatPlaceholder;

  /// No description provided for @supportChatEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Чат с поддержкой'**
  String get supportChatEmptyTitle;

  /// No description provided for @supportChatEmptySubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Напишите любой вопрос о билетах, правилах или приложении — мы поможем разобраться.'**
  String get supportChatEmptySubtitle;

  /// No description provided for @supportChatRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get supportChatRetry;

  /// No description provided for @supportManagerName.
  ///
  /// In ru, this message translates to:
  /// **'Менеджер Сергей'**
  String get supportManagerName;

  /// No description provided for @supportChatCamera.
  ///
  /// In ru, this message translates to:
  /// **'Сделать снимок'**
  String get supportChatCamera;

  /// No description provided for @supportChatGallery.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать из галереи'**
  String get supportChatGallery;

  /// No description provided for @supportChatPhoto.
  ///
  /// In ru, this message translates to:
  /// **'Фотография'**
  String get supportChatPhoto;

  /// No description provided for @supportChatImageLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить фото'**
  String get supportChatImageLoadFailed;

  /// No description provided for @supportChatClosed.
  ///
  /// In ru, this message translates to:
  /// **'Обращение завершено. Если появятся вопросы — просто напишите сюда.'**
  String get supportChatClosed;

  /// No description provided for @supportChatImageTooLarge.
  ///
  /// In ru, this message translates to:
  /// **'Изображение слишком большое (макс. 10 МБ)'**
  String get supportChatImageTooLarge;

  /// No description provided for @supportChatEmailTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Написать на почту'**
  String get supportChatEmailTooltip;

  /// No description provided for @supportChatTelegramTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Написать в Telegram'**
  String get supportChatTelegramTooltip;

  /// No description provided for @supportChatEmailCopied.
  ///
  /// In ru, this message translates to:
  /// **'Почта скопирована: {email}'**
  String supportChatEmailCopied(String email);

  /// No description provided for @supportChatEmailOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть почту или скопировать адрес. Напишите нам: {email}'**
  String supportChatEmailOpenFailed(String email);

  /// No description provided for @appVersion.
  ///
  /// In ru, this message translates to:
  /// **'Версия {version}'**
  String appVersion(String version);

  /// No description provided for @studyRatingReload.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get studyRatingReload;

  /// No description provided for @aiCorrectAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Правильный ответ: **{answer}**'**
  String aiCorrectAnswer(String answer);

  /// No description provided for @aiOfficialComment.
  ///
  /// In ru, this message translates to:
  /// **'Официальный комментарий'**
  String get aiOfficialComment;

  /// No description provided for @aiNoOfficialComment.
  ///
  /// In ru, this message translates to:
  /// **'Для этого вопроса официальный комментарий отсутствует.'**
  String get aiNoOfficialComment;

  /// No description provided for @aiSuggestRule.
  ///
  /// In ru, this message translates to:
  /// **'Какое правило применяется в этом вопросе?'**
  String get aiSuggestRule;

  /// No description provided for @aiSuggestWhy.
  ///
  /// In ru, this message translates to:
  /// **'Почему верен именно этот ответ?'**
  String get aiSuggestWhy;

  /// No description provided for @aiSuggestExceptions.
  ///
  /// In ru, this message translates to:
  /// **'Есть ли исключения из этого правила?'**
  String get aiSuggestExceptions;

  /// No description provided for @aiSignInRequired.
  ///
  /// In ru, this message translates to:
  /// **'Войдите в аккаунт для вопросов ИИ'**
  String get aiSignInRequired;

  /// No description provided for @aiQuotaWait.
  ///
  /// In ru, this message translates to:
  /// **'Дневной лимит ИИ исчерпан. Попробуйте после обновления лимита.'**
  String get aiQuotaWait;

  /// No description provided for @purchaseLegacyOwnerRequired.
  ///
  /// In ru, this message translates to:
  /// **'Старую покупку App Store нужно связать с аккаунтом через поддержку. Не платите повторно: напишите в поддержку и приложите чек Apple.'**
  String get purchaseLegacyOwnerRequired;

  /// No description provided for @profileAppleRevokeInstructions.
  ///
  /// In ru, this message translates to:
  /// **'Данные аккаунта удалены. Для старого входа через Apple также откройте настройки Apple Account → «Вход с Apple», выберите приложение и прекратите использование Apple ID.'**
  String get profileAppleRevokeInstructions;

  /// No description provided for @profileAppleOpenSettings.
  ///
  /// In ru, this message translates to:
  /// **'Настройки Apple Account'**
  String get profileAppleOpenSettings;

  /// No description provided for @aiTemporaryWait.
  ///
  /// In ru, this message translates to:
  /// **'ИИ временно недоступен. Попробуйте позже.'**
  String get aiTemporaryWait;

  /// No description provided for @webPayCreationReview.
  ///
  /// In ru, this message translates to:
  /// **'Нужно проверить эту оплату. Не платите повторно. Откройте «Настройки → Поддержка» и укажите номер заказа: {order}'**
  String webPayCreationReview(String order);

  /// No description provided for @webPayCreationPending.
  ///
  /// In ru, this message translates to:
  /// **'Запрос оплаты ещё обрабатывается. Не платите повторно. Заказ: {order}. Если страница оплаты не открылась, обратитесь в «Настройки → Поддержка».'**
  String webPayCreationPending(String order);

  /// No description provided for @profileAppleRevokePending.
  ///
  /// In ru, this message translates to:
  /// **'Данные аккаунта удалены. Запрос на отзыв доступа Apple сохранён. Мы завершим отзыв автоматически, когда сервис Apple снова станет доступен.'**
  String get profileAppleRevokePending;

  /// No description provided for @notificationPromptTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не пропускайте важное'**
  String get notificationPromptTitle;

  /// No description provided for @notificationPromptBody.
  ///
  /// In ru, this message translates to:
  /// **'Напомним о занятиях, чтобы не прерывать серию, и расскажем о новых функциях приложения. Отключить можно в настройках.'**
  String get notificationPromptBody;

  /// No description provided for @notificationPromptEnable.
  ///
  /// In ru, this message translates to:
  /// **'Включить уведомления'**
  String get notificationPromptEnable;

  /// No description provided for @notificationPromptLater.
  ///
  /// In ru, this message translates to:
  /// **'Не сейчас'**
  String get notificationPromptLater;

  /// No description provided for @premiumBannerSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Лента без лимита, озвучка и больше вопросов ИИ'**
  String get premiumBannerSubtitle;

  /// No description provided for @premiumPlansTitle.
  ///
  /// In ru, this message translates to:
  /// **'Выберите свой Премиум'**
  String get premiumPlansTitle;

  /// No description provided for @examQuestionUnit.
  ///
  /// In ru, this message translates to:
  /// **'вопросов'**
  String get examQuestionUnit;

  /// No description provided for @examMinuteUnit.
  ///
  /// In ru, this message translates to:
  /// **'минут'**
  String get examMinuteUnit;

  /// No description provided for @premiumBenefitAiTitle.
  ///
  /// In ru, this message translates to:
  /// **'ИИ-инструктор'**
  String get premiumBenefitAiTitle;

  /// No description provided for @premiumBenefitAiDetail.
  ///
  /// In ru, this message translates to:
  /// **'больше вопросов в день'**
  String get premiumBenefitAiDetail;

  /// No description provided for @premiumBenefitVoiceTitle.
  ///
  /// In ru, this message translates to:
  /// **'Качественная'**
  String get premiumBenefitVoiceTitle;

  /// No description provided for @premiumBenefitVoiceDetail.
  ///
  /// In ru, this message translates to:
  /// **'системная озвучка'**
  String get premiumBenefitVoiceDetail;

  /// No description provided for @premiumBenefitFeedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Безлимитная'**
  String get premiumBenefitFeedTitle;

  /// No description provided for @premiumBenefitFeedDetail.
  ///
  /// In ru, this message translates to:
  /// **'лента вопросов'**
  String get premiumBenefitFeedDetail;

  /// No description provided for @rateUs.
  ///
  /// In ru, this message translates to:
  /// **'Оцените нас'**
  String get rateUs;

  /// No description provided for @rateUsOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть магазин. Попробуйте ещё раз.'**
  String get rateUsOpenFailed;

  /// No description provided for @marathon.
  ///
  /// In ru, this message translates to:
  /// **'Марафон'**
  String get marathon;

  /// No description provided for @marathonResumeTitle.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить марафон?'**
  String get marathonResumeTitle;

  /// No description provided for @marathonProgress.
  ///
  /// In ru, this message translates to:
  /// **'{answered} из {total}'**
  String marathonProgress(int answered, int total);

  /// No description provided for @marathonRestart.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить и начать сначала'**
  String get marathonRestart;

  /// No description provided for @marathonCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Марафон пройден!'**
  String get marathonCompleted;

  /// No description provided for @marathonViewResults.
  ///
  /// In ru, this message translates to:
  /// **'Посмотреть результат'**
  String get marathonViewResults;

  /// No description provided for @marathonOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть марафон. Попробуйте ещё раз.'**
  String get marathonOpenFailed;

  /// No description provided for @marathonSaveFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить марафон. Попробуйте ещё раз перед выходом.'**
  String get marathonSaveFailed;

  /// No description provided for @inboxTitle.
  ///
  /// In ru, this message translates to:
  /// **'Уведомления'**
  String get inboxTitle;

  /// No description provided for @inboxEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Здесь появятся новости приложения и сообщения о вашей подписке'**
  String get inboxEmpty;

  /// No description provided for @inboxUnread.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} непрочитанное} few{{count} непрочитанных} many{{count} непрочитанных} other{{count} непрочитанного}}'**
  String inboxUnread(int count);

  /// No description provided for @inboxPremiumStartedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Премиум активирован'**
  String get inboxPremiumStartedTitle;

  /// No description provided for @inboxPremiumStartedBody.
  ///
  /// In ru, this message translates to:
  /// **'Премиум действует до {date}. Спасибо, что готовитесь с нами!'**
  String inboxPremiumStartedBody(String date);

  /// No description provided for @inboxPremiumStartedForever.
  ///
  /// In ru, this message translates to:
  /// **'Премиум действует без ограничения срока. Спасибо, что готовитесь с нами!'**
  String get inboxPremiumStartedForever;

  /// No description provided for @inboxPremiumEndedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Премиум закончился'**
  String get inboxPremiumEndedTitle;

  /// No description provided for @inboxPremiumEndedBody.
  ///
  /// In ru, this message translates to:
  /// **'Срок Премиума истёк {date}. Продлите его, чтобы вернуть безлимит.'**
  String inboxPremiumEndedBody(String date);

  /// No description provided for @inboxRenew.
  ///
  /// In ru, this message translates to:
  /// **'Продлить'**
  String get inboxRenew;

  /// No description provided for @inboxUpdateTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вышла версия {version}'**
  String inboxUpdateTitle(String version);

  /// No description provided for @inboxUpdateBody.
  ///
  /// In ru, this message translates to:
  /// **'Обновите приложение, чтобы получить новые возможности и исправления.'**
  String get inboxUpdateBody;

  /// No description provided for @inboxUpdateAction.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get inboxUpdateAction;

  /// No description provided for @inboxOpen.
  ///
  /// In ru, this message translates to:
  /// **'Открыть'**
  String get inboxOpen;

  /// Inbox list title of an admin message that is only a picture
  ///
  /// In ru, this message translates to:
  /// **'Новое сообщение'**
  String get inboxPictureTitle;

  /// No description provided for @trainingKeyboardHint.
  ///
  /// In ru, this message translates to:
  /// **'Цифры — ответ · Enter — продолжить · ←/→ — вопросы · Esc — назад'**
  String get trainingKeyboardHint;

  /// No description provided for @examKeyboardHint.
  ///
  /// In ru, this message translates to:
  /// **'Цифры — ответ · ←/→ — вопросы · Esc — назад'**
  String get examKeyboardHint;

  /// No description provided for @inboxHomeAlert.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{У вас новое уведомление} few{У вас {count} новых уведомления} many{У вас {count} новых уведомлений} other{У вас {count} новых уведомления}}'**
  String inboxHomeAlert(int count);

  /// No description provided for @progressSyncDeferred.
  ///
  /// In ru, this message translates to:
  /// **'Прогресс сохранён на устройстве. Синхронизация продолжится, когда сервер станет доступен.'**
  String get progressSyncDeferred;

  /// No description provided for @checkoutStepReturn.
  ///
  /// In ru, this message translates to:
  /// **'Вернитесь в приложение'**
  String get checkoutStepReturn;

  /// No description provided for @checkoutAccount.
  ///
  /// In ru, this message translates to:
  /// **'Премиум будет подключён к аккаунту'**
  String get checkoutAccount;

  /// No description provided for @checkoutChangeAccount.
  ///
  /// In ru, this message translates to:
  /// **'Вернуться к входу'**
  String get checkoutChangeAccount;

  /// No description provided for @checkoutExistingPremium.
  ///
  /// In ru, this message translates to:
  /// **'У вас уже есть Премиум. Покупка добавит выбранный срок после действующего доступа. Автопродление в App Store или Google Play этой оплатой не отключается.'**
  String get checkoutExistingPremium;

  /// No description provided for @checkoutChoosePlan.
  ///
  /// In ru, this message translates to:
  /// **'Выберите срок доступа'**
  String get checkoutChoosePlan;

  /// No description provided for @checkoutReceiptEmailLabel.
  ///
  /// In ru, this message translates to:
  /// **'Почта для чека'**
  String get checkoutReceiptEmailLabel;

  /// No description provided for @checkoutPaymentTerms.
  ///
  /// In ru, this message translates to:
  /// **'Разовая оплата без автопродления. Нажимая «Оплатить через СБП», вы принимаете пользовательское соглашение. Оплата откроется на защищённой странице Platega; итоговая сумма, включая возможную комиссию, будет показана до подтверждения в банке.'**
  String get checkoutPaymentTerms;

  /// No description provided for @checkoutUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас не удалось подтвердить доступность СБП. Проверьте подключение и попробуйте обновить страницу оплаты.'**
  String get checkoutUnavailable;

  /// No description provided for @checkoutRetryAvailability.
  ///
  /// In ru, this message translates to:
  /// **'Проверить доступность СБП'**
  String get checkoutRetryAvailability;

  /// No description provided for @checkoutCheck.
  ///
  /// In ru, this message translates to:
  /// **'Проверить оплату'**
  String get checkoutCheck;

  /// No description provided for @checkoutContinue.
  ///
  /// In ru, this message translates to:
  /// **'Вернуться к этому платежу'**
  String get checkoutContinue;

  /// No description provided for @checkoutChooseAgain.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать тариф заново'**
  String get checkoutChooseAgain;

  /// No description provided for @checkoutCanceled.
  ///
  /// In ru, this message translates to:
  /// **'Этот платёж не завершён или возвращён. Если вы видите списание, обратитесь в поддержку с номером заказа перед повторной оплатой.'**
  String get checkoutCanceled;

  /// No description provided for @checkoutCheckFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось проверить платёж. Проверьте интернет и убедитесь, что вошли в аккаунт, с которого начали оплату. Не платите повторно до проверки результата.'**
  String get checkoutCheckFailed;

  /// No description provided for @checkoutCreateRetry.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось получить результат запроса. Выбранный тариф и почта сохранены: повторите тот же запрос, чтобы восстановить оплату. Если проблема остаётся, обратитесь в поддержку.'**
  String get checkoutCreateRetry;

  /// No description provided for @checkoutRetryCreate.
  ///
  /// In ru, this message translates to:
  /// **'Повторить тот же запрос'**
  String get checkoutRetryCreate;

  /// No description provided for @checkoutSupport.
  ///
  /// In ru, this message translates to:
  /// **'Поддержка по оплате'**
  String get checkoutSupport;

  /// No description provided for @checkoutOrder.
  ///
  /// In ru, this message translates to:
  /// **'Заказ: {order}'**
  String checkoutOrder(String order);

  /// No description provided for @checkoutDurationWeek.
  ///
  /// In ru, this message translates to:
  /// **'7 дней доступа'**
  String get checkoutDurationWeek;

  /// No description provided for @checkoutDurationQuarter.
  ///
  /// In ru, this message translates to:
  /// **'90 дней доступа'**
  String get checkoutDurationQuarter;

  /// No description provided for @checkoutTabAccount.
  ///
  /// In ru, this message translates to:
  /// **'Вход'**
  String get checkoutTabAccount;

  /// No description provided for @checkoutTabPayment.
  ///
  /// In ru, this message translates to:
  /// **'Оплата'**
  String get checkoutTabPayment;

  /// No description provided for @checkoutTabDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get checkoutTabDone;

  /// No description provided for @checkoutSignInTitle.
  ///
  /// In ru, this message translates to:
  /// **'Войдите в аккаунт'**
  String get checkoutSignInTitle;

  /// No description provided for @checkoutSignInSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Выберите аккаунт, который используете в приложении.'**
  String get checkoutSignInSubtitle;

  /// No description provided for @checkoutWaitingTitle.
  ///
  /// In ru, this message translates to:
  /// **'Проверяем оплату'**
  String get checkoutWaitingTitle;

  /// No description provided for @checkoutIssueTitle.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте статус оплаты'**
  String get checkoutIssueTitle;

  /// No description provided for @checkoutWaitingSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Результат появится здесь после проверки платежа.'**
  String get checkoutWaitingSubtitle;

  /// No description provided for @checkoutAccountPaid.
  ///
  /// In ru, this message translates to:
  /// **'Премиум подключён к аккаунту'**
  String get checkoutAccountPaid;

  /// No description provided for @checkoutStageLabel.
  ///
  /// In ru, this message translates to:
  /// **'Шаг {step} из 3: {title}'**
  String checkoutStageLabel(int step, String title);

  /// No description provided for @checkoutStageCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Завершён'**
  String get checkoutStageCompleted;

  /// No description provided for @referralSettingsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Пригласить друга'**
  String get referralSettingsTitle;

  /// No description provided for @referralPlansTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ввести промокод'**
  String get referralPlansTitle;

  /// No description provided for @referralEqualReward.
  ///
  /// In ru, this message translates to:
  /// **'По {days, plural, one{{days} дню} few{{days} дня} many{{days} дней} other{{days} дня}} Premium вам и другу после активации кода'**
  String referralEqualReward(int days);

  /// No description provided for @referralRules.
  ///
  /// In ru, this message translates to:
  /// **'Друг активирует ваш код — вам +{inviter} дня, ему +{friend} дня Премиума.'**
  String referralRules(int inviter, int friend);

  /// No description provided for @referralYourCode.
  ///
  /// In ru, this message translates to:
  /// **'Ваш код'**
  String get referralYourCode;

  /// No description provided for @referralCopyCode.
  ///
  /// In ru, this message translates to:
  /// **'Скопировать код'**
  String get referralCopyCode;

  /// No description provided for @referralShareButton.
  ///
  /// In ru, this message translates to:
  /// **'Отправить приглашение'**
  String get referralShareButton;

  /// No description provided for @referralInviteCopied.
  ///
  /// In ru, this message translates to:
  /// **'Приглашение скопировано'**
  String get referralInviteCopied;

  /// No description provided for @referralStatsInvited.
  ///
  /// In ru, this message translates to:
  /// **'Активировали код: {count}'**
  String referralStatsInvited(int count);

  /// No description provided for @referralStatsDays.
  ///
  /// In ru, this message translates to:
  /// **'Начислено: {days, plural, one{{days} день} few{{days} дня} many{{days} дней} other{{days} дня}}'**
  String referralStatsDays(int days);

  /// No description provided for @referralActivateButton.
  ///
  /// In ru, this message translates to:
  /// **'Активировать'**
  String get referralActivateButton;

  /// No description provided for @referralActivating.
  ///
  /// In ru, this message translates to:
  /// **'Активируем…'**
  String get referralActivating;

  /// No description provided for @referralSuccessDays.
  ///
  /// In ru, this message translates to:
  /// **'Начислено {days, plural, one{{days} день} few{{days} дня} many{{days} дней} other{{days} дня}} по промокоду {code}'**
  String referralSuccessDays(int days, String code);

  /// No description provided for @referralSignInRequired.
  ///
  /// In ru, this message translates to:
  /// **'Войдите в аккаунт и повторите попытку.'**
  String get referralSignInRequired;

  /// No description provided for @referralSignInButton.
  ///
  /// In ru, this message translates to:
  /// **'Войти и получить код'**
  String get referralSignInButton;

  /// No description provided for @referralErrorSelf.
  ///
  /// In ru, this message translates to:
  /// **'Это ваш код. Введите код друга.'**
  String get referralErrorSelf;

  /// No description provided for @referralErrorAlreadyUsed.
  ///
  /// In ru, this message translates to:
  /// **'Вы уже активировали код приглашения.'**
  String get referralErrorAlreadyUsed;

  /// No description provided for @referralErrorNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Код не найден. Проверьте его.'**
  String get referralErrorNotFound;

  /// No description provided for @referralErrorInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Введите код латиницей или вставьте ссылку приглашения.'**
  String get referralErrorInvalid;

  /// No description provided for @referralErrorRateLimited.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много попыток. Повторите позже.'**
  String get referralErrorRateLimited;

  /// No description provided for @referralClaimPending.
  ///
  /// In ru, this message translates to:
  /// **'Начисление ещё идёт. Попробуйте позже с тем же кодом.'**
  String get referralClaimPending;

  /// No description provided for @referralClaimError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось проверить код. Попробуйте ещё раз.'**
  String get referralClaimError;

  /// No description provided for @referralShareText.
  ///
  /// In ru, this message translates to:
  /// **'ПДД Израиль: {days, plural, one{{days} день} few{{days} дня} many{{days} дней} other{{days} дня}} Премиума по коду {code}. Введите код в настройках приложения или откройте ссылку: {link}'**
  String referralShareText(String code, String link, int days);

  /// No description provided for @referralCodeCopied.
  ///
  /// In ru, this message translates to:
  /// **'Код скопирован'**
  String get referralCodeCopied;

  /// No description provided for @referralCopyError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось скопировать'**
  String get referralCopyError;

  /// No description provided for @referralLoadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить ваш код'**
  String get referralLoadError;

  /// No description provided for @referralRetryButton.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get referralRetryButton;

  /// No description provided for @promoTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ввести промокод'**
  String get promoTitle;

  /// No description provided for @promoFieldTitle.
  ///
  /// In ru, this message translates to:
  /// **'Промокод'**
  String get promoFieldTitle;

  /// No description provided for @promoReferralTerms.
  ///
  /// In ru, this message translates to:
  /// **'Друг может активировать код в первые 7 дней после регистрации. Один код друга на аккаунт.'**
  String get promoReferralTerms;

  /// No description provided for @promoReferralIneligible.
  ///
  /// In ru, this message translates to:
  /// **'Код друга доступен только в первые 7 дней после регистрации.'**
  String get promoReferralIneligible;

  /// No description provided for @promoUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Этот промокод сейчас недоступен.'**
  String get promoUnavailable;

  /// No description provided for @promoExpired.
  ///
  /// In ru, this message translates to:
  /// **'Срок действия промокода истёк.'**
  String get promoExpired;

  /// No description provided for @promoNotStarted.
  ///
  /// In ru, this message translates to:
  /// **'Акция ещё не началась.'**
  String get promoNotStarted;

  /// No description provided for @promoExhausted.
  ///
  /// In ru, this message translates to:
  /// **'Лимит активаций этого промокода исчерпан.'**
  String get promoExhausted;

  /// No description provided for @promoAlreadyApplied.
  ///
  /// In ru, this message translates to:
  /// **'Этот код уже был активирован. Повторно дни не начисляются.'**
  String get promoAlreadyApplied;

  /// No description provided for @appName.
  ///
  /// In ru, this message translates to:
  /// **'ПДД Израиль'**
  String get appName;

  /// No description provided for @supportAttachmentSticker.
  ///
  /// In ru, this message translates to:
  /// **'[Стикер]'**
  String get supportAttachmentSticker;

  /// No description provided for @supportAttachmentVoice.
  ///
  /// In ru, this message translates to:
  /// **'[Голосовое сообщение]'**
  String get supportAttachmentVoice;

  /// No description provided for @supportAttachmentDocument.
  ///
  /// In ru, this message translates to:
  /// **'[Документ]'**
  String get supportAttachmentDocument;

  /// No description provided for @supportAttachmentOther.
  ///
  /// In ru, this message translates to:
  /// **'[Вложение]'**
  String get supportAttachmentOther;

  /// No description provided for @homeWidgetName.
  ///
  /// In ru, this message translates to:
  /// **'Серия занятий'**
  String get homeWidgetName;

  /// No description provided for @homeWidgetCurrent.
  ///
  /// In ru, this message translates to:
  /// **'Дней подряд'**
  String get homeWidgetCurrent;

  /// No description provided for @homeWidgetBest.
  ///
  /// In ru, this message translates to:
  /// **'Рекорд дней'**
  String get homeWidgetBest;

  /// No description provided for @homeWidgetDone.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня засчитано'**
  String get homeWidgetDone;

  /// No description provided for @homeWidgetContinue.
  ///
  /// In ru, this message translates to:
  /// **'Сохрани серию сегодня'**
  String get homeWidgetContinue;

  /// No description provided for @homeWidgetStart.
  ///
  /// In ru, this message translates to:
  /// **'Начни новую серию'**
  String get homeWidgetStart;

  /// No description provided for @addToFavorites.
  ///
  /// In ru, this message translates to:
  /// **'Добавить в избранное'**
  String get addToFavorites;

  /// No description provided for @removeFromFavorites.
  ///
  /// In ru, this message translates to:
  /// **'Убрать из избранного'**
  String get removeFromFavorites;

  /// No description provided for @ratingLeagueCadet.
  ///
  /// In ru, this message translates to:
  /// **'Курсант'**
  String get ratingLeagueCadet;

  /// No description provided for @ratingLeagueDriver.
  ///
  /// In ru, this message translates to:
  /// **'Водитель'**
  String get ratingLeagueDriver;

  /// No description provided for @ratingLeagueConfident.
  ///
  /// In ru, this message translates to:
  /// **'Уверенный'**
  String get ratingLeagueConfident;

  /// No description provided for @ratingLeaguePro.
  ///
  /// In ru, this message translates to:
  /// **'Профи'**
  String get ratingLeaguePro;

  /// No description provided for @ratingLeagueInstructor.
  ///
  /// In ru, this message translates to:
  /// **'Инструктор'**
  String get ratingLeagueInstructor;

  /// No description provided for @ratingLeagueLegend.
  ///
  /// In ru, this message translates to:
  /// **'Легенда ПДД'**
  String get ratingLeagueLegend;

  /// No description provided for @ratingTitle.
  ///
  /// In ru, this message translates to:
  /// **'Рейтинг'**
  String get ratingTitle;

  /// No description provided for @ratingTabLeague.
  ///
  /// In ru, this message translates to:
  /// **'Лига'**
  String get ratingTabLeague;

  /// No description provided for @ratingTabSchool.
  ///
  /// In ru, this message translates to:
  /// **'Моя группа'**
  String get ratingTabSchool;

  /// No description provided for @ratingCohortJoinHint.
  ///
  /// In ru, this message translates to:
  /// **'Решите билет, чтобы попасть в рейтинг этой недели.'**
  String get ratingCohortJoinHint;

  /// No description provided for @ratingSchoolEmpty.
  ///
  /// In ru, this message translates to:
  /// **'В группе автошколы пока нет очков на этой неделе'**
  String get ratingSchoolEmpty;

  /// No description provided for @ratingGuestTitle.
  ///
  /// In ru, this message translates to:
  /// **'Соревнуйтесь в лигах ПДД'**
  String get ratingGuestTitle;

  /// No description provided for @ratingGuestHint.
  ///
  /// In ru, this message translates to:
  /// **'Войдите, чтобы копить очки за занятия и подниматься по лигам'**
  String get ratingGuestHint;

  /// No description provided for @ratingSignInAction.
  ///
  /// In ru, this message translates to:
  /// **'Войти и начать'**
  String get ratingSignInAction;

  /// No description provided for @ratingResultSeasonBadgeTop3.
  ///
  /// In ru, this message translates to:
  /// **'Значок Зала славы «Топ-3»'**
  String get ratingResultSeasonBadgeTop3;

  /// No description provided for @ratingResultSeasonBadgeTop5.
  ///
  /// In ru, this message translates to:
  /// **'Значок Зала славы «Топ-5»'**
  String get ratingResultSeasonBadgeTop5;

  /// No description provided for @ratingResultWeekTitle.
  ///
  /// In ru, this message translates to:
  /// **'Итоги недели'**
  String get ratingResultWeekTitle;

  /// No description provided for @ratingResultSeasonTitle.
  ///
  /// In ru, this message translates to:
  /// **'Итоги сезона'**
  String get ratingResultSeasonTitle;

  /// No description provided for @ratingResultPromoted.
  ///
  /// In ru, this message translates to:
  /// **'Повышение! Новая лига — «{league}»'**
  String ratingResultPromoted(String league);

  /// No description provided for @ratingResultStayed.
  ///
  /// In ru, this message translates to:
  /// **'Вы сохранили место в лиге «{league}»'**
  String ratingResultStayed(String league);

  /// No description provided for @ratingResultDemoted.
  ///
  /// In ru, this message translates to:
  /// **'Переход в лигу «{league}»'**
  String ratingResultDemoted(String league);

  /// No description provided for @ratingResultSoftReset.
  ///
  /// In ru, this message translates to:
  /// **'Новый месяц! Старт сезона в лиге «{league}»'**
  String ratingResultSoftReset(String league);

  /// No description provided for @ratingResultPlace.
  ///
  /// In ru, this message translates to:
  /// **'{rank} место из {total}'**
  String ratingResultPlace(int rank, int total);

  /// No description provided for @ratingResultMedalGold.
  ///
  /// In ru, this message translates to:
  /// **'Золотая медаль недели'**
  String get ratingResultMedalGold;

  /// No description provided for @ratingResultMedalSilver.
  ///
  /// In ru, this message translates to:
  /// **'Серебряная медаль недели'**
  String get ratingResultMedalSilver;

  /// No description provided for @ratingResultMedalBronze.
  ///
  /// In ru, this message translates to:
  /// **'Бронзовая медаль недели'**
  String get ratingResultMedalBronze;

  /// No description provided for @ratingResultContinue.
  ///
  /// In ru, this message translates to:
  /// **'Отлично!'**
  String get ratingResultContinue;

  /// No description provided for @ratingHomeLeaguePlace.
  ///
  /// In ru, this message translates to:
  /// **'{league} · #{rank}'**
  String ratingHomeLeaguePlace(String league, int rank);

  /// No description provided for @ratingReminderTitle.
  ///
  /// In ru, this message translates to:
  /// **'Финал недели уже близко!'**
  String get ratingReminderTitle;

  /// No description provided for @ratingReminderBodyPromote.
  ///
  /// In ru, this message translates to:
  /// **'До итогов меньше 4 часов — вы рядом с зоной повышения!'**
  String get ratingReminderBodyPromote;

  /// No description provided for @ratingReminderBodyDemote.
  ///
  /// In ru, this message translates to:
  /// **'До итогов меньше 4 часов — удержите место в лиге «{league}»!'**
  String ratingReminderBodyDemote(String league);

  /// No description provided for @settingsRatingReminders.
  ///
  /// In ru, this message translates to:
  /// **'Напоминания о рейтинге недели'**
  String get settingsRatingReminders;

  /// No description provided for @settingsRatingRemindersHint.
  ///
  /// In ru, this message translates to:
  /// **'В воскресенье вечером, если вы рядом с границей лиги'**
  String get settingsRatingRemindersHint;

  /// No description provided for @ratingPointsToast.
  ///
  /// In ru, this message translates to:
  /// **'+{points} в рейтинг'**
  String ratingPointsToast(int points);

  /// No description provided for @ratingEndsInDaysHours.
  ///
  /// In ru, this message translates to:
  /// **'{days} д. {hours} ч.'**
  String ratingEndsInDaysHours(int days, int hours);

  /// No description provided for @ratingEndsInHours.
  ///
  /// In ru, this message translates to:
  /// **'{hours} ч.'**
  String ratingEndsInHours(int hours);

  /// No description provided for @ratingMetricPlace.
  ///
  /// In ru, this message translates to:
  /// **'Место'**
  String get ratingMetricPlace;

  /// No description provided for @ratingMetricTimeLeft.
  ///
  /// In ru, this message translates to:
  /// **'До итогов'**
  String get ratingMetricTimeLeft;

  /// No description provided for @ratingWeeklyPointsHeader.
  ///
  /// In ru, this message translates to:
  /// **'Очки за неделю'**
  String get ratingWeeklyPointsHeader;

  /// No description provided for @ratingEndsInDays.
  ///
  /// In ru, this message translates to:
  /// **'{days} дн.'**
  String ratingEndsInDays(int days);

  /// No description provided for @lavaSubscribe.
  ///
  /// In ru, this message translates to:
  /// **'Подписка с автопродлением через Lava.top'**
  String get lavaSubscribe;

  /// No description provided for @lavaOn.
  ///
  /// In ru, this message translates to:
  /// **'Автопродление включено'**
  String get lavaOn;

  /// No description provided for @lavaOff.
  ///
  /// In ru, this message translates to:
  /// **'Автопродление отключено'**
  String get lavaOff;

  /// No description provided for @lavaStop.
  ///
  /// In ru, this message translates to:
  /// **'Отключить автопродление'**
  String get lavaStop;

  /// No description provided for @lavaConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Отключить автопродление?'**
  String get lavaConfirm;

  /// No description provided for @lavaUnknown.
  ///
  /// In ru, this message translates to:
  /// **'Попробуйте ещё раз или отключите автопродление в разделе «Мои покупки» на Lava.top.'**
  String get lavaUnknown;

  /// No description provided for @lavaKeep.
  ///
  /// In ru, this message translates to:
  /// **'Оставить как есть'**
  String get lavaKeep;

  /// No description provided for @lavaConfirmAction.
  ///
  /// In ru, this message translates to:
  /// **'Отключить автопродление'**
  String get lavaConfirmAction;

  /// No description provided for @lavaRetain.
  ///
  /// In ru, this message translates to:
  /// **'Новых списаний не будет. Премиум останется до {date}.'**
  String lavaRetain(String date);

  /// No description provided for @lavaNext.
  ///
  /// In ru, this message translates to:
  /// **'Следующее списание — {date}'**
  String lavaNext(String date);

  /// No description provided for @lavaMonthly.
  ///
  /// In ru, this message translates to:
  /// **'{price} в месяц'**
  String lavaMonthly(String price);

  /// No description provided for @lavaPeriod.
  ///
  /// In ru, this message translates to:
  /// **'{price} каждые {days} дней'**
  String lavaPeriod(String price, int days);

  /// No description provided for @lavaChecking.
  ///
  /// In ru, this message translates to:
  /// **'Загружаем данные подписки…'**
  String get lavaChecking;

  /// No description provided for @lavaStopping.
  ///
  /// In ru, this message translates to:
  /// **'Отключаем автопродление…'**
  String get lavaStopping;

  /// No description provided for @lavaUnconfirmed.
  ///
  /// In ru, this message translates to:
  /// **'Отключение не подтверждено'**
  String get lavaUnconfirmed;

  /// No description provided for @lavaRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get lavaRetry;

  /// No description provided for @lavaErrorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Статус подписки недоступен'**
  String get lavaErrorTitle;

  /// No description provided for @lavaManage.
  ///
  /// In ru, this message translates to:
  /// **'Управлять подпиской'**
  String get lavaManage;

  /// No description provided for @subscriptionSupportAction.
  ///
  /// In ru, this message translates to:
  /// **'Техподдержка'**
  String get subscriptionSupportAction;

  /// No description provided for @subscriptionStatusActive.
  ///
  /// In ru, this message translates to:
  /// **'Активен'**
  String get subscriptionStatusActive;

  /// No description provided for @subscriptionUntilDate.
  ///
  /// In ru, this message translates to:
  /// **'До {date}'**
  String subscriptionUntilDate(String date);

  /// No description provided for @subscriptionNoRenewalTitle.
  ///
  /// In ru, this message translates to:
  /// **'Без автопродления'**
  String get subscriptionNoRenewalTitle;

  /// No description provided for @subscriptionNoRenewalNote.
  ///
  /// In ru, this message translates to:
  /// **'Новых списаний не будет'**
  String get subscriptionNoRenewalNote;

  /// No description provided for @subscriptionStoreHintApple.
  ///
  /// In ru, this message translates to:
  /// **'Управление и отмена подписки — в настройках Apple ID'**
  String get subscriptionStoreHintApple;

  /// No description provided for @subscriptionStoreHintGoogle.
  ///
  /// In ru, this message translates to:
  /// **'Управление и отмена подписки — в Google Play'**
  String get subscriptionStoreHintGoogle;

  /// No description provided for @ratingLeaguesAction.
  ///
  /// In ru, this message translates to:
  /// **'Лиги'**
  String get ratingLeaguesAction;

  /// No description provided for @ratingLeaguesResetNote.
  ///
  /// In ru, this message translates to:
  /// **'Итоги недели в воскресенье'**
  String get ratingLeaguesResetNote;

  /// No description provided for @ratingPromoteToLeague.
  ///
  /// In ru, this message translates to:
  /// **'В лигу «{league}»'**
  String ratingPromoteToLeague(String league);

  /// No description provided for @ratingDemoteToLeague.
  ///
  /// In ru, this message translates to:
  /// **'Понижение в «{league}»'**
  String ratingDemoteToLeague(String league);

  /// No description provided for @ratingStartWeekTitle.
  ///
  /// In ru, this message translates to:
  /// **'Наберите первые очки'**
  String get ratingStartWeekTitle;

  /// No description provided for @ratingActionSolveTicket.
  ///
  /// In ru, this message translates to:
  /// **'Решить билет'**
  String get ratingActionSolveTicket;

  /// No description provided for @ratingShareRankText.
  ///
  /// In ru, this message translates to:
  /// **'Я на {rank}-м месте в лиге «{league}» в {appName}! Попробуй обогнать: {url}'**
  String ratingShareRankText(
    int rank,
    String league,
    String appName,
    String url,
  );

  /// No description provided for @ratingShareLeagueText.
  ///
  /// In ru, this message translates to:
  /// **'Соревнуюсь в лиге «{league}» в {appName}! Присоединяйся: {url}'**
  String ratingShareLeagueText(String league, String appName, String url);

  /// No description provided for @ratingLeagueStepOfTotal.
  ///
  /// In ru, this message translates to:
  /// **'Моя лига · {tier} из {total}'**
  String ratingLeagueStepOfTotal(int tier, int total);

  /// No description provided for @ratingLeagueHeroHoldTop.
  ///
  /// In ru, this message translates to:
  /// **'{rank}-е место. Для повышения {count, plural, =1{сохраните лидерство} other{удержитесь в топ-{count}}}.'**
  String ratingLeagueHeroHoldTop(int rank, int count);

  /// No description provided for @ratingLeagueHeroAimTop.
  ///
  /// In ru, this message translates to:
  /// **'{rank}-е место. Для повышения {count, plural, =1{займите первое место} other{войдите в топ-{count}}}.'**
  String ratingLeagueHeroAimTop(int rank, int count);

  /// No description provided for @ratingLeagueHeroDemote.
  ///
  /// In ru, this message translates to:
  /// **'{rank}-е место. Чтобы остаться в лиге, войдите в топ-{count}.'**
  String ratingLeagueHeroDemote(int rank, int count);

  /// No description provided for @ratingLeagueHeroMaxSafe.
  ///
  /// In ru, this message translates to:
  /// **'{rank}-е место в высшей лиге.'**
  String ratingLeagueHeroMaxSafe(int rank);

  /// No description provided for @ratingLeagueRankUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Место в группе пока неизвестно.'**
  String get ratingLeagueRankUnavailable;

  /// No description provided for @ratingLeagueHereBadge.
  ///
  /// In ru, this message translates to:
  /// **'Вы здесь'**
  String get ratingLeagueHereBadge;

  /// No description provided for @mobilePromoApply.
  ///
  /// In ru, this message translates to:
  /// **'Применить промокод'**
  String get mobilePromoApply;

  /// No description provided for @mobilePromoApplied.
  ///
  /// In ru, this message translates to:
  /// **'Промокод применён'**
  String get mobilePromoApplied;

  /// No description provided for @mobilePromoRejected.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось применить код к этому тарифу'**
  String get mobilePromoRejected;

  /// No description provided for @mobilePromoFormat.
  ///
  /// In ru, this message translates to:
  /// **'От 3 до 36 символов — латинские буквы, цифры, - и _'**
  String get mobilePromoFormat;

  /// No description provided for @mobileLocalCard.
  ///
  /// In ru, this message translates to:
  /// **'Банковская карта'**
  String get mobileLocalCard;

  /// No description provided for @mobileForeignCard.
  ///
  /// In ru, this message translates to:
  /// **'Иностранная карта'**
  String get mobileForeignCard;

  /// No description provided for @mobileSwitchCard.
  ///
  /// In ru, this message translates to:
  /// **'Сменить карту'**
  String get mobileSwitchCard;

  /// No description provided for @mobileSwitchNote.
  ///
  /// In ru, this message translates to:
  /// **'Если деньги не списались, выберите другую карту. Не оплачивайте прежний счёт.'**
  String get mobileSwitchNote;

  /// No description provided for @mobileTitle.
  ///
  /// In ru, this message translates to:
  /// **'Оформить Премиум'**
  String get mobileTitle;

  /// No description provided for @mobileMonth.
  ///
  /// In ru, this message translates to:
  /// **'1 месяц'**
  String get mobileMonth;

  /// No description provided for @mobileHalfYear.
  ///
  /// In ru, this message translates to:
  /// **'6 месяцев'**
  String get mobileHalfYear;

  /// No description provided for @mobileSubscribe.
  ///
  /// In ru, this message translates to:
  /// **'Подписаться за {rate}'**
  String mobileSubscribe(String rate);

  /// No description provided for @mobileRenewal.
  ///
  /// In ru, this message translates to:
  /// **'Автопродление можно отключить в профиле'**
  String get mobileRenewal;

  /// No description provided for @mobileProcessing.
  ///
  /// In ru, this message translates to:
  /// **'Ждём подтверждения оплаты'**
  String get mobileProcessing;

  /// No description provided for @mobileShortWait.
  ///
  /// In ru, this message translates to:
  /// **'Тарифы появятся через несколько секунд'**
  String get mobileShortWait;

  /// No description provided for @mobileRejected.
  ///
  /// In ru, this message translates to:
  /// **'Lava не приняла запрос. Проверьте почту для чека или укажите другую.'**
  String get mobileRejected;

  /// No description provided for @mobileLinkUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Lava не вернула ссылку на оплату'**
  String get mobileLinkUnavailable;

  /// No description provided for @mobileActivating.
  ///
  /// In ru, this message translates to:
  /// **'Платёж подтверждён. Подключаем Премиум'**
  String get mobileActivating;

  /// No description provided for @mobileStatusDelayed.
  ///
  /// In ru, this message translates to:
  /// **'Статус пока недоступен. Повторно платить не нужно.'**
  String get mobileStatusDelayed;

  /// No description provided for @mobileAlreadyPaid.
  ///
  /// In ru, this message translates to:
  /// **'Если деньги списались, повторно платить не нужно.'**
  String get mobileAlreadyPaid;

  /// No description provided for @mobileOpenError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть оплату'**
  String get mobileOpenError;

  /// No description provided for @mobileUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить данные. Проверьте подключение.'**
  String get mobileUnavailable;

  /// No description provided for @mobilePriceChanged.
  ///
  /// In ru, this message translates to:
  /// **'Стоимость изменилась. Проверьте тариф.'**
  String get mobilePriceChanged;

  /// No description provided for @mobileFailed.
  ///
  /// In ru, this message translates to:
  /// **'Оплата не прошла. Попробуйте ещё раз.'**
  String get mobileFailed;

  /// No description provided for @mobileContinue.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить оплату'**
  String get mobileContinue;

  /// No description provided for @onboardingSkip.
  ///
  /// In ru, this message translates to:
  /// **'Пропустить'**
  String get onboardingSkip;

  /// No description provided for @onboardingPlanSaveFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить план занятий.'**
  String get onboardingPlanSaveFailed;

  /// No description provided for @onboardingContinue.
  ///
  /// In ru, this message translates to:
  /// **'Далее'**
  String get onboardingContinue;

  /// No description provided for @onboardingContinueFree.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить без Премиума'**
  String get onboardingContinueFree;

  /// No description provided for @onboardingStepSemantics.
  ///
  /// In ru, this message translates to:
  /// **'Шаг {step} из {total}'**
  String onboardingStepSemantics(int step, int total);

  /// No description provided for @onboardingHeroTitle.
  ///
  /// In ru, this message translates to:
  /// **'Теория вождения в Израиле'**
  String get onboardingHeroTitle;

  /// No description provided for @onboardingHeroSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Тренируйтесь на вопросах из базы Минтранса Израиля'**
  String get onboardingHeroSubtitle;

  /// No description provided for @onboardingSmartTitle.
  ///
  /// In ru, this message translates to:
  /// **'Что стоит подтянуть?'**
  String get onboardingSmartTitle;

  /// No description provided for @onboardingSmartSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Следите за прогрессом по {topics} темам и разбирайте ошибки'**
  String onboardingSmartSubtitle(int topics);

  /// No description provided for @onboardingProgressExample.
  ///
  /// In ru, this message translates to:
  /// **'Пример прогресса'**
  String get onboardingProgressExample;

  /// No description provided for @studyTopicTrafficLaws.
  ///
  /// In ru, this message translates to:
  /// **'Правила'**
  String get studyTopicTrafficLaws;

  /// No description provided for @studyTopicSafety.
  ///
  /// In ru, this message translates to:
  /// **'Безопасность'**
  String get studyTopicSafety;

  /// No description provided for @studyTopicVehicle.
  ///
  /// In ru, this message translates to:
  /// **'Устройство автомобиля'**
  String get studyTopicVehicle;

  /// No description provided for @studyTopicSigns.
  ///
  /// In ru, this message translates to:
  /// **'Знаки и разметка'**
  String get studyTopicSigns;

  /// No description provided for @onboardingTopicScore.
  ///
  /// In ru, this message translates to:
  /// **'{done} из {total}'**
  String onboardingTopicScore(int done, int total);

  /// No description provided for @onboardingSetupTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ваш план занятий'**
  String get onboardingSetupTitle;

  /// No description provided for @onboardingSetupPaceOnlyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Темп занятий'**
  String get onboardingSetupPaceOnlyTitle;

  /// No description provided for @onboardingCategorySection.
  ///
  /// In ru, this message translates to:
  /// **'Категория прав'**
  String get onboardingCategorySection;

  /// No description provided for @licenseCar.
  ///
  /// In ru, this message translates to:
  /// **'Легковая'**
  String get licenseCar;

  /// No description provided for @licenseMotorcycle.
  ///
  /// In ru, this message translates to:
  /// **'Мотоцикл'**
  String get licenseMotorcycle;

  /// No description provided for @licenseTruck.
  ///
  /// In ru, this message translates to:
  /// **'Грузовик'**
  String get licenseTruck;

  /// No description provided for @licenseHeavyTruck.
  ///
  /// In ru, this message translates to:
  /// **'Тяжёлый грузовик'**
  String get licenseHeavyTruck;

  /// No description provided for @licenseBus.
  ///
  /// In ru, this message translates to:
  /// **'Автобус'**
  String get licenseBus;

  /// No description provided for @licenseTractor.
  ///
  /// In ru, this message translates to:
  /// **'Трактор'**
  String get licenseTractor;

  /// No description provided for @onboardingMistakeLimit.
  ///
  /// In ru, this message translates to:
  /// **'до {count}'**
  String onboardingMistakeLimit(int count);

  /// No description provided for @onboardingMistakeUnit.
  ///
  /// In ru, this message translates to:
  /// **'ошибок'**
  String get onboardingMistakeUnit;

  /// No description provided for @onboardingSeePlan.
  ///
  /// In ru, this message translates to:
  /// **'Показать план'**
  String get onboardingSeePlan;

  /// No description provided for @onboardingConfirmPlan.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить план'**
  String get onboardingConfirmPlan;

  /// No description provided for @onboardingPaceSection.
  ///
  /// In ru, this message translates to:
  /// **'Сколько времени в день?'**
  String get onboardingPaceSection;

  /// No description provided for @onboardingPaceMinutes.
  ///
  /// In ru, this message translates to:
  /// **'{minutes} мин в день'**
  String onboardingPaceMinutes(int minutes);

  /// No description provided for @onboardingPaceCalmSub.
  ///
  /// In ru, this message translates to:
  /// **'≈ 4 недели'**
  String get onboardingPaceCalmSub;

  /// No description provided for @onboardingPaceOptimalSub.
  ///
  /// In ru, this message translates to:
  /// **'≈ 18 дней'**
  String get onboardingPaceOptimalSub;

  /// No description provided for @onboardingPaceIntensiveSub.
  ///
  /// In ru, this message translates to:
  /// **'≈ 10 дней'**
  String get onboardingPaceIntensiveSub;

  /// No description provided for @onboardingPlanReadyTitle.
  ///
  /// In ru, this message translates to:
  /// **'План занятий\nдо {date}'**
  String onboardingPlanReadyTitle(String date);

  /// No description provided for @onboardingPlanReadySubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Категория {category} · {minutes} мин в день'**
  String onboardingPlanReadySubtitle(String category, int minutes);

  /// No description provided for @onboardingPlanReadyPaceOnlySubtitle.
  ///
  /// In ru, this message translates to:
  /// **'{minutes} мин в день'**
  String onboardingPlanReadyPaceOnlySubtitle(int minutes);

  /// No description provided for @onboardingPlanItemTickets.
  ///
  /// In ru, this message translates to:
  /// **'Билетов — {tickets}, вопросов — {questions}'**
  String onboardingPlanItemTickets(int tickets, int questions);

  /// No description provided for @onboardingPlanItemExam.
  ///
  /// In ru, this message translates to:
  /// **'Экзамен · {count} вопросов за {minutes} минут, до {limit} ошибок'**
  String onboardingPlanItemExam(int count, int minutes, int limit);

  /// No description provided for @onboardingPlanItemOffline.
  ///
  /// In ru, this message translates to:
  /// **'Билеты доступны офлайн и без рекламы'**
  String get onboardingPlanItemOffline;

  /// No description provided for @onboardingForecastToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get onboardingForecastToday;

  /// No description provided for @debugSection.
  ///
  /// In ru, this message translates to:
  /// **'Отладка'**
  String get debugSection;

  /// No description provided for @debugRestartOnboarding.
  ///
  /// In ru, this message translates to:
  /// **'Открыть предпросмотр онбординга'**
  String get debugRestartOnboarding;

  /// No description provided for @independentNotice.
  ///
  /// In ru, this message translates to:
  /// **'Независимое приложение. Не представляет государственные органы Израиля. Вопросы сгруппированы для тренировки. Текст базы 2019–2021 гг. может отличаться от экзамена.'**
  String get independentNotice;

  /// No description provided for @ministrySource.
  ///
  /// In ru, this message translates to:
  /// **'Минтранс Израиля · CC BY · Источник'**
  String get ministrySource;

  /// No description provided for @contactSupportDirectly.
  ///
  /// In ru, this message translates to:
  /// **'Чат пока недоступен. Напишите нам на почту или в Telegram.'**
  String get contactSupportDirectly;

  /// No description provided for @feedQuestionBadge.
  ///
  /// In ru, this message translates to:
  /// **'Билет {ticket} · Вопрос {number}'**
  String feedQuestionBadge(int ticket, int number);

  /// No description provided for @feedQuestionNumber.
  ///
  /// In ru, this message translates to:
  /// **'Вопрос {number}'**
  String feedQuestionNumber(int number);

  /// No description provided for @studyStatistics.
  ///
  /// In ru, this message translates to:
  /// **'Статистика'**
  String get studyStatistics;

  /// No description provided for @statisticsCorrectOf.
  ///
  /// In ru, this message translates to:
  /// **'Верно {count} из {total}'**
  String statisticsCorrectOf(int count, int total);

  /// No description provided for @statisticsByDay.
  ///
  /// In ru, this message translates to:
  /// **'Ответы по дням'**
  String get statisticsByDay;

  /// No description provided for @statisticsPeriod.
  ///
  /// In ru, this message translates to:
  /// **'{days} дн.'**
  String statisticsPeriod(int days);

  /// No description provided for @statisticsPeriodTotal.
  ///
  /// In ru, this message translates to:
  /// **'За {days} дней'**
  String statisticsPeriodTotal(int days);

  /// No description provided for @statisticsToday.
  ///
  /// In ru, this message translates to:
  /// **'сегодня'**
  String get statisticsToday;

  /// No description provided for @statisticsYesterday.
  ///
  /// In ru, this message translates to:
  /// **'вчера'**
  String get statisticsYesterday;

  /// No description provided for @statisticsPassed.
  ///
  /// In ru, this message translates to:
  /// **'Сдано'**
  String get statisticsPassed;

  /// No description provided for @statisticsTicket.
  ///
  /// In ru, this message translates to:
  /// **'Билет №{number}'**
  String statisticsTicket(int number);

  /// No description provided for @statisticsAnswers.
  ///
  /// In ru, this message translates to:
  /// **'Ответов'**
  String get statisticsAnswers;

  /// No description provided for @statisticsAllTopics.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Все темы ({count})} few{Все {count} темы} many{Все {count} тем} other{Все {count} темы}}'**
  String statisticsAllTopics(int count);

  /// No description provided for @statisticsWrong.
  ///
  /// In ru, this message translates to:
  /// **'Неверно'**
  String get statisticsWrong;

  /// No description provided for @statisticsUnanswered.
  ///
  /// In ru, this message translates to:
  /// **'Без ответа'**
  String get statisticsUnanswered;

  /// No description provided for @profileNickname.
  ///
  /// In ru, this message translates to:
  /// **'Никнейм'**
  String get profileNickname;

  /// No description provided for @profileNicknameError.
  ///
  /// In ru, this message translates to:
  /// **'Введите никнейм от 1 до 30 символов без знаков < и >'**
  String get profileNicknameError;

  /// No description provided for @profilePhotoPick.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать фото'**
  String get profilePhotoPick;

  /// No description provided for @profilePhotoProvider.
  ///
  /// In ru, this message translates to:
  /// **'Фото аккаунта'**
  String get profilePhotoProvider;

  /// No description provided for @profilePhotoError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть фото. Выберите другое изображение.'**
  String get profilePhotoError;

  /// No description provided for @profileVisibility.
  ///
  /// In ru, this message translates to:
  /// **'Никнейм и фото профиля видны другим участникам рейтинга.'**
  String get profileVisibility;

  /// No description provided for @profileSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get profileSave;

  /// No description provided for @profileSaveError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить профиль. Попробуйте ещё раз.'**
  String get profileSaveError;

  /// No description provided for @premiumBadgeShort.
  ///
  /// In ru, this message translates to:
  /// **'PRO'**
  String get premiumBadgeShort;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'he', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'he':
      return AppLocalizationsHe();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
