import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_kk.dart';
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
    Locale('kk'),
    Locale('ru'),
  ];

  /// No description provided for @premiumTrialButton.
  ///
  /// In ru, this message translates to:
  /// **'Попробовать 3 дня бесплатно'**
  String get premiumTrialButton;

  /// No description provided for @premiumTrialTerms.
  ///
  /// In ru, this message translates to:
  /// **'Первые 3 дня бесплатно. Затем {price} каждые 3 месяца с автопродлением. Отмените подписку заранее в {store}, чтобы избежать списания.'**
  String premiumTrialTerms(String price, String store);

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
  /// **'ПДД'**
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
  /// **'Правила'**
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

  /// No description provided for @premiumBadgeShort.
  ///
  /// In ru, this message translates to:
  /// **'PRO'**
  String get premiumBadgeShort;

  /// No description provided for @videoHint.
  ///
  /// In ru, this message translates to:
  /// **'Видеоразбор'**
  String get videoHint;

  /// No description provided for @videoHintShort.
  ///
  /// In ru, this message translates to:
  /// **'Видео'**
  String get videoHintShort;

  /// No description provided for @aiTutorPremiumRequired.
  ///
  /// In ru, this message translates to:
  /// **'ИИ-чат доступен с Премиумом'**
  String get aiTutorPremiumRequired;

  /// No description provided for @videoHintPremiumRequired.
  ///
  /// In ru, this message translates to:
  /// **'Видеоразбор доступен с Премиумом'**
  String get videoHintPremiumRequired;

  /// No description provided for @videoHintSeek.
  ///
  /// In ru, this message translates to:
  /// **'Перемотка видео'**
  String get videoHintSeek;

  /// No description provided for @videoHintError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось воспроизвести видео'**
  String get videoHintError;

  /// No description provided for @videoHintPause.
  ///
  /// In ru, this message translates to:
  /// **'Пауза'**
  String get videoHintPause;

  /// No description provided for @videoHintResume.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить'**
  String get videoHintResume;

  /// No description provided for @comment.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий'**
  String get comment;

  /// No description provided for @pddPoints.
  ///
  /// In ru, this message translates to:
  /// **'Пункты ПДД'**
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
  /// **'AB'**
  String get categoryAB;

  /// No description provided for @categoryCD.
  ///
  /// In ru, this message translates to:
  /// **'CD'**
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

  /// No description provided for @reportSending.
  ///
  /// In ru, this message translates to:
  /// **'Отправляем…'**
  String get reportSending;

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

  /// No description provided for @progressRecord.
  ///
  /// In ru, this message translates to:
  /// **'Рекорд {count}'**
  String progressRecord(int count);

  /// No description provided for @progressAllDone.
  ///
  /// In ru, this message translates to:
  /// **'Все вопросы пройдены верно'**
  String get progressAllDone;

  /// No description provided for @homePassedQuestions.
  ///
  /// In ru, this message translates to:
  /// **'Пройдено вопросов'**
  String get homePassedQuestions;

  /// No description provided for @homeCorrectSolved.
  ///
  /// In ru, this message translates to:
  /// **'Верно решено'**
  String get homeCorrectSolved;

  /// No description provided for @homePassedTickets.
  ///
  /// In ru, this message translates to:
  /// **'Сдано билетов'**
  String get homePassedTickets;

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

  /// No description provided for @examReadinessPercent.
  ///
  /// In ru, this message translates to:
  /// **'{percent}% Готовность к экзамену'**
  String examReadinessPercent(int percent);

  /// No description provided for @streakStart.
  ///
  /// In ru, this message translates to:
  /// **'Начните серию'**
  String get streakStart;

  /// No description provided for @streakStartHint.
  ///
  /// In ru, this message translates to:
  /// **'Начните тренировку или игру сегодня — зажжётся огонёк'**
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
  /// **'Аккаунт ПДД России'**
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
  /// **'ПДД России'**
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

  /// No description provided for @streakBarrierLabel.
  ///
  /// In ru, this message translates to:
  /// **'Серия'**
  String get streakBarrierLabel;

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

  /// No description provided for @voiceSpeedDescription.
  ///
  /// In ru, this message translates to:
  /// **'Выберите удобный темп. Скорость сохранится для всех вопросов.'**
  String get voiceSpeedDescription;

  /// No description provided for @voicePlaybackUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось воспроизвести озвучку. Попробуйте ещё раз.'**
  String get voicePlaybackUnavailable;

  /// No description provided for @ticketCategorySetting.
  ///
  /// In ru, this message translates to:
  /// **'Категория билетов'**
  String get ticketCategorySetting;

  /// No description provided for @ticketCategoryHint.
  ///
  /// In ru, this message translates to:
  /// **'A/B – легковые и мото, C/D – грузовые и автобусы'**
  String get ticketCategoryHint;

  /// No description provided for @dataSection.
  ///
  /// In ru, this message translates to:
  /// **'Данные'**
  String get dataSection;

  /// No description provided for @resetStatsDetail.
  ///
  /// In ru, this message translates to:
  /// **'Будут удалены ответы, прогресс по билетам, результаты экзаменов, избранное, незаконченные занятия и марафоны в обеих категориях. Также сбросятся история занятий, текущая и лучшая серии дней и статистика достижений. После синхронизации сброс применится на других устройствах.'**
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

  /// No description provided for @favoritesSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Личные сложные вопросы'**
  String get favoritesSubtitle;

  /// No description provided for @favoritesCountHint.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас в избранном {count, plural, one{{count} вопрос} few{{count} вопроса} many{{count} вопросов} other{{count} вопросов}}. Используй этот режим как персональную подборку перед экзаменом.'**
  String favoritesCountHint(int count);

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

  /// No description provided for @questionsCountBadge.
  ///
  /// In ru, this message translates to:
  /// **'{count} вопр.'**
  String questionsCountBadge(int count);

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

  /// No description provided for @onboardingTitle.
  ///
  /// In ru, this message translates to:
  /// **'На чем планируешь ездить?'**
  String get onboardingTitle;

  /// No description provided for @categoryABDesc.
  ///
  /// In ru, this message translates to:
  /// **'автомобиль, мотоцикл'**
  String get categoryABDesc;

  /// No description provided for @categoryCDDesc.
  ///
  /// In ru, this message translates to:
  /// **'грузовик, автобус'**
  String get categoryCDDesc;

  /// No description provided for @ttsAnswerOptions.
  ///
  /// In ru, this message translates to:
  /// **' Варианты ответов '**
  String get ttsAnswerOptions;

  /// No description provided for @ttsAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Ответ '**
  String get ttsAnswer;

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

  /// No description provided for @examReview.
  ///
  /// In ru, this message translates to:
  /// **'Разбор экзамена'**
  String get examReview;

  /// No description provided for @zoomIn.
  ///
  /// In ru, this message translates to:
  /// **'Увеличить'**
  String get zoomIn;

  /// No description provided for @trainingResultPerfect.
  ///
  /// In ru, this message translates to:
  /// **'Ни одной ошибки — так держать'**
  String get trainingResultPerfect;

  /// No description provided for @trainingResultWithMistakes.
  ///
  /// In ru, this message translates to:
  /// **'Повторите вопросы, где ошиблись'**
  String get trainingResultWithMistakes;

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

  /// No description provided for @examFailedAdditional.
  ///
  /// In ru, this message translates to:
  /// **'В дополнительном блоке нельзя допускать ошибок.'**
  String get examFailedAdditional;

  /// No description provided for @examFailedLimit.
  ///
  /// In ru, this message translates to:
  /// **'Превышено допустимое число ошибок ({count}).'**
  String examFailedLimit(int count);

  /// No description provided for @examResultTimeout.
  ///
  /// In ru, this message translates to:
  /// **'Время вышло. Попробуйте снова в спокойном темпе.'**
  String get examResultTimeout;

  /// No description provided for @examResultPassed.
  ///
  /// In ru, this message translates to:
  /// **'Отличный результат. Можно закрепить его билетами.'**
  String get examResultPassed;

  /// No description provided for @examResultFailed.
  ///
  /// In ru, this message translates to:
  /// **'Разберите ошибки и повторите слабые места.'**
  String get examResultFailed;

  /// No description provided for @valueOfTotal.
  ///
  /// In ru, this message translates to:
  /// **'{value} из {total}'**
  String valueOfTotal(int value, int total);

  /// No description provided for @examFailedByBlock.
  ///
  /// In ru, this message translates to:
  /// **'Вы допустили {count} ошибки в одном тематическом блоке.'**
  String examFailedByBlock(int count);

  /// No description provided for @examAdditionalBlock.
  ///
  /// In ru, this message translates to:
  /// **'Дополнительный блок'**
  String get examAdditionalBlock;

  /// No description provided for @examAdditionalBlockValue.
  ///
  /// In ru, this message translates to:
  /// **'{count} вопросов, ошибок: {errors}'**
  String examAdditionalBlockValue(int count, int errors);

  /// No description provided for @examTimeSpent.
  ///
  /// In ru, this message translates to:
  /// **'Затраченное время'**
  String get examTimeSpent;

  /// No description provided for @examMainBlockErrors.
  ///
  /// In ru, this message translates to:
  /// **'Ошибок в основном блоке'**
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

  /// No description provided for @gameShareText.
  ///
  /// In ru, this message translates to:
  /// **'{result}\n{details}\n\n{title}\n{url}'**
  String gameShareText(String result, String details, String title, String url);

  /// No description provided for @gameShareScore.
  ///
  /// In ru, this message translates to:
  /// **'Мой результат в игре «{game}»: {score}'**
  String gameShareScore(String game, int score);

  /// No description provided for @gameShareDetails.
  ///
  /// In ru, this message translates to:
  /// **'Верных ответов: {correct} из {total} · Лучшая серия: ×{combo}'**
  String gameShareDetails(int correct, int total, int combo);

  /// No description provided for @gameShareDetailsCity.
  ///
  /// In ru, this message translates to:
  /// **'Дистанция: {distance} · Верных ответов: {correct} из {total}'**
  String gameShareDetailsCity(String distance, int correct, int total);

  /// No description provided for @gameShareDetailsScoreOnly.
  ///
  /// In ru, this message translates to:
  /// **'Счёт: {score}'**
  String gameShareDetailsScoreOnly(int score);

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
  /// **'Каждый день в 20:00, если серия не закрыта'**
  String get notificationsHint;

  /// No description provided for @game.
  ///
  /// In ru, this message translates to:
  /// **'Игра'**
  String get game;

  /// No description provided for @gameSimulator.
  ///
  /// In ru, this message translates to:
  /// **'3D Тренажёр'**
  String get gameSimulator;

  /// No description provided for @gameLeaderboard.
  ///
  /// In ru, this message translates to:
  /// **'Таблица лидеров'**
  String get gameLeaderboard;

  /// No description provided for @gameScore.
  ///
  /// In ru, this message translates to:
  /// **'Счёт'**
  String get gameScore;

  /// No description provided for @gameDistance.
  ///
  /// In ru, this message translates to:
  /// **'Дистанция'**
  String get gameDistance;

  /// No description provided for @gameOver.
  ///
  /// In ru, this message translates to:
  /// **'Заезд завершён'**
  String get gameOver;

  /// No description provided for @gameRestart.
  ///
  /// In ru, this message translates to:
  /// **'Попробовать снова'**
  String get gameRestart;

  /// No description provided for @gameExit.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get gameExit;

  /// No description provided for @gameLeft.
  ///
  /// In ru, this message translates to:
  /// **'Левее'**
  String get gameLeft;

  /// No description provided for @gameRight.
  ///
  /// In ru, this message translates to:
  /// **'Правее'**
  String get gameRight;

  /// No description provided for @gameGas.
  ///
  /// In ru, this message translates to:
  /// **'ГАЗ'**
  String get gameGas;

  /// No description provided for @gameSpeedUnit.
  ///
  /// In ru, this message translates to:
  /// **'км/ч'**
  String get gameSpeedUnit;

  /// No description provided for @gameMeters.
  ///
  /// In ru, this message translates to:
  /// **'м'**
  String get gameMeters;

  /// No description provided for @gameKilometers.
  ///
  /// In ru, this message translates to:
  /// **'км'**
  String get gameKilometers;

  /// No description provided for @gameSeconds.
  ///
  /// In ru, this message translates to:
  /// **'с'**
  String get gameSeconds;

  /// No description provided for @gameMistake.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка'**
  String get gameMistake;

  /// No description provided for @gameCorrect.
  ///
  /// In ru, this message translates to:
  /// **'Верно!'**
  String get gameCorrect;

  /// No description provided for @gameContinue.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить движение'**
  String get gameContinue;

  /// No description provided for @gameFinishRide.
  ///
  /// In ru, this message translates to:
  /// **'Завершить заезд'**
  String get gameFinishRide;

  /// No description provided for @gameResolving.
  ///
  /// In ru, this message translates to:
  /// **'Газ — ехать · стрелки — рулить'**
  String get gameResolving;

  /// No description provided for @gamesGarageTitle.
  ///
  /// In ru, this message translates to:
  /// **'Гараж'**
  String get gamesGarageTitle;

  /// No description provided for @gameCarMini.
  ///
  /// In ru, this message translates to:
  /// **'Мини'**
  String get gameCarMini;

  /// No description provided for @gamesGaragePreview.
  ///
  /// In ru, this message translates to:
  /// **'Предпросмотр гаража'**
  String get gamesGaragePreview;

  /// No description provided for @gamesGaragePreviewActual.
  ///
  /// In ru, this message translates to:
  /// **'Текущий прогресс'**
  String get gamesGaragePreviewActual;

  /// No description provided for @gamesGaragePreviewNew.
  ///
  /// In ru, this message translates to:
  /// **'Новый игрок'**
  String get gamesGaragePreviewNew;

  /// No description provided for @gamesGaragePreviewEarned.
  ///
  /// In ru, this message translates to:
  /// **'Все обычные машины'**
  String get gamesGaragePreviewEarned;

  /// No description provided for @gamesGarageDebugAnswers.
  ///
  /// In ru, this message translates to:
  /// **'Правильных ответов в городе: {count}'**
  String gamesGarageDebugAnswers(int count);

  /// No description provided for @gamesGarageOdometer.
  ///
  /// In ru, this message translates to:
  /// **'Пробег: {distance}'**
  String gamesGarageOdometer(String distance);

  /// No description provided for @gamesGaragePaywallCar.
  ///
  /// In ru, this message translates to:
  /// **'Откройте «{name}» с Премиумом'**
  String gamesGaragePaywallCar(String name);

  /// No description provided for @gamesGarageLocked.
  ///
  /// In ru, this message translates to:
  /// **'Закрыто'**
  String get gamesGarageLocked;

  /// No description provided for @gamesGarageUnlockInCity.
  ///
  /// In ru, this message translates to:
  /// **'Правильные ответы в «Живом городе»'**
  String get gamesGarageUnlockInCity;

  /// No description provided for @gamesGarageLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть гараж. Попробуйте ещё раз.'**
  String get gamesGarageLoadFailed;

  /// No description provided for @gamesGarageSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get gamesGarageSave;

  /// No description provided for @gamesGarageSaveFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить выбор. Попробуйте ещё раз.'**
  String get gamesGarageSaveFailed;

  /// No description provided for @gameGarage.
  ///
  /// In ru, this message translates to:
  /// **'Выбор машины'**
  String get gameGarage;

  /// No description provided for @gameCarHatch.
  ///
  /// In ru, this message translates to:
  /// **'Хэтчбек'**
  String get gameCarHatch;

  /// No description provided for @gameCarSedan.
  ///
  /// In ru, this message translates to:
  /// **'Седан'**
  String get gameCarSedan;

  /// No description provided for @gameCarSuv.
  ///
  /// In ru, this message translates to:
  /// **'Внедорожник'**
  String get gameCarSuv;

  /// No description provided for @gameCarPickup.
  ///
  /// In ru, this message translates to:
  /// **'Пикап'**
  String get gameCarPickup;

  /// No description provided for @gameCarCoupe.
  ///
  /// In ru, this message translates to:
  /// **'Купе'**
  String get gameCarCoupe;

  /// No description provided for @gameCarWagon.
  ///
  /// In ru, this message translates to:
  /// **'Универсал'**
  String get gameCarWagon;

  /// No description provided for @gameCarCyber.
  ///
  /// In ru, this message translates to:
  /// **'Кибертрак'**
  String get gameCarCyber;

  /// No description provided for @gamePaintRed.
  ///
  /// In ru, this message translates to:
  /// **'красный'**
  String get gamePaintRed;

  /// No description provided for @gamePaintBlue.
  ///
  /// In ru, this message translates to:
  /// **'синий'**
  String get gamePaintBlue;

  /// No description provided for @gamePaintGreen.
  ///
  /// In ru, this message translates to:
  /// **'зелёный'**
  String get gamePaintGreen;

  /// No description provided for @gamePaintSand.
  ///
  /// In ru, this message translates to:
  /// **'песочный'**
  String get gamePaintSand;

  /// No description provided for @gamePaintWhite.
  ///
  /// In ru, this message translates to:
  /// **'белый'**
  String get gamePaintWhite;

  /// No description provided for @gamePaintPink.
  ///
  /// In ru, this message translates to:
  /// **'розовый'**
  String get gamePaintPink;

  /// No description provided for @gamePaintLeopard.
  ///
  /// In ru, this message translates to:
  /// **'леопардовый'**
  String get gamePaintLeopard;

  /// No description provided for @gamePaintBlack.
  ///
  /// In ru, this message translates to:
  /// **'чёрный'**
  String get gamePaintBlack;

  /// No description provided for @gamePaintSilver.
  ///
  /// In ru, this message translates to:
  /// **'серебристый'**
  String get gamePaintSilver;

  /// No description provided for @gamePaintOrange.
  ///
  /// In ru, this message translates to:
  /// **'оранжевый'**
  String get gamePaintOrange;

  /// No description provided for @gamePaintPurple.
  ///
  /// In ru, this message translates to:
  /// **'фиолетовый'**
  String get gamePaintPurple;

  /// No description provided for @gamePaintTeal.
  ///
  /// In ru, this message translates to:
  /// **'бирюзовый'**
  String get gamePaintTeal;

  /// No description provided for @gamePaintYellow.
  ///
  /// In ru, this message translates to:
  /// **'жёлтый'**
  String get gamePaintYellow;

  /// No description provided for @gamePaintWine.
  ///
  /// In ru, this message translates to:
  /// **'бордовый'**
  String get gamePaintWine;

  /// No description provided for @gamePaintGold.
  ///
  /// In ru, this message translates to:
  /// **'золотой'**
  String get gamePaintGold;

  /// No description provided for @gameGarageNextCar.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Следующая машина через {count} правильный ответ} few{Следующая машина через {count} правильных ответа} many{Следующая машина через {count} правильных ответов} other{Следующая машина через {count} правильных ответов}}'**
  String gameGarageNextCar(int count);

  /// No description provided for @gameGaragePremiumCar.
  ///
  /// In ru, this message translates to:
  /// **'С премиумом открыты все машины и все цвета'**
  String get gameGaragePremiumCar;

  /// No description provided for @gameAchievementsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Достижения'**
  String get gameAchievementsTitle;

  /// No description provided for @gameAchievementsHint.
  ///
  /// In ru, this message translates to:
  /// **'Награды за правильные ответы только в «Живом городе».'**
  String get gameAchievementsHint;

  /// No description provided for @gameUnlockCar.
  ///
  /// In ru, this message translates to:
  /// **'Новая машина'**
  String get gameUnlockCar;

  /// No description provided for @gameUnlockPaint.
  ///
  /// In ru, this message translates to:
  /// **'Новый цвет'**
  String get gameUnlockPaint;

  /// No description provided for @gameSoundOn.
  ///
  /// In ru, this message translates to:
  /// **'Выключить звуки игры'**
  String get gameSoundOn;

  /// No description provided for @gameSoundOff.
  ///
  /// In ru, this message translates to:
  /// **'Включить звуки игры'**
  String get gameSoundOff;

  /// No description provided for @gameVoiceOn.
  ///
  /// In ru, this message translates to:
  /// **'Выключить озвучку вопросов'**
  String get gameVoiceOn;

  /// No description provided for @gameVoiceOff.
  ///
  /// In ru, this message translates to:
  /// **'Включить озвучку вопросов'**
  String get gameVoiceOff;

  /// No description provided for @gameVoiceUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Для этого языка нет системного голоса. Установите голос в настройках устройства.'**
  String get gameVoiceUnavailable;

  /// No description provided for @gameAchievementCount.
  ///
  /// In ru, this message translates to:
  /// **'{correct} / {total}'**
  String gameAchievementCount(int correct, int total);

  /// No description provided for @gameAchievementModel.
  ///
  /// In ru, this message translates to:
  /// **'Новая машина: {name}'**
  String gameAchievementModel(String name);

  /// No description provided for @gameAchievementPaint.
  ///
  /// In ru, this message translates to:
  /// **'Новый цвет: {name}'**
  String gameAchievementPaint(String name);

  /// No description provided for @gameAchievementProgress.
  ///
  /// In ru, this message translates to:
  /// **'Верные ответы: {correct} / {total}'**
  String gameAchievementProgress(int correct, int total);

  /// No description provided for @gameAchievementAnswers.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} правильный ответ} few{{count} правильных ответа} many{{count} правильных ответов} other{{count} правильных ответов}}'**
  String gameAchievementAnswers(int count);

  /// No description provided for @gameAchievementRemaining.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{До награды {count} правильный ответ} few{До награды {count} правильных ответа} many{До награды {count} правильных ответов} other{До награды {count} правильных ответов}}'**
  String gameAchievementRemaining(int count);

  /// No description provided for @gameAchievementsComplete.
  ///
  /// In ru, this message translates to:
  /// **'Все награды получены'**
  String get gameAchievementsComplete;

  /// No description provided for @gameRevealPaintTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новый цвет!'**
  String get gameRevealPaintTitle;

  /// No description provided for @gameRevealPaintBody.
  ///
  /// In ru, this message translates to:
  /// **'Цвет «{name}» открыт для всех машин.'**
  String gameRevealPaintBody(String name);

  /// No description provided for @gamePaintAllCars.
  ///
  /// In ru, this message translates to:
  /// **'Открытые цвета доступны для всех машин'**
  String get gamePaintAllCars;

  /// No description provided for @gameRevealTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новая машина!'**
  String get gameRevealTitle;

  /// No description provided for @gameRevealTap.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите на ворота'**
  String get gameRevealTap;

  /// No description provided for @gameRevealChoose.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать'**
  String get gameRevealChoose;

  /// No description provided for @gameRevealClose.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get gameRevealClose;

  /// No description provided for @feedLockedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Лента откроется после входа'**
  String get feedLockedTitle;

  /// No description provided for @feedLockedBody.
  ///
  /// In ru, this message translates to:
  /// **'Короткие карточки с правилами, знаками и советами на каждый день. Войдите — и лента, серия занятий и прогресс будут с вами на любом устройстве.'**
  String get feedLockedBody;

  /// No description provided for @feedSignIn.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get feedSignIn;

  /// No description provided for @gameSceneTitle.
  ///
  /// In ru, this message translates to:
  /// **'Погода и сезон'**
  String get gameSceneTitle;

  /// No description provided for @gameSceneWeather.
  ///
  /// In ru, this message translates to:
  /// **'Погода'**
  String get gameSceneWeather;

  /// No description provided for @gameSceneSeason.
  ///
  /// In ru, this message translates to:
  /// **'Время года'**
  String get gameSceneSeason;

  /// No description provided for @gameSceneAuto.
  ///
  /// In ru, this message translates to:
  /// **'Авто'**
  String get gameSceneAuto;

  /// No description provided for @gameSceneClear.
  ///
  /// In ru, this message translates to:
  /// **'Ясно'**
  String get gameSceneClear;

  /// No description provided for @gameSceneOvercast.
  ///
  /// In ru, this message translates to:
  /// **'Пасмурно'**
  String get gameSceneOvercast;

  /// No description provided for @gameScenePrecip.
  ///
  /// In ru, this message translates to:
  /// **'Осадки'**
  String get gameScenePrecip;

  /// No description provided for @gameSceneCalendar.
  ///
  /// In ru, this message translates to:
  /// **'По календарю'**
  String get gameSceneCalendar;

  /// No description provided for @gameDebugUnlimitedFuel.
  ///
  /// In ru, this message translates to:
  /// **'Бесконечные заезды'**
  String get gameDebugUnlimitedFuel;

  /// No description provided for @gameDebugMenuTitle.
  ///
  /// In ru, this message translates to:
  /// **'Тест уведомлений'**
  String get gameDebugMenuTitle;

  /// No description provided for @gameDebugRewardCar.
  ///
  /// In ru, this message translates to:
  /// **'Показать машину'**
  String get gameDebugRewardCar;

  /// No description provided for @gameDebugRewardPaint.
  ///
  /// In ru, this message translates to:
  /// **'Показать цвет'**
  String get gameDebugRewardPaint;

  /// No description provided for @gameDebugRewardQueue.
  ///
  /// In ru, this message translates to:
  /// **'Показать очередь'**
  String get gameDebugRewardQueue;

  /// No description provided for @gameDebugRewardHint.
  ///
  /// In ru, this message translates to:
  /// **'Только предпросмотр — прогресс не меняется'**
  String get gameDebugRewardHint;

  /// No description provided for @gameDebugPerfShow.
  ///
  /// In ru, this message translates to:
  /// **'Показать FPS и память'**
  String get gameDebugPerfShow;

  /// No description provided for @gameDebugPerfHide.
  ///
  /// In ru, this message translates to:
  /// **'Скрыть FPS и память'**
  String get gameDebugPerfHide;

  /// No description provided for @gameDebugTier.
  ///
  /// In ru, this message translates to:
  /// **'Уровень графики'**
  String get gameDebugTier;

  /// No description provided for @gameDebugTierHint.
  ///
  /// In ru, this message translates to:
  /// **'Авто выбирает по видеочипу; «Низкий» — имитация бюджетного телефона (сглаживание — после перезапуска игры)'**
  String get gameDebugTierHint;

  /// No description provided for @gameDebugTierLow.
  ///
  /// In ru, this message translates to:
  /// **'Низкий'**
  String get gameDebugTierLow;

  /// No description provided for @gameDebugTierMid.
  ///
  /// In ru, this message translates to:
  /// **'Средний'**
  String get gameDebugTierMid;

  /// No description provided for @gameDebugTierHigh.
  ///
  /// In ru, this message translates to:
  /// **'Высокий'**
  String get gameDebugTierHigh;

  /// No description provided for @gameDebugPerfMemoryFootprint.
  ///
  /// In ru, this message translates to:
  /// **'RAM'**
  String get gameDebugPerfMemoryFootprint;

  /// No description provided for @gameDebugPerfObjects.
  ///
  /// In ru, this message translates to:
  /// **'Узлы: {nodes}; ресурсы: {resources}'**
  String gameDebugPerfObjects(int nodes, int resources);

  /// No description provided for @gameDebugPerfRetained.
  ///
  /// In ru, this message translates to:
  /// **'Вопрос: {question}; старые сцены: {scenes}, улицы: {streets}'**
  String gameDebugPerfRetained(int question, int scenes, int streets);

  /// No description provided for @gameDebugPerf.
  ///
  /// In ru, this message translates to:
  /// **'Счётчик производительности'**
  String get gameDebugPerf;

  /// No description provided for @gameDebugPerfHint.
  ///
  /// In ru, this message translates to:
  /// **'Кадры в секунду, задержка нажатия, нагрузка на видеокарту'**
  String get gameDebugPerfHint;

  /// No description provided for @gameDebugUnlimitedFuelHint.
  ///
  /// In ru, this message translates to:
  /// **'Заезды не расходуются'**
  String get gameDebugUnlimitedFuelHint;

  /// No description provided for @gameSceneSummer.
  ///
  /// In ru, this message translates to:
  /// **'Лето'**
  String get gameSceneSummer;

  /// No description provided for @gameSceneAutumn.
  ///
  /// In ru, this message translates to:
  /// **'Осень'**
  String get gameSceneAutumn;

  /// No description provided for @gameSceneWinter.
  ///
  /// In ru, this message translates to:
  /// **'Зима'**
  String get gameSceneWinter;

  /// No description provided for @gameCollision.
  ///
  /// In ru, this message translates to:
  /// **'Столкновение'**
  String get gameCollision;

  /// No description provided for @gameOffroad.
  ///
  /// In ru, this message translates to:
  /// **'Бордюр · поверните к дороге'**
  String get gameOffroad;

  /// No description provided for @gamePriorityViolation.
  ///
  /// In ru, this message translates to:
  /// **'Вы не уступили дорогу'**
  String get gamePriorityViolation;

  /// No description provided for @gameWrongManeuver.
  ///
  /// In ru, this message translates to:
  /// **'Манёвр не соответствует заданию'**
  String get gameWrongManeuver;

  /// No description provided for @gameOncoming.
  ///
  /// In ru, this message translates to:
  /// **'Встречная полоса! Вернитесь вправо'**
  String get gameOncoming;

  /// No description provided for @gameOneWayAgainst.
  ///
  /// In ru, this message translates to:
  /// **'Одностороннее движение! Вы едете против потока'**
  String get gameOneWayAgainst;

  /// No description provided for @gameRoadworksHit.
  ///
  /// In ru, this message translates to:
  /// **'Вы въехали в зону дорожных работ'**
  String get gameRoadworksHit;

  /// No description provided for @gameCorrectAnswers.
  ///
  /// In ru, this message translates to:
  /// **'Верных ответов'**
  String get gameCorrectAnswers;

  /// No description provided for @gameAnswersOf.
  ///
  /// In ru, this message translates to:
  /// **'{correct} из {total}'**
  String gameAnswersOf(int correct, int total);

  /// No description provided for @gameNoViolations.
  ///
  /// In ru, this message translates to:
  /// **'Без нарушений'**
  String get gameNoViolations;

  /// No description provided for @gameYourCar.
  ///
  /// In ru, this message translates to:
  /// **'Ваш автомобиль'**
  String get gameYourCar;

  /// No description provided for @gameSpeeding.
  ///
  /// In ru, this message translates to:
  /// **'Превышение скорости'**
  String get gameSpeeding;

  /// No description provided for @gameOvertakingProhibited.
  ///
  /// In ru, this message translates to:
  /// **'Обгон здесь запрещён'**
  String get gameOvertakingProhibited;

  /// No description provided for @gameStopViolation.
  ///
  /// In ru, this message translates to:
  /// **'Вы не остановились в положенном месте'**
  String get gameStopViolation;

  /// No description provided for @gameRedLightViolation.
  ///
  /// In ru, this message translates to:
  /// **'Проезд на запрещающий сигнал'**
  String get gameRedLightViolation;

  /// No description provided for @gameRailwayViolation.
  ///
  /// In ru, this message translates to:
  /// **'Переезд закрыт — объезжать и выезжать нельзя'**
  String get gameRailwayViolation;

  /// No description provided for @gamePedestrianYield.
  ///
  /// In ru, this message translates to:
  /// **'Уступите дорогу пешеходу'**
  String get gamePedestrianYield;

  /// No description provided for @gameSpeedLimitLabel.
  ///
  /// In ru, this message translates to:
  /// **'Ограничение {limit} км/ч'**
  String gameSpeedLimitLabel(int limit);

  /// No description provided for @gameBrake.
  ///
  /// In ru, this message translates to:
  /// **'Тормоз · назад при остановке'**
  String get gameBrake;

  /// No description provided for @gameNewRecord.
  ///
  /// In ru, this message translates to:
  /// **'Новый рекорд!'**
  String get gameNewRecord;

  /// No description provided for @gameBestScore.
  ///
  /// In ru, this message translates to:
  /// **'Рекорд {score}'**
  String gameBestScore(int score);

  /// No description provided for @gameGasHint.
  ///
  /// In ru, this message translates to:
  /// **'Зажмите и держите — это газ'**
  String get gameGasHint;

  /// No description provided for @gameWeeklyRating.
  ///
  /// In ru, this message translates to:
  /// **'Рейтинг недели'**
  String get gameWeeklyRating;

  /// No description provided for @gameLobbyStart.
  ///
  /// In ru, this message translates to:
  /// **'Начать заезд'**
  String get gameLobbyStart;

  /// No description provided for @gameLobbyContinue.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить заезд'**
  String get gameLobbyContinue;

  /// No description provided for @gameLobbyNewRun.
  ///
  /// In ru, this message translates to:
  /// **'Новый заезд'**
  String get gameLobbyNewRun;

  /// No description provided for @gameLobbyNewRunTitle.
  ///
  /// In ru, this message translates to:
  /// **'Начать новый заезд?'**
  String get gameLobbyNewRunTitle;

  /// No description provided for @gameLobbyNewRunBody.
  ///
  /// In ru, this message translates to:
  /// **'Текущий заезд закончится, новый начнётся с первого вопроса.'**
  String get gameLobbyNewRunBody;

  /// No description provided for @gameLobbyNewRunConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Начать заново'**
  String get gameLobbyNewRunConfirm;

  /// No description provided for @gameLobbyChangeCar.
  ///
  /// In ru, this message translates to:
  /// **'Сменить'**
  String get gameLobbyChangeCar;

  /// No description provided for @gameLobbyRecord.
  ///
  /// In ru, this message translates to:
  /// **'Рекорд'**
  String get gameLobbyRecord;

  /// No description provided for @gameLobbyColour.
  ///
  /// In ru, this message translates to:
  /// **'Цвет'**
  String get gameLobbyColour;

  /// No description provided for @gameLobbyRating.
  ///
  /// In ru, this message translates to:
  /// **'Рейтинг'**
  String get gameLobbyRating;

  /// No description provided for @gameLobbyColoursHint.
  ///
  /// In ru, this message translates to:
  /// **'Новые цвета за правильные ответы в «Живом городе» доступны всем машинам'**
  String get gameLobbyColoursHint;

  /// No description provided for @gameRatingHint.
  ///
  /// In ru, this message translates to:
  /// **'Очки всех игр за неделю. В таблице — лучшие 100.'**
  String get gameRatingHint;

  /// No description provided for @gameRatingEmpty.
  ///
  /// In ru, this message translates to:
  /// **'На этой неделе ещё никто не сыграл. Будьте первым!'**
  String get gameRatingEmpty;

  /// No description provided for @gameRatingUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить рейтинг. Проверьте интернет.'**
  String get gameRatingUnavailable;

  /// No description provided for @gameRatingStaleAt.
  ///
  /// In ru, this message translates to:
  /// **'Нет связи. Показан рейтинг на {time}.'**
  String gameRatingStaleAt(String time);

  /// No description provided for @gameRatingYou.
  ///
  /// In ru, this message translates to:
  /// **'Вы'**
  String get gameRatingYou;

  /// No description provided for @gameRatingRuns.
  ///
  /// In ru, this message translates to:
  /// **'Игр сыграно: {count}'**
  String gameRatingRuns(int count);

  /// No description provided for @gameRatingEndsIn.
  ///
  /// In ru, this message translates to:
  /// **'До конца недели: {days} дн.'**
  String gameRatingEndsIn(int days);

  /// No description provided for @gameAuthRequired.
  ///
  /// In ru, this message translates to:
  /// **'Игра доступна после входа'**
  String get gameAuthRequired;

  /// No description provided for @gameAuthRequiredHint.
  ///
  /// In ru, this message translates to:
  /// **'Войдите, чтобы копить очки и участвовать в рейтинге недели.'**
  String get gameAuthRequiredHint;

  /// No description provided for @gameSignIn.
  ///
  /// In ru, this message translates to:
  /// **'Войти и поехать'**
  String get gameSignIn;

  /// No description provided for @gamePenaltyHint.
  ///
  /// In ru, this message translates to:
  /// **'Нарушение: −{points} очков'**
  String gamePenaltyHint(int points);

  /// No description provided for @pddSettingsItem.
  ///
  /// In ru, this message translates to:
  /// **'Правила, знаки и разметка'**
  String get pddSettingsItem;

  /// No description provided for @gameLockedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Готовы сесть за руль?'**
  String get gameLockedTitle;

  /// No description provided for @gameLockedHint.
  ///
  /// In ru, this message translates to:
  /// **'Живой город, билеты ГИБДД прямо на дороге и рейтинг недели. Войдите — и поехали.'**
  String get gameLockedHint;

  /// No description provided for @gameFuel.
  ///
  /// In ru, this message translates to:
  /// **'Заезды'**
  String get gameFuel;

  /// No description provided for @gameFuelUnlimited.
  ///
  /// In ru, this message translates to:
  /// **'Безлимитные заезды'**
  String get gameFuelUnlimited;

  /// No description provided for @gameFuelEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Заезды закончились'**
  String get gameFuelEmptyTitle;

  /// No description provided for @gameFuelRefillIn.
  ///
  /// In ru, this message translates to:
  /// **'Новый заезд через {time}'**
  String gameFuelRefillIn(String time);

  /// No description provided for @gameFuelPremiumPitch.
  ///
  /// In ru, this message translates to:
  /// **'С подпиской заезды не заканчиваются'**
  String get gameFuelPremiumPitch;

  /// No description provided for @gameFuelBuyPremium.
  ///
  /// In ru, this message translates to:
  /// **'Подключить Премиум'**
  String get gameFuelBuyPremium;

  /// No description provided for @gameFuelWait.
  ///
  /// In ru, this message translates to:
  /// **'Подождать'**
  String get gameFuelWait;

  /// No description provided for @gameViolations.
  ///
  /// In ru, this message translates to:
  /// **'Нарушения'**
  String get gameViolations;

  /// No description provided for @gameOverDescription.
  ///
  /// In ru, this message translates to:
  /// **'Все вопросы заезда позади. Неверные ответы уже в «Ошибках» — разберите их и попробуйте снова.'**
  String get gameOverDescription;

  /// No description provided for @gameYou.
  ///
  /// In ru, this message translates to:
  /// **'Вы'**
  String get gameYou;

  /// No description provided for @gameStop.
  ///
  /// In ru, this message translates to:
  /// **'СТОП'**
  String get gameStop;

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

  /// No description provided for @gameReturning.
  ///
  /// In ru, this message translates to:
  /// **'Возвращаемся в приложение…'**
  String get gameReturning;

  /// No description provided for @gameLoading.
  ///
  /// In ru, this message translates to:
  /// **'Загрузка игры'**
  String get gameLoading;

  /// No description provided for @gameLoadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось продолжить заезд. Перезапустите тренажёр или вернитесь в меню.'**
  String get gameLoadError;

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

  /// No description provided for @authErrorGooglePopup.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть окно Google. Разрешите всплывающие окна для этого сайта и повторите вход.'**
  String get authErrorGooglePopup;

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

  /// No description provided for @paySuccessActivated.
  ///
  /// In ru, this message translates to:
  /// **'Премиум включён. Спасибо!'**
  String get paySuccessActivated;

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

  /// No description provided for @payErrorPricesLoading.
  ///
  /// In ru, this message translates to:
  /// **'Цены ещё загружаются. Подождите секунду и нажмите снова.'**
  String get payErrorPricesLoading;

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

  /// No description provided for @authDiagnosticCode.
  ///
  /// In ru, this message translates to:
  /// **'Код для поддержки: {code}'**
  String authDiagnosticCode(String code);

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

  /// No description provided for @authGoogle.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить с Google'**
  String get authGoogle;

  /// No description provided for @authYandex.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить с Яндекс ID'**
  String get authYandex;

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

  /// No description provided for @authDebug.
  ///
  /// In ru, this message translates to:
  /// **'Тестовый вход'**
  String get authDebug;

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

  /// No description provided for @gameControlsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Управление'**
  String get gameControlsTitle;

  /// No description provided for @gameControlsSimple.
  ///
  /// In ru, this message translates to:
  /// **'Простое управление'**
  String get gameControlsSimple;

  /// No description provided for @gameControlsSimpleHint.
  ///
  /// In ru, this message translates to:
  /// **'Стрелки — перестроения и повороты, машина едет сама'**
  String get gameControlsSimpleHint;

  /// No description provided for @gameControlsFree.
  ///
  /// In ru, this message translates to:
  /// **'Свободное управление'**
  String get gameControlsFree;

  /// No description provided for @gameControlsFreeHint.
  ///
  /// In ru, this message translates to:
  /// **'Стрелки крутят руль, пока их держишь'**
  String get gameControlsFreeHint;

  /// No description provided for @gameTipGas.
  ///
  /// In ru, this message translates to:
  /// **'Держи педаль газа — машина едет. Отпусти — плавно остановится'**
  String get gameTipGas;

  /// No description provided for @gameTipSteer.
  ///
  /// In ru, this message translates to:
  /// **'Держи стрелку — машина поворачивает. Отпустишь — сама выровняется в полосе'**
  String get gameTipSteer;

  /// No description provided for @gameTipTurn.
  ///
  /// In ru, this message translates to:
  /// **'На перекрёстке держи стрелку, пока машина поворачивает, затем отпусти — она выровняется сама'**
  String get gameTipTurn;

  /// No description provided for @gameTipNext.
  ///
  /// In ru, this message translates to:
  /// **'Дальше'**
  String get gameTipNext;

  /// No description provided for @gameTipDone.
  ///
  /// In ru, this message translates to:
  /// **'Поехали'**
  String get gameTipDone;

  /// No description provided for @gamePause.
  ///
  /// In ru, this message translates to:
  /// **'Пауза'**
  String get gamePause;

  /// Short label of the game-sounds toggle pill in the city game pause
  ///
  /// In ru, this message translates to:
  /// **'Звуки'**
  String get gamePauseSound;

  /// Short label of the recorded question voice toggle pill in the city game pause
  ///
  /// In ru, this message translates to:
  /// **'Озвучка'**
  String get gamePauseVoice;

  /// No description provided for @gameExitToMenu.
  ///
  /// In ru, this message translates to:
  /// **'Выйти в меню'**
  String get gameExitToMenu;

  /// No description provided for @gameLobbyControls.
  ///
  /// In ru, this message translates to:
  /// **'Управ.'**
  String get gameLobbyControls;

  /// No description provided for @gameRunProgress.
  ///
  /// In ru, this message translates to:
  /// **'Вопрос {n} из {total}'**
  String gameRunProgress(int n, int total);

  /// No description provided for @gameCorrectAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Правильный ответ'**
  String get gameCorrectAnswer;

  /// No description provided for @gameTimeUp.
  ///
  /// In ru, this message translates to:
  /// **'Время вышло'**
  String get gameTimeUp;

  /// No description provided for @gamePenaltyPoints.
  ///
  /// In ru, this message translates to:
  /// **'{points, plural, one{−{points} очко} few{−{points} очка} many{−{points} очков} other{−{points} очков}}'**
  String gamePenaltyPoints(int points);

  /// No description provided for @gameRunMistakes.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} ошибка в заезде} few{{count} ошибки в заезде} many{{count} ошибок в заезде} other{{count} ошибки в заезде}}'**
  String gameRunMistakes(int count);

  /// No description provided for @gameReviewMistakes.
  ///
  /// In ru, this message translates to:
  /// **'Разобрать ошибки'**
  String get gameReviewMistakes;

  /// No description provided for @notifGameRunTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новый заезд готов'**
  String get notifGameRunTitle;

  /// No description provided for @notifGameRunBody.
  ///
  /// In ru, this message translates to:
  /// **'Садитесь за руль: перекрёстки из экзаменационных билетов ждут.'**
  String get notifGameRunBody;

  /// No description provided for @notifGameChannelName.
  ///
  /// In ru, this message translates to:
  /// **'Игра'**
  String get notifGameChannelName;

  /// No description provided for @notifGameChannelDesc.
  ///
  /// In ru, this message translates to:
  /// **'Когда восстановится заезд в игре'**
  String get notifGameChannelDesc;

  /// No description provided for @gameRunMistakesButton.
  ///
  /// In ru, this message translates to:
  /// **'Ошибки · {count}'**
  String gameRunMistakesButton(int count);

  /// No description provided for @gameCorrectShort.
  ///
  /// In ru, this message translates to:
  /// **'Верно'**
  String get gameCorrectShort;

  /// No description provided for @gameRunsPill.
  ///
  /// In ru, this message translates to:
  /// **'Заезды {runs} из {max}'**
  String gameRunsPill(int runs, int max);

  /// No description provided for @gameRunsUnlimitedPill.
  ///
  /// In ru, this message translates to:
  /// **'Заезды ∞'**
  String get gameRunsUnlimitedPill;

  /// No description provided for @gameRunsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Заезды'**
  String get gameRunsTitle;

  /// No description provided for @gameRunsExplain.
  ///
  /// In ru, this message translates to:
  /// **'Заезд — это {questions} вопросов на дороге. В запасе до {max} заездов. Весь запас восстанавливается через {minutes} минут после первого потраченного заезда.'**
  String gameRunsExplain(int questions, int max, int minutes);

  /// No description provided for @gameRunsNextIn.
  ///
  /// In ru, this message translates to:
  /// **'Следующий заезд через {time}'**
  String gameRunsNextIn(String time);

  /// No description provided for @gameRunsFull.
  ///
  /// In ru, this message translates to:
  /// **'Запас полный — можно ехать'**
  String get gameRunsFull;

  /// No description provided for @gameRunsPremium.
  ///
  /// In ru, this message translates to:
  /// **'С Премиум заезды без ограничений'**
  String get gameRunsPremium;

  /// No description provided for @gameRunsGetPremium.
  ///
  /// In ru, this message translates to:
  /// **'Безлимит с Премиум'**
  String get gameRunsGetPremium;

  /// No description provided for @gameLobbyRunLength.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} вопрос} few{{count} вопроса} many{{count} вопросов} other{{count} вопроса}}'**
  String gameLobbyRunLength(int count);

  /// No description provided for @gameLobbyProgress.
  ///
  /// In ru, this message translates to:
  /// **'Пройдено {n} из {total}'**
  String gameLobbyProgress(int n, int total);

  /// No description provided for @gameLobbyNewCar.
  ///
  /// In ru, this message translates to:
  /// **'НОВАЯ'**
  String get gameLobbyNewCar;

  /// No description provided for @gameRunsReady.
  ///
  /// In ru, this message translates to:
  /// **'Готов'**
  String get gameRunsReady;

  /// No description provided for @gameRunsUntil.
  ///
  /// In ru, this message translates to:
  /// **'до заезда'**
  String get gameRunsUntil;

  /// No description provided for @gameUturn.
  ///
  /// In ru, this message translates to:
  /// **'Разворот'**
  String get gameUturn;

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

  /// No description provided for @gameKeyboardHint.
  ///
  /// In ru, this message translates to:
  /// **'↑ / W — газ · ↓ / S / пробел — тормоз · ← → / A D — повороты'**
  String get gameKeyboardHint;

  /// No description provided for @webQuarter.
  ///
  /// In ru, this message translates to:
  /// **'3 месяца'**
  String get webQuarter;

  /// No description provided for @webPaymentSoon.
  ///
  /// In ru, this message translates to:
  /// **'Оплата скоро появится'**
  String get webPaymentSoon;

  /// No description provided for @webPaymentInfo.
  ///
  /// In ru, this message translates to:
  /// **'Доступ на 3 месяца без автопродления. Оплата на сайте пока не подключена.'**
  String get webPaymentInfo;

  /// No description provided for @webWeek.
  ///
  /// In ru, this message translates to:
  /// **'1 неделя'**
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
  /// **'Для оплаты войдите через Google, Яндекс или Apple: тестовый вход оплату не принимает.'**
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

  /// No description provided for @webPaySuccess.
  ///
  /// In ru, this message translates to:
  /// **'Оплата прошла — Премиум включён. Спасибо!'**
  String get webPaySuccess;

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

  /// No description provided for @premiumOneTimeInfo.
  ///
  /// In ru, this message translates to:
  /// **'Доступ действует до {date} и не продлевается автоматически.'**
  String premiumOneTimeInfo(String date);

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

  /// No description provided for @gameUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Игра пока недоступна на этом устройстве'**
  String get gameUnavailable;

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

  /// No description provided for @achievementTitleGame.
  ///
  /// In ru, this message translates to:
  /// **'Гонщик'**
  String get achievementTitleGame;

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

  /// No description provided for @achievementDescGame.
  ///
  /// In ru, this message translates to:
  /// **'Наберите 100, 200, 300 и 450 очков за один заезд в «Живом городе».'**
  String get achievementDescGame;

  /// No description provided for @achievementTitleRank.
  ///
  /// In ru, this message translates to:
  /// **'Покоритель рейтинга'**
  String get achievementTitleRank;

  /// No description provided for @achievementDescRank.
  ///
  /// In ru, this message translates to:
  /// **'Лучшее место в недельном рейтинге игры'**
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

  /// No description provided for @paywallPayMethod.
  ///
  /// In ru, this message translates to:
  /// **'Способ оплаты'**
  String get paywallPayMethod;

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

  /// No description provided for @paywallFreeNote.
  ///
  /// In ru, this message translates to:
  /// **'Билеты, экзамен и ПДД остаются бесплатными'**
  String get paywallFreeNote;

  /// No description provided for @paywallFeatureFeed.
  ///
  /// In ru, this message translates to:
  /// **'Безлимитная лента вопросов'**
  String get paywallFeatureFeed;

  /// No description provided for @paywallFeatureAi.
  ///
  /// In ru, this message translates to:
  /// **'ИИ-разборы: до 200 вопросов в сутки'**
  String get paywallFeatureAi;

  /// No description provided for @paywallFeatureVoice.
  ///
  /// In ru, this message translates to:
  /// **'Студийная озвучка на русском'**
  String get paywallFeatureVoice;

  /// No description provided for @paywallFeatureGame.
  ///
  /// In ru, this message translates to:
  /// **'Безлимитные заезды в игре'**
  String get paywallFeatureGame;

  /// No description provided for @paywallPlanQuarter.
  ///
  /// In ru, this message translates to:
  /// **'3 месяца'**
  String get paywallPlanQuarter;

  /// No description provided for @paywallPlanWeek.
  ///
  /// In ru, this message translates to:
  /// **'1 неделя'**
  String get paywallPlanWeek;

  /// No description provided for @paywallEveryQuarter.
  ///
  /// In ru, this message translates to:
  /// **'каждые 3 месяца'**
  String get paywallEveryQuarter;

  /// No description provided for @paywallEveryWeek.
  ///
  /// In ru, this message translates to:
  /// **'каждую неделю'**
  String get paywallEveryWeek;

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

  /// No description provided for @gameSourceImage.
  ///
  /// In ru, this message translates to:
  /// **'Оригинальная картинка вопроса'**
  String get gameSourceImage;

  /// No description provided for @gameSourceImageUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'В этом вопросе нет картинки'**
  String get gameSourceImageUnavailable;

  /// No description provided for @navGames.
  ///
  /// In ru, this message translates to:
  /// **'Игры'**
  String get navGames;

  /// No description provided for @gameTrafficControllerTitle.
  ///
  /// In ru, this message translates to:
  /// **'Регулировщик'**
  String get gameTrafficControllerTitle;

  /// No description provided for @gameBestScoreLabel.
  ///
  /// In ru, this message translates to:
  /// **'Рекорд'**
  String get gameBestScoreLabel;

  /// No description provided for @gameComboLabel.
  ///
  /// In ru, this message translates to:
  /// **'Макс. комбо'**
  String get gameComboLabel;

  /// No description provided for @gameSolvedLabel.
  ///
  /// In ru, this message translates to:
  /// **'Решено'**
  String get gameSolvedLabel;

  /// No description provided for @gameCombo.
  ///
  /// In ru, this message translates to:
  /// **'Комбо'**
  String get gameCombo;

  /// No description provided for @gameLives.
  ///
  /// In ru, this message translates to:
  /// **'Жизни'**
  String get gameLives;

  /// No description provided for @gameActionStraight.
  ///
  /// In ru, this message translates to:
  /// **'Прямо'**
  String get gameActionStraight;

  /// No description provided for @gameActionRight.
  ///
  /// In ru, this message translates to:
  /// **'Направо'**
  String get gameActionRight;

  /// No description provided for @gameActionLeft.
  ///
  /// In ru, this message translates to:
  /// **'Налево'**
  String get gameActionLeft;

  /// No description provided for @gameActionUTurn.
  ///
  /// In ru, this message translates to:
  /// **'Разворот'**
  String get gameActionUTurn;

  /// No description provided for @gameActionStand.
  ///
  /// In ru, this message translates to:
  /// **'Стоять'**
  String get gameActionStand;

  /// No description provided for @gameVehicleCar.
  ///
  /// In ru, this message translates to:
  /// **'Автомобиль'**
  String get gameVehicleCar;

  /// No description provided for @gameVehicleTram.
  ///
  /// In ru, this message translates to:
  /// **'Трамвай'**
  String get gameVehicleTram;

  /// No description provided for @gameCameraOverview.
  ///
  /// In ru, this message translates to:
  /// **'Обзор'**
  String get gameCameraOverview;

  /// No description provided for @gameCameraDriver.
  ///
  /// In ru, this message translates to:
  /// **'За рулём'**
  String get gameCameraDriver;

  /// No description provided for @gameOverTitle.
  ///
  /// In ru, this message translates to:
  /// **'Игра окончена'**
  String get gameOverTitle;

  /// No description provided for @gameOverNewRecord.
  ///
  /// In ru, this message translates to:
  /// **'Новый рекорд!'**
  String get gameOverNewRecord;

  /// No description provided for @gamePlayAgain.
  ///
  /// In ru, this message translates to:
  /// **'Играть снова'**
  String get gamePlayAgain;

  /// No description provided for @gameWrong.
  ///
  /// In ru, this message translates to:
  /// **'Нарушение!'**
  String get gameWrong;

  /// No description provided for @gameWhistleNote.
  ///
  /// In ru, this message translates to:
  /// **'Свисток инспектора: движение в этом направлении запрещено сигналом регулировщика.'**
  String get gameWhistleNote;

  /// No description provided for @gameSignSwiperTitle.
  ///
  /// In ru, this message translates to:
  /// **'Знак-Свайпер'**
  String get gameSignSwiperTitle;

  /// No description provided for @gameSwipedLabel.
  ///
  /// In ru, this message translates to:
  /// **'Свайпов'**
  String get gameSwipedLabel;

  /// No description provided for @gameSignSwiperNext.
  ///
  /// In ru, this message translates to:
  /// **'Следующий знак'**
  String get gameSignSwiperNext;

  /// No description provided for @gameSignSwiperCategoryAll.
  ///
  /// In ru, this message translates to:
  /// **'Все категории'**
  String get gameSignSwiperCategoryAll;

  /// No description provided for @gameMistakesReview.
  ///
  /// In ru, this message translates to:
  /// **'Разбор ошибок'**
  String get gameMistakesReview;

  /// No description provided for @gameNoMistakes.
  ///
  /// In ru, this message translates to:
  /// **'Отличная работа! Ни одной ошибки.'**
  String get gameNoMistakes;

  /// No description provided for @gameAccuracyLabel.
  ///
  /// In ru, this message translates to:
  /// **'Точность'**
  String get gameAccuracyLabel;

  /// No description provided for @gameQuestionCategory.
  ///
  /// In ru, this message translates to:
  /// **'Относится ли этот знак к категории «{category}»?'**
  String gameQuestionCategory(String category);

  /// No description provided for @gameQuestionName.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак называется «{name}»?'**
  String gameQuestionName(String name);

  /// No description provided for @gameQuestionFolkName.
  ///
  /// In ru, this message translates to:
  /// **'В народе этот знак называют «{name}»?'**
  String gameQuestionFolkName(String name);

  /// No description provided for @gameQuestionPriorityAdvantage.
  ///
  /// In ru, this message translates to:
  /// **'Имеете ли вы преимущество проезда при этом знаке?'**
  String get gameQuestionPriorityAdvantage;

  /// No description provided for @gameQuestionProhibitsEntry.
  ///
  /// In ru, this message translates to:
  /// **'Разрешён ли въезд под этот знак?'**
  String get gameQuestionProhibitsEntry;

  /// No description provided for @gameQuestionProhibitsOvertaking.
  ///
  /// In ru, this message translates to:
  /// **'Разрешён ли обгон всех транспортных средств?'**
  String get gameQuestionProhibitsOvertaking;

  /// No description provided for @gameQuestionProhibitsParking.
  ///
  /// In ru, this message translates to:
  /// **'Разрешена ли стоянка под этот знак?'**
  String get gameQuestionProhibitsParking;

  /// No description provided for @gameQuestionProhibitsStopping.
  ///
  /// In ru, this message translates to:
  /// **'Разрешена ли остановка под этот знак?'**
  String get gameQuestionProhibitsStopping;

  /// Combo streak pop-up message in mini-games.
  ///
  /// In ru, this message translates to:
  /// **'{count} подряд!'**
  String gameComboStreak(int count);

  /// No description provided for @gameSoonBadge.
  ///
  /// In ru, this message translates to:
  /// **'Скоро'**
  String get gameSoonBadge;

  /// No description provided for @gameRoundaboutTitle.
  ///
  /// In ru, this message translates to:
  /// **'Круговое движение 3D'**
  String get gameRoundaboutTitle;

  /// No description provided for @gameCrossroadsPriorityTitle.
  ///
  /// In ru, this message translates to:
  /// **'Разрули перекресток'**
  String get gameCrossroadsPriorityTitle;

  /// No description provided for @gameCrossroadsPromptWhoGoesFirst.
  ///
  /// In ru, this message translates to:
  /// **'Кто проедет первым?'**
  String get gameCrossroadsPromptWhoGoesFirst;

  /// No description provided for @gameCrossroadsPromptWhoGoesNext.
  ///
  /// In ru, this message translates to:
  /// **'Кто проедет следующим ({step}-м)?'**
  String gameCrossroadsPromptWhoGoesNext(int step);

  /// No description provided for @gameCrossroadsStepOf.
  ///
  /// In ru, this message translates to:
  /// **'Шаг {current} из {total}'**
  String gameCrossroadsStepOf(int current, int total);

  /// No description provided for @gameCrossroadsCollision.
  ///
  /// In ru, this message translates to:
  /// **'ДТП! Нарушение очередности'**
  String get gameCrossroadsCollision;

  /// No description provided for @gameCrossroadsShouldGo.
  ///
  /// In ru, this message translates to:
  /// **'Проезжает сейчас: {name}'**
  String gameCrossroadsShouldGo(String name);

  /// No description provided for @gameCrossroadsHowTo.
  ///
  /// In ru, this message translates to:
  /// **'Расставьте машины по очереди: нажимайте на ту, что едет сейчас.'**
  String get gameCrossroadsHowTo;

  /// No description provided for @gameCrossroadsTapHint.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите на машину или метку над ней. Сцену можно крутить пальцем и приближать двумя.'**
  String get gameCrossroadsTapHint;

  /// No description provided for @gameCrossroadsResetCamera.
  ///
  /// In ru, this message translates to:
  /// **'Вернуть камеру'**
  String get gameCrossroadsResetCamera;

  /// No description provided for @gameCrossroadsNextCrossroad.
  ///
  /// In ru, this message translates to:
  /// **'Следующий'**
  String get gameCrossroadsNextCrossroad;

  /// No description provided for @gameCrossroadsRepeatCrossroad.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get gameCrossroadsRepeatCrossroad;

  /// No description provided for @gameCrossroadsModeArcade.
  ///
  /// In ru, this message translates to:
  /// **'Аркада'**
  String get gameCrossroadsModeArcade;

  /// No description provided for @gameCrossroadsModeTraining.
  ///
  /// In ru, this message translates to:
  /// **'Обучение'**
  String get gameCrossroadsModeTraining;

  /// No description provided for @gameCrossroadsCatAll.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get gameCrossroadsCatAll;

  /// No description provided for @gameCrossroadsCatSigns.
  ///
  /// In ru, this message translates to:
  /// **'Знаки приоритета'**
  String get gameCrossroadsCatSigns;

  /// No description provided for @gameCrossroadsCatTrafficLights.
  ///
  /// In ru, this message translates to:
  /// **'Светофоры'**
  String get gameCrossroadsCatTrafficLights;

  /// No description provided for @gameCrossroadsCatHard.
  ///
  /// In ru, this message translates to:
  /// **'Сложные ситуации'**
  String get gameCrossroadsCatHard;

  /// No description provided for @gameCrossroadsCatRoundabout.
  ///
  /// In ru, this message translates to:
  /// **'Круговое движение'**
  String get gameCrossroadsCatRoundabout;

  /// No description provided for @gameCrossroadsCatRegulator.
  ///
  /// In ru, this message translates to:
  /// **'Регулировщик'**
  String get gameCrossroadsCatRegulator;

  /// No description provided for @gameCrossroadsCatBicycles.
  ///
  /// In ru, this message translates to:
  /// **'Велосипедисты'**
  String get gameCrossroadsCatBicycles;

  /// No description provided for @gameCrossroadsModeBlitz.
  ///
  /// In ru, this message translates to:
  /// **'Блиц'**
  String get gameCrossroadsModeBlitz;

  /// No description provided for @gameCrossroadsModePractice.
  ///
  /// In ru, this message translates to:
  /// **'Тренировка'**
  String get gameCrossroadsModePractice;

  /// No description provided for @gameCrossroadsTopics.
  ///
  /// In ru, this message translates to:
  /// **'Темы'**
  String get gameCrossroadsTopics;

  /// No description provided for @gameCrossroadsSolved.
  ///
  /// In ru, this message translates to:
  /// **'Решено'**
  String get gameCrossroadsSolved;

  /// No description provided for @gameCrossroadsTryAgain.
  ///
  /// In ru, this message translates to:
  /// **'Попробовать снова'**
  String get gameCrossroadsTryAgain;

  /// No description provided for @crossroadsHardSituationBadge.
  ///
  /// In ru, this message translates to:
  /// **'⚡ Сложная ситуация • 3× очков'**
  String get crossroadsHardSituationBadge;

  /// No description provided for @crossroadsHardBonusBadge.
  ///
  /// In ru, this message translates to:
  /// **'⚡ Сложная ситуация · очки ×3'**
  String get crossroadsHardBonusBadge;

  /// No description provided for @crossroadsTimeBonus10s.
  ///
  /// In ru, this message translates to:
  /// **'+10 сек'**
  String get crossroadsTimeBonus10s;

  /// No description provided for @crossroadsPedestrian.
  ///
  /// In ru, this message translates to:
  /// **'Пешеход'**
  String get crossroadsPedestrian;

  /// No description provided for @crossroadsReasonPedestrianViolation.
  ///
  /// In ru, this message translates to:
  /// **'Не уступили дорогу пешеходу, переходящему проезжую часть (п. 13.1 ПДД РФ). При повороте водитель обязан уступить пешеходам!'**
  String get crossroadsReasonPedestrianViolation;

  /// No description provided for @crossroadsArticlePedestrian.
  ///
  /// In ru, this message translates to:
  /// **'Пункт 13.1 ПДД РФ'**
  String get crossroadsArticlePedestrian;

  /// No description provided for @gameCrossroadsSolvedCount.
  ///
  /// In ru, this message translates to:
  /// **'Разрулено: {count}'**
  String gameCrossroadsSolvedCount(int count);

  /// No description provided for @gameCrossroadsExplanationTitle.
  ///
  /// In ru, this message translates to:
  /// **'Разбор ситуации по ПДД РФ'**
  String get gameCrossroadsExplanationTitle;

  /// No description provided for @gameCrossroadsCompleteTitle.
  ///
  /// In ru, this message translates to:
  /// **'Перекресток разрулен!'**
  String get gameCrossroadsCompleteTitle;

  /// No description provided for @gameGestureRightArm.
  ///
  /// In ru, this message translates to:
  /// **'Рука вперёд'**
  String get gameGestureRightArm;

  /// No description provided for @gameGestureHandsSides.
  ///
  /// In ru, this message translates to:
  /// **'Руки в стороны'**
  String get gameGestureHandsSides;

  /// No description provided for @gameGestureArmUp.
  ///
  /// In ru, this message translates to:
  /// **'Рука вверх'**
  String get gameGestureArmUp;

  /// No description provided for @gameApproachLeft.
  ///
  /// In ru, this message translates to:
  /// **'Левый бок'**
  String get gameApproachLeft;

  /// No description provided for @gameApproachFront.
  ///
  /// In ru, this message translates to:
  /// **'Грудь'**
  String get gameApproachFront;

  /// No description provided for @gameApproachRight.
  ///
  /// In ru, this message translates to:
  /// **'Правый бок'**
  String get gameApproachRight;

  /// No description provided for @gameApproachBack.
  ///
  /// In ru, this message translates to:
  /// **'Спина'**
  String get gameApproachBack;

  /// No description provided for @gameSecondsLeft.
  ///
  /// In ru, this message translates to:
  /// **'{seconds} с'**
  String gameSecondsLeft(int seconds);

  /// No description provided for @gameSignsLoadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить знаки'**
  String get gameSignsLoadError;

  /// No description provided for @gameRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get gameRetry;

  /// No description provided for @gameRestartRound.
  ///
  /// In ru, this message translates to:
  /// **'Начать сначала'**
  String get gameRestartRound;

  /// No description provided for @gameSignYes.
  ///
  /// In ru, this message translates to:
  /// **'ДА'**
  String get gameSignYes;

  /// No description provided for @gameSignNo.
  ///
  /// In ru, this message translates to:
  /// **'НЕТ'**
  String get gameSignNo;

  /// No description provided for @gameSignCan.
  ///
  /// In ru, this message translates to:
  /// **'МОЖНО'**
  String get gameSignCan;

  /// No description provided for @gameSignCannot.
  ///
  /// In ru, this message translates to:
  /// **'НЕЛЬЗЯ'**
  String get gameSignCannot;

  /// No description provided for @gameUnderstood.
  ///
  /// In ru, this message translates to:
  /// **'Понятно'**
  String get gameUnderstood;

  /// No description provided for @gamePddOfficialText.
  ///
  /// In ru, this message translates to:
  /// **'ПДД РФ:'**
  String get gamePddOfficialText;

  /// No description provided for @gamePromptWhereCanGo.
  ///
  /// In ru, this message translates to:
  /// **'Куда можно проехать?'**
  String get gamePromptWhereCanGo;

  /// No description provided for @gameCaptionGesture.
  ///
  /// In ru, this message translates to:
  /// **'Жест'**
  String get gameCaptionGesture;

  /// No description provided for @gameCaptionApproach.
  ///
  /// In ru, this message translates to:
  /// **'К вам повёрнут'**
  String get gameCaptionApproach;

  /// No description provided for @gameAnswerWrong.
  ///
  /// In ru, this message translates to:
  /// **'Неверно'**
  String get gameAnswerWrong;

  /// No description provided for @achievementTitleTrafficController.
  ///
  /// In ru, this message translates to:
  /// **'Мастер сигналов'**
  String get achievementTitleTrafficController;

  /// No description provided for @achievementDescTrafficController.
  ///
  /// In ru, this message translates to:
  /// **'Наберите 150, 300, 600 и 900 очков за одну игру с регулировщиком.'**
  String get achievementDescTrafficController;

  /// No description provided for @achievementTitleSignSwiper.
  ///
  /// In ru, this message translates to:
  /// **'Знаток знаков'**
  String get achievementTitleSignSwiper;

  /// No description provided for @achievementDescSignSwiper.
  ///
  /// In ru, this message translates to:
  /// **'Наберите 100, 200, 300 и 450 очков за одну игру в «Знак-свайпер».'**
  String get achievementDescSignSwiper;

  /// No description provided for @achievementTitleQuiz.
  ///
  /// In ru, this message translates to:
  /// **'Знаток квиза'**
  String get achievementTitleQuiz;

  /// No description provided for @achievementDescQuiz.
  ///
  /// In ru, this message translates to:
  /// **'Наберите серию из 10, 25, 50 и 100 верных ответов подряд в «Квизе».'**
  String get achievementDescQuiz;

  /// No description provided for @achievementTitleViolator.
  ///
  /// In ru, this message translates to:
  /// **'Инспектор'**
  String get achievementTitleViolator;

  /// No description provided for @achievementDescViolator.
  ///
  /// In ru, this message translates to:
  /// **'Поймайте 25, 100, 250 и 500 нарушителей в игре «Нарушитель».'**
  String get achievementDescViolator;

  /// No description provided for @achievementTitleParking.
  ///
  /// In ru, this message translates to:
  /// **'Мастер парковки'**
  String get achievementTitleParking;

  /// No description provided for @achievementDescParking.
  ///
  /// In ru, this message translates to:
  /// **'Выполните 5, 20, 50 и 100 парковок в игре «Парковка».'**
  String get achievementDescParking;

  /// No description provided for @achievementTitleCrossroads.
  ///
  /// In ru, this message translates to:
  /// **'Разрулил'**
  String get achievementTitleCrossroads;

  /// No description provided for @achievementDescCrossroads.
  ///
  /// In ru, this message translates to:
  /// **'Разрулите 10, 30, 75 и 150 перекрёстков в игре «Разрули перекрёсток».'**
  String get achievementDescCrossroads;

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

  /// No description provided for @gameTrafficSignalQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Что разрешает сигнал?'**
  String get gameTrafficSignalQuestion;

  /// No description provided for @gameTrafficHintButton.
  ///
  /// In ru, this message translates to:
  /// **'Подсказка'**
  String get gameTrafficHintButton;

  /// No description provided for @gameTrafficHintTitle.
  ///
  /// In ru, this message translates to:
  /// **'Как запомнить'**
  String get gameTrafficHintTitle;

  /// No description provided for @gameTrafficHintPaused.
  ///
  /// In ru, this message translates to:
  /// **'Время на паузе'**
  String get gameTrafficHintPaused;

  /// No description provided for @gameTrafficHintScope.
  ///
  /// In ru, this message translates to:
  /// **'Учитывайте свою полосу, знаки и разметку.'**
  String get gameTrafficHintScope;

  /// No description provided for @gameTrafficHintArmUp.
  ///
  /// In ru, this message translates to:
  /// **'Палка вверх устремлена — всем стоять велит она.'**
  String get gameTrafficHintArmUp;

  /// No description provided for @gameTrafficHintForwardFront.
  ///
  /// In ru, this message translates to:
  /// **'Если палка смотрит в рот — делай правый поворот.'**
  String get gameTrafficHintForwardFront;

  /// No description provided for @gameTrafficHintForwardRight.
  ///
  /// In ru, this message translates to:
  /// **'Если палка смотрит вправо — ехать не имеешь права.'**
  String get gameTrafficHintForwardRight;

  /// No description provided for @gameTrafficHintForwardLeft.
  ///
  /// In ru, this message translates to:
  /// **'Если палка смотрит влево — поезжай как королева.'**
  String get gameTrafficHintForwardLeft;

  /// No description provided for @gameTrafficHintBack.
  ///
  /// In ru, this message translates to:
  /// **'Спина — стена.'**
  String get gameTrafficHintBack;

  /// No description provided for @gameTrafficHintWall.
  ///
  /// In ru, this message translates to:
  /// **'Грудь и спина — для водителя стена.'**
  String get gameTrafficHintWall;

  /// No description provided for @gameTrafficHintSide.
  ///
  /// In ru, this message translates to:
  /// **'Боком встал регулировщик — прямо и направо путь открыт.'**
  String get gameTrafficHintSide;

  /// No description provided for @gameTrafficHintTramLeft.
  ///
  /// In ru, this message translates to:
  /// **'Трамвай едет из рукава в рукав — только налево.'**
  String get gameTrafficHintTramLeft;

  /// No description provided for @gameTrafficHintTramStraight.
  ///
  /// In ru, this message translates to:
  /// **'Трамвай едет из рукава в рукав — только прямо.'**
  String get gameTrafficHintTramStraight;

  /// No description provided for @gameTrafficHintForbidden.
  ///
  /// In ru, this message translates to:
  /// **'Сигнал запрещает движение.'**
  String get gameTrafficHintForbidden;

  /// No description provided for @gameTrafficHintAllowed.
  ///
  /// In ru, this message translates to:
  /// **'Сигнал разрешает: {directions}.'**
  String gameTrafficHintAllowed(String directions);

  /// No description provided for @gameSignScenario1_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Знак предупреждает о переезде со шлагбаумом?'**
  String get gameSignScenario1_1_0Prompt;

  /// No description provided for @gameSignScenario1_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Впереди железнодорожный переезд со шлагбаумом.'**
  String get gameSignScenario1_1_0Explanation;

  /// No description provided for @gameSignScenario1_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно обгонять за 80 м до переезда?'**
  String get gameSignScenario1_1_1Prompt;

  /// No description provided for @gameSignScenario1_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Обгон запрещён на переезде и за 100 м до него (п. 11.4).'**
  String get gameSignScenario1_1_1Explanation;

  /// No description provided for @gameSignScenario1_1_2Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно оставить машину в 30 м от переезда?'**
  String get gameSignScenario1_1_2Prompt;

  /// No description provided for @gameSignScenario1_1_2Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Стоянка запрещена ближе 50 м от переезда (п. 12.5).'**
  String get gameSignScenario1_1_2Explanation;

  /// No description provided for @gameSignScenario1_2_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Впереди переезд без шлагбаума?'**
  String get gameSignScenario1_2_0Prompt;

  /// No description provided for @gameSignScenario1_2_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Знак предупреждает о переезде без шлагбаума.'**
  String get gameSignScenario1_2_0Explanation;

  /// No description provided for @gameSignScenario1_2_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно развернуться на переезде?'**
  String get gameSignScenario1_2_1Prompt;

  /// No description provided for @gameSignScenario1_2_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. На переезде запрещены разворот и движение задним ходом (пп. 8.11–8.12).'**
  String get gameSignScenario1_2_1Explanation;

  /// No description provided for @gameSignScenario1_3_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'На переезде один железнодорожный путь?'**
  String get gameSignScenario1_3_1_0Prompt;

  /// No description provided for @gameSignScenario1_3_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Этот знак обозначает переезд с одним путём, без шлагбаума.'**
  String get gameSignScenario1_3_1_0Explanation;

  /// No description provided for @gameSignScenario1_3_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак ставят за 150–300 м до переезда?'**
  String get gameSignScenario1_3_1_1Prompt;

  /// No description provided for @gameSignScenario1_3_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Знак 1.3.1 ставят непосредственно перед переездом.'**
  String get gameSignScenario1_3_1_1Explanation;

  /// No description provided for @gameSignScenario1_5_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Трамвай пересекает дорогу вне перекрёстка, не из депо. Нужно уступить?'**
  String get gameSignScenario1_5_0Prompt;

  /// No description provided for @gameSignScenario1_5_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Вне перекрёстка трамвай имеет преимущество, кроме выезда из депо (п. 18.1).'**
  String get gameSignScenario1_5_0Explanation;

  /// No description provided for @gameSignScenario1_5_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Трамвай выезжает из депо. Он должен уступить автомобилям?'**
  String get gameSignScenario1_5_1Prompt;

  /// No description provided for @gameSignScenario1_5_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. При выезде из депо трамвай уступает другим транспортным средствам (п. 18.1).'**
  String get gameSignScenario1_5_1Explanation;

  /// No description provided for @gameSignScenario1_6_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Без светофора на равнозначном перекрёстке нужно уступить автомобилю справа?'**
  String get gameSignScenario1_6_0Prompt;

  /// No description provided for @gameSignScenario1_6_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. На нерегулируемом равнозначном перекрёстке уступают автомобилям справа (п. 13.11).'**
  String get gameSignScenario1_6_0Explanation;

  /// No description provided for @gameSignScenario1_6_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно обгонять на равнозначном перекрёстке без светофора?'**
  String get gameSignScenario1_6_1Prompt;

  /// No description provided for @gameSignScenario1_6_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. На нерегулируемом перекрёстке обгон разрешён только при движении по главной дороге (п. 11.4).'**
  String get gameSignScenario1_6_1Explanation;

  /// No description provided for @gameSignScenario1_7_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Впереди перекрёсток с круговым движением?'**
  String get gameSignScenario1_7_0Prompt;

  /// No description provided for @gameSignScenario1_7_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Знак предупреждает о приближении к круговому перекрёстку.'**
  String get gameSignScenario1_7_0Explanation;

  /// No description provided for @gameSignScenario1_7_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Круговое движение начинается прямо у этого знака?'**
  String get gameSignScenario1_7_1Prompt;

  /// No description provided for @gameSignScenario1_7_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Это предупреждение. Направление движения на самом круге задаёт знак 4.3.'**
  String get gameSignScenario1_7_1Explanation;

  /// No description provided for @gameSignScenario1_11_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно развернуться, если дорогу видно только на 70 м?'**
  String get gameSignScenario1_11_1_0Prompt;

  /// No description provided for @gameSignScenario1_11_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Для разворота видимость должна быть не менее 100 м в каждом направлении (п. 8.11).'**
  String get gameSignScenario1_11_1_0Explanation;

  /// No description provided for @gameSignScenario1_11_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Перед опасным поворотом нужно выбрать безопасную скорость?'**
  String get gameSignScenario1_11_1_1Prompt;

  /// No description provided for @gameSignScenario1_11_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Скорость выбирают с учётом поворота и видимости дороги (п. 10.1).'**
  String get gameSignScenario1_11_1_1Explanation;

  /// No description provided for @gameSignScenario1_23_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Здесь на дорогу могут неожиданно выйти дети?'**
  String get gameSignScenario1_23_0Prompt;

  /// No description provided for @gameSignScenario1_23_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Знак предупреждает об участке, где на дороге могут появиться дети.'**
  String get gameSignScenario1_23_0Explanation;

  /// No description provided for @gameSignScenario1_23_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак разрешает детям переходить дорогу где угодно?'**
  String get gameSignScenario1_23_1Prompt;

  /// No description provided for @gameSignScenario1_23_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Знак предупреждает водителей, но не меняет правила перехода дороги.'**
  String get gameSignScenario1_23_1Explanation;

  /// No description provided for @gameSignScenario1_25_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Временный знак на жёлтом фоне важнее постоянного, если они противоречат?'**
  String get gameSignScenario1_25_0Prompt;

  /// No description provided for @gameSignScenario1_25_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. При противоречии временных и постоянных знаков выполняют требование временного.'**
  String get gameSignScenario1_25_0Explanation;

  /// No description provided for @gameSignScenario1_25_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Перед знаком дорожных работ обязательно остановиться?'**
  String get gameSignScenario1_25_1Prompt;

  /// No description provided for @gameSignScenario1_25_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Сам знак не требует остановки. Нужно учитывать дорожные работы и выбрать безопасную скорость.'**
  String get gameSignScenario1_25_1Explanation;

  /// No description provided for @gameSignScenario2_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Без светофора вы имеете преимущество перед машиной со второстепенной?'**
  String get gameSignScenario2_1_0Prompt;

  /// No description provided for @gameSignScenario2_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. На нерегулируемом перекрёстке главная дорога даёт преимущество перед второстепенной (п. 13.9).'**
  String get gameSignScenario2_1_0Explanation;

  /// No description provided for @gameSignScenario2_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно ехать на красный, если вы на главной дороге?'**
  String get gameSignScenario2_1_1Prompt;

  /// No description provided for @gameSignScenario2_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. На регулируемом перекрёстке нужно выполнять сигналы светофора (п. 6.15).'**
  String get gameSignScenario2_1_1Explanation;

  /// No description provided for @gameSignScenario2_1_2Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно оставить машину на проезжей части главной дороги вне населённого пункта?'**
  String get gameSignScenario2_1_2Prompt;

  /// No description provided for @gameSignScenario2_1_2Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. На таких дорогах стоянка на проезжей части вне населённого пункта запрещена (п. 12.5).'**
  String get gameSignScenario2_1_2Explanation;

  /// No description provided for @gameSignScenario2_2_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Знак обозначает конец главной дороги?'**
  String get gameSignScenario2_2_0Prompt;

  /// No description provided for @gameSignScenario2_2_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Преимущество, которое давал знак «Главная дорога», заканчивается.'**
  String get gameSignScenario2_2_0Explanation;

  /// No description provided for @gameSignScenario2_2_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак сам по себе требует остановиться?'**
  String get gameSignScenario2_2_1Prompt;

  /// No description provided for @gameSignScenario2_2_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Он отменяет статус главной дороги. Порядок проезда определяют другие знаки и правила.'**
  String get gameSignScenario2_2_1Explanation;

  /// No description provided for @gameSignScenario2_3_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Без светофора машина с пересекаемой дороги должна уступить вам?'**
  String get gameSignScenario2_3_1_0Prompt;

  /// No description provided for @gameSignScenario2_3_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Знак показывает пересечение главной дороги со второстепенной (п. 13.9).'**
  String get gameSignScenario2_3_1_0Explanation;

  /// No description provided for @gameSignScenario2_3_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Без светофора нужно уступить машине справа со второстепенной дороги?'**
  String get gameSignScenario2_3_1_1Prompt;

  /// No description provided for @gameSignScenario2_3_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Преимущество у вас: вы на главной дороге. Правило «помехи справа» здесь не применяется.'**
  String get gameSignScenario2_3_1_1Explanation;

  /// No description provided for @gameSignScenario2_4_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Без светофора нужно уступить машинам на пересекаемой дороге?'**
  String get gameSignScenario2_4_0Prompt;

  /// No description provided for @gameSignScenario2_4_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Знак требует уступить машинам на пересекаемой дороге. При табличке 8.13 — машинам на главной дороге.'**
  String get gameSignScenario2_4_0Explanation;

  /// No description provided for @gameSignScenario2_4_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Дорога свободна. Перед этим знаком всё равно нужно остановиться?'**
  String get gameSignScenario2_4_1Prompt;

  /// No description provided for @gameSignScenario2_4_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Обязательной остановки нет, если вы никому не мешаете.'**
  String get gameSignScenario2_4_1Explanation;

  /// No description provided for @gameSignScenario2_4_2Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Оба на второстепенной: вы прямо, встречный налево. Он должен уступить?'**
  String get gameSignScenario2_4_2Prompt;

  /// No description provided for @gameSignScenario2_4_2Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. При равном приоритете встречный автомобиль, поворачивающий налево, уступает едущему прямо (п. 13.12).'**
  String get gameSignScenario2_4_2Explanation;

  /// No description provided for @gameSignScenario2_5_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Перед STOP нужно остановиться, даже если дорога свободна?'**
  String get gameSignScenario2_5_0Prompt;

  /// No description provided for @gameSignScenario2_5_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Остановитесь перед стоп-линией, а если её нет — перед краем пересекаемой проезжей части. У переезда без стоп-линии — перед знаком.'**
  String get gameSignScenario2_5_0Explanation;

  /// No description provided for @gameSignScenario2_5_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно проехать STOP без остановки, если всё хорошо видно?'**
  String get gameSignScenario2_5_1Prompt;

  /// No description provided for @gameSignScenario2_5_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Знак требует полной остановки даже при свободной дороге.'**
  String get gameSignScenario2_5_1Explanation;

  /// No description provided for @gameSignScenario2_6_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Въезд помешает встречной машине. Нужно уступить?'**
  String get gameSignScenario2_6_0Prompt;

  /// No description provided for @gameSignScenario2_6_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Нельзя въезжать на узкий участок, если это затруднит встречное движение.'**
  String get gameSignScenario2_6_0Explanation;

  /// No description provided for @gameSignScenario2_6_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак даёт вам преимущество перед встречными?'**
  String get gameSignScenario2_6_1Prompt;

  /// No description provided for @gameSignScenario2_6_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Преимущество у встречного транспорта.'**
  String get gameSignScenario2_6_1Explanation;

  /// No description provided for @gameSignScenario2_7_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'На узком участке преимущество у вас?'**
  String get gameSignScenario2_7_0Prompt;

  /// No description provided for @gameSignScenario2_7_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Этот знак даёт преимущество перед встречными машинами.'**
  String get gameSignScenario2_7_0Explanation;

  /// No description provided for @gameSignScenario2_7_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак даёт преимущество встречной машине?'**
  String get gameSignScenario2_7_1Prompt;

  /// No description provided for @gameSignScenario2_7_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Преимущество у транспорта, движущегося в вашем направлении.'**
  String get gameSignScenario2_7_1Explanation;

  /// No description provided for @gameSignScenario3_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак запрещает въезд обычному такси?'**
  String get gameSignScenario3_1_0Prompt;

  /// No description provided for @gameSignScenario3_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Такси и каршеринг должны выполнять запрет. Исключение — маршрутный транспорт.'**
  String get gameSignScenario3_1_0Explanation;

  /// No description provided for @gameSignScenario3_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно въехать, только потому что вы живёте за знаком?'**
  String get gameSignScenario3_1_1Prompt;

  /// No description provided for @gameSignScenario3_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Для жителей исключения нет. Не путайте этот знак со знаком «Движение запрещено».'**
  String get gameSignScenario3_1_1Explanation;

  /// No description provided for @gameSignScenario3_1_2Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно въехать маршрутному автобусу на своём маршруте?'**
  String get gameSignScenario3_1_2Prompt;

  /// No description provided for @gameSignScenario3_1_2Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Запрет этого знака не действует на маршрутные транспортные средства.'**
  String get gameSignScenario3_1_2Explanation;

  /// No description provided for @gameSignScenario3_2_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно проехать к своему дому в зоне этого знака?'**
  String get gameSignScenario3_2_0Prompt;

  /// No description provided for @gameSignScenario3_2_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Жителям разрешён проезд к дому. Въезжать и выезжать нужно на ближайшем к нему перекрёстке.'**
  String get gameSignScenario3_2_0Explanation;

  /// No description provided for @gameSignScenario3_2_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно проехать эту зону насквозь на обычном автомобиле?'**
  String get gameSignScenario3_2_1Prompt;

  /// No description provided for @gameSignScenario3_2_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Знак запрещает движение. Проезд жителей и обслуживающих машин — исключения для доступа к месту назначения.'**
  String get gameSignScenario3_2_1Explanation;

  /// No description provided for @gameSignScenario3_2_2Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Знак запрещает проезд водителю с инвалидностью I группы и знаком «Инвалид»?'**
  String get gameSignScenario3_2_2Prompt;

  /// No description provided for @gameSignScenario3_2_2Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Знак не действует на машины водителей с инвалидностью I–II групп или перевозящие их и детей-инвалидов, со знаком «Инвалид».'**
  String get gameSignScenario3_2_2Explanation;

  /// No description provided for @gameSignScenario3_4_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак запрещает движение легковых автомобилей?'**
  String get gameSignScenario3_4_0Prompt;

  /// No description provided for @gameSignScenario3_4_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Он ограничивает движение грузовиков, тракторов и самоходных машин.'**
  String get gameSignScenario3_4_0Explanation;

  /// No description provided for @gameSignScenario3_4_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно обычному грузовику с разрешённой массой 5 т проехать под этот знак?'**
  String get gameSignScenario3_4_1Prompt;

  /// No description provided for @gameSignScenario3_4_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. На показанном знаке указан порог 8 т. Разрешённая максимальная масса 5 т его не превышает.'**
  String get gameSignScenario3_4_1Explanation;

  /// No description provided for @gameSignScenario3_18_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак запрещает поворот налево?'**
  String get gameSignScenario3_18_1_0Prompt;

  /// No description provided for @gameSignScenario3_18_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Он запрещает только поворот направо на ближайшем пересечении проезжих частей.'**
  String get gameSignScenario3_18_1_0Explanation;

  /// No description provided for @gameSignScenario3_18_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно повернуть направо на ближайшем пересечении?'**
  String get gameSignScenario3_18_1_1Prompt;

  /// No description provided for @gameSignScenario3_18_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Поворот направо на ближайшем пересечении запрещён.'**
  String get gameSignScenario3_18_1_1Explanation;

  /// No description provided for @gameSignScenario3_18_2_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак запрещает разворот?'**
  String get gameSignScenario3_18_2_0Prompt;

  /// No description provided for @gameSignScenario3_18_2_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Он запрещает поворот налево, но сам по себе не запрещает разворот.'**
  String get gameSignScenario3_18_2_0Explanation;

  /// No description provided for @gameSignScenario3_18_2_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно повернуть налево на ближайшем пересечении?'**
  String get gameSignScenario3_18_2_1Prompt;

  /// No description provided for @gameSignScenario3_18_2_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Поворот налево на ближайшем пересечении запрещён.'**
  String get gameSignScenario3_18_2_1Explanation;

  /// No description provided for @gameSignScenario3_19_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак запрещает поворот налево?'**
  String get gameSignScenario3_19_0Prompt;

  /// No description provided for @gameSignScenario3_19_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Он запрещает только разворот.'**
  String get gameSignScenario3_19_0Explanation;

  /// No description provided for @gameSignScenario3_19_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно развернуться в месте действия этого знака?'**
  String get gameSignScenario3_19_1Prompt;

  /// No description provided for @gameSignScenario3_19_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Разворот запрещён.'**
  String get gameSignScenario3_19_1Explanation;

  /// No description provided for @gameSignScenario3_20_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак разрешает обгон тихоходной машины с соответствующим знаком?'**
  String get gameSignScenario3_20_0Prompt;

  /// No description provided for @gameSignScenario3_20_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Тихоходные машины — исключение из запрета знака 3.20. Другие запреты обгона и разметку тоже нужно учитывать.'**
  String get gameSignScenario3_20_0Explanation;

  /// No description provided for @gameSignScenario3_20_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно обогнать обычную легковую машину, если она едет всего 25 км/ч?'**
  String get gameSignScenario3_20_1Prompt;

  /// No description provided for @gameSignScenario3_20_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Низкая скорость не делает легковой автомобиль тихоходным транспортным средством.'**
  String get gameSignScenario3_20_1Explanation;

  /// No description provided for @gameSignScenario3_20_2Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак разрешает обгон мотоцикла без коляски?'**
  String get gameSignScenario3_20_2Prompt;

  /// No description provided for @gameSignScenario3_20_2Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Двухколёсные мотоциклы без бокового прицепа — исключение из запрета этого знака.'**
  String get gameSignScenario3_20_2Explanation;

  /// No description provided for @gameSignScenario3_24_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Число на знаке — максимально разрешённая скорость?'**
  String get gameSignScenario3_24_0Prompt;

  /// No description provided for @gameSignScenario3_24_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Быстрее указанного ехать нельзя. При плохой видимости безопасная скорость может быть ниже.'**
  String get gameSignScenario3_24_0Explanation;

  /// No description provided for @gameSignScenario3_24_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак требует ехать не медленнее указанного числа?'**
  String get gameSignScenario3_24_1Prompt;

  /// No description provided for @gameSignScenario3_24_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Это ограничение максимальной скорости, а не минимальной.'**
  String get gameSignScenario3_24_1Explanation;

  /// No description provided for @gameSignScenario3_27_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно остановить обычную машину на минуту, чтобы высадить пассажира?'**
  String get gameSignScenario3_27_0Prompt;

  /// No description provided for @gameSignScenario3_27_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Знак запрещает остановку и стоянку. Высадка пассажира — тоже остановка.'**
  String get gameSignScenario3_27_0Explanation;

  /// No description provided for @gameSignScenario3_27_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Знак «Инвалид» сам по себе разрешает остановку здесь?'**
  String get gameSignScenario3_27_1Prompt;

  /// No description provided for @gameSignScenario3_27_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Льгота сама по себе не отменяет знак «Остановка запрещена». Исключение может обозначаться табличкой 8.18.'**
  String get gameSignScenario3_27_1Explanation;

  /// No description provided for @gameSignScenario3_27_2Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно оставить обычную машину под этим знаком?'**
  String get gameSignScenario3_27_2Prompt;

  /// No description provided for @gameSignScenario3_27_2Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Знак запрещает и остановку, и стоянку.'**
  String get gameSignScenario3_27_2Explanation;

  /// No description provided for @gameSignScenario3_28_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно остановиться, чтобы высадить пассажира?'**
  String get gameSignScenario3_28_0Prompt;

  /// No description provided for @gameSignScenario3_28_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Знак запрещает стоянку, но допускает остановку. Время, необходимое для посадки, высадки или погрузки, может превышать 5 минут.'**
  String get gameSignScenario3_28_0Explanation;

  /// No description provided for @gameSignScenario3_28_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно оставить обычную машину на 20 минут, без посадки и погрузки?'**
  String get gameSignScenario3_28_1Prompt;

  /// No description provided for @gameSignScenario3_28_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Это стоянка: остановка более 5 минут, не связанная с посадкой, высадкой или погрузкой (п. 1.2).'**
  String get gameSignScenario3_28_1Explanation;

  /// No description provided for @gameSignScenario3_28_2Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот запрет действует на машину со знаком «Инвалид», имеющую право на льготу?'**
  String get gameSignScenario3_28_2Prompt;

  /// No description provided for @gameSignScenario3_28_2Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. При наличии права на бесплатную парковку и знака «Инвалид» предусмотрено исключение, включая перевозку таких инвалидов и детей-инвалидов.'**
  String get gameSignScenario3_28_2Explanation;

  /// No description provided for @gameSignScenario3_29_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Знаки запрета по чётным и нечётным дням стоят с двух сторон. Можно парковаться с 21 до 24 часов?'**
  String get gameSignScenario3_29_0Prompt;

  /// No description provided for @gameSignScenario3_29_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. При таком сочетании знаков с 21:00 до 24:00 — время перестановки, когда стоянка разрешена с обеих сторон.'**
  String get gameSignScenario3_29_0Explanation;

  /// No description provided for @gameSignScenario3_29_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак запрещает остановку на 3 минуты для посадки пассажира?'**
  String get gameSignScenario3_29_1Prompt;

  /// No description provided for @gameSignScenario3_29_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Он запрещает только стоянку по нечётным числам. Остановка разрешена.'**
  String get gameSignScenario3_29_1Explanation;

  /// No description provided for @gameSignScenario3_31_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак отменяет ограничения обгона и скорости?'**
  String get gameSignScenario3_31_0Prompt;

  /// No description provided for @gameSignScenario3_31_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Он завершает действие знаков 3.16, 3.20, 3.22, 3.24 и 3.26–3.30.'**
  String get gameSignScenario3_31_0Explanation;

  /// No description provided for @gameSignScenario3_31_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак отменяет сигналы светофора и разметку?'**
  String get gameSignScenario3_31_1Prompt;

  /// No description provided for @gameSignScenario3_31_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Светофоры и разметка продолжают действовать.'**
  String get gameSignScenario3_31_1Explanation;

  /// No description provided for @gameSignScenario4_1_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Знак стоит в начале участка. Можно повернуть направо во двор?'**
  String get gameSignScenario4_1_1_0Prompt;

  /// No description provided for @gameSignScenario4_1_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. В начале участка знак действует до ближайшего перекрёстка, но разрешает поворот направо на прилегающую территорию.'**
  String get gameSignScenario4_1_1_0Explanation;

  /// No description provided for @gameSignScenario4_1_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Знак стоит перед перекрёстком. Можно повернуть налево?'**
  String get gameSignScenario4_1_1_1Prompt;

  /// No description provided for @gameSignScenario4_1_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. На ближайшем пересечении проезжих частей разрешено только прямо.'**
  String get gameSignScenario4_1_1_1Explanation;

  /// No description provided for @gameSignScenario4_1_2_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'На ближайшем пересечении нужно повернуть направо?'**
  String get gameSignScenario4_1_2_0Prompt;

  /// No description provided for @gameSignScenario4_1_2_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Для обычного автомобиля знак разрешает только поворот направо.'**
  String get gameSignScenario4_1_2_0Explanation;

  /// No description provided for @gameSignScenario4_1_2_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно ехать прямо на ближайшем пересечении?'**
  String get gameSignScenario4_1_2_1Prompt;

  /// No description provided for @gameSignScenario4_1_2_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Знак разрешает только направо.'**
  String get gameSignScenario4_1_2_1Explanation;

  /// No description provided for @gameSignScenario4_1_3_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак разрешает разворот?'**
  String get gameSignScenario4_1_3_0Prompt;

  /// No description provided for @gameSignScenario4_1_3_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Знак, разрешающий поворот налево, разрешает и разворот.'**
  String get gameSignScenario4_1_3_0Explanation;

  /// No description provided for @gameSignScenario4_1_3_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно ехать прямо на ближайшем пересечении?'**
  String get gameSignScenario4_1_3_1Prompt;

  /// No description provided for @gameSignScenario4_1_3_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Знак разрешает налево и разворот.'**
  String get gameSignScenario4_1_3_1Explanation;

  /// No description provided for @gameSignScenario4_1_4_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно ехать прямо или направо?'**
  String get gameSignScenario4_1_4_0Prompt;

  /// No description provided for @gameSignScenario4_1_4_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Знак разрешает оба этих направления.'**
  String get gameSignScenario4_1_4_0Explanation;

  /// No description provided for @gameSignScenario4_1_4_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно развернуться на ближайшем пересечении?'**
  String get gameSignScenario4_1_4_1Prompt;

  /// No description provided for @gameSignScenario4_1_4_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Разрешены только прямо и направо.'**
  String get gameSignScenario4_1_4_1Explanation;

  /// No description provided for @gameSignScenario4_1_5_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно развернуться из крайней левой полосы?'**
  String get gameSignScenario4_1_5_0Prompt;

  /// No description provided for @gameSignScenario4_1_5_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Разрешённый поворот налево допускает и разворот.'**
  String get gameSignScenario4_1_5_0Explanation;

  /// No description provided for @gameSignScenario4_1_5_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно повернуть направо на ближайшем пересечении?'**
  String get gameSignScenario4_1_5_1Prompt;

  /// No description provided for @gameSignScenario4_1_5_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Знак разрешает прямо, налево и разворот.'**
  String get gameSignScenario4_1_5_1Explanation;

  /// No description provided for @gameSignScenario4_2_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Препятствие нужно объехать справа?'**
  String get gameSignScenario4_2_1_0Prompt;

  /// No description provided for @gameSignScenario4_2_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Объезд разрешён только с указанной стрелкой стороны.'**
  String get gameSignScenario4_2_1_0Explanation;

  /// No description provided for @gameSignScenario4_2_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно объехать препятствие слева, если встречных нет?'**
  String get gameSignScenario4_2_1_1Prompt;

  /// No description provided for @gameSignScenario4_2_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Отсутствие встречных не отменяет предписанную сторону объезда.'**
  String get gameSignScenario4_2_1_1Explanation;

  /// No description provided for @gameSignScenario4_3_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'По кругу нужно ехать в направлении стрелок?'**
  String get gameSignScenario4_3_0Prompt;

  /// No description provided for @gameSignScenario4_3_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Знак задаёт направление кругового движения.'**
  String get gameSignScenario4_3_0Explanation;

  /// No description provided for @gameSignScenario4_3_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно ехать по кругу против стрелок?'**
  String get gameSignScenario4_3_1Prompt;

  /// No description provided for @gameSignScenario4_3_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. По кругу едут только в указанном стрелками направлении.'**
  String get gameSignScenario4_3_1Explanation;

  /// No description provided for @gameSignScenario4_6_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак задаёт минимальную скорость?'**
  String get gameSignScenario4_6_0Prompt;

  /// No description provided for @gameSignScenario4_6_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Можно ехать с указанной или большей скоростью, соблюдая максимальный предел и безопасность.'**
  String get gameSignScenario4_6_0Explanation;

  /// No description provided for @gameSignScenario4_6_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак задаёт максимальную скорость?'**
  String get gameSignScenario4_6_1Prompt;

  /// No description provided for @gameSignScenario4_6_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Это минимальная скорость. Максимальную ограничивает знак 3.24.'**
  String get gameSignScenario4_6_1Explanation;

  /// No description provided for @gameSignScenario5_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Легковое авто без прицепа: общий предел на автомагистрали 110 км/ч?'**
  String get gameSignScenario5_1_0Prompt;

  /// No description provided for @gameSignScenario5_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Общий предел для легкового автомобиля без прицепа — 110 км/ч. Знаки могут устанавливать другой предел (п. 10.3).'**
  String get gameSignScenario5_1_0Explanation;

  /// No description provided for @gameSignScenario5_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно сдать назад на автомагистрали?'**
  String get gameSignScenario5_1_1Prompt;

  /// No description provided for @gameSignScenario5_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. На автомагистрали движение задним ходом запрещено (п. 16.1).'**
  String get gameSignScenario5_1_1Explanation;

  /// No description provided for @gameSignScenario5_1_2Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Мопеду можно на автомагистраль?'**
  String get gameSignScenario5_1_2Prompt;

  /// No description provided for @gameSignScenario5_1_2Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Движение мопедов по автомагистралям запрещено (п. 16.1).'**
  String get gameSignScenario5_1_2Explanation;

  /// No description provided for @gameSignScenario5_3_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'На этой дороге запрещено движение задним ходом?'**
  String get gameSignScenario5_3_0Prompt;

  /// No description provided for @gameSignScenario5_3_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. На дороге для автомобилей действуют запреты раздела 16, как на автомагистрали (п. 16.3).'**
  String get gameSignScenario5_3_0Explanation;

  /// No description provided for @gameSignScenario5_3_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно остановиться на обочине просто для отдыха?'**
  String get gameSignScenario5_3_1Prompt;

  /// No description provided for @gameSignScenario5_3_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Преднамеренная остановка допускается на специальных площадках. Вынужденная остановка — отдельный случай.'**
  String get gameSignScenario5_3_1Explanation;

  /// No description provided for @gameSignScenario5_5_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно сдать назад на односторонней дороге, если это безопасно и место разрешает?'**
  String get gameSignScenario5_5_0Prompt;

  /// No description provided for @gameSignScenario5_5_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Сам знак этого не запрещает. Нельзя сдавать назад на перекрёстках, переходах и в других местах из пп. 8.11–8.12.'**
  String get gameSignScenario5_5_0Explanation;

  /// No description provided for @gameSignScenario5_5_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно развернуться и ехать против одностороннего движения?'**
  String get gameSignScenario5_5_1Prompt;

  /// No description provided for @gameSignScenario5_5_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Это движение против установленного направления.'**
  String get gameSignScenario5_5_1Explanation;

  /// No description provided for @gameSignScenario5_5_2Prompt.
  ///
  /// In ru, this message translates to:
  /// **'В населённом пункте можно парковать легковое авто слева на односторонней дороге?'**
  String get gameSignScenario5_5_2Prompt;

  /// No description provided for @gameSignScenario5_5_2Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Для легкового автомобиля это разрешено, если нет других запретов (п. 12.1).'**
  String get gameSignScenario5_5_2Explanation;

  /// No description provided for @gameSignScenario5_14_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Такси и школьному автобусу можно ехать по этой полосе?'**
  String get gameSignScenario5_14_1_0Prompt;

  /// No description provided for @gameSignScenario5_14_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Пункт 18.2 допускает легковые такси и школьные автобусы. Велосипедистам можно лишь по такой полосе справа.'**
  String get gameSignScenario5_14_1_0Explanation;

  /// No description provided for @gameSignScenario5_14_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно обычной легковушке ехать по автобусной полосе вдоль дороги?'**
  String get gameSignScenario5_14_1_1Prompt;

  /// No description provided for @gameSignScenario5_14_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Обычным автомобилям движение по полосе запрещено. Перестроение для поворота, въезд и высадка при прерывистой разметке — отдельные исключения.'**
  String get gameSignScenario5_14_1_1Explanation;

  /// No description provided for @gameSignScenario5_15_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Стрелка налево из крайней левой полосы разрешает и разворот?'**
  String get gameSignScenario5_15_1_0Prompt;

  /// No description provided for @gameSignScenario5_15_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Разворот разрешается из крайней левой полосы, если знак разрешает из неё поворот налево.'**
  String get gameSignScenario5_15_1_0Explanation;

  /// No description provided for @gameSignScenario5_19_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Без светофора нужно уступить пешеходу, который переходит вашу дорогу?'**
  String get gameSignScenario5_19_1_0Prompt;

  /// No description provided for @gameSignScenario5_19_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. На нерегулируемом переходе нужно уступить переходящим или вступившим на проезжую часть пешеходам (п. 14.1).'**
  String get gameSignScenario5_19_1_0Explanation;

  /// No description provided for @gameSignScenario5_19_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно сдать назад на пешеходном переходе?'**
  String get gameSignScenario5_19_1_1Prompt;

  /// No description provided for @gameSignScenario5_19_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. На переходе запрещены и движение задним ходом, и разворот (пп. 8.11–8.12).'**
  String get gameSignScenario5_19_1_1Explanation;

  /// No description provided for @gameSignScenario5_19_1_2Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно остановиться за 3 м перед переходом?'**
  String get gameSignScenario5_19_1_2Prompt;

  /// No description provided for @gameSignScenario5_19_1_2Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Остановка запрещена на переходе и ближе 5 м перед ним (п. 12.4).'**
  String get gameSignScenario5_19_1_2Explanation;

  /// No description provided for @gameSignScenario5_20_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Знак показывает начало искусственной неровности?'**
  String get gameSignScenario5_20_0Prompt;

  /// No description provided for @gameSignScenario5_20_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Его устанавливают на ближайшей границе искусственной неровности.'**
  String get gameSignScenario5_20_0Explanation;

  /// No description provided for @gameSignScenario5_20_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Перед искусственной неровностью обязательно остановиться?'**
  String get gameSignScenario5_20_1Prompt;

  /// No description provided for @gameSignScenario5_20_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Знак не требует остановки. Выберите безопасную скорость для проезда.'**
  String get gameSignScenario5_20_1Explanation;

  /// No description provided for @gameSignScenario5_21_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'В жилой зоне пешеходы имеют преимущество?'**
  String get gameSignScenario5_21_0Prompt;

  /// No description provided for @gameSignScenario5_21_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Пешеходы могут идти и по тротуару, и по проезжей части, но не должны необоснованно мешать машинам (п. 17.1).'**
  String get gameSignScenario5_21_0Explanation;

  /// No description provided for @gameSignScenario5_21_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно ехать по жилой зоне со скоростью 30 км/ч?'**
  String get gameSignScenario5_21_1Prompt;

  /// No description provided for @gameSignScenario5_21_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. В жилой зоне и во дворе предел — 20 км/ч (п. 10.2).'**
  String get gameSignScenario5_21_1Explanation;

  /// No description provided for @gameSignScenario5_21_2Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно проехать жилую зону насквозь, чтобы сократить путь?'**
  String get gameSignScenario5_21_2Prompt;

  /// No description provided for @gameSignScenario5_21_2Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Сквозное движение в жилой зоне запрещено (п. 17.2).'**
  String get gameSignScenario5_21_2Explanation;

  /// No description provided for @gameSignScenario5_23_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'После этого знака общий предел скорости — 60 км/ч?'**
  String get gameSignScenario5_23_1_0Prompt;

  /// No description provided for @gameSignScenario5_23_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Здесь начинаются правила для населённого пункта. Общий предел — 60 км/ч, если не установлен другой (п. 10.2).'**
  String get gameSignScenario5_23_1_0Explanation;

  /// No description provided for @gameSignScenario5_23_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно сразу после этого знака ехать 90 км/ч без других знаков?'**
  String get gameSignScenario5_23_1_1Prompt;

  /// No description provided for @gameSignScenario5_23_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Действует общий предел населённого пункта — 60 км/ч.'**
  String get gameSignScenario5_23_1_1Explanation;

  /// No description provided for @gameSignScenario5_25_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак сам по себе вводит предел 60 км/ч?'**
  String get gameSignScenario5_25_0Prompt;

  /// No description provided for @gameSignScenario5_25_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. На обозначенной дороге правила для населённого пункта не действуют. Скорость зависит от дороги, машины и других знаков.'**
  String get gameSignScenario5_25_0Explanation;

  /// No description provided for @gameSignScenario5_25_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Синий знак населённого пункта отменяет ранее установленный предел скорости?'**
  String get gameSignScenario5_25_1Prompt;

  /// No description provided for @gameSignScenario5_25_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Сам знак не отменяет ограничение скорости, установленное другим знаком.'**
  String get gameSignScenario5_25_1Explanation;

  /// No description provided for @gameSignScenario6_2_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Скорость на этом знаке — рекомендация?'**
  String get gameSignScenario6_2_0Prompt;

  /// No description provided for @gameSignScenario6_2_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Знак рекомендует скорость, но не отменяет обязательные ограничения и требование безопасности.'**
  String get gameSignScenario6_2_0Explanation;

  /// No description provided for @gameSignScenario6_2_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Нужно обязательно ехать ровно с указанной скоростью?'**
  String get gameSignScenario6_2_1Prompt;

  /// No description provided for @gameSignScenario6_2_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Это рекомендуемая, а не обязательная скорость.'**
  String get gameSignScenario6_2_1Explanation;

  /// No description provided for @gameSignScenario6_3_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак обозначает место для разворота?'**
  String get gameSignScenario6_3_1_0Prompt;

  /// No description provided for @gameSignScenario6_3_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Здесь предусмотрено место для разворота.'**
  String get gameSignScenario6_3_1_0Explanation;

  /// No description provided for @gameSignScenario6_3_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно здесь повернуть налево во двор?'**
  String get gameSignScenario6_3_1_1Prompt;

  /// No description provided for @gameSignScenario6_3_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Знак обозначает место для разворота и запрещает поворот налево.'**
  String get gameSignScenario6_3_1_1Explanation;

  /// No description provided for @gameSignScenario6_4_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак обозначает парковку?'**
  String get gameSignScenario6_4_0Prompt;

  /// No description provided for @gameSignScenario6_4_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Знак указывает парковку. Таблички могут уточнять, кому, когда и как разрешена стоянка.'**
  String get gameSignScenario6_4_0Explanation;

  /// No description provided for @gameSignScenario6_4_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Перед этим знаком нужно обязательно остановиться?'**
  String get gameSignScenario6_4_1Prompt;

  /// No description provided for @gameSignScenario6_4_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Он указывает место парковки, а не требует остановки.'**
  String get gameSignScenario6_4_1Explanation;

  /// No description provided for @gameSignScenario6_16_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Знак показывает, где остановиться на запрещающий сигнал?'**
  String get gameSignScenario6_16_0Prompt;

  /// No description provided for @gameSignScenario6_16_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Остановитесь перед знаком при запрещающем сигнале светофора или регулировщика (п. 6.13).'**
  String get gameSignScenario6_16_0Explanation;

  /// No description provided for @gameSignScenario6_16_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Светофор зелёный, регулировщика нет. Знак требует остановиться?'**
  String get gameSignScenario6_16_1Prompt;

  /// No description provided for @gameSignScenario6_16_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Сам знак «Стоп-линия» при разрешающем сигнале не требует остановки.'**
  String get gameSignScenario6_16_1Explanation;

  /// No description provided for @gameSignScenario7_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Знак указывает пункт первой медицинской помощи?'**
  String get gameSignScenario7_1_0Prompt;

  /// No description provided for @gameSignScenario7_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Он сообщает, где находится пункт первой медицинской помощи.'**
  String get gameSignScenario7_1_0Explanation;

  /// No description provided for @gameSignScenario7_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак сам по себе ограничивает скорость до 20 км/ч?'**
  String get gameSignScenario7_1_1Prompt;

  /// No description provided for @gameSignScenario7_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Знаки сервиса не вводят ограничений скорости.'**
  String get gameSignScenario7_1_1Explanation;

  /// No description provided for @gameSignScenario7_3_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Знак указывает автозаправку?'**
  String get gameSignScenario7_3_0Prompt;

  /// No description provided for @gameSignScenario7_3_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Знак обозначает автозаправочную станцию.'**
  String get gameSignScenario7_3_0Explanation;

  /// No description provided for @gameSignScenario7_3_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Этот знак даёт преимущество при выезде с заправки на дорогу?'**
  String get gameSignScenario7_3_1Prompt;

  /// No description provided for @gameSignScenario7_3_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. При выезде с прилегающей территории нужно уступить участникам движения на дороге (п. 8.3).'**
  String get gameSignScenario7_3_1Explanation;

  /// No description provided for @gameSignScenario8_1_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Табличка показывает расстояние до места, где начинается ограничение?'**
  String get gameSignScenario8_1_1_0Prompt;

  /// No description provided for @gameSignScenario8_1_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Табличка показывает одно расстояние: от знака до опасного участка, объекта или места начала ограничения.'**
  String get gameSignScenario8_1_1_0Explanation;

  /// No description provided for @gameSignScenario8_1_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Табличка показывает длину зоны действия знака?'**
  String get gameSignScenario8_1_1_1Prompt;

  /// No description provided for @gameSignScenario8_1_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Длину зоны действия показывает табличка 8.2.1.'**
  String get gameSignScenario8_1_1_1Explanation;

  /// No description provided for @gameSignScenario8_2_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Табличка показывает длину опасного участка или зоны действия?'**
  String get gameSignScenario8_2_1_0Prompt;

  /// No description provided for @gameSignScenario8_2_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Это протяжённость участка или зоны действия знака.'**
  String get gameSignScenario8_2_1_0Explanation;

  /// No description provided for @gameSignScenario8_2_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Знак начнёт действовать только через указанное расстояние?'**
  String get gameSignScenario8_2_1_1Prompt;

  /// No description provided for @gameSignScenario8_2_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Табличка показывает длину зоны, а не расстояние до её начала.'**
  String get gameSignScenario8_2_1_1Explanation;

  /// No description provided for @gameSignScenario8_2_3_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Стрелка вниз означает конец запрета остановки или стоянки?'**
  String get gameSignScenario8_2_3_0Prompt;

  /// No description provided for @gameSignScenario8_2_3_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Она указывает конец зоны действия знаков 3.27–3.30.'**
  String get gameSignScenario8_2_3_0Explanation;

  /// No description provided for @gameSignScenario8_2_3_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'После этой таблички прежний запрет стоянки продолжается?'**
  String get gameSignScenario8_2_3_1Prompt;

  /// No description provided for @gameSignScenario8_2_3_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Зона запрета заканчивается. Другие правила остановки и стоянки сохраняются.'**
  String get gameSignScenario8_2_3_1Explanation;

  /// No description provided for @gameSignScenario8_4_1_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Табличка относится к грузовикам с разрешённой массой более 3,5 т?'**
  String get gameSignScenario8_4_1_0Prompt;

  /// No description provided for @gameSignScenario8_4_1_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. В том числе к таким грузовикам с прицепом. Учитывают разрешённую максимальную, а не фактическую массу.'**
  String get gameSignScenario8_4_1_0Explanation;

  /// No description provided for @gameSignScenario8_4_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Знак с этой табличкой действует на легковое авто?'**
  String get gameSignScenario8_4_1_1Prompt;

  /// No description provided for @gameSignScenario8_4_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Табличка распространяет знак на грузовики с разрешённой максимальной массой более 3,5 т.'**
  String get gameSignScenario8_4_1_1Explanation;

  /// No description provided for @gameSignScenario8_4_3_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Табличка относится к легковым авто и грузовикам до 3,5 т включительно?'**
  String get gameSignScenario8_4_3_0Prompt;

  /// No description provided for @gameSignScenario8_4_3_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Учитывается разрешённая максимальная масса грузовика.'**
  String get gameSignScenario8_4_3_0Explanation;

  /// No description provided for @gameSignScenario8_4_3_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Знак с этой табличкой действует на автобус?'**
  String get gameSignScenario8_4_3_1Prompt;

  /// No description provided for @gameSignScenario8_4_3_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Эта табличка относится к легковым автомобилям и грузовикам до 3,5 т включительно.'**
  String get gameSignScenario8_4_3_1Explanation;

  /// No description provided for @gameSignScenario8_17_0Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Со знаком парковки табличка выделяет места для машин со знаком «Инвалид»?'**
  String get gameSignScenario8_17_0Prompt;

  /// No description provided for @gameSignScenario8_17_0Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Да. Места предназначены для машин, имеющих право на такую парковку, с опознавательным знаком «Инвалид», в том числе перевозящих детей-инвалидов.'**
  String get gameSignScenario8_17_0Explanation;

  /// No description provided for @gameSignScenario8_17_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Можно оставить здесь обычную машину без знака «Инвалид» на 10 минут?'**
  String get gameSignScenario8_17_1Prompt;

  /// No description provided for @gameSignScenario8_17_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Эти парковочные места предназначены для машин со знаком «Инвалид», имеющих право на льготу.'**
  String get gameSignScenario8_17_1Explanation;

  /// No description provided for @gameSignScenario5_15_1_1Prompt.
  ///
  /// In ru, this message translates to:
  /// **'Из средней полосы стрелка только прямо. Можно повернуть налево?'**
  String get gameSignScenario5_15_1_1Prompt;

  /// No description provided for @gameSignScenario5_15_1_1Explanation.
  ///
  /// In ru, this message translates to:
  /// **'Нет. Из этой полосы разрешено только прямо. Для поворота нужно заранее занять подходящую полосу.'**
  String get gameSignScenario5_15_1_1Explanation;

  /// No description provided for @gamesRoadSignsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Квиз'**
  String get gamesRoadSignsTitle;

  /// No description provided for @gamesViolatorTitle.
  ///
  /// In ru, this message translates to:
  /// **'Нарушитель'**
  String get gamesViolatorTitle;

  /// No description provided for @gamesParkingTitle.
  ///
  /// In ru, this message translates to:
  /// **'Парковка'**
  String get gamesParkingTitle;

  /// No description provided for @driveMode.
  ///
  /// In ru, this message translates to:
  /// **'Режим заезда'**
  String get driveMode;

  /// No description provided for @driveFree.
  ///
  /// In ru, this message translates to:
  /// **'Свободный заезд'**
  String get driveFree;

  /// No description provided for @driveExam.
  ///
  /// In ru, this message translates to:
  /// **'Экзамен'**
  String get driveExam;

  /// No description provided for @driveSprint.
  ///
  /// In ru, this message translates to:
  /// **'Vice City'**
  String get driveSprint;

  /// No description provided for @driveFreeHint.
  ///
  /// In ru, this message translates to:
  /// **'Набирайте очки, пока есть жизни'**
  String get driveFreeHint;

  /// No description provided for @driveExamHint.
  ///
  /// In ru, this message translates to:
  /// **'Ответьте на {count} вопросов ПДД'**
  String driveExamHint(int count);

  /// No description provided for @driveSprintHint.
  ///
  /// In ru, this message translates to:
  /// **'Спринт на {seconds} с без вопросов'**
  String driveSprintHint(int seconds);

  /// No description provided for @driveLocked.
  ///
  /// In ru, this message translates to:
  /// **'Ответьте верно {streak} раз подряд'**
  String driveLocked(int streak);

  /// No description provided for @driveStartExam.
  ///
  /// In ru, this message translates to:
  /// **'Начать экзамен'**
  String get driveStartExam;

  /// No description provided for @driveMissions.
  ///
  /// In ru, this message translates to:
  /// **'Задания'**
  String get driveMissions;

  /// No description provided for @driveNewMissions.
  ///
  /// In ru, this message translates to:
  /// **'Заменить выполненные'**
  String get driveNewMissions;

  /// No description provided for @driveVoice.
  ///
  /// In ru, this message translates to:
  /// **'Озвучка вопросов'**
  String get driveVoice;

  /// No description provided for @driveGestures.
  ///
  /// In ru, this message translates to:
  /// **'Управление свайпами'**
  String get driveGestures;

  /// No description provided for @driveChangeLane.
  ///
  /// In ru, this message translates to:
  /// **'Сменить полосу'**
  String get driveChangeLane;

  /// No description provided for @driveEnabled.
  ///
  /// In ru, this message translates to:
  /// **'Включено'**
  String get driveEnabled;

  /// No description provided for @driveDisabled.
  ///
  /// In ru, this message translates to:
  /// **'Выключено'**
  String get driveDisabled;

  /// No description provided for @driveDebug.
  ///
  /// In ru, this message translates to:
  /// **'Отладка'**
  String get driveDebug;

  /// No description provided for @driveCollectStars.
  ///
  /// In ru, this message translates to:
  /// **'Соберите звёзды'**
  String get driveCollectStars;

  /// No description provided for @driveCorrect.
  ///
  /// In ru, this message translates to:
  /// **'Дайте верные ответы'**
  String get driveCorrect;

  /// No description provided for @driveOvertake.
  ///
  /// In ru, this message translates to:
  /// **'Обгоны с малым интервалом'**
  String get driveOvertake;

  /// No description provided for @driveCameras.
  ///
  /// In ru, this message translates to:
  /// **'Соблюдайте скорость у камер'**
  String get driveCameras;

  /// No description provided for @driveYield.
  ///
  /// In ru, this message translates to:
  /// **'Уступите спецтранспорту'**
  String get driveYield;

  /// No description provided for @driveYieldOk.
  ///
  /// In ru, this message translates to:
  /// **'Спецтранспорт пропущен'**
  String get driveYieldOk;

  /// No description provided for @driveGreen.
  ///
  /// In ru, this message translates to:
  /// **'Проедьте на зелёный'**
  String get driveGreen;

  /// No description provided for @driveUseTurbo.
  ///
  /// In ru, this message translates to:
  /// **'Включите турбо'**
  String get driveUseTurbo;

  /// No description provided for @driveTravel.
  ///
  /// In ru, this message translates to:
  /// **'Общая дистанция, м'**
  String get driveTravel;

  /// No description provided for @driveFork.
  ///
  /// In ru, this message translates to:
  /// **'Выберите путь на развилках'**
  String get driveFork;

  /// No description provided for @driveBus.
  ///
  /// In ru, this message translates to:
  /// **'Оставьте полосу А свободной'**
  String get driveBus;

  /// No description provided for @driveRankNovice.
  ///
  /// In ru, this message translates to:
  /// **'Новичок'**
  String get driveRankNovice;

  /// No description provided for @driveRankCadet.
  ///
  /// In ru, this message translates to:
  /// **'Курсант'**
  String get driveRankCadet;

  /// No description provided for @driveRankDriver.
  ///
  /// In ru, this message translates to:
  /// **'Водитель'**
  String get driveRankDriver;

  /// No description provided for @driveRankExperienced.
  ///
  /// In ru, this message translates to:
  /// **'Опытный'**
  String get driveRankExperienced;

  /// No description provided for @driveRankPro.
  ///
  /// In ru, this message translates to:
  /// **'Профи'**
  String get driveRankPro;

  /// No description provided for @driveRankInstructor.
  ///
  /// In ru, this message translates to:
  /// **'Инструктор'**
  String get driveRankInstructor;

  /// No description provided for @driveRankExpert.
  ///
  /// In ru, this message translates to:
  /// **'Эксперт ПДД'**
  String get driveRankExpert;

  /// No description provided for @driveRankMaster.
  ///
  /// In ru, this message translates to:
  /// **'Мастер ПДД'**
  String get driveRankMaster;

  /// No description provided for @driveStart.
  ///
  /// In ru, this message translates to:
  /// **'Старт'**
  String get driveStart;

  /// No description provided for @drivePace.
  ///
  /// In ru, this message translates to:
  /// **'Темп'**
  String get drivePace;

  /// No description provided for @driveBoost.
  ///
  /// In ru, this message translates to:
  /// **'Форсаж'**
  String get driveBoost;

  /// No description provided for @drivePro.
  ///
  /// In ru, this message translates to:
  /// **'Профи'**
  String get drivePro;

  /// No description provided for @driveLegend.
  ///
  /// In ru, this message translates to:
  /// **'Легенда'**
  String get driveLegend;

  /// No description provided for @driveExpress.
  ///
  /// In ru, this message translates to:
  /// **'Экспресс'**
  String get driveExpress;

  /// No description provided for @driveStarLane.
  ///
  /// In ru, this message translates to:
  /// **'Звёзды ×2'**
  String get driveStarLane;

  /// No description provided for @driveDetour.
  ///
  /// In ru, this message translates to:
  /// **'Объезд'**
  String get driveDetour;

  /// No description provided for @driveSlalom.
  ///
  /// In ru, this message translates to:
  /// **'Слалом'**
  String get driveSlalom;

  /// No description provided for @driveChase.
  ///
  /// In ru, this message translates to:
  /// **'Погоня'**
  String get driveChase;

  /// No description provided for @driveFestival.
  ///
  /// In ru, this message translates to:
  /// **'Фестиваль'**
  String get driveFestival;

  /// No description provided for @driveGarageTitle.
  ///
  /// In ru, this message translates to:
  /// **'Гараж'**
  String get driveGarageTitle;

  /// No description provided for @driveGarageCars.
  ///
  /// In ru, this message translates to:
  /// **'Машины'**
  String get driveGarageCars;

  /// No description provided for @driveGaragePaint.
  ///
  /// In ru, this message translates to:
  /// **'Цвета'**
  String get driveGaragePaint;

  /// No description provided for @driveGarageTuning.
  ///
  /// In ru, this message translates to:
  /// **'Тюнинг'**
  String get driveGarageTuning;

  /// No description provided for @driveGarageBack.
  ///
  /// In ru, this message translates to:
  /// **'Назад'**
  String get driveGarageBack;

  /// No description provided for @driveGaragePrev.
  ///
  /// In ru, this message translates to:
  /// **'Предыдущая машина'**
  String get driveGaragePrev;

  /// No description provided for @driveGarageNext.
  ///
  /// In ru, this message translates to:
  /// **'Следующая машина'**
  String get driveGarageNext;

  /// No description provided for @driveGarageRotate.
  ///
  /// In ru, this message translates to:
  /// **'Повернуть машину'**
  String get driveGarageRotate;

  /// No description provided for @driveGarageChoose.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать'**
  String get driveGarageChoose;

  /// No description provided for @driveGarageApply.
  ///
  /// In ru, this message translates to:
  /// **'Применить'**
  String get driveGarageApply;

  /// No description provided for @driveGarageBuy.
  ///
  /// In ru, this message translates to:
  /// **'Купить за'**
  String get driveGarageBuy;

  /// No description provided for @driveGarageDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get driveGarageDone;

  /// No description provided for @driveGarageAll.
  ///
  /// In ru, this message translates to:
  /// **'Для всех машин'**
  String get driveGarageAll;

  /// No description provided for @driveGarageMax.
  ///
  /// In ru, this message translates to:
  /// **'Макс.'**
  String get driveGarageMax;

  /// No description provided for @driveGarageSpeed.
  ///
  /// In ru, this message translates to:
  /// **'Скорость'**
  String get driveGarageSpeed;

  /// No description provided for @driveGarageControl.
  ///
  /// In ru, this message translates to:
  /// **'Управление'**
  String get driveGarageControl;

  /// No description provided for @driveGarageBonus.
  ///
  /// In ru, this message translates to:
  /// **'Бонусы'**
  String get driveGarageBonus;

  /// No description provided for @driveGarageEngine.
  ///
  /// In ru, this message translates to:
  /// **'Двигатель'**
  String get driveGarageEngine;

  /// No description provided for @driveGarageSuspension.
  ///
  /// In ru, this message translates to:
  /// **'Подвеска'**
  String get driveGarageSuspension;

  /// No description provided for @driveGarageEngineInfo.
  ///
  /// In ru, this message translates to:
  /// **'Скорость +2,5%, время турбо +10%'**
  String get driveGarageEngineInfo;

  /// No description provided for @driveGarageSuspensionInfo.
  ///
  /// In ru, this message translates to:
  /// **'Управление +7%, занос короче на 10%'**
  String get driveGarageSuspensionInfo;

  /// No description provided for @driveGarageBonusInfo.
  ///
  /// In ru, this message translates to:
  /// **'Звёзды +6%, время бонусов +12%'**
  String get driveGarageBonusInfo;

  /// No description provided for @driveGarageRankRequired.
  ///
  /// In ru, this message translates to:
  /// **'Нужно звание: {rank}'**
  String driveGarageRankRequired(String rank);

  /// No description provided for @driveGarageMini.
  ///
  /// In ru, this message translates to:
  /// **'Мини'**
  String get driveGarageMini;

  /// No description provided for @driveGarageHatch.
  ///
  /// In ru, this message translates to:
  /// **'Хэтчбек'**
  String get driveGarageHatch;

  /// No description provided for @driveGarageSedan.
  ///
  /// In ru, this message translates to:
  /// **'Седан'**
  String get driveGarageSedan;

  /// No description provided for @driveGarageCoupe.
  ///
  /// In ru, this message translates to:
  /// **'Купе'**
  String get driveGarageCoupe;

  /// No description provided for @driveGarageWagon.
  ///
  /// In ru, this message translates to:
  /// **'Универсал'**
  String get driveGarageWagon;

  /// No description provided for @driveGarageSuv.
  ///
  /// In ru, this message translates to:
  /// **'Кроссовер'**
  String get driveGarageSuv;

  /// No description provided for @driveGaragePickup.
  ///
  /// In ru, this message translates to:
  /// **'Пикап'**
  String get driveGaragePickup;

  /// No description provided for @driveGarageCyber.
  ///
  /// In ru, this message translates to:
  /// **'Киберкар'**
  String get driveGarageCyber;

  /// No description provided for @driveGarageMiniPerk.
  ///
  /// In ru, this message translates to:
  /// **'Турбо заряжается на 15% быстрее'**
  String get driveGarageMiniPerk;

  /// No description provided for @driveGarageHatchPerk.
  ///
  /// In ru, this message translates to:
  /// **'На 20% больше звёзд на трассе'**
  String get driveGarageHatchPerk;

  /// No description provided for @driveGarageSedanPerk.
  ///
  /// In ru, this message translates to:
  /// **'На 35% больше звёзд за верные ответы'**
  String get driveGarageSedanPerk;

  /// No description provided for @driveGarageCoupePerk.
  ///
  /// In ru, this message translates to:
  /// **'Турбо заряжается на 35% быстрее'**
  String get driveGarageCoupePerk;

  /// No description provided for @driveGarageWagonPerk.
  ///
  /// In ru, this message translates to:
  /// **'Защитный щит на старте'**
  String get driveGarageWagonPerk;

  /// No description provided for @driveGarageSuvPerk.
  ///
  /// In ru, this message translates to:
  /// **'Четыре жизни вместо трёх'**
  String get driveGarageSuvPerk;

  /// No description provided for @driveGaragePickupPerk.
  ///
  /// In ru, this message translates to:
  /// **'Турбо и бонусы действуют на 40% дольше'**
  String get driveGaragePickupPerk;

  /// No description provided for @driveGarageCyberPerk.
  ///
  /// In ru, this message translates to:
  /// **'Магнит на 7 м и на 25% больше звёзд на трассе'**
  String get driveGarageCyberPerk;

  /// No description provided for @driveGaragePddBlue.
  ///
  /// In ru, this message translates to:
  /// **'Синий'**
  String get driveGaragePddBlue;

  /// No description provided for @driveGarageRacingRed.
  ///
  /// In ru, this message translates to:
  /// **'Красный'**
  String get driveGarageRacingRed;

  /// No description provided for @driveGarageNeonLime.
  ///
  /// In ru, this message translates to:
  /// **'Лайм'**
  String get driveGarageNeonLime;

  /// No description provided for @driveGarageEmerald.
  ///
  /// In ru, this message translates to:
  /// **'Изумрудный'**
  String get driveGarageEmerald;

  /// No description provided for @driveGarageCyberGold.
  ///
  /// In ru, this message translates to:
  /// **'Золотой'**
  String get driveGarageCyberGold;

  /// No description provided for @driveGarageHotPink.
  ///
  /// In ru, this message translates to:
  /// **'Розовый'**
  String get driveGarageHotPink;

  /// No description provided for @driveGarageStealthBlack.
  ///
  /// In ru, this message translates to:
  /// **'Чёрный'**
  String get driveGarageStealthBlack;

  /// No description provided for @driveGarageLeopard.
  ///
  /// In ru, this message translates to:
  /// **'Леопард'**
  String get driveGarageLeopard;

  /// No description provided for @drivePlayBrake.
  ///
  /// In ru, this message translates to:
  /// **'Тормоз'**
  String get drivePlayBrake;

  /// No description provided for @drivePlayTurbo.
  ///
  /// In ru, this message translates to:
  /// **'Турбо'**
  String get drivePlayTurbo;

  /// No description provided for @drivePlayLane.
  ///
  /// In ru, this message translates to:
  /// **'Выберите полосу'**
  String get drivePlayLane;

  /// No description provided for @drivePlayBlocked.
  ///
  /// In ru, this message translates to:
  /// **'Смените полосу'**
  String get drivePlayBlocked;

  /// No description provided for @drivePlayMissionDone.
  ///
  /// In ru, this message translates to:
  /// **'Задание выполнено'**
  String get drivePlayMissionDone;

  /// No description provided for @driveStars.
  ///
  /// In ru, this message translates to:
  /// **'Звёзды'**
  String get driveStars;

  /// No description provided for @driveResultRewards.
  ///
  /// In ru, this message translates to:
  /// **'Звёзды за заезд · {count}'**
  String driveResultRewards(int count);

  /// No description provided for @driveResultQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Билет {ticket} · Вопрос {number}'**
  String driveResultQuestion(int ticket, int number);

  /// No description provided for @driveResultClosedLane.
  ///
  /// In ru, this message translates to:
  /// **'Закрытая полоса'**
  String get driveResultClosedLane;

  /// No description provided for @driveSteer.
  ///
  /// In ru, this message translates to:
  /// **'Смахните вбок, чтобы сменить полосу'**
  String get driveSteer;

  /// No description provided for @driveTurboReady.
  ///
  /// In ru, this message translates to:
  /// **'Турбо готово. Смахните вверх'**
  String get driveTurboReady;

  /// No description provided for @driveJump.
  ///
  /// In ru, this message translates to:
  /// **'Прыжок'**
  String get driveJump;

  /// No description provided for @driveFlip.
  ///
  /// In ru, this message translates to:
  /// **'Сальто'**
  String get driveFlip;

  /// No description provided for @driveRoll.
  ///
  /// In ru, this message translates to:
  /// **'Бочка'**
  String get driveRoll;

  /// No description provided for @driveSpin.
  ///
  /// In ru, this message translates to:
  /// **'Разворот 360°'**
  String get driveSpin;

  /// No description provided for @driveSlow.
  ///
  /// In ru, this message translates to:
  /// **'Снизьте скорость'**
  String get driveSlow;

  /// No description provided for @driveSpeedOK.
  ///
  /// In ru, this message translates to:
  /// **'Скорость в норме'**
  String get driveSpeedOK;

  /// No description provided for @driveSpeeding.
  ///
  /// In ru, this message translates to:
  /// **'Превышение скорости'**
  String get driveSpeeding;

  /// No description provided for @driveLaneClear.
  ///
  /// In ru, this message translates to:
  /// **'Полоса свободна'**
  String get driveLaneClear;

  /// No description provided for @driveMoveLeft.
  ///
  /// In ru, this message translates to:
  /// **'Перестройтесь влево'**
  String get driveMoveLeft;

  /// No description provided for @driveIce.
  ///
  /// In ru, this message translates to:
  /// **'Гололёд'**
  String get driveIce;

  /// No description provided for @driveWater.
  ///
  /// In ru, this message translates to:
  /// **'Аквапланирование'**
  String get driveWater;

  /// No description provided for @driveBrakeNow.
  ///
  /// In ru, this message translates to:
  /// **'Красный свет. Тормозите'**
  String get driveBrakeNow;

  /// No description provided for @driveWaitGreen.
  ///
  /// In ru, this message translates to:
  /// **'Дождитесь зелёного'**
  String get driveWaitGreen;

  /// No description provided for @driveGo.
  ///
  /// In ru, this message translates to:
  /// **'Можно ехать'**
  String get driveGo;

  /// No description provided for @driveRed.
  ///
  /// In ru, this message translates to:
  /// **'Красный свет'**
  String get driveRed;

  /// No description provided for @driveSlowed.
  ///
  /// In ru, this message translates to:
  /// **'Блокпост. Скорость снижена'**
  String get driveSlowed;

  /// No description provided for @driveHeart.
  ///
  /// In ru, this message translates to:
  /// **'Ещё одна жизнь'**
  String get driveHeart;

  /// No description provided for @driveNear.
  ///
  /// In ru, this message translates to:
  /// **'Обгон'**
  String get driveNear;

  /// No description provided for @driveRam.
  ///
  /// In ru, this message translates to:
  /// **'Таран'**
  String get driveRam;

  /// No description provided for @driveFinish.
  ///
  /// In ru, this message translates to:
  /// **'Заезд завершён'**
  String get driveFinish;

  /// No description provided for @driveSprintFinish.
  ///
  /// In ru, this message translates to:
  /// **'Спринт завершён'**
  String get driveSprintFinish;

  /// No description provided for @driveExamFinish.
  ///
  /// In ru, this message translates to:
  /// **'Экзамен сдан'**
  String get driveExamFinish;

  /// No description provided for @driveGold.
  ///
  /// In ru, this message translates to:
  /// **'Экзамен на золото'**
  String get driveGold;

  /// No description provided for @driveSilver.
  ///
  /// In ru, this message translates to:
  /// **'Экзамен на серебро'**
  String get driveSilver;

  /// No description provided for @driveReverse.
  ///
  /// In ru, this message translates to:
  /// **'Руль наоборот'**
  String get driveReverse;

  /// No description provided for @driveFlat.
  ///
  /// In ru, this message translates to:
  /// **'Прокол колеса'**
  String get driveFlat;

  /// No description provided for @driveFog.
  ///
  /// In ru, this message translates to:
  /// **'Туман'**
  String get driveFog;

  /// No description provided for @driveTraffic.
  ///
  /// In ru, this message translates to:
  /// **'Плотный поток'**
  String get driveTraffic;

  /// No description provided for @driveShield.
  ///
  /// In ru, this message translates to:
  /// **'Щит'**
  String get driveShield;

  /// No description provided for @driveNitro.
  ///
  /// In ru, this message translates to:
  /// **'Нитро'**
  String get driveNitro;

  /// No description provided for @driveMagnet.
  ///
  /// In ru, this message translates to:
  /// **'Магнит'**
  String get driveMagnet;

  /// No description provided for @driveRings.
  ///
  /// In ru, this message translates to:
  /// **'Проезжайте сквозь кольца'**
  String get driveRings;

  /// No description provided for @driveEscape.
  ///
  /// In ru, this message translates to:
  /// **'Объезжайте блокпосты'**
  String get driveEscape;

  /// No description provided for @driveWave.
  ///
  /// In ru, this message translates to:
  /// **'Собирайте звёзды'**
  String get driveWave;

  /// No description provided for @gamesDriveTitle.
  ///
  /// In ru, this message translates to:
  /// **'Драйв'**
  String get gamesDriveTitle;

  /// No description provided for @gameParkingTouch.
  ///
  /// In ru, this message translates to:
  /// **'Касание!'**
  String get gameParkingTouch;

  /// No description provided for @gameParkingParked.
  ///
  /// In ru, this message translates to:
  /// **'Припарковано'**
  String get gameParkingParked;

  /// No description provided for @gameParkingFindSpot.
  ///
  /// In ru, this message translates to:
  /// **'Найдите место, где можно встать'**
  String get gameParkingFindSpot;

  /// No description provided for @gameParkingBusStop.
  ///
  /// In ru, this message translates to:
  /// **'Ближе 15 м к остановке нельзя'**
  String get gameParkingBusStop;

  /// No description provided for @gameParkingNoStopping.
  ///
  /// In ru, this message translates to:
  /// **'Знак 3.27: остановка запрещена'**
  String get gameParkingNoStopping;

  /// No description provided for @gameParkingJunction.
  ///
  /// In ru, this message translates to:
  /// **'Ближе 5 м к перекрёстку нельзя'**
  String get gameParkingJunction;

  /// No description provided for @gameParkingLevel.
  ///
  /// In ru, this message translates to:
  /// **'Уровень {number}'**
  String gameParkingLevel(int number);

  /// No description provided for @gameParkingNext.
  ///
  /// In ru, this message translates to:
  /// **'Дальше'**
  String get gameParkingNext;

  /// No description provided for @gameParkingLevels.
  ///
  /// In ru, this message translates to:
  /// **'Уровни'**
  String get gameParkingLevels;

  /// No description provided for @gamesSignsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Это знак'**
  String get gamesSignsTitle;

  /// No description provided for @gamesCrossroadsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Перекрёсток'**
  String get gamesCrossroadsTitle;

  /// No description provided for @gamesPlay.
  ///
  /// In ru, this message translates to:
  /// **'Играть'**
  String get gamesPlay;

  /// No description provided for @gamesWeeklyScoreLabel.
  ///
  /// In ru, this message translates to:
  /// **'За неделю'**
  String get gamesWeeklyScoreLabel;

  /// Accessible label for the games hub leaderboard button.
  ///
  /// In ru, this message translates to:
  /// **'Очки за неделю: {score}'**
  String gamesWeeklyScore(int score);

  /// Accessible label for a personal best; score is already formatted for the current locale.
  ///
  /// In ru, this message translates to:
  /// **'Рекорд: {score}'**
  String gamesRecordScore(String score);

  /// Available free city runs out of the maximum.
  ///
  /// In ru, this message translates to:
  /// **'{count}/{max} заездов'**
  String gamesRunsFraction(int count, int max);

  /// Time left until the entire free city run supply refills.
  ///
  /// In ru, this message translates to:
  /// **'Заезды восстановятся через: {time}'**
  String gamesRefillIn(String time);

  /// Badge on a game cover that only Premium players can open.
  ///
  /// In ru, this message translates to:
  /// **'Премиум'**
  String get gamesPremiumBadge;

  /// Screen reader hint for a Premium-only game cover; tapping it opens the paywall.
  ///
  /// In ru, this message translates to:
  /// **'Доступно с Премиумом'**
  String get gamesPremiumHint;

  /// Line on the paywall opened from a Premium-only game; game is its localized title.
  ///
  /// In ru, this message translates to:
  /// **'Игра «{game}» доступна с Премиумом'**
  String paywallLockedGame(String game);

  /// No description provided for @gamesResumeRide.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить заезд'**
  String get gamesResumeRide;

  /// No description provided for @gamesBeta.
  ///
  /// In ru, this message translates to:
  /// **'Бета'**
  String get gamesBeta;

  /// No description provided for @gameCityTitle.
  ///
  /// In ru, this message translates to:
  /// **'Живой город'**
  String get gameCityTitle;

  /// No description provided for @gamesRunsAvailable.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} заезд доступен} few{{count} заезда доступны} many{{count} заездов доступны} other{{count} заезда доступны}}'**
  String gamesRunsAvailable(int count);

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
  /// **'Никнейм и аватар видны другим игрокам в рейтинге.'**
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

  /// No description provided for @avatarChoiceTitle.
  ///
  /// In ru, this message translates to:
  /// **'Аватар'**
  String get avatarChoiceTitle;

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

  /// No description provided for @gasStationName.
  ///
  /// In ru, this message translates to:
  /// **'ГазЛукПук'**
  String get gasStationName;

  /// No description provided for @gameRatingAllGames.
  ///
  /// In ru, this message translates to:
  /// **'Очки всех игр · мини-игры: от 5 верных ответов и 75% точности'**
  String get gameRatingAllGames;

  /// No description provided for @paymentRegionUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Оплата недоступна в вашем регионе'**
  String get paymentRegionUnavailable;

  /// No description provided for @gameCurrentCombo.
  ///
  /// In ru, this message translates to:
  /// **'Комбо {count}'**
  String gameCurrentCombo(int count);

  /// No description provided for @gameRatingResultsIn.
  ///
  /// In ru, this message translates to:
  /// **'Итоги рейтинга через: {days, plural, one{{days} день} few{{days} дня} many{{days} дней} other{{days} дня}} {hours, plural, one{{hours} час} few{{hours} часа} many{{hours} часов} other{{hours} часа}}'**
  String gameRatingResultsIn(int days, int hours);

  /// Пункт настроек выбора языка интерфейса
  ///
  /// In ru, this message translates to:
  /// **'Язык'**
  String get languageSetting;

  /// Название русского языка
  ///
  /// In ru, this message translates to:
  /// **'Русский'**
  String get languageRu;

  /// Название английского языка
  ///
  /// In ru, this message translates to:
  /// **'English'**
  String get languageEn;

  /// Название казахского языка
  ///
  /// In ru, this message translates to:
  /// **'Қазақша'**
  String get languageKk;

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

  /// No description provided for @gameScoreRulesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Как начисляются очки'**
  String get gameScoreRulesTitle;

  /// No description provided for @gameScoreRulesBody.
  ///
  /// In ru, this message translates to:
  /// **'Каждый верный ответ приносит очки. Серия добавляет небольшой бонус, подсказка сохраняет половину награды. Ошибки сбрасывают серию, но заработанные очки остаются.'**
  String get gameScoreRulesBody;

  /// No description provided for @gameScoreRewardLine.
  ///
  /// In ru, this message translates to:
  /// **'{game}: {min}–{max} очков за верный ответ'**
  String gameScoreRewardLine(String game, int min, int max);

  /// No description provided for @gameScoreDailyBudget.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня в рейтинг: {earned} / {limit}'**
  String gameScoreDailyBudget(int earned, int limit);

  /// No description provided for @gameScoreDailyLimitExplanation.
  ///
  /// In ru, this message translates to:
  /// **'В общий рейтинг можно заработать до {limit} очков в сутки. После этого продолжайте играть для личных рекордов и обучения. Лимит обновляется в полночь по Москве.'**
  String gameScoreDailyLimitExplanation(int limit);

  /// No description provided for @premiumAccessTitle.
  ///
  /// In ru, this message translates to:
  /// **'Премиум доступ'**
  String get premiumAccessTitle;

  /// No description provided for @premiumBannerSubtitleUnlimited.
  ///
  /// In ru, this message translates to:
  /// **'Безлимитная лента, заезды и больше ИИ'**
  String get premiumBannerSubtitleUnlimited;

  /// No description provided for @premiumBannerValidUntil.
  ///
  /// In ru, this message translates to:
  /// **'Действует\nдо {date}'**
  String premiumBannerValidUntil(String date);

  /// No description provided for @premiumBannerCardsLeft.
  ///
  /// In ru, this message translates to:
  /// **'Осталось бесплатных карточек: {remaining} из {limit}'**
  String premiumBannerCardsLeft(int remaining, int limit);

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

  /// No description provided for @profileProviderYandex.
  ///
  /// In ru, this message translates to:
  /// **'Яндекс ID'**
  String get profileProviderYandex;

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
  /// **'Это действие навсегда удалит ваш профиль и привязку премиум-доступа к аккаунту.'**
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

  /// No description provided for @subscriptionActiveTitle.
  ///
  /// In ru, this message translates to:
  /// **'Премиум-доступ активен'**
  String get subscriptionActiveTitle;

  /// No description provided for @subscriptionValidUntil.
  ///
  /// In ru, this message translates to:
  /// **'Действует до {date}'**
  String subscriptionValidUntil(String date);

  /// No description provided for @subscriptionPerkFeedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Безлимитная умная лента'**
  String get subscriptionPerkFeedTitle;

  /// No description provided for @subscriptionPerkFeedDescription.
  ///
  /// In ru, this message translates to:
  /// **'Все вопросы и категории доступны без ограничений'**
  String get subscriptionPerkFeedDescription;

  /// No description provided for @subscriptionPerkAiTitle.
  ///
  /// In ru, this message translates to:
  /// **'ИИ-разбор каждого вопроса'**
  String get subscriptionPerkAiTitle;

  /// No description provided for @subscriptionPerkAiDescription.
  ///
  /// In ru, this message translates to:
  /// **'До 200 вопросов ИИ в сутки. Лимит обновляется в полночь UTC.'**
  String get subscriptionPerkAiDescription;

  /// No description provided for @subscriptionPerkVoiceTitle.
  ///
  /// In ru, this message translates to:
  /// **'Студийная озвучка на русском'**
  String get subscriptionPerkVoiceTitle;

  /// No description provided for @subscriptionPerkVoiceDescription.
  ///
  /// In ru, this message translates to:
  /// **'Студийная озвучка вопросов и билетов на русском языке'**
  String get subscriptionPerkVoiceDescription;

  /// No description provided for @subscriptionCancelInfoApple.
  ///
  /// In ru, this message translates to:
  /// **'Вы можете отключить автопродление или изменить подписку в любой момент в настройках учетной записи Apple ID. При отмене доступ сохранится до {date}.'**
  String subscriptionCancelInfoApple(String date);

  /// No description provided for @subscriptionCancelInfoGoogle.
  ///
  /// In ru, this message translates to:
  /// **'Вы можете отключить автопродление или изменить способ оплаты в любой момент в Google Play. При отмене подписка останется активной до {date}.'**
  String subscriptionCancelInfoGoogle(String date);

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

  /// No description provided for @paywallBadgePremiumActive.
  ///
  /// In ru, this message translates to:
  /// **'Премиум активен'**
  String get paywallBadgePremiumActive;

  /// No description provided for @paywallBadgeCardsLeft.
  ///
  /// In ru, this message translates to:
  /// **'Осталось {remaining} из {limit} карточек'**
  String paywallBadgeCardsLeft(int remaining, int limit);

  /// No description provided for @paywallBadgeCardsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Бесплатные карточки закончились'**
  String get paywallBadgeCardsEmpty;

  /// No description provided for @yandexUserDefaultName.
  ///
  /// In ru, this message translates to:
  /// **'Пользователь Яндекс'**
  String get yandexUserDefaultName;

  /// No description provided for @yandexSignInTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вход с Яндекс ID'**
  String get yandexSignInTitle;

  /// No description provided for @yandexPageLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Страница входа Яндекса не загрузилась. Проверьте соединение.'**
  String get yandexPageLoadFailed;

  /// No description provided for @yandexPageRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get yandexPageRetry;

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

  /// No description provided for @feedTipLabel.
  ///
  /// In ru, this message translates to:
  /// **'Совет'**
  String get feedTipLabel;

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

  /// No description provided for @aiAnalysisTitle.
  ///
  /// In ru, this message translates to:
  /// **'Разбор от ИИ'**
  String get aiAnalysisTitle;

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
  /// **'Premium — до 200 вопросов ИИ в сутки'**
  String get aiGoPremium;

  /// No description provided for @crossroadsReasonRedLight.
  ///
  /// In ru, this message translates to:
  /// **'Проезд на запрещающий сигнал светофора (п. 6.2 ПДД РФ). Движение на красный свет категорически запрещено!'**
  String get crossroadsReasonRedLight;

  /// No description provided for @crossroadsReasonEarlyExit.
  ///
  /// In ru, this message translates to:
  /// **'Слишком ранний выезд: не уступил дорогу и не дождался освобождения перекрестка движущимся транспортом! (п. 13.8 ПДД РФ)'**
  String get crossroadsReasonEarlyExit;

  /// No description provided for @crossroadsArticleRedLight.
  ///
  /// In ru, this message translates to:
  /// **'Пункт 6.2 ПДД РФ'**
  String get crossroadsArticleRedLight;

  /// No description provided for @crossroadsArticleEarlyExit.
  ///
  /// In ru, this message translates to:
  /// **'Пункт 13.8 ПДД РФ'**
  String get crossroadsArticleEarlyExit;

  /// No description provided for @supportChatTitle.
  ///
  /// In ru, this message translates to:
  /// **'Поддержка'**
  String get supportChatTitle;

  /// No description provided for @supportChatSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Отвечаем обычно в течение нескольких минут'**
  String get supportChatSubtitle;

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

  /// No description provided for @supportChatSendFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось отправить сообщение'**
  String get supportChatSendFailed;

  /// No description provided for @supportChatRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get supportChatRetry;

  /// No description provided for @supportChatStaff.
  ///
  /// In ru, this message translates to:
  /// **'Поддержка'**
  String get supportChatStaff;

  /// No description provided for @supportManagerName.
  ///
  /// In ru, this message translates to:
  /// **'Менеджер Сергей'**
  String get supportManagerName;

  /// No description provided for @supportChatAttachPhoto.
  ///
  /// In ru, this message translates to:
  /// **'Прикрепить фото'**
  String get supportChatAttachPhoto;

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

  /// No description provided for @driverTip1Title.
  ///
  /// In ru, this message translates to:
  /// **'Дистанция — не меньше 3 секунд'**
  String get driverTip1Title;

  /// No description provided for @driverTip1Body.
  ///
  /// In ru, this message translates to:
  /// **'Проезжайте ориентир минимум через 3 секунды после авто впереди. В дождь и гололёд — позже.'**
  String get driverTip1Body;

  /// No description provided for @driverTip2Title.
  ///
  /// In ru, this message translates to:
  /// **'Лужи проезжайте плавно'**
  String get driverTip2Title;

  /// No description provided for @driverTip2Body.
  ///
  /// In ru, this message translates to:
  /// **'Снижайте скорость перед лужей. Если сцепление пропало, плавно отпустите газ; не тормозите резко.'**
  String get driverTip2Body;

  /// No description provided for @driverTip3Title.
  ///
  /// In ru, this message translates to:
  /// **'Проверяйте слепую зону'**
  String get driverTip3Title;

  /// No description provided for @driverTip3Body.
  ///
  /// In ru, this message translates to:
  /// **'Настройте зеркала до поездки. Перед перестроением проверьте зеркала и коротко взгляните через плечо.'**
  String get driverTip3Body;

  /// No description provided for @driverTip4Title.
  ///
  /// In ru, this message translates to:
  /// **'На круг — с правым поворотником'**
  String get driverTip4Title;

  /// No description provided for @driverTip4Body.
  ///
  /// In ru, this message translates to:
  /// **'При въезде и съезде включайте правый сигнал. На круге подавайте сигнал при перестроении.'**
  String get driverTip4Body;

  /// No description provided for @driverTip5Title.
  ///
  /// In ru, this message translates to:
  /// **'На льду — без резких движений'**
  String get driverTip5Title;

  /// No description provided for @driverTip5Body.
  ///
  /// In ru, this message translates to:
  /// **'Снижайте скорость заранее. Плавно работайте рулём и педалями, держите большую дистанцию.'**
  String get driverTip5Body;

  /// No description provided for @driverTip6Title.
  ///
  /// In ru, this message translates to:
  /// **'С ABS удерживайте тормоз'**
  String get driverTip6Title;

  /// No description provided for @driverTip6Body.
  ///
  /// In ru, this message translates to:
  /// **'При экстренном торможении сильно нажмите педаль и держите. Вибрация — нормальная работа ABS.'**
  String get driverTip6Body;

  /// No description provided for @driverTip7Title.
  ///
  /// In ru, this message translates to:
  /// **'Остановитесь перед стоп-линией'**
  String get driverTip7Title;

  /// No description provided for @driverTip7Body.
  ///
  /// In ru, this message translates to:
  /// **'При запрещающем сигнале остановитесь до стоп-линии или знака 6.16. Не заезжайте на переход.'**
  String get driverTip7Body;

  /// No description provided for @driverTip8Title.
  ///
  /// In ru, this message translates to:
  /// **'Не прижимайтесь к грузовику'**
  String get driverTip8Title;

  /// No description provided for @driverTip8Body.
  ///
  /// In ru, this message translates to:
  /// **'Оставляйте запас дистанции, чтобы видеть дорогу впереди. Не начинайте обгон при закрытом обзоре.'**
  String get driverTip8Body;

  /// No description provided for @driverTip9Title.
  ///
  /// In ru, this message translates to:
  /// **'На уклоне уступает спускающийся'**
  String get driverTip9Title;

  /// No description provided for @driverTip9Body.
  ///
  /// In ru, this message translates to:
  /// **'На уклоне со знаками 1.13 или 1.14 при препятствии, мешающем разъехаться, уступает едущий вниз.'**
  String get driverTip9Body;

  /// No description provided for @driverTip10Title.
  ///
  /// In ru, this message translates to:
  /// **'Зелёный — сначала проверьте путь'**
  String get driverTip10Title;

  /// No description provided for @driverTip10Body.
  ///
  /// In ru, this message translates to:
  /// **'Пропустите машины, завершающие проезд перекрёстка, и пешеходов, заканчивающих переход.'**
  String get driverTip10Body;

  /// No description provided for @driverTip11Title.
  ///
  /// In ru, this message translates to:
  /// **'Замедляйтесь перед поворотом'**
  String get driverTip11Title;

  /// No description provided for @driverTip11Body.
  ///
  /// In ru, this message translates to:
  /// **'Снижайте скорость на прямой до поворота. На скользком покрытии поворачивайте без резких действий.'**
  String get driverTip11Body;

  /// No description provided for @driverTip12Title.
  ///
  /// In ru, this message translates to:
  /// **'Ждите поворота с прямыми колёсами'**
  String get driverTip12Title;

  /// No description provided for @driverTip12Body.
  ///
  /// In ru, this message translates to:
  /// **'Перед левым поворотом держите колёса прямо: это снижает риск выезда на встречную при ударе сзади.'**
  String get driverTip12Body;

  /// No description provided for @driverTip13Title.
  ///
  /// In ru, this message translates to:
  /// **'Не задерживайтесь в слепой зоне фуры'**
  String get driverTip13Title;

  /// No description provided for @driverTip13Body.
  ///
  /// In ru, this message translates to:
  /// **'Не держитесь рядом с кабиной и вплотную за прицепом: водитель грузовика может вас не видеть.'**
  String get driverTip13Body;

  /// No description provided for @driverTip14Title.
  ///
  /// In ru, this message translates to:
  /// **'У зебры тормозит сосед — тормозите'**
  String get driverTip14Title;

  /// No description provided for @driverTip14Body.
  ///
  /// In ru, this message translates to:
  /// **'Тоже снижайте скорость или остановитесь. Продолжайте, только пропустив пешеходов.'**
  String get driverTip14Body;

  /// No description provided for @driverTip15Title.
  ///
  /// In ru, this message translates to:
  /// **'Не объезжайте фуру справа у поворота'**
  String get driverTip15Title;

  /// No description provided for @driverTip15Body.
  ///
  /// In ru, this message translates to:
  /// **'При правом повороте прицеп срезает угол. Не въезжайте в зазор между грузовиком и бордюром.'**
  String get driverTip15Body;

  /// No description provided for @driverTip16Title.
  ///
  /// In ru, this message translates to:
  /// **'Запотело стекло — включите обдув'**
  String get driverTip16Title;

  /// No description provided for @driverTip16Body.
  ///
  /// In ru, this message translates to:
  /// **'Направьте воздух на лобовое стекло, включите кондиционер и отключите рециркуляцию.'**
  String get driverTip16Body;

  /// No description provided for @driverTip17Title.
  ///
  /// In ru, this message translates to:
  /// **'На уклоне закрепите автомобиль'**
  String get driverTip17Title;

  /// No description provided for @driverTip17Body.
  ///
  /// In ru, this message translates to:
  /// **'Стояночный тормоз + передача или P. У правого бордюра: на спуске колёса к нему, на подъёме — от него.'**
  String get driverTip17Body;

  /// No description provided for @driverTip18Title.
  ///
  /// In ru, this message translates to:
  /// **'В тумане выключите дальний'**
  String get driverTip18Title;

  /// No description provided for @driverTip18Body.
  ///
  /// In ru, this message translates to:
  /// **'Включите ближний, снизьте скорость и увеличьте дистанцию. Противотуманки выключайте, когда видимость улучшится.'**
  String get driverTip18Body;

  /// No description provided for @driverTip19Title.
  ///
  /// In ru, this message translates to:
  /// **'Аварийный знак: минимум 15 или 30 м'**
  String get driverTip19Title;

  /// No description provided for @driverTip19Body.
  ///
  /// In ru, this message translates to:
  /// **'В населённом пункте — от 15 м, вне его — от 30 м. При плохой видимости поставьте дальше.'**
  String get driverTip19Body;

  /// No description provided for @driverTip20Title.
  ///
  /// In ru, this message translates to:
  /// **'Клонит в сон — остановитесь'**
  String get driverTip20Title;

  /// No description provided for @driverTip20Body.
  ///
  /// In ru, this message translates to:
  /// **'Остановитесь в безопасном месте и поспите. Планируйте хотя бы 15 минут отдыха каждые 2 часа.'**
  String get driverTip20Body;

  /// No description provided for @driverTipCategorySafety.
  ///
  /// In ru, this message translates to:
  /// **'Безопасность'**
  String get driverTipCategorySafety;

  /// No description provided for @driverTipCategoryWeather.
  ///
  /// In ru, this message translates to:
  /// **'Погода'**
  String get driverTipCategoryWeather;

  /// No description provided for @driverTipCategoryWinter.
  ///
  /// In ru, this message translates to:
  /// **'Зимняя езда'**
  String get driverTipCategoryWinter;

  /// No description provided for @driverTipCategoryRules.
  ///
  /// In ru, this message translates to:
  /// **'ПДД'**
  String get driverTipCategoryRules;

  /// No description provided for @driverTipCategoryHighway.
  ///
  /// In ru, this message translates to:
  /// **'Трасса'**
  String get driverTipCategoryHighway;

  /// No description provided for @driverTipCategoryManeuver.
  ///
  /// In ru, this message translates to:
  /// **'Манёвры'**
  String get driverTipCategoryManeuver;

  /// No description provided for @driverTipCategoryParking.
  ///
  /// In ru, this message translates to:
  /// **'Парковка'**
  String get driverTipCategoryParking;

  /// No description provided for @driverTipCategoryComfort.
  ///
  /// In ru, this message translates to:
  /// **'Комфорт'**
  String get driverTipCategoryComfort;

  /// No description provided for @driverTipCategoryFuel.
  ///
  /// In ru, this message translates to:
  /// **'Экономия'**
  String get driverTipCategoryFuel;

  /// No description provided for @driverTipCategoryMirrors.
  ///
  /// In ru, this message translates to:
  /// **'Зеркала'**
  String get driverTipCategoryMirrors;

  /// No description provided for @driverTipCategoryOther.
  ///
  /// In ru, this message translates to:
  /// **'Советы'**
  String get driverTipCategoryOther;

  /// No description provided for @gameIllegalManeuver.
  ///
  /// In ru, this message translates to:
  /// **'Нарушение правил маневрирования'**
  String get gameIllegalManeuver;

  /// No description provided for @gameResultRanking.
  ///
  /// In ru, this message translates to:
  /// **'Рейтинг'**
  String get gameResultRanking;

  /// No description provided for @gameResultNoRuns.
  ///
  /// In ru, this message translates to:
  /// **'Заезды закончились'**
  String get gameResultNoRuns;

  /// No description provided for @gameRatingLoading.
  ///
  /// In ru, this message translates to:
  /// **'Загружаем рейтинг…'**
  String get gameRatingLoading;

  /// No description provided for @gameRatingReload.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get gameRatingReload;

  /// No description provided for @gameRatingPendingRun.
  ///
  /// In ru, this message translates to:
  /// **'Очки этой игры добавятся в рейтинг после выхода в меню.'**
  String get gameRatingPendingRun;

  /// No description provided for @gameRatingNotRanked.
  ///
  /// In ru, this message translates to:
  /// **'Сыграйте, чтобы попасть в рейтинг'**
  String get gameRatingNotRanked;

  /// No description provided for @gameRatingSignIn.
  ///
  /// In ru, this message translates to:
  /// **'Войдите в аккаунт, чтобы участвовать в рейтинге'**
  String get gameRatingSignIn;

  /// No description provided for @gameCrossroadsCrash.
  ///
  /// In ru, this message translates to:
  /// **'ДТП'**
  String get gameCrossroadsCrash;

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
  /// **'Для вопросов ИИ войдите в аккаунт. Официальные комментарии доступны без входа.'**
  String get aiSignInRequired;

  /// No description provided for @aiQuotaWait.
  ///
  /// In ru, this message translates to:
  /// **'Дневной лимит ИИ исчерпан. Попробуйте после обновления лимита.'**
  String get aiQuotaWait;

  /// No description provided for @subscriptionPerkGameDescription.
  ///
  /// In ru, this message translates to:
  /// **'Заезды в «Живом городе» без ожидания восстановления'**
  String get subscriptionPerkGameDescription;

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

  /// No description provided for @signSwiperIncorrect.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка · −1 жизнь'**
  String get signSwiperIncorrect;

  /// No description provided for @signSwiperCorrectAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Правильный ответ: {answer}'**
  String signSwiperCorrectAnswer(String answer);

  /// No description provided for @gameAnswerDetails.
  ///
  /// In ru, this message translates to:
  /// **'Детали ответа'**
  String get gameAnswerDetails;

  /// No description provided for @gameAnswerCorrectStatus.
  ///
  /// In ru, this message translates to:
  /// **'Ваш ответ верный'**
  String get gameAnswerCorrectStatus;

  /// No description provided for @gameAnswerWrongStatus.
  ///
  /// In ru, this message translates to:
  /// **'Ваш ответ неверный'**
  String get gameAnswerWrongStatus;

  /// No description provided for @gameYourChoiceSign.
  ///
  /// In ru, this message translates to:
  /// **'Ваш выбор: знак {number}'**
  String gameYourChoiceSign(String number);

  /// No description provided for @gameCorrectAnswerSection.
  ///
  /// In ru, this message translates to:
  /// **'Правильный ответ:'**
  String get gameCorrectAnswerSection;

  /// No description provided for @gameChooseCorrectSignPrompt.
  ///
  /// In ru, this message translates to:
  /// **'Какой из этих знаков соответствует описанию?'**
  String get gameChooseCorrectSignPrompt;

  /// No description provided for @gameViolatorSelectTitle.
  ///
  /// In ru, this message translates to:
  /// **'Какое нарушение совершено?'**
  String get gameViolatorSelectTitle;

  /// No description provided for @gameViolatorModeBlitz.
  ///
  /// In ru, this message translates to:
  /// **'Блиц 60 сек'**
  String get gameViolatorModeBlitz;

  /// No description provided for @gameViolatorModePatrol.
  ///
  /// In ru, this message translates to:
  /// **'Бесконечный патруль'**
  String get gameViolatorModePatrol;

  /// No description provided for @gamePedestrianYieldViolation.
  ///
  /// In ru, this message translates to:
  /// **'Не уступил дорогу пешеходу'**
  String get gamePedestrianYieldViolation;

  /// No description provided for @gameSolidLineViolation.
  ///
  /// In ru, this message translates to:
  /// **'Пересечение сплошной линии'**
  String get gameSolidLineViolation;

  /// No description provided for @gameWrongLaneTurnViolation.
  ///
  /// In ru, this message translates to:
  /// **'Поворот не из своего ряда'**
  String get gameWrongLaneTurnViolation;

  /// No description provided for @gamePrioritySignViolation.
  ///
  /// In ru, this message translates to:
  /// **'Не уступил дорогу по знаку приоритета'**
  String get gamePrioritySignViolation;

  /// No description provided for @gameArrowYieldViolation.
  ///
  /// In ru, this message translates to:
  /// **'Поворот по стрелке с красным без преимущества'**
  String get gameArrowYieldViolation;

  /// No description provided for @gameWaffleBlockViolation.
  ///
  /// In ru, this message translates to:
  /// **'Остановка на перекрёстке в заторе (п. 13.2)'**
  String get gameWaffleBlockViolation;

  /// No description provided for @gameEmergencyYieldViolation.
  ///
  /// In ru, this message translates to:
  /// **'Не уступил дорогу спецтранспорту'**
  String get gameEmergencyYieldViolation;

  /// No description provided for @gameNoLightsViolation.
  ///
  /// In ru, this message translates to:
  /// **'Движение без фар в тёмное время суток'**
  String get gameNoLightsViolation;

  /// No description provided for @gameWeatherSpeedViolation.
  ///
  /// In ru, this message translates to:
  /// **'Несоответствие скорости погодным условиям / занос'**
  String get gameWeatherSpeedViolation;

  /// No description provided for @gameViolatorLifeRestored.
  ///
  /// In ru, this message translates to:
  /// **'Серия x5! Жизнь восстановлена (+1 ❤️)'**
  String get gameViolatorLifeRestored;

  /// No description provided for @gameViolatorPhaseDusk.
  ///
  /// In ru, this message translates to:
  /// **'Сумерки на перекрёстке'**
  String get gameViolatorPhaseDusk;

  /// No description provided for @gameViolatorPhaseNight.
  ///
  /// In ru, this message translates to:
  /// **'Ночной патруль: включите внимание'**
  String get gameViolatorPhaseNight;

  /// No description provided for @gameViolatorPhaseRain.
  ///
  /// In ru, this message translates to:
  /// **'Ливень: скользкий асфальт'**
  String get gameViolatorPhaseRain;

  /// No description provided for @gameViolatorEmergencyExempt.
  ///
  /// In ru, this message translates to:
  /// **'Ложный вызов! Спецтранспорт со спецсигналами имеет право проезда'**
  String get gameViolatorEmergencyExempt;

  /// No description provided for @gameViolatorMissedLifeWarning.
  ///
  /// In ru, this message translates to:
  /// **'Нарушитель упущен!'**
  String get gameViolatorMissedLifeWarning;

  /// No description provided for @gameViolatorCaught.
  ///
  /// In ru, this message translates to:
  /// **'Нарушитель зафиксирован!'**
  String get gameViolatorCaught;

  /// No description provided for @gameViolatorFalseAlarm.
  ///
  /// In ru, this message translates to:
  /// **'Ложный вызов! Машина едет по правилам'**
  String get gameViolatorFalseAlarm;

  /// No description provided for @gameViolatorWrongQualification.
  ///
  /// In ru, this message translates to:
  /// **'Неверная квалификация нарушения'**
  String get gameViolatorWrongQualification;

  /// No description provided for @gameViolatorMissed.
  ///
  /// In ru, this message translates to:
  /// **'Нарушитель упущен!'**
  String get gameViolatorMissed;

  /// No description provided for @gameViolatorTapHint.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите на автомобиль, нарушающий ПДД'**
  String get gameViolatorTapHint;

  /// No description provided for @gameViolatorsCaughtStat.
  ///
  /// In ru, this message translates to:
  /// **'Выявлено нарушителей'**
  String get gameViolatorsCaughtStat;

  /// No description provided for @premiumBannerSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Сдайте экзамен с первого раза с нашим приложением'**
  String get premiumBannerSubtitle;

  /// No description provided for @premiumPlansTitle.
  ///
  /// In ru, this message translates to:
  /// **'Выберите свой Премиум'**
  String get premiumPlansTitle;

  /// No description provided for @premiumRatingValue.
  ///
  /// In ru, this message translates to:
  /// **'4,7'**
  String get premiumRatingValue;

  /// No description provided for @premiumRatingLabel.
  ///
  /// In ru, this message translates to:
  /// **'средний рейтинг'**
  String get premiumRatingLabel;

  /// No description provided for @premiumPassRateValue.
  ///
  /// In ru, this message translates to:
  /// **'96,8%'**
  String get premiumPassRateValue;

  /// No description provided for @premiumPassRateLabel.
  ///
  /// In ru, this message translates to:
  /// **'процент сдавших'**
  String get premiumPassRateLabel;

  /// No description provided for @premiumBenefitGamesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Безлимитный'**
  String get premiumBenefitGamesTitle;

  /// No description provided for @premiumBenefitGamesDetail.
  ///
  /// In ru, this message translates to:
  /// **'доступ\nко всем играм'**
  String get premiumBenefitGamesDetail;

  /// No description provided for @premiumBenefitAiTitle.
  ///
  /// In ru, this message translates to:
  /// **'ИИ-инструктор'**
  String get premiumBenefitAiTitle;

  /// No description provided for @premiumBenefitAiDetail.
  ///
  /// In ru, this message translates to:
  /// **'для разбора вопросов'**
  String get premiumBenefitAiDetail;

  /// No description provided for @premiumBenefitVoiceTitle.
  ///
  /// In ru, this message translates to:
  /// **'Качественная'**
  String get premiumBenefitVoiceTitle;

  /// No description provided for @premiumBenefitVoiceDetail.
  ///
  /// In ru, this message translates to:
  /// **'озвучка на русском'**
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

  /// No description provided for @roadSignsQuestionNumber.
  ///
  /// In ru, this message translates to:
  /// **'Вопрос {number}'**
  String roadSignsQuestionNumber(int number);

  /// No description provided for @roadSignsOption.
  ///
  /// In ru, this message translates to:
  /// **'Вариант {number}'**
  String roadSignsOption(int number);

  /// No description provided for @roadSignsSignNumber.
  ///
  /// In ru, this message translates to:
  /// **'Знак {number}'**
  String roadSignsSignNumber(String number);

  /// No description provided for @roadSignsChooseHint.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите на подходящий знак'**
  String get roadSignsChooseHint;

  /// No description provided for @roadSignsCorrectPoints.
  ///
  /// In ru, this message translates to:
  /// **'Верно! +{points}'**
  String roadSignsCorrectPoints(int points);

  /// No description provided for @roadSignsWrongFeedback.
  ///
  /// In ru, this message translates to:
  /// **'Неверно · −1 жизнь'**
  String get roadSignsWrongFeedback;

  /// No description provided for @gameLifeLost.
  ///
  /// In ru, this message translates to:
  /// **'Потеряна одна жизнь'**
  String get gameLifeLost;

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

  /// No description provided for @crossroadsNobodyMoves.
  ///
  /// In ru, this message translates to:
  /// **'Никто не едет'**
  String get crossroadsNobodyMoves;

  /// No description provided for @crossroadsReasonOfficer.
  ///
  /// In ru, this message translates to:
  /// **'Этот манёвр запрещён сигналом регулировщика. Нужно ждать разрешающего сигнала. Маячок и сирена не позволяют игнорировать регулировщика.'**
  String get crossroadsReasonOfficer;

  /// No description provided for @crossroadsArticleOfficer.
  ///
  /// In ru, this message translates to:
  /// **'Пункты 6.10, 6.15 и 3.1 ПДД РФ'**
  String get crossroadsArticleOfficer;

  /// No description provided for @crossroadsReasonCanGo.
  ///
  /// In ru, this message translates to:
  /// **'Регулировщик разрешает движение одному или нескольким участникам. Выберите того, кто может ехать сейчас.'**
  String get crossroadsReasonCanGo;

  /// No description provided for @violatorClassificationTitle.
  ///
  /// In ru, this message translates to:
  /// **'Выберите нарушение'**
  String get violatorClassificationTitle;

  /// No description provided for @violatorRedLight.
  ///
  /// In ru, this message translates to:
  /// **'Проезд на красный сигнал'**
  String get violatorRedLight;

  /// No description provided for @violatorPedestrianYield.
  ///
  /// In ru, this message translates to:
  /// **'Не уступил пешеходу на переходе'**
  String get violatorPedestrianYield;

  /// No description provided for @violatorSolidLine.
  ///
  /// In ru, this message translates to:
  /// **'Пересечение сплошной линии 1.1'**
  String get violatorSolidLine;

  /// No description provided for @violatorWrongLaneTurn.
  ///
  /// In ru, this message translates to:
  /// **'Поворот не из своего ряда'**
  String get violatorWrongLaneTurn;

  /// No description provided for @violatorPrioritySign.
  ///
  /// In ru, this message translates to:
  /// **'Знак 2.4 «Уступите дорогу»'**
  String get violatorPrioritySign;

  /// No description provided for @violatorArrowYield.
  ///
  /// In ru, this message translates to:
  /// **'Поворот по стрелке с красным'**
  String get violatorArrowYield;

  /// No description provided for @violatorWaffleBlock.
  ///
  /// In ru, this message translates to:
  /// **'Затор на перекрёстке'**
  String get violatorWaffleBlock;

  /// No description provided for @violatorEmergencyYield.
  ///
  /// In ru, this message translates to:
  /// **'Не уступил дорогу спецтранспорту'**
  String get violatorEmergencyYield;

  /// No description provided for @violatorNoLights.
  ///
  /// In ru, this message translates to:
  /// **'Движение без фар ночью'**
  String get violatorNoLights;

  /// No description provided for @violatorWeatherSpeed.
  ///
  /// In ru, this message translates to:
  /// **'Скорость без учёта погоды / занос'**
  String get violatorWeatherSpeed;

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

  /// No description provided for @gameParkingSearchMission.
  ///
  /// In ru, this message translates to:
  /// **'Найдите свободное место и встаньте сами — без подсказок'**
  String get gameParkingSearchMission;

  /// No description provided for @gameParkingMissionHotel.
  ///
  /// In ru, this message translates to:
  /// **'Подъезд к входу отеля'**
  String get gameParkingMissionHotel;

  /// No description provided for @gameParkingMissionBayForward.
  ///
  /// In ru, this message translates to:
  /// **'Заезд в бокс передним ходом'**
  String get gameParkingMissionBayForward;

  /// No description provided for @gameParkingMissionAngle.
  ///
  /// In ru, this message translates to:
  /// **'Парковка «ёлочкой» передним ходом'**
  String get gameParkingMissionAngle;

  /// No description provided for @gameParkingMissionFuel.
  ///
  /// In ru, this message translates to:
  /// **'Лючок бака справа: колонка должна оказаться справа'**
  String get gameParkingMissionFuel;

  /// No description provided for @gameParkingMissionWash.
  ///
  /// In ru, this message translates to:
  /// **'Заезд в бокс мойки передним ходом'**
  String get gameParkingMissionWash;

  /// No description provided for @gameParkingMissionBayReverse.
  ///
  /// In ru, this message translates to:
  /// **'Заезд в бокс задним ходом'**
  String get gameParkingMissionBayReverse;

  /// No description provided for @gameParkingMissionParallel.
  ///
  /// In ru, this message translates to:
  /// **'Параллельная парковка задним ходом'**
  String get gameParkingMissionParallel;

  /// No description provided for @gameParkingMissionParallelLeft.
  ///
  /// In ru, this message translates to:
  /// **'Одностороннее движение: параллельная парковка слева'**
  String get gameParkingMissionParallelLeft;

  /// No description provided for @gameParkingMissionGarage.
  ///
  /// In ru, this message translates to:
  /// **'Заезд в гараж задним ходом'**
  String get gameParkingMissionGarage;

  /// No description provided for @gameParkingMissionGate.
  ///
  /// In ru, this message translates to:
  /// **'Заезд во двор задним ходом'**
  String get gameParkingMissionGate;

  /// No description provided for @gameParkingMissionBackAngle.
  ///
  /// In ru, this message translates to:
  /// **'Обратная «ёлочка»: заезд задним ходом'**
  String get gameParkingMissionBackAngle;

  /// No description provided for @gameParkingMissionCamp.
  ///
  /// In ru, this message translates to:
  /// **'Задним ходом на площадку между деревьями'**
  String get gameParkingMissionCamp;

  /// No description provided for @gameParkingMissionThreePoint.
  ///
  /// In ru, this message translates to:
  /// **'Разворот в три приёма'**
  String get gameParkingMissionThreePoint;

  /// No description provided for @gameParkingMissionDriveway.
  ///
  /// In ru, this message translates to:
  /// **'Разворот с заездом задом в съезд справа'**
  String get gameParkingMissionDriveway;

  /// No description provided for @gameParkingMissionTwoStep.
  ///
  /// In ru, this message translates to:
  /// **'Узкий проезд: заезд передним ходом в два приёма'**
  String get gameParkingMissionTwoStep;

  /// No description provided for @gameParkingMissionColumns.
  ///
  /// In ru, this message translates to:
  /// **'Задним ходом между колоннами'**
  String get gameParkingMissionColumns;

  /// No description provided for @gameParkingMissionPassage.
  ///
  /// In ru, this message translates to:
  /// **'Во двор через узкий проезд между домами'**
  String get gameParkingMissionPassage;

  /// No description provided for @gameParkingMissionExam.
  ///
  /// In ru, this message translates to:
  /// **'Экзамен: параллельная парковка по стойкам'**
  String get gameParkingMissionExam;

  /// No description provided for @gameParkingMissionExit.
  ///
  /// In ru, this message translates to:
  /// **'Выезд с тесной парковки у тротуара'**
  String get gameParkingMissionExit;

  /// No description provided for @gameParkingMissionYard.
  ///
  /// In ru, this message translates to:
  /// **'Найдите во дворе место, где можно встать'**
  String get gameParkingMissionYard;

  /// No description provided for @gameParkingDisabled.
  ///
  /// In ru, this message translates to:
  /// **'Место для инвалидов: знак 6.4 с табличкой 8.17'**
  String get gameParkingDisabled;

  /// No description provided for @gameParkingCrosswalk.
  ///
  /// In ru, this message translates to:
  /// **'Ближе 5 м перед переходом стоять нельзя (п. 12.4)'**
  String get gameParkingCrosswalk;

  /// No description provided for @gameParkingDriveway.
  ///
  /// In ru, this message translates to:
  /// **'Нельзя перекрывать выезд со двора (п. 12.4)'**
  String get gameParkingDriveway;

  /// No description provided for @gameParkingSignHotel.
  ///
  /// In ru, this message translates to:
  /// **'ОТЕЛЬ'**
  String get gameParkingSignHotel;

  /// No description provided for @gameParkingSignSchool.
  ///
  /// In ru, this message translates to:
  /// **'АВТОШКОЛА'**
  String get gameParkingSignSchool;

  /// No description provided for @gameParkingSignMarket.
  ///
  /// In ru, this message translates to:
  /// **'СУПЕРМАРКЕТ'**
  String get gameParkingSignMarket;

  /// No description provided for @gameParkingSignFuel.
  ///
  /// In ru, this message translates to:
  /// **'АЗС'**
  String get gameParkingSignFuel;

  /// No description provided for @gameParkingSignShop.
  ///
  /// In ru, this message translates to:
  /// **'МАГАЗИН'**
  String get gameParkingSignShop;

  /// No description provided for @gameParkingSignWash.
  ///
  /// In ru, this message translates to:
  /// **'МОЙКА'**
  String get gameParkingSignWash;

  /// No description provided for @gameParkingSignOffice.
  ///
  /// In ru, this message translates to:
  /// **'БИЗНЕС-ЦЕНТР'**
  String get gameParkingSignOffice;

  /// No description provided for @gameParkingSignStation.
  ///
  /// In ru, this message translates to:
  /// **'ВОКЗАЛ'**
  String get gameParkingSignStation;

  /// No description provided for @gameParkingSignCafe.
  ///
  /// In ru, this message translates to:
  /// **'КАФЕ'**
  String get gameParkingSignCafe;

  /// No description provided for @gameParkingSignExam.
  ///
  /// In ru, this message translates to:
  /// **'АВТОДРОМ'**
  String get gameParkingSignExam;

  /// No description provided for @gameParkingSignExit.
  ///
  /// In ru, this message translates to:
  /// **'ВЫХОД'**
  String get gameParkingSignExit;

  /// No description provided for @gameParkingSignMall.
  ///
  /// In ru, this message translates to:
  /// **'ТОРГОВЫЙ ЦЕНТР'**
  String get gameParkingSignMall;

  /// No description provided for @gameParkingSignSchoolBuilding.
  ///
  /// In ru, this message translates to:
  /// **'ШКОЛА'**
  String get gameParkingSignSchoolBuilding;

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

  /// No description provided for @checkoutPaid.
  ///
  /// In ru, this message translates to:
  /// **'Оплата подтверждена. Премиум подключён к вашему аккаунту.'**
  String get checkoutPaid;

  /// No description provided for @checkoutReturn.
  ///
  /// In ru, this message translates to:
  /// **'Откройте приложение на телефоне и войдите в указанный выше аккаунт. При подключении к интернету статус обновится автоматически. Эту страницу можно закрыть.'**
  String get checkoutReturn;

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

  /// No description provided for @checkoutDurationMonth.
  ///
  /// In ru, this message translates to:
  /// **'30 дней доступа'**
  String get checkoutDurationMonth;

  /// No description provided for @checkoutDurationQuarter.
  ///
  /// In ru, this message translates to:
  /// **'90 дней доступа'**
  String get checkoutDurationQuarter;

  /// No description provided for @checkoutDurationHalfYear.
  ///
  /// In ru, this message translates to:
  /// **'180 дней доступа'**
  String get checkoutDurationHalfYear;

  /// No description provided for @paywallEveryMonth.
  ///
  /// In ru, this message translates to:
  /// **'каждый месяц'**
  String get paywallEveryMonth;

  /// No description provided for @paywallEveryHalfYear.
  ///
  /// In ru, this message translates to:
  /// **'каждые 6 месяцев'**
  String get paywallEveryHalfYear;

  /// No description provided for @checkoutYandex.
  ///
  /// In ru, this message translates to:
  /// **'Яндекс ID'**
  String get checkoutYandex;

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

  /// No description provided for @referralSettingsSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'2 дня Премиума каждому'**
  String get referralSettingsSubtitle;

  /// No description provided for @referralPlansTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ввести промокод'**
  String get referralPlansTitle;

  /// No description provided for @referralPlansSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Код друга или код из акции'**
  String get referralPlansSubtitle;

  /// No description provided for @referralModalTitle.
  ///
  /// In ru, this message translates to:
  /// **'2 дня Премиума каждому'**
  String get referralModalTitle;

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

  /// No description provided for @referralEnterCodeTitle.
  ///
  /// In ru, this message translates to:
  /// **'Код от друга'**
  String get referralEnterCodeTitle;

  /// No description provided for @referralEnterCodeHint.
  ///
  /// In ru, this message translates to:
  /// **'Код или ссылка'**
  String get referralEnterCodeHint;

  /// No description provided for @referralCodeOnce.
  ///
  /// In ru, this message translates to:
  /// **'Один код на аккаунт'**
  String get referralCodeOnce;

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
  /// **'ПДД Россия: {days, plural, one{{days} день} few{{days} дня} many{{days} дней} other{{days} дня}} Премиума по коду {code}. Введите код в настройках приложения или откройте ссылку: {link}'**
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

  /// No description provided for @promoDescription.
  ///
  /// In ru, this message translates to:
  /// **'Код друга или код из акции'**
  String get promoDescription;

  /// No description provided for @promoTerms.
  ///
  /// In ru, this message translates to:
  /// **'Код друга — один раз, в первые 7 дней после регистрации.'**
  String get promoTerms;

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
  /// **'ПДД Россия 2027'**
  String get appName;

  /// No description provided for @roadSignsFolkPrompt.
  ///
  /// In ru, this message translates to:
  /// **'Какой знак в народе называют «{name}»?'**
  String roadSignsFolkPrompt(String name);

  /// No description provided for @roadSignsTitlePrompt.
  ///
  /// In ru, this message translates to:
  /// **'Какой из этих знаков — «{title}»?'**
  String roadSignsTitlePrompt(String title);

  /// No description provided for @roadSignsMeaningPrompt.
  ///
  /// In ru, this message translates to:
  /// **'Какой из этих знаков означает: «{meaning}»?'**
  String roadSignsMeaningPrompt(String meaning);

  /// No description provided for @roadSignsMeaning2_1.
  ///
  /// In ru, this message translates to:
  /// **'Предоставляет право преимущественного проезда нерегулируемых перекрестков'**
  String get roadSignsMeaning2_1;

  /// No description provided for @roadSignsMeaning2_2.
  ///
  /// In ru, this message translates to:
  /// **'Обозначает конец дороги с преимущественным правом проезда'**
  String get roadSignsMeaning2_2;

  /// No description provided for @roadSignsMeaning2_4.
  ///
  /// In ru, this message translates to:
  /// **'Обязывает уступить дорогу ТС на пересекаемой дороге'**
  String get roadSignsMeaning2_4;

  /// No description provided for @roadSignsMeaning2_5.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает движение без обязательной остановки перед стоп-линией'**
  String get roadSignsMeaning2_5;

  /// No description provided for @roadSignsMeaning2_6.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает въезд на узкий участок дороги, если это затруднит встречное движение'**
  String get roadSignsMeaning2_6;

  /// No description provided for @roadSignsMeaning2_7.
  ///
  /// In ru, this message translates to:
  /// **'Предоставляет преимущество по отношению к встречным ТС на узком участке дороги'**
  String get roadSignsMeaning2_7;

  /// No description provided for @roadSignsMeaning3_1.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает въезд всех транспортных средств в данном направлении'**
  String get roadSignsMeaning3_1;

  /// No description provided for @roadSignsMeaning3_2.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает движение всех транспортных средств в обоих направлениях'**
  String get roadSignsMeaning3_2;

  /// No description provided for @roadSignsMeaning3_3.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает движение любых механических транспортных средств'**
  String get roadSignsMeaning3_3;

  /// No description provided for @roadSignsMeaning3_4.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает движение грузовиков с разрешенной максимальной массой более 3,5 т'**
  String get roadSignsMeaning3_4;

  /// No description provided for @roadSignsMeaning3_5.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает движение мотоциклов любого типа'**
  String get roadSignsMeaning3_5;

  /// No description provided for @roadSignsMeaning3_6.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает движение любых тракторов и самоходных машин'**
  String get roadSignsMeaning3_6;

  /// No description provided for @roadSignsMeaning3_7.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает движение грузовиков и тракторов с любыми прицепами, а также буксировку'**
  String get roadSignsMeaning3_7;

  /// No description provided for @roadSignsMeaning3_10.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает перемещение пешеходов, а также лиц на СИМ'**
  String get roadSignsMeaning3_10;

  /// No description provided for @roadSignsMeaning3_18_1.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает поворот направо на ближайшем пересечении дорог'**
  String get roadSignsMeaning3_18_1;

  /// No description provided for @roadSignsMeaning3_18_2.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает поворот налево на ближайшем пересечении дорог'**
  String get roadSignsMeaning3_18_2;

  /// No description provided for @roadSignsMeaning3_19.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает только разворот (при этом поворот налево разрешен)'**
  String get roadSignsMeaning3_19;

  /// No description provided for @roadSignsMeaning3_20.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает обгон транспортных средств, кроме тихоходных и двухколесных'**
  String get roadSignsMeaning3_20;

  /// No description provided for @roadSignsMeaning3_22.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает грузовым авто с массой более 3,5 т обгон любых ТС'**
  String get roadSignsMeaning3_22;

  /// No description provided for @roadSignsMeaning3_24.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает движение со скоростью выше числа, указанного на знаке'**
  String get roadSignsMeaning3_24;

  /// No description provided for @roadSignsMeaning3_27.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает как остановку, так и стоянку любых транспортных средств'**
  String get roadSignsMeaning3_27;

  /// No description provided for @roadSignsMeaning3_28.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает исключительно стоянку ТС (кратковременная остановка разрешена)'**
  String get roadSignsMeaning3_28;

  /// No description provided for @roadSignsMeaning4_1_1.
  ///
  /// In ru, this message translates to:
  /// **'Предписывает двигаться только прямо'**
  String get roadSignsMeaning4_1_1;

  /// No description provided for @roadSignsMeaning4_1_2.
  ///
  /// In ru, this message translates to:
  /// **'Предписывает двигаться только направо'**
  String get roadSignsMeaning4_1_2;

  /// No description provided for @roadSignsMeaning4_1_3.
  ///
  /// In ru, this message translates to:
  /// **'Предписывает двигаться только налево или на разворот'**
  String get roadSignsMeaning4_1_3;

  /// No description provided for @roadSignsMeaning4_1_4.
  ///
  /// In ru, this message translates to:
  /// **'Предписывает двигаться только прямо или направо'**
  String get roadSignsMeaning4_1_4;

  /// No description provided for @roadSignsMeaning4_1_5.
  ///
  /// In ru, this message translates to:
  /// **'Предписывает двигаться только прямо или налево (а также на разворот)'**
  String get roadSignsMeaning4_1_5;

  /// No description provided for @roadSignsMeaning4_1_6.
  ///
  /// In ru, this message translates to:
  /// **'Предписывает двигаться только направо или налево (а также на разворот)'**
  String get roadSignsMeaning4_1_6;

  /// No description provided for @roadSignsMeaning4_2_1.
  ///
  /// In ru, this message translates to:
  /// **'Разрешает объезд препятствия только с правой стороны'**
  String get roadSignsMeaning4_2_1;

  /// No description provided for @roadSignsMeaning4_2_2.
  ///
  /// In ru, this message translates to:
  /// **'Разрешает объезд препятствия только с левой стороны'**
  String get roadSignsMeaning4_2_2;

  /// No description provided for @roadSignsMeaning4_2_3.
  ///
  /// In ru, this message translates to:
  /// **'Разрешает объезд препятствия с любой удобной стороны'**
  String get roadSignsMeaning4_2_3;

  /// No description provided for @roadSignsMeaning4_3.
  ///
  /// In ru, this message translates to:
  /// **'Предписывает движение по кругу в направлении стрелок'**
  String get roadSignsMeaning4_3;

  /// No description provided for @roadSignsMeaning4_6.
  ///
  /// In ru, this message translates to:
  /// **'Запрещает движение со скоростью менее указанной на знаке'**
  String get roadSignsMeaning4_6;

  /// No description provided for @roadSignsMeaning5_1.
  ///
  /// In ru, this message translates to:
  /// **'Обозначает дорогу с высшим скоростным режимом для автомобилей'**
  String get roadSignsMeaning5_1;

  /// No description provided for @roadSignsMeaning5_3.
  ///
  /// In ru, this message translates to:
  /// **'Обозначает дорогу только для автомобилей, автобусов и мотоциклов'**
  String get roadSignsMeaning5_3;

  /// No description provided for @roadSignsMeaning5_5.
  ///
  /// In ru, this message translates to:
  /// **'Обозначает дорогу с движением по всей ширине в одну сторону'**
  String get roadSignsMeaning5_5;

  /// No description provided for @roadSignsMeaning5_11_1.
  ///
  /// In ru, this message translates to:
  /// **'Обозначает дорогу с полосой для встречного маршрутного транспорта'**
  String get roadSignsMeaning5_11_1;

  /// No description provided for @roadSignsMeaning5_14_1.
  ///
  /// In ru, this message translates to:
  /// **'Обозначает специальную выделенную полосу для маршрутного транспорта'**
  String get roadSignsMeaning5_14_1;

  /// No description provided for @roadSignsMeaning5_19_1.
  ///
  /// In ru, this message translates to:
  /// **'Обозначает место организованного наземного перехода дороги'**
  String get roadSignsMeaning5_19_1;

  /// No description provided for @roadSignsMeaning5_20.
  ///
  /// In ru, this message translates to:
  /// **'Обозначает точные границы искусственной неровности'**
  String get roadSignsMeaning5_20;

  /// No description provided for @roadSignsMeaning5_21.
  ///
  /// In ru, this message translates to:
  /// **'Обозначает въезд на территорию с особым режимом для пешеходов'**
  String get roadSignsMeaning5_21;

  /// No description provided for @roadSignsMeaning5_27.
  ///
  /// In ru, this message translates to:
  /// **'Обозначает начало участка с запретом стоянки'**
  String get roadSignsMeaning5_27;

  /// No description provided for @roadSignsMeaning5_31.
  ///
  /// In ru, this message translates to:
  /// **'Обозначает начало участка с лимитом максимальной скорости'**
  String get roadSignsMeaning5_31;

  /// No description provided for @roadSignsMeaning6_4.
  ///
  /// In ru, this message translates to:
  /// **'Обозначает площадку для стоянки (парковки) автомобилей'**
  String get roadSignsMeaning6_4;

  /// No description provided for @roadSignsMeaning6_8_1.
  ///
  /// In ru, this message translates to:
  /// **'Обозначает дорогу, не имеющую сквозного проезда'**
  String get roadSignsMeaning6_8_1;

  /// No description provided for @roadSignsMeaning6_16.
  ///
  /// In ru, this message translates to:
  /// **'Указывает место остановки перед светофором или регулировщиком'**
  String get roadSignsMeaning6_16;

  /// No description provided for @roadSignsMeaning8_8.
  ///
  /// In ru, this message translates to:
  /// **'Указывает, что услуги предоставляются исключительно за плату'**
  String get roadSignsMeaning8_8;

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

  /// No description provided for @homeWidgetDescription.
  ///
  /// In ru, this message translates to:
  /// **'Текущая серия и личный рекорд на главном экране.'**
  String get homeWidgetDescription;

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

  /// No description provided for @homeWidgetFlameName.
  ///
  /// In ru, this message translates to:
  /// **'Серия · Огонёк'**
  String get homeWidgetFlameName;

  /// No description provided for @homeWidgetFlameDescription.
  ///
  /// In ru, this message translates to:
  /// **'Дни подряд и личный рекорд. В широком виджете видны занятия за последние семь дней.'**
  String get homeWidgetFlameDescription;

  /// No description provided for @homeWidgetMinimalName.
  ///
  /// In ru, this message translates to:
  /// **'Серия · Минимал'**
  String get homeWidgetMinimalName;

  /// No description provided for @homeWidgetMinimalDescription.
  ///
  /// In ru, this message translates to:
  /// **'Лаконичная серия и рекорд. Фон меняется после занятия.'**
  String get homeWidgetMinimalDescription;

  /// No description provided for @homeWidgetRecordName.
  ///
  /// In ru, this message translates to:
  /// **'Серия · Рекорд'**
  String get homeWidgetRecordName;

  /// No description provided for @homeWidgetRecordDescription.
  ///
  /// In ru, this message translates to:
  /// **'Серия, рекорд и прогресс. Оранжевый фон за занятие сегодня.'**
  String get homeWidgetRecordDescription;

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

  /// No description provided for @gamePaintGoldMetallic.
  ///
  /// In ru, this message translates to:
  /// **'золотой металлик'**
  String get gamePaintGoldMetallic;

  /// No description provided for @gamePaintCarbon.
  ///
  /// In ru, this message translates to:
  /// **'карбон'**
  String get gamePaintCarbon;

  /// No description provided for @gamePaintRuby.
  ///
  /// In ru, this message translates to:
  /// **'рубиновый'**
  String get gamePaintRuby;

  /// No description provided for @gameGaragePaintSeasonHint.
  ///
  /// In ru, this message translates to:
  /// **'Откроется за Топ-{rank} сезона'**
  String gameGaragePaintSeasonHint(int rank);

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

  /// No description provided for @gameRankPending.
  ///
  /// In ru, this message translates to:
  /// **'Игровые очки ждут отправки. Повторим автоматически.'**
  String get gameRankPending;

  /// No description provided for @gameRankUnverified.
  ///
  /// In ru, this message translates to:
  /// **'Последний результат игры сохранён на устройстве. Рейтинг его не засчитал.'**
  String get gameRankUnverified;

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

  /// No description provided for @ratingTabSeason.
  ///
  /// In ru, this message translates to:
  /// **'Сезон'**
  String get ratingTabSeason;

  /// No description provided for @ratingTabSchool.
  ///
  /// In ru, this message translates to:
  /// **'Моя группа'**
  String get ratingTabSchool;

  /// No description provided for @ratingSeasonTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сезон · {season}'**
  String ratingSeasonTitle(String season);

  /// No description provided for @ratingHallOfFame.
  ///
  /// In ru, this message translates to:
  /// **'Зал славы'**
  String get ratingHallOfFame;

  /// No description provided for @ratingHallOfFameEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Зал славы появится после завершения первого сезона'**
  String get ratingHallOfFameEmpty;

  /// No description provided for @ratingDailyProgress.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня: {points} · Игры {runs}/4 ({percent}%)'**
  String ratingDailyProgress(String points, int runs, int percent);

  /// No description provided for @ratingComboDone.
  ///
  /// In ru, this message translates to:
  /// **'Комбо дня ✓'**
  String get ratingComboDone;

  /// No description provided for @ratingComboPending.
  ///
  /// In ru, this message translates to:
  /// **'Комбо дня: учёба + игра (+150)'**
  String get ratingComboPending;

  /// No description provided for @ratingZonePromote.
  ///
  /// In ru, this message translates to:
  /// **'Зона повышения'**
  String get ratingZonePromote;

  /// No description provided for @ratingZoneStay.
  ///
  /// In ru, this message translates to:
  /// **'Сохранение лиги'**
  String get ratingZoneStay;

  /// No description provided for @ratingZoneDemote.
  ///
  /// In ru, this message translates to:
  /// **'Зона вылета'**
  String get ratingZoneDemote;

  /// No description provided for @ratingCohortJoinHint.
  ///
  /// In ru, this message translates to:
  /// **'Решите билет или сыграйте, чтобы попасть в рейтинг этой недели.'**
  String get ratingCohortJoinHint;

  /// No description provided for @ratingModeWeek.
  ///
  /// In ru, this message translates to:
  /// **'Неделя'**
  String get ratingModeWeek;

  /// No description provided for @ratingModeMonth.
  ///
  /// In ru, this message translates to:
  /// **'Месяц'**
  String get ratingModeMonth;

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
  /// **'Войдите в аккаунт, чтобы копить очки за игры и билеты, подниматься по лигам и получать призы'**
  String get ratingGuestHint;

  /// No description provided for @ratingSignInAction.
  ///
  /// In ru, this message translates to:
  /// **'Войти и начать'**
  String get ratingSignInAction;

  /// No description provided for @ratingHowItWorks.
  ///
  /// In ru, this message translates to:
  /// **'Как начисляются очки'**
  String get ratingHowItWorks;

  /// No description provided for @ratingRulesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Правила рейтинга'**
  String get ratingRulesTitle;

  /// No description provided for @ratingRulesBody.
  ///
  /// In ru, this message translates to:
  /// **'• Учёба: новые вопросы (+15), билеты (+120 / +250), ошибки (+30) и экзамен (+250 / +400).\n• Игры: очки за заезды (до 2 500/день).\n• Бонусы: +150 за «Комбо дня» (учёба + игра) и серия дней до ×1.30.\n• Лиги и сезон: 6 лиг с еженедельными группами; сезон длится месяц.'**
  String get ratingRulesBody;

  /// No description provided for @ratingSeasonRewardsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Награды за Топ-5 сезона'**
  String get ratingSeasonRewardsTitle;

  /// No description provided for @ratingSeasonRewardsSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Призы начисляются в конце месяца; за лиги и недели наград нет'**
  String get ratingSeasonRewardsSubtitle;

  /// No description provided for @ratingSeasonRewardsTop3Places.
  ///
  /// In ru, this message translates to:
  /// **'1–3 место'**
  String get ratingSeasonRewardsTop3Places;

  /// No description provided for @ratingSeasonRewardsTop3Desc.
  ///
  /// In ru, this message translates to:
  /// **'Значок Зала славы «Топ-3» и 3 покраски Гаража: золото, карбон и рубин'**
  String get ratingSeasonRewardsTop3Desc;

  /// No description provided for @ratingSeasonRewardsTop5Places.
  ///
  /// In ru, this message translates to:
  /// **'4–5 место'**
  String get ratingSeasonRewardsTop5Places;

  /// No description provided for @ratingSeasonRewardsTop5Desc.
  ///
  /// In ru, this message translates to:
  /// **'Значок Зала славы «Топ-5» и 2 покраски Гаража: золото и карбон'**
  String get ratingSeasonRewardsTop5Desc;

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

  /// No description provided for @ratingResultFuelBoost.
  ///
  /// In ru, this message translates to:
  /// **'Безлимит «Живого города» на {hours} ч'**
  String ratingResultFuelBoost(int hours);

  /// No description provided for @ratingResultPaintUnlocked.
  ///
  /// In ru, this message translates to:
  /// **'Открыта покраска в Гараже: {paint}'**
  String ratingResultPaintUnlocked(String paint);

  /// No description provided for @ratingResultContinue.
  ///
  /// In ru, this message translates to:
  /// **'Отлично!'**
  String get ratingResultContinue;

  /// No description provided for @ratingProfileCardTitle.
  ///
  /// In ru, this message translates to:
  /// **'Лига и трофеи'**
  String get ratingProfileCardTitle;

  /// No description provided for @ratingMedalsSummary.
  ///
  /// In ru, this message translates to:
  /// **'Медали: 🥇 {gold} · 🥈 {silver} · 🥉 {bronze}'**
  String ratingMedalsSummary(int gold, int silver, int bronze);

  /// No description provided for @ratingBestSeasonRank.
  ///
  /// In ru, this message translates to:
  /// **'Лучший сезон: #{rank}'**
  String ratingBestSeasonRank(int rank);

  /// No description provided for @ratingFuelBoostBadge.
  ///
  /// In ru, this message translates to:
  /// **'Безлимит топлива: ещё {hours} ч'**
  String ratingFuelBoostBadge(int hours);

  /// No description provided for @ratingHomeLeaguePlace.
  ///
  /// In ru, this message translates to:
  /// **'{league} · #{rank}'**
  String ratingHomeLeaguePlace(String league, int rank);

  /// No description provided for @ratingHomeLeagueStart.
  ///
  /// In ru, this message translates to:
  /// **'Лига «{league}»'**
  String ratingHomeLeagueStart(String league);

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

  /// No description provided for @ratingTodayPoints.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня: +{points}'**
  String ratingTodayPoints(String points);

  /// No description provided for @ratingComboShort.
  ///
  /// In ru, this message translates to:
  /// **'Комбо +150'**
  String get ratingComboShort;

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

  /// No description provided for @ratingTop5Prizes.
  ///
  /// In ru, this message translates to:
  /// **'Призы Топ-5'**
  String get ratingTop5Prizes;

  /// No description provided for @ratingRuleStudyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Учёба'**
  String get ratingRuleStudyTitle;

  /// No description provided for @ratingRuleStudyDesc.
  ///
  /// In ru, this message translates to:
  /// **'Новые вопросы (+15), билеты (+120 / +250), ошибки (+30) и экзамен (+250 / +400)'**
  String get ratingRuleStudyDesc;

  /// No description provided for @ratingRuleGamesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Игры'**
  String get ratingRuleGamesTitle;

  /// No description provided for @ratingRuleGamesDesc.
  ///
  /// In ru, this message translates to:
  /// **'Очки за «Живой город» и мини-игры — до 2 500 в день'**
  String get ratingRuleGamesDesc;

  /// No description provided for @ratingRuleBonusTitle.
  ///
  /// In ru, this message translates to:
  /// **'Комбо и серия'**
  String get ratingRuleBonusTitle;

  /// No description provided for @ratingRuleBonusDesc.
  ///
  /// In ru, this message translates to:
  /// **'+150 за учёбу и игру в один день и бонус серии до ×1.3'**
  String get ratingRuleBonusDesc;

  /// No description provided for @ratingRuleLeaguesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Лиги и сезон'**
  String get ratingRuleLeaguesTitle;

  /// No description provided for @ratingRuleLeaguesDesc.
  ///
  /// In ru, this message translates to:
  /// **'6 лиг каждую неделю. Топ-5 месяца получает значок Зала славы и покраски в Гараж'**
  String get ratingRuleLeaguesDesc;

  /// No description provided for @ratingMetricPlace.
  ///
  /// In ru, this message translates to:
  /// **'Место'**
  String get ratingMetricPlace;

  /// No description provided for @ratingMetricCombo.
  ///
  /// In ru, this message translates to:
  /// **'Комбо'**
  String get ratingMetricCombo;

  /// No description provided for @ratingMetricFuel.
  ///
  /// In ru, this message translates to:
  /// **'Топливо'**
  String get ratingMetricFuel;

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

  /// No description provided for @ratingWeekScoreLabel.
  ///
  /// In ru, this message translates to:
  /// **'за неделю'**
  String get ratingWeekScoreLabel;

  /// No description provided for @ratingSeasonScoreLabel.
  ///
  /// In ru, this message translates to:
  /// **'за сезон'**
  String get ratingSeasonScoreLabel;

  /// No description provided for @ratingEndsInDays.
  ///
  /// In ru, this message translates to:
  /// **'{days} дн.'**
  String ratingEndsInDays(int days);

  /// No description provided for @ratingFuelBoostShort.
  ///
  /// In ru, this message translates to:
  /// **'{hours} ч'**
  String ratingFuelBoostShort(int hours);

  /// No description provided for @ratingLeagueOfTotal.
  ///
  /// In ru, this message translates to:
  /// **'{tier} из {total}'**
  String ratingLeagueOfTotal(int tier, int total);

  /// No description provided for @ratingRuleNewQuestions.
  ///
  /// In ru, this message translates to:
  /// **'Новые вопросы'**
  String get ratingRuleNewQuestions;

  /// No description provided for @ratingRuleTicketsPass.
  ///
  /// In ru, this message translates to:
  /// **'Билет / без ошибок'**
  String get ratingRuleTicketsPass;

  /// No description provided for @ratingRuleMistakeFix.
  ///
  /// In ru, this message translates to:
  /// **'Работа над ошибками'**
  String get ratingRuleMistakeFix;

  /// No description provided for @ratingRuleExamPass.
  ///
  /// In ru, this message translates to:
  /// **'Экзамен / без ошибок'**
  String get ratingRuleExamPass;

  /// No description provided for @ratingRuleGamesCap.
  ///
  /// In ru, this message translates to:
  /// **'До 2 500 / день'**
  String get ratingRuleGamesCap;

  /// No description provided for @ratingRuleComboLabel.
  ///
  /// In ru, this message translates to:
  /// **'Учёба + игра'**
  String get ratingRuleComboLabel;

  /// No description provided for @ratingRuleStreakLabel.
  ///
  /// In ru, this message translates to:
  /// **'Серия дней'**
  String get ratingRuleStreakLabel;

  /// No description provided for @ratingRuleStreakValue.
  ///
  /// In ru, this message translates to:
  /// **'до ×1.3'**
  String get ratingRuleStreakValue;

  /// No description provided for @ratingRuleLeaguesWeekly.
  ///
  /// In ru, this message translates to:
  /// **'6 лиг'**
  String get ratingRuleLeaguesWeekly;

  /// No description provided for @ratingRuleLeaguesWeeklyValue.
  ///
  /// In ru, this message translates to:
  /// **'раз в неделю'**
  String get ratingRuleLeaguesWeeklyValue;

  /// No description provided for @ratingRuleSeasonTop5.
  ///
  /// In ru, this message translates to:
  /// **'Сезон · Топ-5'**
  String get ratingRuleSeasonTop5;

  /// No description provided for @ratingRuleSeasonTop5Value.
  ///
  /// In ru, this message translates to:
  /// **'значок и покраски'**
  String get ratingRuleSeasonTop5Value;

  /// No description provided for @ratingRewardTop3Badge.
  ///
  /// In ru, this message translates to:
  /// **'Значок Топ-3'**
  String get ratingRewardTop3Badge;

  /// No description provided for @ratingRewardTop5Badge.
  ///
  /// In ru, this message translates to:
  /// **'Значок Топ-5'**
  String get ratingRewardTop5Badge;

  /// No description provided for @ratingRuleGamesAndBonuses.
  ///
  /// In ru, this message translates to:
  /// **'Игры и бонусы'**
  String get ratingRuleGamesAndBonuses;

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

  /// No description provided for @gameGaragePaintLeagueHint.
  ///
  /// In ru, this message translates to:
  /// **'Откроется в лиге «{league}»'**
  String gameGaragePaintLeagueHint(String league);

  /// No description provided for @ratingLeaguesAction.
  ///
  /// In ru, this message translates to:
  /// **'Лиги'**
  String get ratingLeaguesAction;

  /// No description provided for @ratingLeaguesSheetTitle.
  ///
  /// In ru, this message translates to:
  /// **'Лиги и награды'**
  String get ratingLeaguesSheetTitle;

  /// No description provided for @ratingLeagueBannerMeta.
  ///
  /// In ru, this message translates to:
  /// **'Лига {tier} из {total} · {timeLeft}'**
  String ratingLeagueBannerMeta(int tier, int total, String timeLeft);

  /// No description provided for @ratingLeagueStep.
  ///
  /// In ru, this message translates to:
  /// **'Лига {tier}'**
  String ratingLeagueStep(int tier);

  /// No description provided for @ratingLeagueCurrentBadge.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас'**
  String get ratingLeagueCurrentBadge;

  /// No description provided for @ratingLeaguesResetNote.
  ///
  /// In ru, this message translates to:
  /// **'Итоги в воскресенье в 23:59 МСК'**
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

  /// No description provided for @ratingActionPlay.
  ///
  /// In ru, this message translates to:
  /// **'Играть'**
  String get ratingActionPlay;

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

  /// No description provided for @ratingLeagueGarageReward.
  ///
  /// In ru, this message translates to:
  /// **'Цвет авто: {paint}'**
  String ratingLeagueGarageReward(String paint);

  /// No description provided for @ratingLeagueRewardUnlocked.
  ///
  /// In ru, this message translates to:
  /// **'Открыто'**
  String get ratingLeagueRewardUnlocked;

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
  /// **'Карта РФ'**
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
  /// **'Сдайте теорию {office}\nс первого раза'**
  String onboardingHeroTitle(String office);

  /// No description provided for @onboardingHeroSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'{questions} вопросов 2027 с разборами, без рекламы'**
  String onboardingHeroSubtitle(int questions);

  /// No description provided for @onboardingSmartTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сразу видно,\nчто подтянуть'**
  String get onboardingSmartTitle;

  /// No description provided for @onboardingSmartSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'{topics} тем, разбор ошибок, 3D-город и 6 игр'**
  String onboardingSmartSubtitle(int topics);

  /// No description provided for @onboardingProgressExample.
  ///
  /// In ru, this message translates to:
  /// **'Пример прогресса'**
  String get onboardingProgressExample;

  /// No description provided for @onboardingTopicCrossroads.
  ///
  /// In ru, this message translates to:
  /// **'Проезд перекрёстков'**
  String get onboardingTopicCrossroads;

  /// No description provided for @onboardingTopicRegulator.
  ///
  /// In ru, this message translates to:
  /// **'Сигналы регулировщика'**
  String get onboardingTopicRegulator;

  /// No description provided for @onboardingTopicParking.
  ///
  /// In ru, this message translates to:
  /// **'Остановка и стоянка'**
  String get onboardingTopicParking;

  /// No description provided for @onboardingTopicSigns.
  ///
  /// In ru, this message translates to:
  /// **'Дорожные знаки'**
  String get onboardingTopicSigns;

  /// No description provided for @onboardingTopicScore.
  ///
  /// In ru, this message translates to:
  /// **'{done} из {total}'**
  String onboardingTopicScore(int done, int total);

  /// No description provided for @onboardingSetupTitle.
  ///
  /// In ru, this message translates to:
  /// **'Категория и темп'**
  String get onboardingSetupTitle;

  /// No description provided for @onboardingSetupPaceOnlyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Темп занятий'**
  String get onboardingSetupPaceOnlyTitle;

  /// No description provided for @onboardingCategorySection.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get onboardingCategorySection;

  /// No description provided for @onboardingCategoryAbTitle.
  ///
  /// In ru, this message translates to:
  /// **'A, B'**
  String get onboardingCategoryAbTitle;

  /// No description provided for @onboardingCategoryAbSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Легковые и мото'**
  String get onboardingCategoryAbSubtitle;

  /// No description provided for @onboardingCategoryCdTitle.
  ///
  /// In ru, this message translates to:
  /// **'C, D'**
  String get onboardingCategoryCdTitle;

  /// No description provided for @onboardingCategoryCdSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Грузовики и автобусы'**
  String get onboardingCategoryCdSubtitle;

  /// No description provided for @onboardingPaceSection.
  ///
  /// In ru, this message translates to:
  /// **'Время в день'**
  String get onboardingPaceSection;

  /// No description provided for @onboardingPaceMinutes.
  ///
  /// In ru, this message translates to:
  /// **'{minutes} мин в день'**
  String onboardingPaceMinutes(int minutes);

  /// No description provided for @onboardingPaceCalmSub.
  ///
  /// In ru, this message translates to:
  /// **'~4 недели'**
  String get onboardingPaceCalmSub;

  /// No description provided for @onboardingPaceOptimalSub.
  ///
  /// In ru, this message translates to:
  /// **'~18 дней'**
  String get onboardingPaceOptimalSub;

  /// No description provided for @onboardingPaceIntensiveSub.
  ///
  /// In ru, this message translates to:
  /// **'~10 дней'**
  String get onboardingPaceIntensiveSub;

  /// No description provided for @onboardingPlanReadyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Примерный план\nдо {date}'**
  String onboardingPlanReadyTitle(String date);

  /// No description provided for @onboardingPlanReadySubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Категория {category} · {minutes} мин в день'**
  String onboardingPlanReadySubtitle(String category, int minutes);

  /// No description provided for @onboardingPlanReadyPaceOnlySubtitle.
  ///
  /// In ru, this message translates to:
  /// **'{minutes} мин в день'**
  String onboardingPlanReadyPaceOnlySubtitle(int minutes);

  /// No description provided for @onboardingPlanItemTickets.
  ///
  /// In ru, this message translates to:
  /// **'{tickets} билетов и {questions} вопросов 2027'**
  String onboardingPlanItemTickets(int tickets, int questions);

  /// No description provided for @onboardingPlanItemExam.
  ///
  /// In ru, this message translates to:
  /// **'Экзамен как в {office}: +{extra} вопросов за ошибку'**
  String onboardingPlanItemExam(String office, int extra);

  /// No description provided for @onboardingPlanItemOffline.
  ///
  /// In ru, this message translates to:
  /// **'Билеты доступны офлайн и без рекламы'**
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
      <String>['en', 'kk', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'kk':
      return AppLocalizationsKk();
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
