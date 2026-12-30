// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get premiumTrialButton => 'Попробовать 3 дня бесплатно';

  @override
  String premiumTrialTerms(String price, String store) {
    return 'Первые 3 дня бесплатно. Затем $price каждые 3 месяца с автопродлением. Отмените подписку заранее в $store, чтобы избежать списания.';
  }

  @override
  String get premiumOfferChanged =>
      'Условия изменились. Проверьте цену и подтвердите ещё раз.';

  @override
  String premiumExistingOrder(String plan, String price) {
    return 'Ранее созданный заказ: $plan · $price';
  }

  @override
  String get exam => 'Экзамен';

  @override
  String get topics => 'Темы';

  @override
  String get tickets => 'Билеты';

  @override
  String get studyStatistics => 'Статистика';

  @override
  String statisticsCorrectOf(int count, int total) {
    return 'Верно $count из $total';
  }

  @override
  String get statisticsByDay => 'Ответы по дням';

  @override
  String statisticsPeriod(int days) {
    return '$days дн.';
  }

  @override
  String statisticsPeriodTotal(int days) {
    return 'За $days дней';
  }

  @override
  String get statisticsToday => 'сегодня';

  @override
  String get statisticsYesterday => 'вчера';

  @override
  String get statisticsPassed => 'Сдано';

  @override
  String statisticsTicket(int number) {
    return 'Билет №$number';
  }

  @override
  String get statisticsAnswers => 'Ответов';

  @override
  String statisticsAllTopics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Все $count темы',
      many: 'Все $count тем',
      few: 'Все $count темы',
      one: 'Все темы ($count)',
    );
    return '$_temp0';
  }

  @override
  String get statisticsWrong => 'Неверно';

  @override
  String get statisticsUnanswered => 'Без ответа';

  @override
  String get passedQuestions => 'пройдено вопросов';

  @override
  String get passedTickets => 'билетов пройдено';

  @override
  String get examReadiness => 'Готовность к экзамену';

  @override
  String get training => 'Обучение';

  @override
  String get pdd => 'ПДД';

  @override
  String get signs => 'Знаки';

  @override
  String get video => 'Лента';

  @override
  String get rules => 'Правила';

  @override
  String get signsAndMarkup => 'Знаки и разметка';

  @override
  String get settings => 'Настройки';

  @override
  String get showHint => 'Показать подсказку';

  @override
  String get premiumBadgeShort => 'PRO';

  @override
  String get videoHint => 'Видеоразбор';

  @override
  String get videoHintShort => 'Видео';

  @override
  String get aiTutorPremiumRequired => 'ИИ-чат доступен с Премиумом';

  @override
  String get videoHintPremiumRequired => 'Видеоразбор доступен с Премиумом';

  @override
  String get videoHintSeek => 'Перемотка видео';

  @override
  String get videoHintError => 'Не удалось воспроизвести видео';

  @override
  String get videoHintPause => 'Пауза';

  @override
  String get videoHintResume => 'Продолжить';

  @override
  String get comment => 'Комментарий';

  @override
  String get pddPoints => 'Пункты ПДД';

  @override
  String get myAnswers => 'Мои ответы';

  @override
  String get favorites => 'Избранное';

  @override
  String get questionAddedToFavorites => 'Вопрос добавлен в Избранное';

  @override
  String get correctAnswer => 'Правильный ответ';

  @override
  String get yourAnswer => 'Ваш ответ';

  @override
  String get ticket => 'билет';

  @override
  String get question => 'вопрос';

  @override
  String get goalText =>
      'По мере обучения ваш прогресс будет заполняться. Ваша цель – все билеты должны быть заполнены!';

  @override
  String get goalTextTopics =>
      'По мере обучения ваш прогресс будет заполняться. Ваша цель – все темы должны быть заполнены!';

  @override
  String get confirmAnswer => 'Ответить';

  @override
  String get nextQuestion => 'Следующий вопрос';

  @override
  String get resetStats => 'Сбросить статистику';

  @override
  String get resetStatsConfirm =>
      'Вы уверены, что хотите сбросить всю статистику?';

  @override
  String get yes => 'Да';

  @override
  String get no => 'Нет';

  @override
  String get cancel => 'Отмена';

  @override
  String get back => 'Назад';

  @override
  String get category => 'Категория';

  @override
  String get categoryAB => 'AB';

  @override
  String get categoryCD => 'CD';

  @override
  String get sound => 'Звук';

  @override
  String get examPassed => 'Экзамен сдан!';

  @override
  String get examFailed => 'Экзамен не сдан';

  @override
  String get continueSession => 'Продолжить';

  @override
  String continueSessionSubtitle(String title, int index, int total) {
    return '$title · вопрос $index из $total';
  }

  @override
  String get continueSessionDismiss => 'Убрать';

  @override
  String get reportQuestionTooltip => 'Сообщить об ошибке';

  @override
  String get reportQuestionBody =>
      'Что не так с этим вопросом? Опечатка, неверный ответ, не та картинка — напишите своими словами.';

  @override
  String get reportQuestionHint => 'Например: в ответе Б опечатка';

  @override
  String get reportSend => 'Отправить';

  @override
  String get reportSending => 'Отправляем…';

  @override
  String get reportSent => 'Спасибо! Сообщение отправлено';

  @override
  String get reportFailed =>
      'Не удалось отправить. Проверьте интернет и попробуйте ещё раз';

  @override
  String get correctAnswers => 'Правильных ответов';

  @override
  String get wrongAnswers => 'Неправильных ответов';

  @override
  String shareCardCorrectWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'правильных',
      many: 'правильных',
      few: 'правильных',
      one: 'правильный',
    );
    return '$_temp0';
  }

  @override
  String shareCardWrongWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ошибок',
      many: 'ошибок',
      few: 'ошибки',
      one: 'ошибка',
    );
    return '$_temp0';
  }

  @override
  String get timeLeft => 'Осталось времени';

  @override
  String get minutes => 'мин';

  @override
  String get search => 'Поиск';

  @override
  String get noImage => 'Без картинки';

  @override
  String get mistakes => 'Ошибки';

  @override
  String progressRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'До экзамена осталось $count вопросов',
      many: 'До экзамена осталось $count вопросов',
      few: 'До экзамена осталось $count вопроса',
      one: 'До экзамена остался $count вопрос',
    );
    return '$_temp0';
  }

  @override
  String get progressDone => 'пройдено';

  @override
  String get progressCorrect => 'верно';

  @override
  String get progressWrong => 'ошибок';

  @override
  String get progressTickets => 'билетов';

  @override
  String progressStreakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дней',
      many: '$count дней',
      few: '$count дня',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String progressRecord(int count) {
    return 'Рекорд $count';
  }

  @override
  String get progressAllDone => 'Все вопросы пройдены верно';

  @override
  String get homePassedQuestions => 'Пройдено вопросов';

  @override
  String get homeCorrectSolved => 'Верно решено';

  @override
  String get homePassedTickets => 'Сдано билетов';

  @override
  String examQuestionsBadge(int count) {
    return '$count вопросов';
  }

  @override
  String examMinutesBadge(int count) {
    return '$count минут';
  }

  @override
  String examReadinessPercent(int percent) {
    return '$percent% Готовность к экзамену';
  }

  @override
  String get streakStart => 'Начните серию';

  @override
  String get streakStartHint =>
      'Начните тренировку или игру сегодня — зажжётся огонёк';

  @override
  String streakDaysWord(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'дней подряд',
      many: 'дней подряд',
      few: 'дня подряд',
      one: 'день подряд',
    );
    return '$_temp0';
  }

  @override
  String get studentSchoolTitle => 'Моя автошкола';

  @override
  String get studentSchoolJoinTitle => 'Вступление в группу';

  @override
  String get studentSchoolTeacher => 'Преподаватель';

  @override
  String get studentSchoolName => 'Ваше имя в группе';

  @override
  String get studentSchoolCode => 'Код группы';

  @override
  String get studentSchoolFind => 'Найти группу';

  @override
  String get studentSchoolCodeHint => 'Код из приглашения';

  @override
  String get studentSchoolJoin => 'Вступить в группу';

  @override
  String get studentSchoolTransfer => 'Перейти в эту группу';

  @override
  String studentSchoolTransferNote(String group) {
    return 'Вы выйдете из группы «$group».';
  }

  @override
  String get studentSchoolConsent =>
      'Разрешаю школе видеть мою историю занятий, включая ответы и пробные экзамены до вступления.';

  @override
  String get studentSchoolJoined => 'Вы в группе';

  @override
  String get studentSchoolStudy => 'Перейти к занятиям';

  @override
  String get studentSchoolLeave => 'Выйти из группы';

  @override
  String studentSchoolLeaveTitle(String group) {
    return 'Выйти из группы «$group»?';
  }

  @override
  String get studentSchoolLeaveNote =>
      'Школа потеряет доступ к вашей статистике.';

  @override
  String get studentSchoolAnother => 'Ввести другой код';

  @override
  String get studentSchoolUnavailable =>
      'Приглашение недействительно. Проверьте код или попросите у преподавателя новую ссылку.';

  @override
  String get studentSchoolConflict =>
      'Состав групп изменился. Проверьте группу и подтвердите ещё раз.';

  @override
  String get studentSchoolLimit =>
      'Слишком много попыток. Попробуйте через пять минут.';

  @override
  String get studentSchoolAccount => 'Аккаунт ПДД России';

  @override
  String get studentSchoolNameRequired => 'Укажите имя для списка группы.';

  @override
  String get schoolPortalLogin => 'Кабинет автошколы';

  @override
  String get schoolPortalBrand => 'ПДД России';

  @override
  String get schoolPortalEnter => 'Войти в кабинет';

  @override
  String get schoolPortalSwitch => 'Сменить аккаунт';

  @override
  String get continueButton => 'Продолжить';

  @override
  String get streakBarrierLabel => 'Серия';

  @override
  String get personalRecord => 'Личный рекорд';

  @override
  String get streakTitle => 'Серия дней';

  @override
  String get streakToday => 'Сегодня засчитано';

  @override
  String get streakTodayPending => 'Сегодня ещё не занимались';

  @override
  String get streakNewRecord => 'Новый рекорд';

  @override
  String streakNextGoal(int count, int goal) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ещё $count дня до $goal',
      many: 'Ещё $count дней до $goal',
      few: 'Ещё $count дня до $goal',
      one: 'Ещё $count день до $goal',
    );
    return '$_temp0';
  }

  @override
  String get streakGoalReached => 'Все цели взяты — держите темп';

  @override
  String streakCalendarMonthActiveDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дней с занятиями',
      many: '$count дней с занятиями',
      few: '$count дня с занятиями',
      one: '$count день с занятиями',
    );
    return '$_temp0';
  }

  @override
  String get streakCalendarPrevMonth => 'Предыдущий месяц';

  @override
  String get streakCalendarNextMonth => 'Следующий месяц';

  @override
  String get streakCalendarToday => 'Сегодня';

  @override
  String get streakCalendarStudied => 'День с занятием';

  @override
  String get weekdayMon => 'Пн';

  @override
  String get weekdayTue => 'Вт';

  @override
  String get weekdayWed => 'Ср';

  @override
  String get weekdayThu => 'Чт';

  @override
  String get weekdayFri => 'Пт';

  @override
  String get weekdaySat => 'Сб';

  @override
  String get weekdaySun => 'Вс';

  @override
  String get linkOpenFailed => 'Не удалось открыть ссылку';

  @override
  String get telegramOpenFailed => 'Не удалось открыть Telegram';

  @override
  String get techSupport => 'Тех. поддержка';

  @override
  String get termsOfUse => 'Условия использования';

  @override
  String get privacyPolicy => 'Политика конфиденциальности';

  @override
  String get preparation => 'Подготовка';

  @override
  String get soundsAndNotificationsSection => 'Звуки и уведомления';

  @override
  String get soundEffects => 'Звуки';

  @override
  String get voicePremium => 'Озвучка с Премиумом';

  @override
  String get voicePremiumRequired => 'Озвучка доступна с Премиумом';

  @override
  String get voiceSpeed => 'Скорость озвучки';

  @override
  String get voiceSpeedHint => 'Удерживайте, чтобы изменить скорость';

  @override
  String voiceSpeedValue(String speed) {
    return 'Скорость ${speed}x';
  }

  @override
  String get voiceSpeedDescription =>
      'Выберите удобный темп. Скорость сохранится для всех вопросов.';

  @override
  String get voicePlaybackUnavailable =>
      'Не удалось воспроизвести озвучку. Попробуйте ещё раз.';

  @override
  String get ticketCategorySetting => 'Категория билетов';

  @override
  String get ticketCategoryHint =>
      'A/B – легковые и мото, C/D – грузовые и автобусы';

  @override
  String get dataSection => 'Данные';

  @override
  String get resetStatsDetail =>
      'Будут удалены ответы, прогресс по билетам, результаты экзаменов, избранное, незаконченные занятия и марафоны в обеих категориях. Также сбросятся история занятий, текущая и лучшая серии дней и статистика достижений. После синхронизации сброс применится на других устройствах.';

  @override
  String get reset => 'Сбросить';

  @override
  String get statsReset => 'Статистика сброшена';

  @override
  String get searchByQuestionOrTopic => 'Поиск по вопросу или теме';

  @override
  String get emptyHere => 'Пока здесь пусто';

  @override
  String get favoritesEmptyHint =>
      'Отмечай сложные вопросы звёздочкой, и они будут собираться в одном месте для быстрого повторения.';

  @override
  String get favoritesSearchEmpty =>
      'По этому запросу ничего не найдено. Попробуй часть формулировки вопроса или название темы.';

  @override
  String get favoritesSubtitle => 'Личные сложные вопросы';

  @override
  String favoritesCountHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count вопросов',
      many: '$count вопросов',
      few: '$count вопроса',
      one: '$count вопрос',
    );
    return 'Сейчас в избранном $_temp0. Используй этот режим как персональную подборку перед экзаменом.';
  }

  @override
  String get practiceAllFavorites => 'Пройти всё избранное';

  @override
  String get noTopic => 'Без темы';

  @override
  String get favoriteQuestion => 'Избранный вопрос';

  @override
  String ticketNumber(Object number) {
    return 'Билет $number';
  }

  @override
  String get mistakesTitle => 'Работа над ошибками';

  @override
  String get noMistakesYet => 'Ошибок пока нет';

  @override
  String get mistakesEmptyHint =>
      'Когда появятся неверные ответы, здесь можно будет повторить ошибки и пройти общие тесты по слабым темам.';

  @override
  String get repeatAllMistakes => 'Повторить все ошибки';

  @override
  String get mistakeReview => 'Разбор ошибки';

  @override
  String get mistakeLabel => 'Ошибка';

  @override
  String get mistakesSmartSectionTitle => 'Тренировки по частым ошибкам';

  @override
  String get frequentMistakesTestTitle => 'Общий тест по частым ошибкам';

  @override
  String frequentMistakesTestSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count вопросов',
      many: '$count вопросов',
      few: '$count вопроса',
      one: '$count вопрос',
    );
    return '$_temp0 — слабые темы и похожие ситуации';
  }

  @override
  String get frequentMistakesDrillTitle => 'Сложные вопросы за всё время';

  @override
  String frequentMistakesDrillSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count вопросов',
      many: '$count вопросов',
      few: '$count вопроса',
      one: '$count вопрос',
    );
    return '$_temp0, в которых вы ошибались чаще всего';
  }

  @override
  String get weakTopicsTitle => 'Слабые темы';

  @override
  String get weakTopicsSubtitle => 'Общие тесты по проблемным правилам';

  @override
  String weakTopicMistakeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ошибок',
      many: '$count ошибок',
      few: '$count ошибки',
      one: '$count ошибка',
    );
    return '$_temp0';
  }

  @override
  String weakTopicTestMeta(int testCount, int totalCount) {
    return 'Тест: $testCount из $totalCount';
  }

  @override
  String weakTopicFullTestMeta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Тест: $count вопросов',
      many: 'Тест: $count вопросов',
      few: 'Тест: $count вопроса',
      one: 'Тест: $count вопрос',
    );
    return '$_temp0';
  }

  @override
  String showAllWeakTopics(int count) {
    return 'Показать все темы ($count)';
  }

  @override
  String get hideExtraWeakTopics => 'Свернуть';

  @override
  String get currentMistakesTitle => 'Текущие ошибки';

  @override
  String get activeMistakesClearedTitle => 'Текущие ошибки исправлены';

  @override
  String get activeMistakesClearedHint =>
      'Закрепите проблемные темы в общих тестах выше.';

  @override
  String mistakeRepeatCount(int count) {
    return 'Ошибок: $count';
  }

  @override
  String questionsCountBadge(int count) {
    return '$count вопр.';
  }

  @override
  String get nothingFoundTryAnother =>
      'Ничего не найдено. Попробуйте другое слово.';

  @override
  String get pddSearchEmpty =>
      'Ничего не найдено. Попробуйте номер раздела или ключевое слово.';

  @override
  String get onboardingTitle => 'На чем планируешь ездить?';

  @override
  String get categoryABDesc => 'автомобиль, мотоцикл';

  @override
  String get categoryCDDesc => 'грузовик, автобус';

  @override
  String get ttsAnswerOptions => ' Варианты ответов ';

  @override
  String get ttsAnswer => 'Ответ ';

  @override
  String get noQuestions => 'Нет вопросов';

  @override
  String get hint => 'Подсказка';

  @override
  String questionOfTotal(int current, int total) {
    return 'Вопрос $current из $total';
  }

  @override
  String get finishButton => 'Завершить';

  @override
  String get hideHint => 'Скрыть подсказку';

  @override
  String get myMistakes => 'Мои ошибки';

  @override
  String get noQuestionsToReview => 'Нет вопросов для разбора';

  @override
  String get examReview => 'Разбор экзамена';

  @override
  String get zoomIn => 'Увеличить';

  @override
  String get trainingResultPerfect => 'Ни одной ошибки — так держать';

  @override
  String get trainingResultWithMistakes => 'Повторите вопросы, где ошиблись';

  @override
  String get trainingRepeatMistakes => 'Повторить ошибки';

  @override
  String get done => 'Готово';

  @override
  String get close => 'Закрыть';

  @override
  String get next => 'Следующий';

  @override
  String get notAnsweredThisQuestion => 'Вы не ответили на этот вопрос';

  @override
  String get description => 'Описание';

  @override
  String get folkNameLabel => 'Народное название';

  @override
  String get examAdditionalTitle => 'Дополнительные вопросы';

  @override
  String examAdditionalQuestionOfTotal(int current, int total) {
    return 'Доп. вопрос $current из $total';
  }

  @override
  String get examFailedAdditional =>
      'В дополнительном блоке нельзя допускать ошибок.';

  @override
  String examFailedLimit(int count) {
    return 'Превышено допустимое число ошибок ($count).';
  }

  @override
  String get examResultTimeout =>
      'Время вышло. Попробуйте снова в спокойном темпе.';

  @override
  String get examResultPassed =>
      'Отличный результат. Можно закрепить его билетами.';

  @override
  String get examResultFailed => 'Разберите ошибки и повторите слабые места.';

  @override
  String valueOfTotal(int value, int total) {
    return '$value из $total';
  }

  @override
  String examFailedByBlock(int count) {
    return 'Вы допустили $count ошибки в одном тематическом блоке.';
  }

  @override
  String get examAdditionalBlock => 'Дополнительный блок';

  @override
  String examAdditionalBlockValue(int count, int errors) {
    return '$count вопросов, ошибок: $errors';
  }

  @override
  String get examTimeSpent => 'Затраченное время';

  @override
  String get examMainBlockErrors => 'Ошибок в основном блоке';

  @override
  String get backToTraining => 'Вернуться к обучению';

  @override
  String get share => 'Поделиться';

  @override
  String get copiedToClipboard => 'Скопировано в буфер обмена';

  @override
  String examShareText(
    String result,
    int correct,
    int total,
    String title,
    String url,
  ) {
    return '$result\nВерных ответов: $correct из $total\n\n$title\n$url';
  }

  @override
  String gameShareText(
    String result,
    String details,
    String title,
    String url,
  ) {
    return '$result\n$details\n\n$title\n$url';
  }

  @override
  String gameShareScore(String game, int score) {
    return 'Мой результат в игре «$game»: $score';
  }

  @override
  String gameShareDetails(int correct, int total, int combo) {
    return 'Верных ответов: $correct из $total · Лучшая серия: ×$combo';
  }

  @override
  String gameShareDetailsCity(String distance, int correct, int total) {
    return 'Дистанция: $distance · Верных ответов: $correct из $total';
  }

  @override
  String gameShareDetailsScoreOnly(int score) {
    return 'Счёт: $score';
  }

  @override
  String get notifStreakTitle1 => 'Серия под угрозой';

  @override
  String get notifStreakBody1 => 'Потренируйся и сохрани огонёк 🔥';

  @override
  String get notifStreakTitle2 => 'Ты слишком близко, чтобы бросать';

  @override
  String get notifStreakBody2 => 'Каждый день приближает к экзамену';

  @override
  String get notifStreakTitle3 => '🔥 Огонёк вот-вот погаснет';

  @override
  String get notifStreakBody3 => 'Зайди и ответь на пару вопросов';

  @override
  String get notifStreakTitle4 => 'День почти прошёл';

  @override
  String get notifStreakBody4 => 'А тренировки сегодня не было';

  @override
  String get notifStreakTitle5 => 'Твой рекорд под угрозой';

  @override
  String get notifStreakBody5 => 'Сохрани его одним заходом';

  @override
  String get notifStreakTitle6 => 'Экзамен ближе, чем кажется';

  @override
  String get notifStreakBody6 => 'Потренируйся сегодня';

  @override
  String get notifChannelName => 'Напоминания о серии';

  @override
  String get notifChannelDesc => 'Чтобы вы не теряли серию тренировок';

  @override
  String get dataLoadError =>
      'Не удалось загрузить данные. Проверьте подключение и попробуйте снова.';

  @override
  String get themeSetting => 'Тема оформления';

  @override
  String get themeSystem => 'Как на устройстве';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get themeChoose => 'Тема оформления';

  @override
  String get notificationsSetting => 'Напоминания о серии';

  @override
  String get notificationsHint => 'Каждый день в 20:00, если серия не закрыта';

  @override
  String get game => 'Игра';

  @override
  String get gameSimulator => '3D Тренажёр';

  @override
  String get gameLeaderboard => 'Таблица лидеров';

  @override
  String get gameScore => 'Счёт';

  @override
  String get gameDistance => 'Дистанция';

  @override
  String get gameOver => 'Заезд завершён';

  @override
  String get gameRestart => 'Попробовать снова';

  @override
  String get gameExit => 'Выйти';

  @override
  String get gameLeft => 'Левее';

  @override
  String get gameRight => 'Правее';

  @override
  String get gameGas => 'ГАЗ';

  @override
  String get gameSpeedUnit => 'км/ч';

  @override
  String get gameMeters => 'м';

  @override
  String get gameKilometers => 'км';

  @override
  String get gameSeconds => 'с';

  @override
  String get gameMistake => 'Ошибка';

  @override
  String get gameCorrect => 'Верно!';

  @override
  String get gameContinue => 'Продолжить движение';

  @override
  String get gameFinishRide => 'Завершить заезд';

  @override
  String get gameResolving => 'Газ — ехать · стрелки — рулить';

  @override
  String get gamesGarageTitle => 'Гараж';

  @override
  String get gameCarMini => 'Мини';

  @override
  String get gamesGaragePreview => 'Предпросмотр гаража';

  @override
  String get gamesGaragePreviewActual => 'Текущий прогресс';

  @override
  String get gamesGaragePreviewNew => 'Новый игрок';

  @override
  String get gamesGaragePreviewEarned => 'Все обычные машины';

  @override
  String gamesGarageDebugAnswers(int count) {
    return 'Правильных ответов в городе: $count';
  }

  @override
  String gamesGarageOdometer(String distance) {
    return 'Пробег: $distance';
  }

  @override
  String gamesGaragePaywallCar(String name) {
    return 'Откройте «$name» с Премиумом';
  }

  @override
  String get gamesGarageLocked => 'Закрыто';

  @override
  String get gamesGarageUnlockInCity => 'Правильные ответы в «Живом городе»';

  @override
  String get gamesGarageLoadFailed =>
      'Не удалось открыть гараж. Попробуйте ещё раз.';

  @override
  String get gamesGarageSave => 'Сохранить';

  @override
  String get gamesGarageSaveFailed =>
      'Не удалось сохранить выбор. Попробуйте ещё раз.';

  @override
  String get gameGarage => 'Выбор машины';

  @override
  String get gameCarHatch => 'Хэтчбек';

  @override
  String get gameCarSedan => 'Седан';

  @override
  String get gameCarSuv => 'Внедорожник';

  @override
  String get gameCarPickup => 'Пикап';

  @override
  String get gameCarCoupe => 'Купе';

  @override
  String get gameCarWagon => 'Универсал';

  @override
  String get gameCarCyber => 'Кибертрак';

  @override
  String get gamePaintRed => 'красный';

  @override
  String get gamePaintBlue => 'синий';

  @override
  String get gamePaintGreen => 'зелёный';

  @override
  String get gamePaintSand => 'песочный';

  @override
  String get gamePaintWhite => 'белый';

  @override
  String get gamePaintPink => 'розовый';

  @override
  String get gamePaintLeopard => 'леопардовый';

  @override
  String get gamePaintBlack => 'чёрный';

  @override
  String get gamePaintSilver => 'серебристый';

  @override
  String get gamePaintOrange => 'оранжевый';

  @override
  String get gamePaintPurple => 'фиолетовый';

  @override
  String get gamePaintTeal => 'бирюзовый';

  @override
  String get gamePaintYellow => 'жёлтый';

  @override
  String get gamePaintWine => 'бордовый';

  @override
  String get gamePaintGold => 'золотой';

  @override
  String gameGarageNextCar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Следующая машина через $count правильных ответов',
      many: 'Следующая машина через $count правильных ответов',
      few: 'Следующая машина через $count правильных ответа',
      one: 'Следующая машина через $count правильный ответ',
    );
    return '$_temp0';
  }

  @override
  String get gameGaragePremiumCar =>
      'С премиумом открыты все машины и все цвета';

  @override
  String get gameAchievementsTitle => 'Достижения';

  @override
  String get gameAchievementsHint =>
      'Награды за правильные ответы только в «Живом городе».';

  @override
  String get gameUnlockCar => 'Новая машина';

  @override
  String get gameUnlockPaint => 'Новый цвет';

  @override
  String get gameSoundOn => 'Выключить звуки игры';

  @override
  String get gameSoundOff => 'Включить звуки игры';

  @override
  String get gameVoiceOn => 'Выключить озвучку вопросов';

  @override
  String get gameVoiceOff => 'Включить озвучку вопросов';

  @override
  String get gameVoiceUnavailable =>
      'Для этого языка нет системного голоса. Установите голос в настройках устройства.';

  @override
  String gameAchievementCount(int correct, int total) {
    return '$correct / $total';
  }

  @override
  String gameAchievementModel(String name) {
    return 'Новая машина: $name';
  }

  @override
  String gameAchievementPaint(String name) {
    return 'Новый цвет: $name';
  }

  @override
  String gameAchievementProgress(int correct, int total) {
    return 'Верные ответы: $correct / $total';
  }

  @override
  String gameAchievementAnswers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count правильных ответов',
      many: '$count правильных ответов',
      few: '$count правильных ответа',
      one: '$count правильный ответ',
    );
    return '$_temp0';
  }

  @override
  String gameAchievementRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'До награды $count правильных ответов',
      many: 'До награды $count правильных ответов',
      few: 'До награды $count правильных ответа',
      one: 'До награды $count правильный ответ',
    );
    return '$_temp0';
  }

  @override
  String get gameAchievementsComplete => 'Все награды получены';

  @override
  String get gameRevealPaintTitle => 'Новый цвет!';

  @override
  String gameRevealPaintBody(String name) {
    return 'Цвет «$name» открыт для всех машин.';
  }

  @override
  String get gamePaintAllCars => 'Открытые цвета доступны для всех машин';

  @override
  String get gameRevealTitle => 'Новая машина!';

  @override
  String get gameRevealTap => 'Нажмите на ворота';

  @override
  String get gameRevealChoose => 'Выбрать';

  @override
  String get gameRevealClose => 'Закрыть';

  @override
  String get feedLockedTitle => 'Лента откроется после входа';

  @override
  String get feedLockedBody =>
      'Короткие карточки с правилами, знаками и советами на каждый день. Войдите — и лента, серия занятий и прогресс будут с вами на любом устройстве.';

  @override
  String get feedSignIn => 'Войти';

  @override
  String get gameSceneTitle => 'Погода и сезон';

  @override
  String get gameSceneWeather => 'Погода';

  @override
  String get gameSceneSeason => 'Время года';

  @override
  String get gameSceneAuto => 'Авто';

  @override
  String get gameSceneClear => 'Ясно';

  @override
  String get gameSceneOvercast => 'Пасмурно';

  @override
  String get gameScenePrecip => 'Осадки';

  @override
  String get gameSceneCalendar => 'По календарю';

  @override
  String get gameDebugUnlimitedFuel => 'Бесконечные заезды';

  @override
  String get gameDebugMenuTitle => 'Тест уведомлений';

  @override
  String get gameDebugRewardCar => 'Показать машину';

  @override
  String get gameDebugRewardPaint => 'Показать цвет';

  @override
  String get gameDebugRewardQueue => 'Показать очередь';

  @override
  String get gameDebugRewardHint =>
      'Только предпросмотр — прогресс не меняется';

  @override
  String get gameDebugPerfShow => 'Показать FPS и память';

  @override
  String get gameDebugPerfHide => 'Скрыть FPS и память';

  @override
  String get gameDebugTier => 'Уровень графики';

  @override
  String get gameDebugTierHint =>
      'Авто выбирает по видеочипу; «Низкий» — имитация бюджетного телефона (сглаживание — после перезапуска игры)';

  @override
  String get gameDebugTierLow => 'Низкий';

  @override
  String get gameDebugTierMid => 'Средний';

  @override
  String get gameDebugTierHigh => 'Высокий';

  @override
  String get gameDebugPerfMemoryFootprint => 'RAM';

  @override
  String gameDebugPerfObjects(int nodes, int resources) {
    return 'Узлы: $nodes; ресурсы: $resources';
  }

  @override
  String gameDebugPerfRetained(int question, int scenes, int streets) {
    return 'Вопрос: $question; старые сцены: $scenes, улицы: $streets';
  }

  @override
  String get gameDebugPerf => 'Счётчик производительности';

  @override
  String get gameDebugPerfHint =>
      'Кадры в секунду, задержка нажатия, нагрузка на видеокарту';

  @override
  String get gameDebugUnlimitedFuelHint => 'Заезды не расходуются';

  @override
  String get gameSceneSummer => 'Лето';

  @override
  String get gameSceneAutumn => 'Осень';

  @override
  String get gameSceneWinter => 'Зима';

  @override
  String get gameCollision => 'Столкновение';

  @override
  String get gameOffroad => 'Бордюр · поверните к дороге';

  @override
  String get gamePriorityViolation => 'Вы не уступили дорогу';

  @override
  String get gameWrongManeuver => 'Манёвр не соответствует заданию';

  @override
  String get gameOncoming => 'Встречная полоса! Вернитесь вправо';

  @override
  String get gameOneWayAgainst =>
      'Одностороннее движение! Вы едете против потока';

  @override
  String get gameRoadworksHit => 'Вы въехали в зону дорожных работ';

  @override
  String get gameCorrectAnswers => 'Верных ответов';

  @override
  String gameAnswersOf(int correct, int total) {
    return '$correct из $total';
  }

  @override
  String get gameNoViolations => 'Без нарушений';

  @override
  String get gameYourCar => 'Ваш автомобиль';

  @override
  String get gameSpeeding => 'Превышение скорости';

  @override
  String get gameOvertakingProhibited => 'Обгон здесь запрещён';

  @override
  String get gameStopViolation => 'Вы не остановились в положенном месте';

  @override
  String get gameRedLightViolation => 'Проезд на запрещающий сигнал';

  @override
  String get gameRailwayViolation =>
      'Переезд закрыт — объезжать и выезжать нельзя';

  @override
  String get gamePedestrianYield => 'Уступите дорогу пешеходу';

  @override
  String gameSpeedLimitLabel(int limit) {
    return 'Ограничение $limit км/ч';
  }

  @override
  String get gameBrake => 'Тормоз · назад при остановке';

  @override
  String get gameNewRecord => 'Новый рекорд!';

  @override
  String gameBestScore(int score) {
    return 'Рекорд $score';
  }

  @override
  String get gameGasHint => 'Зажмите и держите — это газ';

  @override
  String get gameWeeklyRating => 'Рейтинг недели';

  @override
  String get gameLobbyStart => 'Начать заезд';

  @override
  String get gameLobbyContinue => 'Продолжить заезд';

  @override
  String get gameLobbyNewRun => 'Новый заезд';

  @override
  String get gameLobbyNewRunTitle => 'Начать новый заезд?';

  @override
  String get gameLobbyNewRunBody =>
      'Текущий заезд закончится, новый начнётся с первого вопроса.';

  @override
  String get gameLobbyNewRunConfirm => 'Начать заново';

  @override
  String get gameLobbyChangeCar => 'Сменить';

  @override
  String get gameLobbyRecord => 'Рекорд';

  @override
  String get gameLobbyColour => 'Цвет';

  @override
  String get gameLobbyRating => 'Рейтинг';

  @override
  String get gameLobbyColoursHint =>
      'Новые цвета за правильные ответы в «Живом городе» доступны всем машинам';

  @override
  String get gameRatingHint =>
      'Очки всех игр за неделю. В таблице — лучшие 100.';

  @override
  String get gameRatingEmpty =>
      'На этой неделе ещё никто не сыграл. Будьте первым!';

  @override
  String get gameRatingUnavailable =>
      'Не удалось загрузить рейтинг. Проверьте интернет.';

  @override
  String gameRatingStaleAt(String time) {
    return 'Нет связи. Показан рейтинг на $time.';
  }

  @override
  String get gameRatingYou => 'Вы';

  @override
  String gameRatingRuns(int count) {
    return 'Игр сыграно: $count';
  }

  @override
  String gameRatingEndsIn(int days) {
    return 'До конца недели: $days дн.';
  }

  @override
  String get gameAuthRequired => 'Игра доступна после входа';

  @override
  String get gameAuthRequiredHint =>
      'Войдите, чтобы копить очки и участвовать в рейтинге недели.';

  @override
  String get gameSignIn => 'Войти и поехать';

  @override
  String gamePenaltyHint(int points) {
    return 'Нарушение: −$points очков';
  }

  @override
  String get pddSettingsItem => 'Правила, знаки и разметка';

  @override
  String get gameLockedTitle => 'Готовы сесть за руль?';

  @override
  String get gameLockedHint =>
      'Живой город, билеты ГИБДД прямо на дороге и рейтинг недели. Войдите — и поехали.';

  @override
  String get gameFuel => 'Заезды';

  @override
  String get gameFuelUnlimited => 'Безлимитные заезды';

  @override
  String get gameFuelEmptyTitle => 'Заезды закончились';

  @override
  String gameFuelRefillIn(String time) {
    return 'Новый заезд через $time';
  }

  @override
  String get gameFuelPremiumPitch => 'С подпиской заезды не заканчиваются';

  @override
  String get gameFuelBuyPremium => 'Подключить Премиум';

  @override
  String get gameFuelWait => 'Подождать';

  @override
  String get gameViolations => 'Нарушения';

  @override
  String get gameOverDescription =>
      'Все вопросы заезда позади. Неверные ответы уже в «Ошибках» — разберите их и попробуйте снова.';

  @override
  String get gameYou => 'Вы';

  @override
  String get gameStop => 'СТОП';

  @override
  String get appLoading => 'Загрузка…';

  @override
  String get appLoadingFailed => 'Не удалось открыть приложение';

  @override
  String get gameReturning => 'Возвращаемся в приложение…';

  @override
  String get gameLoading => 'Загрузка игры';

  @override
  String get gameLoadError =>
      'Не удалось продолжить заезд. Перезапустите тренажёр или вернитесь в меню.';

  @override
  String get authSuccess => 'Вход выполнен успешно';

  @override
  String get authFailed => 'Вход не удался. Попробуйте ещё раз.';

  @override
  String get authErrorCancelled =>
      'Вход не завершён. Выберите аккаунт ещё раз.';

  @override
  String get authErrorApple =>
      'Не удалось войти через Apple. Проверьте вход в Аккаунт Apple в настройках.';

  @override
  String get authErrorProvider => 'Не удалось войти. Попробуйте ещё раз.';

  @override
  String get authErrorGoogleServices =>
      'Вход через Google недоступен. Проверьте сервисы Google Play.';

  @override
  String get authErrorGooglePopup =>
      'Не удалось открыть окно Google. Разрешите всплывающие окна для этого сайта и повторите вход.';

  @override
  String get authErrorNetwork => 'Нет связи, попробуйте другую сеть';

  @override
  String get authErrorTimeout => 'Ответ не пришёл вовремя. Попробуйте ещё раз.';

  @override
  String get authErrorAppKey =>
      'Эта версия приложения устарела. Обновите её в магазине и войдите снова.';

  @override
  String get authErrorCredential =>
      'Не удалось подтвердить вход. Выберите свой аккаунт ещё раз.';

  @override
  String get authErrorServer =>
      'Вход временно недоступен. Попробуйте через пару минут.';

  @override
  String get authErrorResponse =>
      'Не удалось завершить вход. Попробуйте ещё раз.';

  @override
  String get authRetry => 'Повторить';

  @override
  String get paySuccessActivated => 'Премиум включён. Спасибо!';

  @override
  String get payRestoreSuccess => 'Покупки восстановлены.';

  @override
  String get payRestoreNone =>
      'Подходящих покупок не нашлось. Войдите в тот аккаунт магазина, с которого платили.';

  @override
  String get payErrorPricesLoading =>
      'Цены ещё загружаются. Подождите секунду и нажмите снова.';

  @override
  String payErrorStoreUnavailable(String store) {
    return '$store сейчас недоступен. Попробуйте позже.';
  }

  @override
  String payErrorStoreRefused(String store) {
    return 'Оплата не прошла. Проверьте способ оплаты в $store.';
  }

  @override
  String get payErrorSwitchedToSbp =>
      'Google Play не смог провести оплату. Мы переключили на оплату через СБП — нажмите кнопку ещё раз.';

  @override
  String get purchaseStorePending =>
      'Магазин ожидает завершения предыдущей покупки. Завершите её в Google Play или дождитесь подтверждения платежа.';

  @override
  String get purchaseAccountMismatch =>
      'Эта покупка связана с другим аккаунтом ПДД. Войдите в аккаунт, с которого совершали покупку, и восстановите её.';

  @override
  String get payErrorGeneric =>
      'Покупка не завершилась. Если деньги списались, нажмите «Восстановить».';

  @override
  String get payErrorUnexpected => 'Что-то пошло не так. Попробуйте ещё раз.';

  @override
  String get authSessionTemporary =>
      'Вход выполнен. Телефон не смог сохранить сессию: после перезапуска потребуется войти снова.';

  @override
  String authDiagnosticCode(String code) {
    return 'Код для поддержки: $code';
  }

  @override
  String get authTitle => 'Вход в аккаунт';

  @override
  String get authDescription =>
      'Сохраните премиум-доступ и статистику при смене или переустановке устройства';

  @override
  String get authAppleSafariHint =>
      'Чтобы войти с Face ID без ввода данных, откройте сайт в Safari через меню браузера. Встроенный браузер может попросить email и пароль Apple.';

  @override
  String get authApple => 'Продолжить с Apple ID';

  @override
  String get authGoogle => 'Продолжить с Google';

  @override
  String get authYandex => 'Продолжить с Яндекс ID';

  @override
  String get authTelegram => 'Продолжить с Telegram';

  @override
  String get authTelegramWaitingTitle => 'Подтверждение в Telegram';

  @override
  String authTelegramWaitingDesc(String botName) {
    return 'Открываем Telegram... Нажмите кнопку «Запустить» в боте @$botName, чтобы войти в аккаунт.';
  }

  @override
  String get authTelegramOpenAgain => 'Открыть Telegram ещё раз';

  @override
  String get authDebug => 'Тестовый вход';

  @override
  String get authDevQuickLogin => 'Быстрый вход для тестов';

  @override
  String get authDevSelectAccount => 'Выберите тестовый аккаунт';

  @override
  String get authDevTester1 => 'Тестировщик 1 (код: DEVTEST1)';

  @override
  String get authDevTester2 => 'Тестировщик 2 (код: DEVTEST2)';

  @override
  String get authDevTester1Name => 'Тестировщик 1';

  @override
  String get authDevTester2Name => 'Тестировщик 2';

  @override
  String get accountDeleted => 'Аккаунт и данные удалены';

  @override
  String get accountDeleteFailed =>
      'Не удалось удалить аккаунт. Проверьте подключение и попробуйте ещё раз.';

  @override
  String get gameControlsTitle => 'Управление';

  @override
  String get gameControlsSimple => 'Простое управление';

  @override
  String get gameControlsSimpleHint =>
      'Стрелки — перестроения и повороты, машина едет сама';

  @override
  String get gameControlsFree => 'Свободное управление';

  @override
  String get gameControlsFreeHint => 'Стрелки крутят руль, пока их держишь';

  @override
  String get gameTipGas =>
      'Держи педаль газа — машина едет. Отпусти — плавно остановится';

  @override
  String get gameTipSteer =>
      'Держи стрелку — машина поворачивает. Отпустишь — сама выровняется в полосе';

  @override
  String get gameTipTurn =>
      'На перекрёстке держи стрелку, пока машина поворачивает, затем отпусти — она выровняется сама';

  @override
  String get gameTipNext => 'Дальше';

  @override
  String get gameTipDone => 'Поехали';

  @override
  String get gamePause => 'Пауза';

  @override
  String get gamePauseSound => 'Звуки';

  @override
  String get gamePauseVoice => 'Озвучка';

  @override
  String get gameExitToMenu => 'Выйти в меню';

  @override
  String get gameLobbyControls => 'Управ.';

  @override
  String gameRunProgress(int n, int total) {
    return 'Вопрос $n из $total';
  }

  @override
  String get gameCorrectAnswer => 'Правильный ответ';

  @override
  String get gameTimeUp => 'Время вышло';

  @override
  String gamePenaltyPoints(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '−$points очков',
      many: '−$points очков',
      few: '−$points очка',
      one: '−$points очко',
    );
    return '$_temp0';
  }

  @override
  String gameRunMistakes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ошибки в заезде',
      many: '$count ошибок в заезде',
      few: '$count ошибки в заезде',
      one: '$count ошибка в заезде',
    );
    return '$_temp0';
  }

  @override
  String get gameReviewMistakes => 'Разобрать ошибки';

  @override
  String get notifGameRunTitle => 'Новый заезд готов';

  @override
  String get notifGameRunBody =>
      'Садитесь за руль: перекрёстки из экзаменационных билетов ждут.';

  @override
  String get notifGameChannelName => 'Игра';

  @override
  String get notifGameChannelDesc => 'Когда восстановится заезд в игре';

  @override
  String gameRunMistakesButton(int count) {
    return 'Ошибки · $count';
  }

  @override
  String get gameCorrectShort => 'Верно';

  @override
  String gameRunsPill(int runs, int max) {
    return 'Заезды $runs из $max';
  }

  @override
  String get gameRunsUnlimitedPill => 'Заезды ∞';

  @override
  String get gameRunsTitle => 'Заезды';

  @override
  String gameRunsExplain(int questions, int max, int minutes) {
    return 'Заезд — это $questions вопросов на дороге. В запасе до $max заездов. Весь запас восстанавливается через $minutes минут после первого потраченного заезда.';
  }

  @override
  String gameRunsNextIn(String time) {
    return 'Следующий заезд через $time';
  }

  @override
  String get gameRunsFull => 'Запас полный — можно ехать';

  @override
  String get gameRunsPremium => 'С Премиум заезды без ограничений';

  @override
  String get gameRunsGetPremium => 'Безлимит с Премиум';

  @override
  String gameLobbyRunLength(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count вопроса',
      many: '$count вопросов',
      few: '$count вопроса',
      one: '$count вопрос',
    );
    return '$_temp0';
  }

  @override
  String gameLobbyProgress(int n, int total) {
    return 'Пройдено $n из $total';
  }

  @override
  String get gameLobbyNewCar => 'НОВАЯ';

  @override
  String get gameRunsReady => 'Готов';

  @override
  String get gameRunsUntil => 'до заезда';

  @override
  String get gameUturn => 'Разворот';

  @override
  String get purchaseVerificationPending =>
      'Оплата прошла, но доступ ещё не подтверждён. Не платите повторно: нажмите «Восстановить» при включённом интернете.';

  @override
  String get notifAdminChannelName => 'Сообщения приложения';

  @override
  String get noticeImageBanner => 'Информационный баннер';

  @override
  String get noticeAcknowledge => 'Понятно';

  @override
  String get noticeOpen => 'Открыть';

  @override
  String get pushMessagesSetting => 'Новости приложения';

  @override
  String get pushMessagesHint => 'Пуши об обновлениях и важных событиях';

  @override
  String get gameKeyboardHint =>
      '↑ / W — газ · ↓ / S / пробел — тормоз · ← → / A D — повороты';

  @override
  String get webQuarter => '3 месяца';

  @override
  String get webPaymentSoon => 'Оплата скоро появится';

  @override
  String get webPaymentInfo =>
      'Доступ на 3 месяца без автопродления. Оплата на сайте пока не подключена.';

  @override
  String get webWeek => '1 неделя';

  @override
  String get webPayButton => 'Оплатить через СБП';

  @override
  String get webPayInfo =>
      'Разовая оплата без автопродления. Премиум откроется и в приложении на телефоне — войдите в нём тем же аккаунтом.';

  @override
  String get sbpPayInfoApp =>
      'Разовая оплата без автопродления. Премиум включится сразу после оплаты и будет работать на всех ваших устройствах с этим аккаунтом.';

  @override
  String get webPayTariffs => 'Тарифы';

  @override
  String get webPayEmailTitle => 'Оплата через СБП';

  @override
  String get webPayEmailBody =>
      'Оплату через СБП подключаем в ближайшие дни. Оставьте почту — напишем, как только она заработает. На неё же придёт чек.';

  @override
  String get webPayEmailHint => 'Электронная почта';

  @override
  String get webPayEmailInvalid => 'Проверьте адрес почты';

  @override
  String get webPayNotify => 'Сообщить мне';

  @override
  String get webPayFailed =>
      'Не получилось открыть оплату. Проверьте интернет и попробуйте ещё раз.';

  @override
  String get webPayNoConnection => 'Нет связи, попробуйте другую сеть';

  @override
  String get webPayCheckUnreachable =>
      'Нет связи — не удалось проверить оплату. Если вы оплатили, Премиум включится сам';

  @override
  String get webPayNeedsAccount =>
      'Для оплаты войдите через Google, Яндекс или Apple: тестовый вход оплату не принимает.';

  @override
  String get webPayLiveBody =>
      'Укажите почту для чека. Дальше откроется оплата через СБП — по QR-коду или в приложении банка. Премиум включится сразу после оплаты.';

  @override
  String get webPayProceed => 'Перейти к оплате';

  @override
  String get webPaySuccess => 'Оплата прошла — Премиум включён. Спасибо!';

  @override
  String get webPayPending =>
      'Платёж обрабатывается. Премиум включится сам в течение нескольких минут — платить повторно не нужно.';

  @override
  String get webPayCanceled => 'Оплата не завершена. Деньги не списаны.';

  @override
  String webPaySaved(String email) {
    return 'Спасибо! Напишем на $email, как только оплата заработает';
  }

  @override
  String premiumOneTimeInfo(String date) {
    return 'Доступ действует до $date и не продлевается автоматически.';
  }

  @override
  String get appUpdateTitle => 'Вышло обновление';

  @override
  String get appUpdateBody =>
      'В новой версии — улучшения и исправления. Обновите приложение, чтобы пользоваться ими.';

  @override
  String appUpdateVersion(String version) {
    return 'Версия $version';
  }

  @override
  String get appUpdateAction => 'Обновить';

  @override
  String get appUpdateLater => 'Позже';

  @override
  String get appUpdateReadyTitle => 'Обновление готово';

  @override
  String get appUpdateReadyBody =>
      'Новая версия уже скачана. Перезапустите приложение, чтобы установить её.';

  @override
  String get appUpdateRestart => 'Перезапустить';

  @override
  String get appUpdateOpenFailed =>
      'Не удалось открыть обновление. Попробуйте позже.';

  @override
  String get gameUnavailable => 'Игра пока недоступна на этом устройстве';

  @override
  String get profile => 'Профиль';

  @override
  String get signInCardTitle => 'Войти в аккаунт';

  @override
  String get signInCardSubtitle => 'Сохранить прогресс и премиум';

  @override
  String get achievementAwardTitle => 'Новое достижение';

  @override
  String achievementAwardPosition(int position, int total) {
    return '$position из $total';
  }

  @override
  String get achievements => 'Достижения';

  @override
  String achievementsEarnedCount(int count, int total) {
    return '$count из $total';
  }

  @override
  String achievementLevelFormat(int level, int total) {
    return 'Ур. $level из $total';
  }

  @override
  String achievementSemanticsLabel(String title, int level, int total) {
    return '$title, уровень $level из $total';
  }

  @override
  String achievementProgressFormat(int current, int target) {
    return '$current из $target';
  }

  @override
  String get achievementTitleStreak => 'Без пропусков';

  @override
  String get achievementTitleCoverage => 'Эрудит';

  @override
  String get achievementTitleTickets => 'Билет за билетом';

  @override
  String get achievementTitleAttempts => 'Неутомимый';

  @override
  String get achievementTitleExams => 'Экзаменатор';

  @override
  String get achievementTitleFlawless => 'Без единой ошибки';

  @override
  String get achievementTitleMistakes => 'Работа над ошибками';

  @override
  String get achievementTitleGame => 'Гонщик';

  @override
  String get achievementDescStreak => 'Лучшая серия дней подряд с занятиями';

  @override
  String get achievementDescCoverage => 'Решено разных вопросов из базы';

  @override
  String get achievementDescTickets => 'Билеты, решённые на «сдал»';

  @override
  String get achievementDescAttempts => 'Всего ответов, включая повторные';

  @override
  String get achievementDescExams => 'Сданные пробные экзамены';

  @override
  String get achievementDescFlawless => 'Экзамены, сданные без ошибок';

  @override
  String get achievementDescMistakes =>
      'Вопросы, в которых ошибался, а потом ответил верно';

  @override
  String get achievementDescGame =>
      'Наберите 100, 200, 300 и 450 очков за один заезд в «Живом городе».';

  @override
  String get achievementTitleRank => 'Покоритель рейтинга';

  @override
  String get achievementDescRank => 'Лучшее место в недельном рейтинге игры';

  @override
  String achievementRankTop(int count) {
    return 'Топ-$count';
  }

  @override
  String get achievementRankFirst => '1 место';

  @override
  String get achievementMetalBronze => 'Бронза';

  @override
  String get achievementMetalSilver => 'Серебро';

  @override
  String get achievementMetalGold => 'Золото';

  @override
  String get achievementMetalPlatinum => 'Платина';

  @override
  String get paywallPriceUnavailable => 'Не удалось загрузить цену';

  @override
  String get paywallLoadingPrice => 'Загружаем цену…';

  @override
  String get paywallReloadPrice => 'Обновить цену';

  @override
  String get paywallLava => 'Оплатить через Lava.top';

  @override
  String get paywallLink => 'Открыть ссылку';

  @override
  String get paywallPlatega => 'Оплатить через Platega';

  @override
  String get paywallSubscribe => 'Оформить подписку';

  @override
  String get paywallStoreGoogle => 'Google Play';

  @override
  String get paywallPayMethod => 'Способ оплаты';

  @override
  String get paywallMethodSbp => 'СБП';

  @override
  String get paywallStoreApple => 'настройках Apple ID';

  @override
  String get paywallTitle => 'Готовьтесь\nбез ограничений';

  @override
  String get paywallFreeNote => 'Билеты, экзамен и ПДД остаются бесплатными';

  @override
  String get paywallFeatureFeed => 'Безлимитная лента вопросов';

  @override
  String get paywallFeatureAi => 'ИИ-разборы: до 200 вопросов в сутки';

  @override
  String get paywallFeatureVoice => 'Студийная озвучка на русском';

  @override
  String get paywallFeatureGame => 'Безлимитные заезды в игре';

  @override
  String get paywallPlanQuarter => '3 месяца';

  @override
  String get paywallPlanWeek => '1 неделя';

  @override
  String get paywallEveryQuarter => 'каждые 3 месяца';

  @override
  String get paywallEveryWeek => 'каждую неделю';

  @override
  String get paywallBadgeBest => 'Выгодно';

  @override
  String paywallRenewal(String store) {
    return 'Продлевается автоматически. Отменить можно в любой момент в $store.';
  }

  @override
  String get paywallTerms => 'Условия';

  @override
  String get paywallPrivacy => 'Конфиденциальность';

  @override
  String get paywallRestore => 'Восстановить';

  @override
  String get gameSourceImage => 'Оригинальная картинка вопроса';

  @override
  String get gameSourceImageUnavailable => 'В этом вопросе нет картинки';

  @override
  String get navGames => 'Игры';

  @override
  String get gameTrafficControllerTitle => 'Регулировщик';

  @override
  String get gameBestScoreLabel => 'Рекорд';

  @override
  String get gameComboLabel => 'Макс. комбо';

  @override
  String get gameSolvedLabel => 'Решено';

  @override
  String get gameCombo => 'Комбо';

  @override
  String get gameLives => 'Жизни';

  @override
  String get gameActionStraight => 'Прямо';

  @override
  String get gameActionRight => 'Направо';

  @override
  String get gameActionLeft => 'Налево';

  @override
  String get gameActionUTurn => 'Разворот';

  @override
  String get gameActionStand => 'Стоять';

  @override
  String get gameVehicleCar => 'Автомобиль';

  @override
  String get gameVehicleTram => 'Трамвай';

  @override
  String get gameCameraOverview => 'Обзор';

  @override
  String get gameCameraDriver => 'За рулём';

  @override
  String get gameOverTitle => 'Игра окончена';

  @override
  String get gameOverNewRecord => 'Новый рекорд!';

  @override
  String get gamePlayAgain => 'Играть снова';

  @override
  String get gameWrong => 'Нарушение!';

  @override
  String get gameWhistleNote =>
      'Свисток инспектора: движение в этом направлении запрещено сигналом регулировщика.';

  @override
  String get gameSignSwiperTitle => 'Знак-Свайпер';

  @override
  String get gameSwipedLabel => 'Свайпов';

  @override
  String get gameSignSwiperNext => 'Следующий знак';

  @override
  String get gameSignSwiperCategoryAll => 'Все категории';

  @override
  String get gameMistakesReview => 'Разбор ошибок';

  @override
  String get gameNoMistakes => 'Отличная работа! Ни одной ошибки.';

  @override
  String get gameAccuracyLabel => 'Точность';

  @override
  String gameQuestionCategory(String category) {
    return 'Относится ли этот знак к категории «$category»?';
  }

  @override
  String gameQuestionName(String name) {
    return 'Этот знак называется «$name»?';
  }

  @override
  String gameQuestionFolkName(String name) {
    return 'В народе этот знак называют «$name»?';
  }

  @override
  String get gameQuestionPriorityAdvantage =>
      'Имеете ли вы преимущество проезда при этом знаке?';

  @override
  String get gameQuestionProhibitsEntry => 'Разрешён ли въезд под этот знак?';

  @override
  String get gameQuestionProhibitsOvertaking =>
      'Разрешён ли обгон всех транспортных средств?';

  @override
  String get gameQuestionProhibitsParking =>
      'Разрешена ли стоянка под этот знак?';

  @override
  String get gameQuestionProhibitsStopping =>
      'Разрешена ли остановка под этот знак?';

  @override
  String gameComboStreak(int count) {
    return '$count подряд!';
  }

  @override
  String get gameSoonBadge => 'Скоро';

  @override
  String get gameRoundaboutTitle => 'Круговое движение 3D';

  @override
  String get gameCrossroadsPriorityTitle => 'Разрули перекресток';

  @override
  String get gameCrossroadsPromptWhoGoesFirst => 'Кто проедет первым?';

  @override
  String gameCrossroadsPromptWhoGoesNext(int step) {
    return 'Кто проедет следующим ($step-м)?';
  }

  @override
  String gameCrossroadsStepOf(int current, int total) {
    return 'Шаг $current из $total';
  }

  @override
  String get gameCrossroadsCollision => 'ДТП! Нарушение очередности';

  @override
  String gameCrossroadsShouldGo(String name) {
    return 'Проезжает сейчас: $name';
  }

  @override
  String get gameCrossroadsHowTo =>
      'Расставьте машины по очереди: нажимайте на ту, что едет сейчас.';

  @override
  String get gameCrossroadsTapHint =>
      'Нажмите на машину или метку над ней. Сцену можно крутить пальцем и приближать двумя.';

  @override
  String get gameCrossroadsResetCamera => 'Вернуть камеру';

  @override
  String get gameCrossroadsNextCrossroad => 'Следующий';

  @override
  String get gameCrossroadsRepeatCrossroad => 'Повторить';

  @override
  String get gameCrossroadsModeArcade => 'Аркада';

  @override
  String get gameCrossroadsModeTraining => 'Обучение';

  @override
  String get gameCrossroadsCatAll => 'Все';

  @override
  String get gameCrossroadsCatSigns => 'Знаки приоритета';

  @override
  String get gameCrossroadsCatTrafficLights => 'Светофоры';

  @override
  String get gameCrossroadsCatHard => 'Сложные ситуации';

  @override
  String get gameCrossroadsCatRoundabout => 'Круговое движение';

  @override
  String get gameCrossroadsCatRegulator => 'Регулировщик';

  @override
  String get gameCrossroadsCatBicycles => 'Велосипедисты';

  @override
  String get gameCrossroadsModeBlitz => 'Блиц';

  @override
  String get gameCrossroadsModePractice => 'Тренировка';

  @override
  String get gameCrossroadsTopics => 'Темы';

  @override
  String get gameCrossroadsSolved => 'Решено';

  @override
  String get gameCrossroadsTryAgain => 'Попробовать снова';

  @override
  String get crossroadsHardSituationBadge => '⚡ Сложная ситуация • 3× очков';

  @override
  String get crossroadsHardBonusBadge => '⚡ Сложная ситуация · очки ×3';

  @override
  String get crossroadsTimeBonus10s => '+10 сек';

  @override
  String get crossroadsPedestrian => 'Пешеход';

  @override
  String get crossroadsReasonPedestrianViolation =>
      'Не уступили дорогу пешеходу, переходящему проезжую часть (п. 13.1 ПДД РФ). При повороте водитель обязан уступить пешеходам!';

  @override
  String get crossroadsArticlePedestrian => 'Пункт 13.1 ПДД РФ';

  @override
  String gameCrossroadsSolvedCount(int count) {
    return 'Разрулено: $count';
  }

  @override
  String get gameCrossroadsExplanationTitle => 'Разбор ситуации по ПДД РФ';

  @override
  String get gameCrossroadsCompleteTitle => 'Перекресток разрулен!';

  @override
  String get gameGestureRightArm => 'Рука вперёд';

  @override
  String get gameGestureHandsSides => 'Руки в стороны';

  @override
  String get gameGestureArmUp => 'Рука вверх';

  @override
  String get gameApproachLeft => 'Левый бок';

  @override
  String get gameApproachFront => 'Грудь';

  @override
  String get gameApproachRight => 'Правый бок';

  @override
  String get gameApproachBack => 'Спина';

  @override
  String gameSecondsLeft(int seconds) {
    return '$seconds с';
  }

  @override
  String get gameSignsLoadError => 'Не удалось загрузить знаки';

  @override
  String get gameRetry => 'Повторить';

  @override
  String get gameRestartRound => 'Начать сначала';

  @override
  String get gameSignYes => 'ДА';

  @override
  String get gameSignNo => 'НЕТ';

  @override
  String get gameSignCan => 'МОЖНО';

  @override
  String get gameSignCannot => 'НЕЛЬЗЯ';

  @override
  String get gameUnderstood => 'Понятно';

  @override
  String get gamePddOfficialText => 'ПДД РФ:';

  @override
  String get gamePromptWhereCanGo => 'Куда можно проехать?';

  @override
  String get gameCaptionGesture => 'Жест';

  @override
  String get gameCaptionApproach => 'К вам повёрнут';

  @override
  String get gameAnswerWrong => 'Неверно';

  @override
  String get achievementTitleTrafficController => 'Мастер сигналов';

  @override
  String get achievementDescTrafficController =>
      'Наберите 150, 300, 600 и 900 очков за одну игру с регулировщиком.';

  @override
  String get achievementTitleSignSwiper => 'Знаток знаков';

  @override
  String get achievementDescSignSwiper =>
      'Наберите 100, 200, 300 и 450 очков за одну игру в «Знак-свайпер».';

  @override
  String get achievementTitleQuiz => 'Знаток квиза';

  @override
  String get achievementDescQuiz =>
      'Наберите серию из 10, 25, 50 и 100 верных ответов подряд в «Квизе».';

  @override
  String get achievementTitleViolator => 'Инспектор';

  @override
  String get achievementDescViolator =>
      'Поймайте 25, 100, 250 и 500 нарушителей в игре «Нарушитель».';

  @override
  String get achievementTitleParking => 'Мастер парковки';

  @override
  String get achievementDescParking =>
      'Выполните 5, 20, 50 и 100 парковок в игре «Парковка».';

  @override
  String get achievementTitleCrossroads => 'Разрулил';

  @override
  String get achievementDescCrossroads =>
      'Разрулите 10, 30, 75 и 150 перекрёстков в игре «Разрули перекрёсток».';

  @override
  String get achievementTitleMarathon => 'Марафонец';

  @override
  String get achievementDescMarathon =>
      'Ответьте на 50, 150, 400 и 800 вопросов за один марафон.';

  @override
  String get achievementTitlePerfect => 'Отличник ПДД';

  @override
  String get achievementDescPerfect =>
      'Билеты, решённые без единой ошибки. Последний уровень — все билеты.';

  @override
  String get achievementTitleExamReady => 'Готов к экзамену';

  @override
  String get achievementDescExamReady =>
      'Сдайте 3, 5, 10 и 20 пробных экзаменов подряд без провала.';

  @override
  String get achievementTitleSignsExpert => 'Ходячий справочник';

  @override
  String get achievementDescSignsExpert =>
      'Откройте 20, 60, 150 и 300 разных знаков в справочнике.';

  @override
  String get achievementTitleEarlyBird => 'Ранняя пташка';

  @override
  String get achievementDescEarlyBird =>
      'Дни, когда вы занимались с 5 до 9 утра.';

  @override
  String get achievementTitleNightDriver => 'Ночной водитель';

  @override
  String get achievementDescNightDriver =>
      'Дни, когда вы занимались с 22:00 до 4:00.';

  @override
  String get achievementTitleComeback => 'Возвращение';

  @override
  String get achievementDescComeback =>
      'Вернитесь к учёбе после перерыва в неделю и больше.';

  @override
  String get gameTrafficSignalQuestion => 'Что разрешает сигнал?';

  @override
  String get gameTrafficHintButton => 'Подсказка';

  @override
  String get gameTrafficHintTitle => 'Как запомнить';

  @override
  String get gameTrafficHintPaused => 'Время на паузе';

  @override
  String get gameTrafficHintScope =>
      'Учитывайте свою полосу, знаки и разметку.';

  @override
  String get gameTrafficHintArmUp =>
      'Палка вверх устремлена — всем стоять велит она.';

  @override
  String get gameTrafficHintForwardFront =>
      'Если палка смотрит в рот — делай правый поворот.';

  @override
  String get gameTrafficHintForwardRight =>
      'Если палка смотрит вправо — ехать не имеешь права.';

  @override
  String get gameTrafficHintForwardLeft =>
      'Если палка смотрит влево — поезжай как королева.';

  @override
  String get gameTrafficHintBack => 'Спина — стена.';

  @override
  String get gameTrafficHintWall => 'Грудь и спина — для водителя стена.';

  @override
  String get gameTrafficHintSide =>
      'Боком встал регулировщик — прямо и направо путь открыт.';

  @override
  String get gameTrafficHintTramLeft =>
      'Трамвай едет из рукава в рукав — только налево.';

  @override
  String get gameTrafficHintTramStraight =>
      'Трамвай едет из рукава в рукав — только прямо.';

  @override
  String get gameTrafficHintForbidden => 'Сигнал запрещает движение.';

  @override
  String gameTrafficHintAllowed(String directions) {
    return 'Сигнал разрешает: $directions.';
  }

  @override
  String get gameSignScenario1_1_0Prompt =>
      'Знак предупреждает о переезде со шлагбаумом?';

  @override
  String get gameSignScenario1_1_0Explanation =>
      'Да. Впереди железнодорожный переезд со шлагбаумом.';

  @override
  String get gameSignScenario1_1_1Prompt =>
      'Можно обгонять за 80 м до переезда?';

  @override
  String get gameSignScenario1_1_1Explanation =>
      'Нет. Обгон запрещён на переезде и за 100 м до него (п. 11.4).';

  @override
  String get gameSignScenario1_1_2Prompt =>
      'Можно оставить машину в 30 м от переезда?';

  @override
  String get gameSignScenario1_1_2Explanation =>
      'Нет. Стоянка запрещена ближе 50 м от переезда (п. 12.5).';

  @override
  String get gameSignScenario1_2_0Prompt => 'Впереди переезд без шлагбаума?';

  @override
  String get gameSignScenario1_2_0Explanation =>
      'Да. Знак предупреждает о переезде без шлагбаума.';

  @override
  String get gameSignScenario1_2_1Prompt => 'Можно развернуться на переезде?';

  @override
  String get gameSignScenario1_2_1Explanation =>
      'Нет. На переезде запрещены разворот и движение задним ходом (пп. 8.11–8.12).';

  @override
  String get gameSignScenario1_3_1_0Prompt =>
      'На переезде один железнодорожный путь?';

  @override
  String get gameSignScenario1_3_1_0Explanation =>
      'Да. Этот знак обозначает переезд с одним путём, без шлагбаума.';

  @override
  String get gameSignScenario1_3_1_1Prompt =>
      'Этот знак ставят за 150–300 м до переезда?';

  @override
  String get gameSignScenario1_3_1_1Explanation =>
      'Нет. Знак 1.3.1 ставят непосредственно перед переездом.';

  @override
  String get gameSignScenario1_5_0Prompt =>
      'Трамвай пересекает дорогу вне перекрёстка, не из депо. Нужно уступить?';

  @override
  String get gameSignScenario1_5_0Explanation =>
      'Да. Вне перекрёстка трамвай имеет преимущество, кроме выезда из депо (п. 18.1).';

  @override
  String get gameSignScenario1_5_1Prompt =>
      'Трамвай выезжает из депо. Он должен уступить автомобилям?';

  @override
  String get gameSignScenario1_5_1Explanation =>
      'Да. При выезде из депо трамвай уступает другим транспортным средствам (п. 18.1).';

  @override
  String get gameSignScenario1_6_0Prompt =>
      'Без светофора на равнозначном перекрёстке нужно уступить автомобилю справа?';

  @override
  String get gameSignScenario1_6_0Explanation =>
      'Да. На нерегулируемом равнозначном перекрёстке уступают автомобилям справа (п. 13.11).';

  @override
  String get gameSignScenario1_6_1Prompt =>
      'Можно обгонять на равнозначном перекрёстке без светофора?';

  @override
  String get gameSignScenario1_6_1Explanation =>
      'Нет. На нерегулируемом перекрёстке обгон разрешён только при движении по главной дороге (п. 11.4).';

  @override
  String get gameSignScenario1_7_0Prompt =>
      'Впереди перекрёсток с круговым движением?';

  @override
  String get gameSignScenario1_7_0Explanation =>
      'Да. Знак предупреждает о приближении к круговому перекрёстку.';

  @override
  String get gameSignScenario1_7_1Prompt =>
      'Круговое движение начинается прямо у этого знака?';

  @override
  String get gameSignScenario1_7_1Explanation =>
      'Нет. Это предупреждение. Направление движения на самом круге задаёт знак 4.3.';

  @override
  String get gameSignScenario1_11_1_0Prompt =>
      'Можно развернуться, если дорогу видно только на 70 м?';

  @override
  String get gameSignScenario1_11_1_0Explanation =>
      'Нет. Для разворота видимость должна быть не менее 100 м в каждом направлении (п. 8.11).';

  @override
  String get gameSignScenario1_11_1_1Prompt =>
      'Перед опасным поворотом нужно выбрать безопасную скорость?';

  @override
  String get gameSignScenario1_11_1_1Explanation =>
      'Да. Скорость выбирают с учётом поворота и видимости дороги (п. 10.1).';

  @override
  String get gameSignScenario1_23_0Prompt =>
      'Здесь на дорогу могут неожиданно выйти дети?';

  @override
  String get gameSignScenario1_23_0Explanation =>
      'Да. Знак предупреждает об участке, где на дороге могут появиться дети.';

  @override
  String get gameSignScenario1_23_1Prompt =>
      'Этот знак разрешает детям переходить дорогу где угодно?';

  @override
  String get gameSignScenario1_23_1Explanation =>
      'Нет. Знак предупреждает водителей, но не меняет правила перехода дороги.';

  @override
  String get gameSignScenario1_25_0Prompt =>
      'Временный знак на жёлтом фоне важнее постоянного, если они противоречат?';

  @override
  String get gameSignScenario1_25_0Explanation =>
      'Да. При противоречии временных и постоянных знаков выполняют требование временного.';

  @override
  String get gameSignScenario1_25_1Prompt =>
      'Перед знаком дорожных работ обязательно остановиться?';

  @override
  String get gameSignScenario1_25_1Explanation =>
      'Нет. Сам знак не требует остановки. Нужно учитывать дорожные работы и выбрать безопасную скорость.';

  @override
  String get gameSignScenario2_1_0Prompt =>
      'Без светофора вы имеете преимущество перед машиной со второстепенной?';

  @override
  String get gameSignScenario2_1_0Explanation =>
      'Да. На нерегулируемом перекрёстке главная дорога даёт преимущество перед второстепенной (п. 13.9).';

  @override
  String get gameSignScenario2_1_1Prompt =>
      'Можно ехать на красный, если вы на главной дороге?';

  @override
  String get gameSignScenario2_1_1Explanation =>
      'Нет. На регулируемом перекрёстке нужно выполнять сигналы светофора (п. 6.15).';

  @override
  String get gameSignScenario2_1_2Prompt =>
      'Можно оставить машину на проезжей части главной дороги вне населённого пункта?';

  @override
  String get gameSignScenario2_1_2Explanation =>
      'Нет. На таких дорогах стоянка на проезжей части вне населённого пункта запрещена (п. 12.5).';

  @override
  String get gameSignScenario2_2_0Prompt =>
      'Знак обозначает конец главной дороги?';

  @override
  String get gameSignScenario2_2_0Explanation =>
      'Да. Преимущество, которое давал знак «Главная дорога», заканчивается.';

  @override
  String get gameSignScenario2_2_1Prompt =>
      'Этот знак сам по себе требует остановиться?';

  @override
  String get gameSignScenario2_2_1Explanation =>
      'Нет. Он отменяет статус главной дороги. Порядок проезда определяют другие знаки и правила.';

  @override
  String get gameSignScenario2_3_1_0Prompt =>
      'Без светофора машина с пересекаемой дороги должна уступить вам?';

  @override
  String get gameSignScenario2_3_1_0Explanation =>
      'Да. Знак показывает пересечение главной дороги со второстепенной (п. 13.9).';

  @override
  String get gameSignScenario2_3_1_1Prompt =>
      'Без светофора нужно уступить машине справа со второстепенной дороги?';

  @override
  String get gameSignScenario2_3_1_1Explanation =>
      'Нет. Преимущество у вас: вы на главной дороге. Правило «помехи справа» здесь не применяется.';

  @override
  String get gameSignScenario2_4_0Prompt =>
      'Без светофора нужно уступить машинам на пересекаемой дороге?';

  @override
  String get gameSignScenario2_4_0Explanation =>
      'Да. Знак требует уступить машинам на пересекаемой дороге. При табличке 8.13 — машинам на главной дороге.';

  @override
  String get gameSignScenario2_4_1Prompt =>
      'Дорога свободна. Перед этим знаком всё равно нужно остановиться?';

  @override
  String get gameSignScenario2_4_1Explanation =>
      'Нет. Обязательной остановки нет, если вы никому не мешаете.';

  @override
  String get gameSignScenario2_4_2Prompt =>
      'Оба на второстепенной: вы прямо, встречный налево. Он должен уступить?';

  @override
  String get gameSignScenario2_4_2Explanation =>
      'Да. При равном приоритете встречный автомобиль, поворачивающий налево, уступает едущему прямо (п. 13.12).';

  @override
  String get gameSignScenario2_5_0Prompt =>
      'Перед STOP нужно остановиться, даже если дорога свободна?';

  @override
  String get gameSignScenario2_5_0Explanation =>
      'Да. Остановитесь перед стоп-линией, а если её нет — перед краем пересекаемой проезжей части. У переезда без стоп-линии — перед знаком.';

  @override
  String get gameSignScenario2_5_1Prompt =>
      'Можно проехать STOP без остановки, если всё хорошо видно?';

  @override
  String get gameSignScenario2_5_1Explanation =>
      'Нет. Знак требует полной остановки даже при свободной дороге.';

  @override
  String get gameSignScenario2_6_0Prompt =>
      'Въезд помешает встречной машине. Нужно уступить?';

  @override
  String get gameSignScenario2_6_0Explanation =>
      'Да. Нельзя въезжать на узкий участок, если это затруднит встречное движение.';

  @override
  String get gameSignScenario2_6_1Prompt =>
      'Этот знак даёт вам преимущество перед встречными?';

  @override
  String get gameSignScenario2_6_1Explanation =>
      'Нет. Преимущество у встречного транспорта.';

  @override
  String get gameSignScenario2_7_0Prompt =>
      'На узком участке преимущество у вас?';

  @override
  String get gameSignScenario2_7_0Explanation =>
      'Да. Этот знак даёт преимущество перед встречными машинами.';

  @override
  String get gameSignScenario2_7_1Prompt =>
      'Этот знак даёт преимущество встречной машине?';

  @override
  String get gameSignScenario2_7_1Explanation =>
      'Нет. Преимущество у транспорта, движущегося в вашем направлении.';

  @override
  String get gameSignScenario3_1_0Prompt =>
      'Этот знак запрещает въезд обычному такси?';

  @override
  String get gameSignScenario3_1_0Explanation =>
      'Да. Такси и каршеринг должны выполнять запрет. Исключение — маршрутный транспорт.';

  @override
  String get gameSignScenario3_1_1Prompt =>
      'Можно въехать, только потому что вы живёте за знаком?';

  @override
  String get gameSignScenario3_1_1Explanation =>
      'Нет. Для жителей исключения нет. Не путайте этот знак со знаком «Движение запрещено».';

  @override
  String get gameSignScenario3_1_2Prompt =>
      'Можно въехать маршрутному автобусу на своём маршруте?';

  @override
  String get gameSignScenario3_1_2Explanation =>
      'Да. Запрет этого знака не действует на маршрутные транспортные средства.';

  @override
  String get gameSignScenario3_2_0Prompt =>
      'Можно проехать к своему дому в зоне этого знака?';

  @override
  String get gameSignScenario3_2_0Explanation =>
      'Да. Жителям разрешён проезд к дому. Въезжать и выезжать нужно на ближайшем к нему перекрёстке.';

  @override
  String get gameSignScenario3_2_1Prompt =>
      'Можно проехать эту зону насквозь на обычном автомобиле?';

  @override
  String get gameSignScenario3_2_1Explanation =>
      'Нет. Знак запрещает движение. Проезд жителей и обслуживающих машин — исключения для доступа к месту назначения.';

  @override
  String get gameSignScenario3_2_2Prompt =>
      'Знак запрещает проезд водителю с инвалидностью I группы и знаком «Инвалид»?';

  @override
  String get gameSignScenario3_2_2Explanation =>
      'Нет. Знак не действует на машины водителей с инвалидностью I–II групп или перевозящие их и детей-инвалидов, со знаком «Инвалид».';

  @override
  String get gameSignScenario3_4_0Prompt =>
      'Этот знак запрещает движение легковых автомобилей?';

  @override
  String get gameSignScenario3_4_0Explanation =>
      'Нет. Он ограничивает движение грузовиков, тракторов и самоходных машин.';

  @override
  String get gameSignScenario3_4_1Prompt =>
      'Можно обычному грузовику с разрешённой массой 5 т проехать под этот знак?';

  @override
  String get gameSignScenario3_4_1Explanation =>
      'Да. На показанном знаке указан порог 8 т. Разрешённая максимальная масса 5 т его не превышает.';

  @override
  String get gameSignScenario3_18_1_0Prompt =>
      'Этот знак запрещает поворот налево?';

  @override
  String get gameSignScenario3_18_1_0Explanation =>
      'Нет. Он запрещает только поворот направо на ближайшем пересечении проезжих частей.';

  @override
  String get gameSignScenario3_18_1_1Prompt =>
      'Можно повернуть направо на ближайшем пересечении?';

  @override
  String get gameSignScenario3_18_1_1Explanation =>
      'Нет. Поворот направо на ближайшем пересечении запрещён.';

  @override
  String get gameSignScenario3_18_2_0Prompt => 'Этот знак запрещает разворот?';

  @override
  String get gameSignScenario3_18_2_0Explanation =>
      'Нет. Он запрещает поворот налево, но сам по себе не запрещает разворот.';

  @override
  String get gameSignScenario3_18_2_1Prompt =>
      'Можно повернуть налево на ближайшем пересечении?';

  @override
  String get gameSignScenario3_18_2_1Explanation =>
      'Нет. Поворот налево на ближайшем пересечении запрещён.';

  @override
  String get gameSignScenario3_19_0Prompt =>
      'Этот знак запрещает поворот налево?';

  @override
  String get gameSignScenario3_19_0Explanation =>
      'Нет. Он запрещает только разворот.';

  @override
  String get gameSignScenario3_19_1Prompt =>
      'Можно развернуться в месте действия этого знака?';

  @override
  String get gameSignScenario3_19_1Explanation => 'Нет. Разворот запрещён.';

  @override
  String get gameSignScenario3_20_0Prompt =>
      'Этот знак разрешает обгон тихоходной машины с соответствующим знаком?';

  @override
  String get gameSignScenario3_20_0Explanation =>
      'Да. Тихоходные машины — исключение из запрета знака 3.20. Другие запреты обгона и разметку тоже нужно учитывать.';

  @override
  String get gameSignScenario3_20_1Prompt =>
      'Можно обогнать обычную легковую машину, если она едет всего 25 км/ч?';

  @override
  String get gameSignScenario3_20_1Explanation =>
      'Нет. Низкая скорость не делает легковой автомобиль тихоходным транспортным средством.';

  @override
  String get gameSignScenario3_20_2Prompt =>
      'Этот знак разрешает обгон мотоцикла без коляски?';

  @override
  String get gameSignScenario3_20_2Explanation =>
      'Да. Двухколёсные мотоциклы без бокового прицепа — исключение из запрета этого знака.';

  @override
  String get gameSignScenario3_24_0Prompt =>
      'Число на знаке — максимально разрешённая скорость?';

  @override
  String get gameSignScenario3_24_0Explanation =>
      'Да. Быстрее указанного ехать нельзя. При плохой видимости безопасная скорость может быть ниже.';

  @override
  String get gameSignScenario3_24_1Prompt =>
      'Этот знак требует ехать не медленнее указанного числа?';

  @override
  String get gameSignScenario3_24_1Explanation =>
      'Нет. Это ограничение максимальной скорости, а не минимальной.';

  @override
  String get gameSignScenario3_27_0Prompt =>
      'Можно остановить обычную машину на минуту, чтобы высадить пассажира?';

  @override
  String get gameSignScenario3_27_0Explanation =>
      'Нет. Знак запрещает остановку и стоянку. Высадка пассажира — тоже остановка.';

  @override
  String get gameSignScenario3_27_1Prompt =>
      'Знак «Инвалид» сам по себе разрешает остановку здесь?';

  @override
  String get gameSignScenario3_27_1Explanation =>
      'Нет. Льгота сама по себе не отменяет знак «Остановка запрещена». Исключение может обозначаться табличкой 8.18.';

  @override
  String get gameSignScenario3_27_2Prompt =>
      'Можно оставить обычную машину под этим знаком?';

  @override
  String get gameSignScenario3_27_2Explanation =>
      'Нет. Знак запрещает и остановку, и стоянку.';

  @override
  String get gameSignScenario3_28_0Prompt =>
      'Можно остановиться, чтобы высадить пассажира?';

  @override
  String get gameSignScenario3_28_0Explanation =>
      'Да. Знак запрещает стоянку, но допускает остановку. Время, необходимое для посадки, высадки или погрузки, может превышать 5 минут.';

  @override
  String get gameSignScenario3_28_1Prompt =>
      'Можно оставить обычную машину на 20 минут, без посадки и погрузки?';

  @override
  String get gameSignScenario3_28_1Explanation =>
      'Нет. Это стоянка: остановка более 5 минут, не связанная с посадкой, высадкой или погрузкой (п. 1.2).';

  @override
  String get gameSignScenario3_28_2Prompt =>
      'Этот запрет действует на машину со знаком «Инвалид», имеющую право на льготу?';

  @override
  String get gameSignScenario3_28_2Explanation =>
      'Нет. При наличии права на бесплатную парковку и знака «Инвалид» предусмотрено исключение, включая перевозку таких инвалидов и детей-инвалидов.';

  @override
  String get gameSignScenario3_29_0Prompt =>
      'Знаки запрета по чётным и нечётным дням стоят с двух сторон. Можно парковаться с 21 до 24 часов?';

  @override
  String get gameSignScenario3_29_0Explanation =>
      'Да. При таком сочетании знаков с 21:00 до 24:00 — время перестановки, когда стоянка разрешена с обеих сторон.';

  @override
  String get gameSignScenario3_29_1Prompt =>
      'Этот знак запрещает остановку на 3 минуты для посадки пассажира?';

  @override
  String get gameSignScenario3_29_1Explanation =>
      'Нет. Он запрещает только стоянку по нечётным числам. Остановка разрешена.';

  @override
  String get gameSignScenario3_31_0Prompt =>
      'Этот знак отменяет ограничения обгона и скорости?';

  @override
  String get gameSignScenario3_31_0Explanation =>
      'Да. Он завершает действие знаков 3.16, 3.20, 3.22, 3.24 и 3.26–3.30.';

  @override
  String get gameSignScenario3_31_1Prompt =>
      'Этот знак отменяет сигналы светофора и разметку?';

  @override
  String get gameSignScenario3_31_1Explanation =>
      'Нет. Светофоры и разметка продолжают действовать.';

  @override
  String get gameSignScenario4_1_1_0Prompt =>
      'Знак стоит в начале участка. Можно повернуть направо во двор?';

  @override
  String get gameSignScenario4_1_1_0Explanation =>
      'Да. В начале участка знак действует до ближайшего перекрёстка, но разрешает поворот направо на прилегающую территорию.';

  @override
  String get gameSignScenario4_1_1_1Prompt =>
      'Знак стоит перед перекрёстком. Можно повернуть налево?';

  @override
  String get gameSignScenario4_1_1_1Explanation =>
      'Нет. На ближайшем пересечении проезжих частей разрешено только прямо.';

  @override
  String get gameSignScenario4_1_2_0Prompt =>
      'На ближайшем пересечении нужно повернуть направо?';

  @override
  String get gameSignScenario4_1_2_0Explanation =>
      'Да. Для обычного автомобиля знак разрешает только поворот направо.';

  @override
  String get gameSignScenario4_1_2_1Prompt =>
      'Можно ехать прямо на ближайшем пересечении?';

  @override
  String get gameSignScenario4_1_2_1Explanation =>
      'Нет. Знак разрешает только направо.';

  @override
  String get gameSignScenario4_1_3_0Prompt => 'Этот знак разрешает разворот?';

  @override
  String get gameSignScenario4_1_3_0Explanation =>
      'Да. Знак, разрешающий поворот налево, разрешает и разворот.';

  @override
  String get gameSignScenario4_1_3_1Prompt =>
      'Можно ехать прямо на ближайшем пересечении?';

  @override
  String get gameSignScenario4_1_3_1Explanation =>
      'Нет. Знак разрешает налево и разворот.';

  @override
  String get gameSignScenario4_1_4_0Prompt => 'Можно ехать прямо или направо?';

  @override
  String get gameSignScenario4_1_4_0Explanation =>
      'Да. Знак разрешает оба этих направления.';

  @override
  String get gameSignScenario4_1_4_1Prompt =>
      'Можно развернуться на ближайшем пересечении?';

  @override
  String get gameSignScenario4_1_4_1Explanation =>
      'Нет. Разрешены только прямо и направо.';

  @override
  String get gameSignScenario4_1_5_0Prompt =>
      'Можно развернуться из крайней левой полосы?';

  @override
  String get gameSignScenario4_1_5_0Explanation =>
      'Да. Разрешённый поворот налево допускает и разворот.';

  @override
  String get gameSignScenario4_1_5_1Prompt =>
      'Можно повернуть направо на ближайшем пересечении?';

  @override
  String get gameSignScenario4_1_5_1Explanation =>
      'Нет. Знак разрешает прямо, налево и разворот.';

  @override
  String get gameSignScenario4_2_1_0Prompt =>
      'Препятствие нужно объехать справа?';

  @override
  String get gameSignScenario4_2_1_0Explanation =>
      'Да. Объезд разрешён только с указанной стрелкой стороны.';

  @override
  String get gameSignScenario4_2_1_1Prompt =>
      'Можно объехать препятствие слева, если встречных нет?';

  @override
  String get gameSignScenario4_2_1_1Explanation =>
      'Нет. Отсутствие встречных не отменяет предписанную сторону объезда.';

  @override
  String get gameSignScenario4_3_0Prompt =>
      'По кругу нужно ехать в направлении стрелок?';

  @override
  String get gameSignScenario4_3_0Explanation =>
      'Да. Знак задаёт направление кругового движения.';

  @override
  String get gameSignScenario4_3_1Prompt =>
      'Можно ехать по кругу против стрелок?';

  @override
  String get gameSignScenario4_3_1Explanation =>
      'Нет. По кругу едут только в указанном стрелками направлении.';

  @override
  String get gameSignScenario4_6_0Prompt =>
      'Этот знак задаёт минимальную скорость?';

  @override
  String get gameSignScenario4_6_0Explanation =>
      'Да. Можно ехать с указанной или большей скоростью, соблюдая максимальный предел и безопасность.';

  @override
  String get gameSignScenario4_6_1Prompt =>
      'Этот знак задаёт максимальную скорость?';

  @override
  String get gameSignScenario4_6_1Explanation =>
      'Нет. Это минимальная скорость. Максимальную ограничивает знак 3.24.';

  @override
  String get gameSignScenario5_1_0Prompt =>
      'Легковое авто без прицепа: общий предел на автомагистрали 110 км/ч?';

  @override
  String get gameSignScenario5_1_0Explanation =>
      'Да. Общий предел для легкового автомобиля без прицепа — 110 км/ч. Знаки могут устанавливать другой предел (п. 10.3).';

  @override
  String get gameSignScenario5_1_1Prompt =>
      'Можно сдать назад на автомагистрали?';

  @override
  String get gameSignScenario5_1_1Explanation =>
      'Нет. На автомагистрали движение задним ходом запрещено (п. 16.1).';

  @override
  String get gameSignScenario5_1_2Prompt => 'Мопеду можно на автомагистраль?';

  @override
  String get gameSignScenario5_1_2Explanation =>
      'Нет. Движение мопедов по автомагистралям запрещено (п. 16.1).';

  @override
  String get gameSignScenario5_3_0Prompt =>
      'На этой дороге запрещено движение задним ходом?';

  @override
  String get gameSignScenario5_3_0Explanation =>
      'Да. На дороге для автомобилей действуют запреты раздела 16, как на автомагистрали (п. 16.3).';

  @override
  String get gameSignScenario5_3_1Prompt =>
      'Можно остановиться на обочине просто для отдыха?';

  @override
  String get gameSignScenario5_3_1Explanation =>
      'Нет. Преднамеренная остановка допускается на специальных площадках. Вынужденная остановка — отдельный случай.';

  @override
  String get gameSignScenario5_5_0Prompt =>
      'Можно сдать назад на односторонней дороге, если это безопасно и место разрешает?';

  @override
  String get gameSignScenario5_5_0Explanation =>
      'Да. Сам знак этого не запрещает. Нельзя сдавать назад на перекрёстках, переходах и в других местах из пп. 8.11–8.12.';

  @override
  String get gameSignScenario5_5_1Prompt =>
      'Можно развернуться и ехать против одностороннего движения?';

  @override
  String get gameSignScenario5_5_1Explanation =>
      'Нет. Это движение против установленного направления.';

  @override
  String get gameSignScenario5_5_2Prompt =>
      'В населённом пункте можно парковать легковое авто слева на односторонней дороге?';

  @override
  String get gameSignScenario5_5_2Explanation =>
      'Да. Для легкового автомобиля это разрешено, если нет других запретов (п. 12.1).';

  @override
  String get gameSignScenario5_14_1_0Prompt =>
      'Такси и школьному автобусу можно ехать по этой полосе?';

  @override
  String get gameSignScenario5_14_1_0Explanation =>
      'Да. Пункт 18.2 допускает легковые такси и школьные автобусы. Велосипедистам можно лишь по такой полосе справа.';

  @override
  String get gameSignScenario5_14_1_1Prompt =>
      'Можно обычной легковушке ехать по автобусной полосе вдоль дороги?';

  @override
  String get gameSignScenario5_14_1_1Explanation =>
      'Нет. Обычным автомобилям движение по полосе запрещено. Перестроение для поворота, въезд и высадка при прерывистой разметке — отдельные исключения.';

  @override
  String get gameSignScenario5_15_1_0Prompt =>
      'Стрелка налево из крайней левой полосы разрешает и разворот?';

  @override
  String get gameSignScenario5_15_1_0Explanation =>
      'Да. Разворот разрешается из крайней левой полосы, если знак разрешает из неё поворот налево.';

  @override
  String get gameSignScenario5_19_1_0Prompt =>
      'Без светофора нужно уступить пешеходу, который переходит вашу дорогу?';

  @override
  String get gameSignScenario5_19_1_0Explanation =>
      'Да. На нерегулируемом переходе нужно уступить переходящим или вступившим на проезжую часть пешеходам (п. 14.1).';

  @override
  String get gameSignScenario5_19_1_1Prompt =>
      'Можно сдать назад на пешеходном переходе?';

  @override
  String get gameSignScenario5_19_1_1Explanation =>
      'Нет. На переходе запрещены и движение задним ходом, и разворот (пп. 8.11–8.12).';

  @override
  String get gameSignScenario5_19_1_2Prompt =>
      'Можно остановиться за 3 м перед переходом?';

  @override
  String get gameSignScenario5_19_1_2Explanation =>
      'Нет. Остановка запрещена на переходе и ближе 5 м перед ним (п. 12.4).';

  @override
  String get gameSignScenario5_20_0Prompt =>
      'Знак показывает начало искусственной неровности?';

  @override
  String get gameSignScenario5_20_0Explanation =>
      'Да. Его устанавливают на ближайшей границе искусственной неровности.';

  @override
  String get gameSignScenario5_20_1Prompt =>
      'Перед искусственной неровностью обязательно остановиться?';

  @override
  String get gameSignScenario5_20_1Explanation =>
      'Нет. Знак не требует остановки. Выберите безопасную скорость для проезда.';

  @override
  String get gameSignScenario5_21_0Prompt =>
      'В жилой зоне пешеходы имеют преимущество?';

  @override
  String get gameSignScenario5_21_0Explanation =>
      'Да. Пешеходы могут идти и по тротуару, и по проезжей части, но не должны необоснованно мешать машинам (п. 17.1).';

  @override
  String get gameSignScenario5_21_1Prompt =>
      'Можно ехать по жилой зоне со скоростью 30 км/ч?';

  @override
  String get gameSignScenario5_21_1Explanation =>
      'Нет. В жилой зоне и во дворе предел — 20 км/ч (п. 10.2).';

  @override
  String get gameSignScenario5_21_2Prompt =>
      'Можно проехать жилую зону насквозь, чтобы сократить путь?';

  @override
  String get gameSignScenario5_21_2Explanation =>
      'Нет. Сквозное движение в жилой зоне запрещено (п. 17.2).';

  @override
  String get gameSignScenario5_23_1_0Prompt =>
      'После этого знака общий предел скорости — 60 км/ч?';

  @override
  String get gameSignScenario5_23_1_0Explanation =>
      'Да. Здесь начинаются правила для населённого пункта. Общий предел — 60 км/ч, если не установлен другой (п. 10.2).';

  @override
  String get gameSignScenario5_23_1_1Prompt =>
      'Можно сразу после этого знака ехать 90 км/ч без других знаков?';

  @override
  String get gameSignScenario5_23_1_1Explanation =>
      'Нет. Действует общий предел населённого пункта — 60 км/ч.';

  @override
  String get gameSignScenario5_25_0Prompt =>
      'Этот знак сам по себе вводит предел 60 км/ч?';

  @override
  String get gameSignScenario5_25_0Explanation =>
      'Нет. На обозначенной дороге правила для населённого пункта не действуют. Скорость зависит от дороги, машины и других знаков.';

  @override
  String get gameSignScenario5_25_1Prompt =>
      'Синий знак населённого пункта отменяет ранее установленный предел скорости?';

  @override
  String get gameSignScenario5_25_1Explanation =>
      'Нет. Сам знак не отменяет ограничение скорости, установленное другим знаком.';

  @override
  String get gameSignScenario6_2_0Prompt =>
      'Скорость на этом знаке — рекомендация?';

  @override
  String get gameSignScenario6_2_0Explanation =>
      'Да. Знак рекомендует скорость, но не отменяет обязательные ограничения и требование безопасности.';

  @override
  String get gameSignScenario6_2_1Prompt =>
      'Нужно обязательно ехать ровно с указанной скоростью?';

  @override
  String get gameSignScenario6_2_1Explanation =>
      'Нет. Это рекомендуемая, а не обязательная скорость.';

  @override
  String get gameSignScenario6_3_1_0Prompt =>
      'Этот знак обозначает место для разворота?';

  @override
  String get gameSignScenario6_3_1_0Explanation =>
      'Да. Здесь предусмотрено место для разворота.';

  @override
  String get gameSignScenario6_3_1_1Prompt =>
      'Можно здесь повернуть налево во двор?';

  @override
  String get gameSignScenario6_3_1_1Explanation =>
      'Нет. Знак обозначает место для разворота и запрещает поворот налево.';

  @override
  String get gameSignScenario6_4_0Prompt => 'Этот знак обозначает парковку?';

  @override
  String get gameSignScenario6_4_0Explanation =>
      'Да. Знак указывает парковку. Таблички могут уточнять, кому, когда и как разрешена стоянка.';

  @override
  String get gameSignScenario6_4_1Prompt =>
      'Перед этим знаком нужно обязательно остановиться?';

  @override
  String get gameSignScenario6_4_1Explanation =>
      'Нет. Он указывает место парковки, а не требует остановки.';

  @override
  String get gameSignScenario6_16_0Prompt =>
      'Знак показывает, где остановиться на запрещающий сигнал?';

  @override
  String get gameSignScenario6_16_0Explanation =>
      'Да. Остановитесь перед знаком при запрещающем сигнале светофора или регулировщика (п. 6.13).';

  @override
  String get gameSignScenario6_16_1Prompt =>
      'Светофор зелёный, регулировщика нет. Знак требует остановиться?';

  @override
  String get gameSignScenario6_16_1Explanation =>
      'Нет. Сам знак «Стоп-линия» при разрешающем сигнале не требует остановки.';

  @override
  String get gameSignScenario7_1_0Prompt =>
      'Знак указывает пункт первой медицинской помощи?';

  @override
  String get gameSignScenario7_1_0Explanation =>
      'Да. Он сообщает, где находится пункт первой медицинской помощи.';

  @override
  String get gameSignScenario7_1_1Prompt =>
      'Этот знак сам по себе ограничивает скорость до 20 км/ч?';

  @override
  String get gameSignScenario7_1_1Explanation =>
      'Нет. Знаки сервиса не вводят ограничений скорости.';

  @override
  String get gameSignScenario7_3_0Prompt => 'Знак указывает автозаправку?';

  @override
  String get gameSignScenario7_3_0Explanation =>
      'Да. Знак обозначает автозаправочную станцию.';

  @override
  String get gameSignScenario7_3_1Prompt =>
      'Этот знак даёт преимущество при выезде с заправки на дорогу?';

  @override
  String get gameSignScenario7_3_1Explanation =>
      'Нет. При выезде с прилегающей территории нужно уступить участникам движения на дороге (п. 8.3).';

  @override
  String get gameSignScenario8_1_1_0Prompt =>
      'Табличка показывает расстояние до места, где начинается ограничение?';

  @override
  String get gameSignScenario8_1_1_0Explanation =>
      'Да. Табличка показывает одно расстояние: от знака до опасного участка, объекта или места начала ограничения.';

  @override
  String get gameSignScenario8_1_1_1Prompt =>
      'Табличка показывает длину зоны действия знака?';

  @override
  String get gameSignScenario8_1_1_1Explanation =>
      'Нет. Длину зоны действия показывает табличка 8.2.1.';

  @override
  String get gameSignScenario8_2_1_0Prompt =>
      'Табличка показывает длину опасного участка или зоны действия?';

  @override
  String get gameSignScenario8_2_1_0Explanation =>
      'Да. Это протяжённость участка или зоны действия знака.';

  @override
  String get gameSignScenario8_2_1_1Prompt =>
      'Знак начнёт действовать только через указанное расстояние?';

  @override
  String get gameSignScenario8_2_1_1Explanation =>
      'Нет. Табличка показывает длину зоны, а не расстояние до её начала.';

  @override
  String get gameSignScenario8_2_3_0Prompt =>
      'Стрелка вниз означает конец запрета остановки или стоянки?';

  @override
  String get gameSignScenario8_2_3_0Explanation =>
      'Да. Она указывает конец зоны действия знаков 3.27–3.30.';

  @override
  String get gameSignScenario8_2_3_1Prompt =>
      'После этой таблички прежний запрет стоянки продолжается?';

  @override
  String get gameSignScenario8_2_3_1Explanation =>
      'Нет. Зона запрета заканчивается. Другие правила остановки и стоянки сохраняются.';

  @override
  String get gameSignScenario8_4_1_0Prompt =>
      'Табличка относится к грузовикам с разрешённой массой более 3,5 т?';

  @override
  String get gameSignScenario8_4_1_0Explanation =>
      'Да. В том числе к таким грузовикам с прицепом. Учитывают разрешённую максимальную, а не фактическую массу.';

  @override
  String get gameSignScenario8_4_1_1Prompt =>
      'Знак с этой табличкой действует на легковое авто?';

  @override
  String get gameSignScenario8_4_1_1Explanation =>
      'Нет. Табличка распространяет знак на грузовики с разрешённой максимальной массой более 3,5 т.';

  @override
  String get gameSignScenario8_4_3_0Prompt =>
      'Табличка относится к легковым авто и грузовикам до 3,5 т включительно?';

  @override
  String get gameSignScenario8_4_3_0Explanation =>
      'Да. Учитывается разрешённая максимальная масса грузовика.';

  @override
  String get gameSignScenario8_4_3_1Prompt =>
      'Знак с этой табличкой действует на автобус?';

  @override
  String get gameSignScenario8_4_3_1Explanation =>
      'Нет. Эта табличка относится к легковым автомобилям и грузовикам до 3,5 т включительно.';

  @override
  String get gameSignScenario8_17_0Prompt =>
      'Со знаком парковки табличка выделяет места для машин со знаком «Инвалид»?';

  @override
  String get gameSignScenario8_17_0Explanation =>
      'Да. Места предназначены для машин, имеющих право на такую парковку, с опознавательным знаком «Инвалид», в том числе перевозящих детей-инвалидов.';

  @override
  String get gameSignScenario8_17_1Prompt =>
      'Можно оставить здесь обычную машину без знака «Инвалид» на 10 минут?';

  @override
  String get gameSignScenario8_17_1Explanation =>
      'Нет. Эти парковочные места предназначены для машин со знаком «Инвалид», имеющих право на льготу.';

  @override
  String get gameSignScenario5_15_1_1Prompt =>
      'Из средней полосы стрелка только прямо. Можно повернуть налево?';

  @override
  String get gameSignScenario5_15_1_1Explanation =>
      'Нет. Из этой полосы разрешено только прямо. Для поворота нужно заранее занять подходящую полосу.';

  @override
  String get gamesRoadSignsTitle => 'Квиз';

  @override
  String get gamesViolatorTitle => 'Нарушитель';

  @override
  String get gamesParkingTitle => 'Парковка';

  @override
  String get driveMode => 'Режим заезда';

  @override
  String get driveFree => 'Свободный заезд';

  @override
  String get driveExam => 'Экзамен';

  @override
  String get driveSprint => 'Vice City';

  @override
  String get driveFreeHint => 'Набирайте очки, пока есть жизни';

  @override
  String driveExamHint(int count) {
    return 'Ответьте на $count вопросов ПДД';
  }

  @override
  String driveSprintHint(int seconds) {
    return 'Спринт на $seconds с без вопросов';
  }

  @override
  String driveLocked(int streak) {
    return 'Ответьте верно $streak раз подряд';
  }

  @override
  String get driveStartExam => 'Начать экзамен';

  @override
  String get driveMissions => 'Задания';

  @override
  String get driveNewMissions => 'Заменить выполненные';

  @override
  String get driveVoice => 'Озвучка вопросов';

  @override
  String get driveGestures => 'Управление свайпами';

  @override
  String get driveChangeLane => 'Сменить полосу';

  @override
  String get driveEnabled => 'Включено';

  @override
  String get driveDisabled => 'Выключено';

  @override
  String get driveDebug => 'Отладка';

  @override
  String get driveCollectStars => 'Соберите звёзды';

  @override
  String get driveCorrect => 'Дайте верные ответы';

  @override
  String get driveOvertake => 'Обгоны с малым интервалом';

  @override
  String get driveCameras => 'Соблюдайте скорость у камер';

  @override
  String get driveYield => 'Уступите спецтранспорту';

  @override
  String get driveYieldOk => 'Спецтранспорт пропущен';

  @override
  String get driveGreen => 'Проедьте на зелёный';

  @override
  String get driveUseTurbo => 'Включите турбо';

  @override
  String get driveTravel => 'Общая дистанция, м';

  @override
  String get driveFork => 'Выберите путь на развилках';

  @override
  String get driveBus => 'Оставьте полосу А свободной';

  @override
  String get driveRankNovice => 'Новичок';

  @override
  String get driveRankCadet => 'Курсант';

  @override
  String get driveRankDriver => 'Водитель';

  @override
  String get driveRankExperienced => 'Опытный';

  @override
  String get driveRankPro => 'Профи';

  @override
  String get driveRankInstructor => 'Инструктор';

  @override
  String get driveRankExpert => 'Эксперт ПДД';

  @override
  String get driveRankMaster => 'Мастер ПДД';

  @override
  String get driveStart => 'Старт';

  @override
  String get drivePace => 'Темп';

  @override
  String get driveBoost => 'Форсаж';

  @override
  String get drivePro => 'Профи';

  @override
  String get driveLegend => 'Легенда';

  @override
  String get driveExpress => 'Экспресс';

  @override
  String get driveStarLane => 'Звёзды ×2';

  @override
  String get driveDetour => 'Объезд';

  @override
  String get driveSlalom => 'Слалом';

  @override
  String get driveChase => 'Погоня';

  @override
  String get driveFestival => 'Фестиваль';

  @override
  String get driveGarageTitle => 'Гараж';

  @override
  String get driveGarageCars => 'Машины';

  @override
  String get driveGaragePaint => 'Цвета';

  @override
  String get driveGarageTuning => 'Тюнинг';

  @override
  String get driveGarageBack => 'Назад';

  @override
  String get driveGaragePrev => 'Предыдущая машина';

  @override
  String get driveGarageNext => 'Следующая машина';

  @override
  String get driveGarageRotate => 'Повернуть машину';

  @override
  String get driveGarageChoose => 'Выбрать';

  @override
  String get driveGarageApply => 'Применить';

  @override
  String get driveGarageBuy => 'Купить за';

  @override
  String get driveGarageDone => 'Готово';

  @override
  String get driveGarageAll => 'Для всех машин';

  @override
  String get driveGarageMax => 'Макс.';

  @override
  String get driveGarageSpeed => 'Скорость';

  @override
  String get driveGarageControl => 'Управление';

  @override
  String get driveGarageBonus => 'Бонусы';

  @override
  String get driveGarageEngine => 'Двигатель';

  @override
  String get driveGarageSuspension => 'Подвеска';

  @override
  String get driveGarageEngineInfo => 'Скорость +2,5%, время турбо +10%';

  @override
  String get driveGarageSuspensionInfo => 'Управление +7%, занос короче на 10%';

  @override
  String get driveGarageBonusInfo => 'Звёзды +6%, время бонусов +12%';

  @override
  String driveGarageRankRequired(String rank) {
    return 'Нужно звание: $rank';
  }

  @override
  String get driveGarageMini => 'Мини';

  @override
  String get driveGarageHatch => 'Хэтчбек';

  @override
  String get driveGarageSedan => 'Седан';

  @override
  String get driveGarageCoupe => 'Купе';

  @override
  String get driveGarageWagon => 'Универсал';

  @override
  String get driveGarageSuv => 'Кроссовер';

  @override
  String get driveGaragePickup => 'Пикап';

  @override
  String get driveGarageCyber => 'Киберкар';

  @override
  String get driveGarageMiniPerk => 'Турбо заряжается на 15% быстрее';

  @override
  String get driveGarageHatchPerk => 'На 20% больше звёзд на трассе';

  @override
  String get driveGarageSedanPerk => 'На 35% больше звёзд за верные ответы';

  @override
  String get driveGarageCoupePerk => 'Турбо заряжается на 35% быстрее';

  @override
  String get driveGarageWagonPerk => 'Защитный щит на старте';

  @override
  String get driveGarageSuvPerk => 'Четыре жизни вместо трёх';

  @override
  String get driveGaragePickupPerk => 'Турбо и бонусы действуют на 40% дольше';

  @override
  String get driveGarageCyberPerk =>
      'Магнит на 7 м и на 25% больше звёзд на трассе';

  @override
  String get driveGaragePddBlue => 'Синий';

  @override
  String get driveGarageRacingRed => 'Красный';

  @override
  String get driveGarageNeonLime => 'Лайм';

  @override
  String get driveGarageEmerald => 'Изумрудный';

  @override
  String get driveGarageCyberGold => 'Золотой';

  @override
  String get driveGarageHotPink => 'Розовый';

  @override
  String get driveGarageStealthBlack => 'Чёрный';

  @override
  String get driveGarageLeopard => 'Леопард';

  @override
  String get drivePlayBrake => 'Тормоз';

  @override
  String get drivePlayTurbo => 'Турбо';

  @override
  String get drivePlayLane => 'Выберите полосу';

  @override
  String get drivePlayBlocked => 'Смените полосу';

  @override
  String get drivePlayMissionDone => 'Задание выполнено';

  @override
  String get driveStars => 'Звёзды';

  @override
  String driveResultRewards(int count) {
    return 'Звёзды за заезд · $count';
  }

  @override
  String driveResultQuestion(int ticket, int number) {
    return 'Билет $ticket · Вопрос $number';
  }

  @override
  String get driveResultClosedLane => 'Закрытая полоса';

  @override
  String get driveSteer => 'Смахните вбок, чтобы сменить полосу';

  @override
  String get driveTurboReady => 'Турбо готово. Смахните вверх';

  @override
  String get driveJump => 'Прыжок';

  @override
  String get driveFlip => 'Сальто';

  @override
  String get driveRoll => 'Бочка';

  @override
  String get driveSpin => 'Разворот 360°';

  @override
  String get driveSlow => 'Снизьте скорость';

  @override
  String get driveSpeedOK => 'Скорость в норме';

  @override
  String get driveSpeeding => 'Превышение скорости';

  @override
  String get driveLaneClear => 'Полоса свободна';

  @override
  String get driveMoveLeft => 'Перестройтесь влево';

  @override
  String get driveIce => 'Гололёд';

  @override
  String get driveWater => 'Аквапланирование';

  @override
  String get driveBrakeNow => 'Красный свет. Тормозите';

  @override
  String get driveWaitGreen => 'Дождитесь зелёного';

  @override
  String get driveGo => 'Можно ехать';

  @override
  String get driveRed => 'Красный свет';

  @override
  String get driveSlowed => 'Блокпост. Скорость снижена';

  @override
  String get driveHeart => 'Ещё одна жизнь';

  @override
  String get driveNear => 'Обгон';

  @override
  String get driveRam => 'Таран';

  @override
  String get driveFinish => 'Заезд завершён';

  @override
  String get driveSprintFinish => 'Спринт завершён';

  @override
  String get driveExamFinish => 'Экзамен сдан';

  @override
  String get driveGold => 'Экзамен на золото';

  @override
  String get driveSilver => 'Экзамен на серебро';

  @override
  String get driveReverse => 'Руль наоборот';

  @override
  String get driveFlat => 'Прокол колеса';

  @override
  String get driveFog => 'Туман';

  @override
  String get driveTraffic => 'Плотный поток';

  @override
  String get driveShield => 'Щит';

  @override
  String get driveNitro => 'Нитро';

  @override
  String get driveMagnet => 'Магнит';

  @override
  String get driveRings => 'Проезжайте сквозь кольца';

  @override
  String get driveEscape => 'Объезжайте блокпосты';

  @override
  String get driveWave => 'Собирайте звёзды';

  @override
  String get gamesDriveTitle => 'Драйв';

  @override
  String get gameParkingTouch => 'Касание!';

  @override
  String get gameParkingParked => 'Припарковано';

  @override
  String get gameParkingFindSpot => 'Найдите место, где можно встать';

  @override
  String get gameParkingBusStop => 'Ближе 15 м к остановке нельзя';

  @override
  String get gameParkingNoStopping => 'Знак 3.27: остановка запрещена';

  @override
  String get gameParkingJunction => 'Ближе 5 м к перекрёстку нельзя';

  @override
  String gameParkingLevel(int number) {
    return 'Уровень $number';
  }

  @override
  String get gameParkingNext => 'Дальше';

  @override
  String get gameParkingLevels => 'Уровни';

  @override
  String get gamesSignsTitle => 'Это знак';

  @override
  String get gamesCrossroadsTitle => 'Перекрёсток';

  @override
  String get gamesPlay => 'Играть';

  @override
  String get gamesWeeklyScoreLabel => 'За неделю';

  @override
  String gamesWeeklyScore(int score) {
    return 'Очки за неделю: $score';
  }

  @override
  String gamesRecordScore(String score) {
    return 'Рекорд: $score';
  }

  @override
  String gamesRunsFraction(int count, int max) {
    return '$count/$max заездов';
  }

  @override
  String gamesRefillIn(String time) {
    return 'Заезды восстановятся через: $time';
  }

  @override
  String get gamesPremiumBadge => 'Премиум';

  @override
  String get gamesPremiumHint => 'Доступно с Премиумом';

  @override
  String paywallLockedGame(String game) {
    return 'Игра «$game» доступна с Премиумом';
  }

  @override
  String get gamesResumeRide => 'Продолжить заезд';

  @override
  String get gamesBeta => 'Бета';

  @override
  String get gameCityTitle => 'Живой город';

  @override
  String gamesRunsAvailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заезда доступны',
      many: '$count заездов доступны',
      few: '$count заезда доступны',
      one: '$count заезд доступен',
    );
    return '$_temp0';
  }

  @override
  String get profileNickname => 'Никнейм';

  @override
  String get profileNicknameError =>
      'Введите никнейм от 1 до 30 символов без знаков < и >';

  @override
  String get profilePhotoPick => 'Выбрать фото';

  @override
  String get profilePhotoProvider => 'Фото аккаунта';

  @override
  String get profilePhotoError =>
      'Не удалось открыть фото. Выберите другое изображение.';

  @override
  String get profileVisibility =>
      'Никнейм и аватар видны другим игрокам в рейтинге.';

  @override
  String get profileSave => 'Сохранить';

  @override
  String get profileSaveError =>
      'Не удалось сохранить профиль. Попробуйте ещё раз.';

  @override
  String get avatarChoiceTitle => 'Аватар';

  @override
  String get avatarOwnPhoto => 'Моё фото';

  @override
  String get avatarCone => 'Дорожный конус';

  @override
  String get gasStationName => 'ГазЛукПук';

  @override
  String get gameRatingAllGames =>
      'Очки всех игр · мини-игры: от 5 верных ответов и 75% точности';

  @override
  String get paymentRegionUnavailable => 'Оплата недоступна в вашем регионе';

  @override
  String gameCurrentCombo(int count) {
    return 'Комбо $count';
  }

  @override
  String gameRatingResultsIn(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days дня',
      many: '$days дней',
      few: '$days дня',
      one: '$days день',
    );
    String _temp1 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours часа',
      many: '$hours часов',
      few: '$hours часа',
      one: '$hours час',
    );
    return 'Итоги рейтинга через: $_temp0 $_temp1';
  }

  @override
  String get languageSetting => 'Язык';

  @override
  String get languageRu => 'Русский';

  @override
  String get languageEn => 'English';

  @override
  String get languageKk => 'Қазақша';

  @override
  String get languageSystem => 'По умолчанию (системный)';

  @override
  String get interfaceSection => 'Интерфейс';

  @override
  String get gameScoreRulesTitle => 'Как начисляются очки';

  @override
  String get gameScoreRulesBody =>
      'Каждый верный ответ приносит очки. Серия добавляет небольшой бонус, подсказка сохраняет половину награды. Ошибки сбрасывают серию, но заработанные очки остаются.';

  @override
  String gameScoreRewardLine(String game, int min, int max) {
    return '$game: $min–$max очков за верный ответ';
  }

  @override
  String gameScoreDailyBudget(int earned, int limit) {
    return 'Сегодня в рейтинг: $earned / $limit';
  }

  @override
  String gameScoreDailyLimitExplanation(int limit) {
    return 'В общий рейтинг можно заработать до $limit очков в сутки. После этого продолжайте играть для личных рекордов и обучения. Лимит обновляется в полночь по Москве.';
  }

  @override
  String get premiumAccessTitle => 'Премиум доступ';

  @override
  String get premiumBannerSubtitleUnlimited =>
      'Безлимитная лента, заезды и больше ИИ';

  @override
  String premiumBannerValidUntil(String date) {
    return 'Действует\nдо $date';
  }

  @override
  String premiumBannerCardsLeft(int remaining, int limit) {
    return 'Осталось бесплатных карточек: $remaining из $limit';
  }

  @override
  String get premiumBannerActive => 'АКТИВЕН';

  @override
  String get profileProviderGoogle => 'Google Аккаунт';

  @override
  String get profileProviderYandex => 'Яндекс ID';

  @override
  String get profileSignedOut => 'Вы вышли из аккаунта';

  @override
  String get profileDeleteConfirmTitle => 'Удалить аккаунт?';

  @override
  String get profileDeleteConfirmBody =>
      'Это действие навсегда удалит ваш профиль и привязку премиум-доступа к аккаунту.';

  @override
  String get profileDeleteConfirmAction => 'Удалить';

  @override
  String get profileSignOutAction => 'Выйти из аккаунта';

  @override
  String get profileDeleteAccountAction => 'Удалить аккаунт и данные';

  @override
  String get subscriptionNoExpiry => 'Бессрочно';

  @override
  String get subscriptionActiveTitle => 'Премиум-доступ активен';

  @override
  String subscriptionValidUntil(String date) {
    return 'Действует до $date';
  }

  @override
  String get subscriptionPerkFeedTitle => 'Безлимитная умная лента';

  @override
  String get subscriptionPerkFeedDescription =>
      'Все вопросы и категории доступны без ограничений';

  @override
  String get subscriptionPerkAiTitle => 'ИИ-разбор каждого вопроса';

  @override
  String get subscriptionPerkAiDescription =>
      'До 200 вопросов ИИ в сутки. Лимит обновляется в полночь UTC.';

  @override
  String get subscriptionPerkVoiceTitle => 'Студийная озвучка на русском';

  @override
  String get subscriptionPerkVoiceDescription =>
      'Студийная озвучка вопросов и билетов на русском языке';

  @override
  String subscriptionCancelInfoApple(String date) {
    return 'Вы можете отключить автопродление или изменить подписку в любой момент в настройках учетной записи Apple ID. При отмене доступ сохранится до $date.';
  }

  @override
  String subscriptionCancelInfoGoogle(String date) {
    return 'Вы можете отключить автопродление или изменить способ оплаты в любой момент в Google Play. При отмене подписка останется активной до $date.';
  }

  @override
  String get subscriptionManageAppStore => 'Управлять в App Store';

  @override
  String get subscriptionManageGooglePlay => 'Управлять в Google Play';

  @override
  String get restorePurchases => 'Восстановить покупки';

  @override
  String get paywallBadgePremiumActive => 'Премиум активен';

  @override
  String paywallBadgeCardsLeft(int remaining, int limit) {
    return 'Осталось $remaining из $limit карточек';
  }

  @override
  String get paywallBadgeCardsEmpty => 'Бесплатные карточки закончились';

  @override
  String get yandexUserDefaultName => 'Пользователь Яндекс';

  @override
  String get yandexSignInTitle => 'Вход с Яндекс ID';

  @override
  String get yandexPageLoadFailed =>
      'Страница входа Яндекса не загрузилась. Проверьте соединение.';

  @override
  String get yandexPageRetry => 'Повторить';

  @override
  String get feedLoadFailed => 'Не удалось загрузить вопросы';

  @override
  String get feedEmpty => 'Нет вопросов для отображения';

  @override
  String get feedSwipeHint => 'Свайпай';

  @override
  String get feedTipLabel => 'Совет';

  @override
  String feedLimitRemaining(int remaining, int limit) {
    return '$remaining из $limit';
  }

  @override
  String streakBadge(int count) {
    return '$count ПОДРЯД';
  }

  @override
  String get streakTitle5 => 'Старт идеальный!';

  @override
  String get streakSubtitle5 => 'Мотор прогрет, жми дальше!';

  @override
  String get streakTitle10 => 'В потоке без ошибок!';

  @override
  String get streakSubtitle10 => 'Ты отлично чувствуешь дорогу!';

  @override
  String get streakTitle20 => 'Огненный форсаж!';

  @override
  String get streakSubtitle20 => 'Билет за билетом! Инспектор в шоке!';

  @override
  String get streakTitle50 => 'Легенда автошколы!';

  @override
  String get streakSubtitle50 => 'Тебя уже ничто не остановит на дороге!';

  @override
  String get streakTitle100 => 'Космический уровень!';

  @override
  String get streakSubtitle100 => 'Экзамен сдашь даже с закрытыми глазами!';

  @override
  String get premiumCelebrationPurchasedTitle => 'Премиум открыт!';

  @override
  String get premiumCelebrationGrantedTitle => 'Вам выдан Премиум!';

  @override
  String get premiumCelebrationPurchasedBody =>
      'Спасибо за поддержку! Все возможности уже открыты.';

  @override
  String get premiumCelebrationGrantedBody =>
      'Все возможности уже открыты — пользуйтесь!';

  @override
  String premiumCelebrationUntil(String date) {
    return 'Доступ до $date';
  }

  @override
  String get premiumCelebrationLifetime => 'Доступ навсегда';

  @override
  String get premiumCelebrationAction => 'Отлично!';

  @override
  String get aiSheetTitle => 'ИИ-Автоинструктор';

  @override
  String get aiAnalysisTitle => 'Разбор от ИИ';

  @override
  String get aiLoadError =>
      'Не удалось получить ответ. Проверьте интернет-соединение и попробуйте еще раз.';

  @override
  String get aiLoadFailed => 'Не удалось загрузить ответ';

  @override
  String get aiThinking => 'ИИ анализирует ситуацию на дороге...';

  @override
  String get aiTyping => 'Нейросеть печатает ответ...';

  @override
  String get aiInputHint => 'Задайте вопрос нейросети...';

  @override
  String aiLimitExhausted(int limit) {
    return 'Лимит $limit вопросов исчерпан';
  }

  @override
  String get aiGoPremium => 'Premium — до 200 вопросов ИИ в сутки';

  @override
  String get crossroadsReasonRedLight =>
      'Проезд на запрещающий сигнал светофора (п. 6.2 ПДД РФ). Движение на красный свет категорически запрещено!';

  @override
  String get crossroadsReasonEarlyExit =>
      'Слишком ранний выезд: не уступил дорогу и не дождался освобождения перекрестка движущимся транспортом! (п. 13.8 ПДД РФ)';

  @override
  String get crossroadsArticleRedLight => 'Пункт 6.2 ПДД РФ';

  @override
  String get crossroadsArticleEarlyExit => 'Пункт 13.8 ПДД РФ';

  @override
  String get supportChatTitle => 'Поддержка';

  @override
  String get supportChatSubtitle =>
      'Отвечаем обычно в течение нескольких минут';

  @override
  String get supportChatPlaceholder => 'Напишите сообщение...';

  @override
  String get supportChatEmptyTitle => 'Чат с поддержкой';

  @override
  String get supportChatEmptySubtitle =>
      'Напишите любой вопрос о билетах, правилах или приложении — мы поможем разобраться.';

  @override
  String get supportChatSendFailed => 'Не удалось отправить сообщение';

  @override
  String get supportChatRetry => 'Повторить';

  @override
  String get supportChatStaff => 'Поддержка';

  @override
  String get supportManagerName => 'Менеджер Сергей';

  @override
  String get supportChatAttachPhoto => 'Прикрепить фото';

  @override
  String get supportChatCamera => 'Сделать снимок';

  @override
  String get supportChatGallery => 'Выбрать из галереи';

  @override
  String get supportChatPhoto => 'Фотография';

  @override
  String get supportChatImageLoadFailed => 'Не удалось загрузить фото';

  @override
  String get supportChatClosed =>
      'Обращение завершено. Если появятся вопросы — просто напишите сюда.';

  @override
  String get supportChatImageTooLarge =>
      'Изображение слишком большое (макс. 10 МБ)';

  @override
  String get supportChatEmailTooltip => 'Написать на почту';

  @override
  String get supportChatTelegramTooltip => 'Написать в Telegram';

  @override
  String supportChatEmailCopied(String email) {
    return 'Почта скопирована: $email';
  }

  @override
  String supportChatEmailOpenFailed(String email) {
    return 'Не удалось открыть почту или скопировать адрес. Напишите нам: $email';
  }

  @override
  String appVersion(String version) {
    return 'Версия $version';
  }

  @override
  String get driverTip1Title => 'Дистанция — не меньше 3 секунд';

  @override
  String get driverTip1Body =>
      'Проезжайте ориентир минимум через 3 секунды после авто впереди. В дождь и гололёд — позже.';

  @override
  String get driverTip2Title => 'Лужи проезжайте плавно';

  @override
  String get driverTip2Body =>
      'Снижайте скорость перед лужей. Если сцепление пропало, плавно отпустите газ; не тормозите резко.';

  @override
  String get driverTip3Title => 'Проверяйте слепую зону';

  @override
  String get driverTip3Body =>
      'Настройте зеркала до поездки. Перед перестроением проверьте зеркала и коротко взгляните через плечо.';

  @override
  String get driverTip4Title => 'На круг — с правым поворотником';

  @override
  String get driverTip4Body =>
      'При въезде и съезде включайте правый сигнал. На круге подавайте сигнал при перестроении.';

  @override
  String get driverTip5Title => 'На льду — без резких движений';

  @override
  String get driverTip5Body =>
      'Снижайте скорость заранее. Плавно работайте рулём и педалями, держите большую дистанцию.';

  @override
  String get driverTip6Title => 'С ABS удерживайте тормоз';

  @override
  String get driverTip6Body =>
      'При экстренном торможении сильно нажмите педаль и держите. Вибрация — нормальная работа ABS.';

  @override
  String get driverTip7Title => 'Остановитесь перед стоп-линией';

  @override
  String get driverTip7Body =>
      'При запрещающем сигнале остановитесь до стоп-линии или знака 6.16. Не заезжайте на переход.';

  @override
  String get driverTip8Title => 'Не прижимайтесь к грузовику';

  @override
  String get driverTip8Body =>
      'Оставляйте запас дистанции, чтобы видеть дорогу впереди. Не начинайте обгон при закрытом обзоре.';

  @override
  String get driverTip9Title => 'На уклоне уступает спускающийся';

  @override
  String get driverTip9Body =>
      'На уклоне со знаками 1.13 или 1.14 при препятствии, мешающем разъехаться, уступает едущий вниз.';

  @override
  String get driverTip10Title => 'Зелёный — сначала проверьте путь';

  @override
  String get driverTip10Body =>
      'Пропустите машины, завершающие проезд перекрёстка, и пешеходов, заканчивающих переход.';

  @override
  String get driverTip11Title => 'Замедляйтесь перед поворотом';

  @override
  String get driverTip11Body =>
      'Снижайте скорость на прямой до поворота. На скользком покрытии поворачивайте без резких действий.';

  @override
  String get driverTip12Title => 'Ждите поворота с прямыми колёсами';

  @override
  String get driverTip12Body =>
      'Перед левым поворотом держите колёса прямо: это снижает риск выезда на встречную при ударе сзади.';

  @override
  String get driverTip13Title => 'Не задерживайтесь в слепой зоне фуры';

  @override
  String get driverTip13Body =>
      'Не держитесь рядом с кабиной и вплотную за прицепом: водитель грузовика может вас не видеть.';

  @override
  String get driverTip14Title => 'У зебры тормозит сосед — тормозите';

  @override
  String get driverTip14Body =>
      'Тоже снижайте скорость или остановитесь. Продолжайте, только пропустив пешеходов.';

  @override
  String get driverTip15Title => 'Не объезжайте фуру справа у поворота';

  @override
  String get driverTip15Body =>
      'При правом повороте прицеп срезает угол. Не въезжайте в зазор между грузовиком и бордюром.';

  @override
  String get driverTip16Title => 'Запотело стекло — включите обдув';

  @override
  String get driverTip16Body =>
      'Направьте воздух на лобовое стекло, включите кондиционер и отключите рециркуляцию.';

  @override
  String get driverTip17Title => 'На уклоне закрепите автомобиль';

  @override
  String get driverTip17Body =>
      'Стояночный тормоз + передача или P. У правого бордюра: на спуске колёса к нему, на подъёме — от него.';

  @override
  String get driverTip18Title => 'В тумане выключите дальний';

  @override
  String get driverTip18Body =>
      'Включите ближний, снизьте скорость и увеличьте дистанцию. Противотуманки выключайте, когда видимость улучшится.';

  @override
  String get driverTip19Title => 'Аварийный знак: минимум 15 или 30 м';

  @override
  String get driverTip19Body =>
      'В населённом пункте — от 15 м, вне его — от 30 м. При плохой видимости поставьте дальше.';

  @override
  String get driverTip20Title => 'Клонит в сон — остановитесь';

  @override
  String get driverTip20Body =>
      'Остановитесь в безопасном месте и поспите. Планируйте хотя бы 15 минут отдыха каждые 2 часа.';

  @override
  String get driverTipCategorySafety => 'Безопасность';

  @override
  String get driverTipCategoryWeather => 'Погода';

  @override
  String get driverTipCategoryWinter => 'Зимняя езда';

  @override
  String get driverTipCategoryRules => 'ПДД';

  @override
  String get driverTipCategoryHighway => 'Трасса';

  @override
  String get driverTipCategoryManeuver => 'Манёвры';

  @override
  String get driverTipCategoryParking => 'Парковка';

  @override
  String get driverTipCategoryComfort => 'Комфорт';

  @override
  String get driverTipCategoryFuel => 'Экономия';

  @override
  String get driverTipCategoryMirrors => 'Зеркала';

  @override
  String get driverTipCategoryOther => 'Советы';

  @override
  String get gameIllegalManeuver => 'Нарушение правил маневрирования';

  @override
  String get gameResultRanking => 'Рейтинг';

  @override
  String get gameResultNoRuns => 'Заезды закончились';

  @override
  String get gameRatingLoading => 'Загружаем рейтинг…';

  @override
  String get gameRatingReload => 'Обновить';

  @override
  String get gameRatingPendingRun =>
      'Очки этой игры добавятся в рейтинг после выхода в меню.';

  @override
  String get gameRatingNotRanked => 'Сыграйте, чтобы попасть в рейтинг';

  @override
  String get gameRatingSignIn =>
      'Войдите в аккаунт, чтобы участвовать в рейтинге';

  @override
  String get gameCrossroadsCrash => 'ДТП';

  @override
  String aiCorrectAnswer(String answer) {
    return 'Правильный ответ: **$answer**';
  }

  @override
  String get aiOfficialComment => 'Официальный комментарий';

  @override
  String get aiNoOfficialComment =>
      'Для этого вопроса официальный комментарий отсутствует.';

  @override
  String get aiSuggestRule => 'Какое правило применяется в этом вопросе?';

  @override
  String get aiSuggestWhy => 'Почему верен именно этот ответ?';

  @override
  String get aiSuggestExceptions => 'Есть ли исключения из этого правила?';

  @override
  String get aiSignInRequired =>
      'Для вопросов ИИ войдите в аккаунт. Официальные комментарии доступны без входа.';

  @override
  String get aiQuotaWait =>
      'Дневной лимит ИИ исчерпан. Попробуйте после обновления лимита.';

  @override
  String get subscriptionPerkGameDescription =>
      'Заезды в «Живом городе» без ожидания восстановления';

  @override
  String get purchaseLegacyOwnerRequired =>
      'Старую покупку App Store нужно связать с аккаунтом через поддержку. Не платите повторно: напишите в поддержку и приложите чек Apple.';

  @override
  String get profileAppleRevokeInstructions =>
      'Данные аккаунта удалены. Для старого входа через Apple также откройте настройки Apple Account → «Вход с Apple», выберите приложение и прекратите использование Apple ID.';

  @override
  String get profileAppleOpenSettings => 'Настройки Apple Account';

  @override
  String get aiTemporaryWait => 'ИИ временно недоступен. Попробуйте позже.';

  @override
  String webPayCreationReview(String order) {
    return 'Нужно проверить эту оплату. Не платите повторно. Откройте «Настройки → Поддержка» и укажите номер заказа: $order';
  }

  @override
  String webPayCreationPending(String order) {
    return 'Запрос оплаты ещё обрабатывается. Не платите повторно. Заказ: $order. Если страница оплаты не открылась, обратитесь в «Настройки → Поддержка».';
  }

  @override
  String get profileAppleRevokePending =>
      'Данные аккаунта удалены. Запрос на отзыв доступа Apple сохранён. Мы завершим отзыв автоматически, когда сервис Apple снова станет доступен.';

  @override
  String get notificationPromptTitle => 'Не пропускайте важное';

  @override
  String get notificationPromptBody =>
      'Напомним о занятиях, чтобы не прерывать серию, и расскажем о новых функциях приложения. Отключить можно в настройках.';

  @override
  String get notificationPromptEnable => 'Включить уведомления';

  @override
  String get notificationPromptLater => 'Не сейчас';

  @override
  String get signSwiperIncorrect => 'Ошибка · −1 жизнь';

  @override
  String signSwiperCorrectAnswer(String answer) {
    return 'Правильный ответ: $answer';
  }

  @override
  String get gameAnswerDetails => 'Детали ответа';

  @override
  String get gameAnswerCorrectStatus => 'Ваш ответ верный';

  @override
  String get gameAnswerWrongStatus => 'Ваш ответ неверный';

  @override
  String gameYourChoiceSign(String number) {
    return 'Ваш выбор: знак $number';
  }

  @override
  String get gameCorrectAnswerSection => 'Правильный ответ:';

  @override
  String get gameChooseCorrectSignPrompt =>
      'Какой из этих знаков соответствует описанию?';

  @override
  String get gameViolatorSelectTitle => 'Какое нарушение совершено?';

  @override
  String get gameViolatorModeBlitz => 'Блиц 60 сек';

  @override
  String get gameViolatorModePatrol => 'Бесконечный патруль';

  @override
  String get gamePedestrianYieldViolation => 'Не уступил дорогу пешеходу';

  @override
  String get gameSolidLineViolation => 'Пересечение сплошной линии';

  @override
  String get gameWrongLaneTurnViolation => 'Поворот не из своего ряда';

  @override
  String get gamePrioritySignViolation =>
      'Не уступил дорогу по знаку приоритета';

  @override
  String get gameArrowYieldViolation =>
      'Поворот по стрелке с красным без преимущества';

  @override
  String get gameWaffleBlockViolation =>
      'Остановка на перекрёстке в заторе (п. 13.2)';

  @override
  String get gameEmergencyYieldViolation => 'Не уступил дорогу спецтранспорту';

  @override
  String get gameNoLightsViolation => 'Движение без фар в тёмное время суток';

  @override
  String get gameWeatherSpeedViolation =>
      'Несоответствие скорости погодным условиям / занос';

  @override
  String get gameViolatorLifeRestored =>
      'Серия x5! Жизнь восстановлена (+1 ❤️)';

  @override
  String get gameViolatorPhaseDusk => 'Сумерки на перекрёстке';

  @override
  String get gameViolatorPhaseNight => 'Ночной патруль: включите внимание';

  @override
  String get gameViolatorPhaseRain => 'Ливень: скользкий асфальт';

  @override
  String get gameViolatorEmergencyExempt =>
      'Ложный вызов! Спецтранспорт со спецсигналами имеет право проезда';

  @override
  String get gameViolatorMissedLifeWarning => 'Нарушитель упущен!';

  @override
  String get gameViolatorCaught => 'Нарушитель зафиксирован!';

  @override
  String get gameViolatorFalseAlarm => 'Ложный вызов! Машина едет по правилам';

  @override
  String get gameViolatorWrongQualification =>
      'Неверная квалификация нарушения';

  @override
  String get gameViolatorMissed => 'Нарушитель упущен!';

  @override
  String get gameViolatorTapHint => 'Нажмите на автомобиль, нарушающий ПДД';

  @override
  String get gameViolatorsCaughtStat => 'Выявлено нарушителей';

  @override
  String get premiumBannerSubtitle =>
      'Сдайте экзамен с первого раза с нашим приложением';

  @override
  String get premiumPlansTitle => 'Выберите свой Премиум';

  @override
  String get premiumRatingValue => '4,7';

  @override
  String get premiumRatingLabel => 'средний рейтинг';

  @override
  String get premiumPassRateValue => '96,8%';

  @override
  String get premiumPassRateLabel => 'процент сдавших';

  @override
  String get premiumBenefitGamesTitle => 'Безлимитный';

  @override
  String get premiumBenefitGamesDetail => 'доступ\nко всем играм';

  @override
  String get premiumBenefitAiTitle => 'ИИ-инструктор';

  @override
  String get premiumBenefitAiDetail => 'для разбора вопросов';

  @override
  String get premiumBenefitVoiceTitle => 'Качественная';

  @override
  String get premiumBenefitVoiceDetail => 'озвучка на русском';

  @override
  String get premiumBenefitFeedTitle => 'Безлимитная';

  @override
  String get premiumBenefitFeedDetail => 'лента вопросов';

  @override
  String roadSignsQuestionNumber(int number) {
    return 'Вопрос $number';
  }

  @override
  String roadSignsOption(int number) {
    return 'Вариант $number';
  }

  @override
  String roadSignsSignNumber(String number) {
    return 'Знак $number';
  }

  @override
  String get roadSignsChooseHint => 'Нажмите на подходящий знак';

  @override
  String roadSignsCorrectPoints(int points) {
    return 'Верно! +$points';
  }

  @override
  String get roadSignsWrongFeedback => 'Неверно · −1 жизнь';

  @override
  String get gameLifeLost => 'Потеряна одна жизнь';

  @override
  String get rateUs => 'Оцените нас';

  @override
  String get rateUsOpenFailed =>
      'Не удалось открыть магазин. Попробуйте ещё раз.';

  @override
  String get marathon => 'Марафон';

  @override
  String get marathonResumeTitle => 'Продолжить марафон?';

  @override
  String marathonProgress(int answered, int total) {
    return '$answered из $total';
  }

  @override
  String get marathonRestart => 'Сбросить и начать сначала';

  @override
  String get marathonCompleted => 'Марафон пройден!';

  @override
  String get marathonViewResults => 'Посмотреть результат';

  @override
  String get marathonOpenFailed =>
      'Не удалось открыть марафон. Попробуйте ещё раз.';

  @override
  String get marathonSaveFailed =>
      'Не удалось сохранить марафон. Попробуйте ещё раз перед выходом.';

  @override
  String get crossroadsNobodyMoves => 'Никто не едет';

  @override
  String get crossroadsReasonOfficer =>
      'Этот манёвр запрещён сигналом регулировщика. Нужно ждать разрешающего сигнала. Маячок и сирена не позволяют игнорировать регулировщика.';

  @override
  String get crossroadsArticleOfficer => 'Пункты 6.10, 6.15 и 3.1 ПДД РФ';

  @override
  String get crossroadsReasonCanGo =>
      'Регулировщик разрешает движение одному или нескольким участникам. Выберите того, кто может ехать сейчас.';

  @override
  String get violatorClassificationTitle => 'Выберите нарушение';

  @override
  String get violatorRedLight => 'Проезд на красный сигнал';

  @override
  String get violatorPedestrianYield => 'Не уступил пешеходу на переходе';

  @override
  String get violatorSolidLine => 'Пересечение сплошной линии 1.1';

  @override
  String get violatorWrongLaneTurn => 'Поворот не из своего ряда';

  @override
  String get violatorPrioritySign => 'Знак 2.4 «Уступите дорогу»';

  @override
  String get violatorArrowYield => 'Поворот по стрелке с красным';

  @override
  String get violatorWaffleBlock => 'Затор на перекрёстке';

  @override
  String get violatorEmergencyYield => 'Не уступил дорогу спецтранспорту';

  @override
  String get violatorNoLights => 'Движение без фар ночью';

  @override
  String get violatorWeatherSpeed => 'Скорость без учёта погоды / занос';

  @override
  String get inboxTitle => 'Уведомления';

  @override
  String get inboxEmpty =>
      'Здесь появятся новости приложения и сообщения о вашей подписке';

  @override
  String inboxUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count непрочитанного',
      many: '$count непрочитанных',
      few: '$count непрочитанных',
      one: '$count непрочитанное',
    );
    return '$_temp0';
  }

  @override
  String get inboxPremiumStartedTitle => 'Премиум активирован';

  @override
  String inboxPremiumStartedBody(String date) {
    return 'Премиум действует до $date. Спасибо, что готовитесь с нами!';
  }

  @override
  String get inboxPremiumStartedForever =>
      'Премиум действует без ограничения срока. Спасибо, что готовитесь с нами!';

  @override
  String get inboxPremiumEndedTitle => 'Премиум закончился';

  @override
  String inboxPremiumEndedBody(String date) {
    return 'Срок Премиума истёк $date. Продлите его, чтобы вернуть безлимит.';
  }

  @override
  String get inboxRenew => 'Продлить';

  @override
  String inboxUpdateTitle(String version) {
    return 'Вышла версия $version';
  }

  @override
  String get inboxUpdateBody =>
      'Обновите приложение, чтобы получить новые возможности и исправления.';

  @override
  String get inboxUpdateAction => 'Обновить';

  @override
  String get inboxOpen => 'Открыть';

  @override
  String get inboxPictureTitle => 'Новое сообщение';

  @override
  String get trainingKeyboardHint =>
      'Цифры — ответ · Enter — продолжить · ←/→ — вопросы · Esc — назад';

  @override
  String get examKeyboardHint => 'Цифры — ответ · ←/→ — вопросы · Esc — назад';

  @override
  String get gameParkingSearchMission =>
      'Найдите свободное место и встаньте сами — без подсказок';

  @override
  String get gameParkingMissionHotel => 'Подъезд к входу отеля';

  @override
  String get gameParkingMissionBayForward => 'Заезд в бокс передним ходом';

  @override
  String get gameParkingMissionAngle => 'Парковка «ёлочкой» передним ходом';

  @override
  String get gameParkingMissionFuel =>
      'Лючок бака справа: колонка должна оказаться справа';

  @override
  String get gameParkingMissionWash => 'Заезд в бокс мойки передним ходом';

  @override
  String get gameParkingMissionBayReverse => 'Заезд в бокс задним ходом';

  @override
  String get gameParkingMissionParallel => 'Параллельная парковка задним ходом';

  @override
  String get gameParkingMissionParallelLeft =>
      'Одностороннее движение: параллельная парковка слева';

  @override
  String get gameParkingMissionGarage => 'Заезд в гараж задним ходом';

  @override
  String get gameParkingMissionGate => 'Заезд во двор задним ходом';

  @override
  String get gameParkingMissionBackAngle =>
      'Обратная «ёлочка»: заезд задним ходом';

  @override
  String get gameParkingMissionCamp =>
      'Задним ходом на площадку между деревьями';

  @override
  String get gameParkingMissionThreePoint => 'Разворот в три приёма';

  @override
  String get gameParkingMissionDriveway =>
      'Разворот с заездом задом в съезд справа';

  @override
  String get gameParkingMissionTwoStep =>
      'Узкий проезд: заезд передним ходом в два приёма';

  @override
  String get gameParkingMissionColumns => 'Задним ходом между колоннами';

  @override
  String get gameParkingMissionPassage =>
      'Во двор через узкий проезд между домами';

  @override
  String get gameParkingMissionExam =>
      'Экзамен: параллельная парковка по стойкам';

  @override
  String get gameParkingMissionExit => 'Выезд с тесной парковки у тротуара';

  @override
  String get gameParkingMissionYard =>
      'Найдите во дворе место, где можно встать';

  @override
  String get gameParkingDisabled =>
      'Место для инвалидов: знак 6.4 с табличкой 8.17';

  @override
  String get gameParkingCrosswalk =>
      'Ближе 5 м перед переходом стоять нельзя (п. 12.4)';

  @override
  String get gameParkingDriveway =>
      'Нельзя перекрывать выезд со двора (п. 12.4)';

  @override
  String get gameParkingSignHotel => 'ОТЕЛЬ';

  @override
  String get gameParkingSignSchool => 'АВТОШКОЛА';

  @override
  String get gameParkingSignMarket => 'СУПЕРМАРКЕТ';

  @override
  String get gameParkingSignFuel => 'АЗС';

  @override
  String get gameParkingSignShop => 'МАГАЗИН';

  @override
  String get gameParkingSignWash => 'МОЙКА';

  @override
  String get gameParkingSignOffice => 'БИЗНЕС-ЦЕНТР';

  @override
  String get gameParkingSignStation => 'ВОКЗАЛ';

  @override
  String get gameParkingSignCafe => 'КАФЕ';

  @override
  String get gameParkingSignExam => 'АВТОДРОМ';

  @override
  String get gameParkingSignExit => 'ВЫХОД';

  @override
  String get gameParkingSignMall => 'ТОРГОВЫЙ ЦЕНТР';

  @override
  String get gameParkingSignSchoolBuilding => 'ШКОЛА';

  @override
  String get progressSyncDeferred =>
      'Прогресс сохранён на устройстве. Синхронизация продолжится, когда сервер станет доступен.';

  @override
  String get checkoutStepReturn => 'Вернитесь в приложение';

  @override
  String get checkoutAccount => 'Премиум будет подключён к аккаунту';

  @override
  String get checkoutChangeAccount => 'Вернуться к входу';

  @override
  String get checkoutExistingPremium =>
      'У вас уже есть Премиум. Покупка добавит выбранный срок после действующего доступа. Автопродление в App Store или Google Play этой оплатой не отключается.';

  @override
  String get checkoutChoosePlan => 'Выберите срок доступа';

  @override
  String get checkoutReceiptEmailLabel => 'Почта для чека';

  @override
  String get checkoutPaymentTerms =>
      'Разовая оплата без автопродления. Нажимая «Оплатить через СБП», вы принимаете пользовательское соглашение. Оплата откроется на защищённой странице Platega; итоговая сумма, включая возможную комиссию, будет показана до подтверждения в банке.';

  @override
  String get checkoutUnavailable =>
      'Сейчас не удалось подтвердить доступность СБП. Проверьте подключение и попробуйте обновить страницу оплаты.';

  @override
  String get checkoutRetryAvailability => 'Проверить доступность СБП';

  @override
  String get checkoutCheck => 'Проверить оплату';

  @override
  String get checkoutContinue => 'Вернуться к этому платежу';

  @override
  String get checkoutChooseAgain => 'Выбрать тариф заново';

  @override
  String get checkoutPaid =>
      'Оплата подтверждена. Премиум подключён к вашему аккаунту.';

  @override
  String get checkoutReturn =>
      'Откройте приложение на телефоне и войдите в указанный выше аккаунт. При подключении к интернету статус обновится автоматически. Эту страницу можно закрыть.';

  @override
  String get checkoutCanceled =>
      'Этот платёж не завершён или возвращён. Если вы видите списание, обратитесь в поддержку с номером заказа перед повторной оплатой.';

  @override
  String get checkoutCheckFailed =>
      'Не удалось проверить платёж. Проверьте интернет и убедитесь, что вошли в аккаунт, с которого начали оплату. Не платите повторно до проверки результата.';

  @override
  String get checkoutCreateRetry =>
      'Не удалось получить результат запроса. Выбранный тариф и почта сохранены: повторите тот же запрос, чтобы восстановить оплату. Если проблема остаётся, обратитесь в поддержку.';

  @override
  String get checkoutRetryCreate => 'Повторить тот же запрос';

  @override
  String get checkoutSupport => 'Поддержка по оплате';

  @override
  String checkoutOrder(String order) {
    return 'Заказ: $order';
  }

  @override
  String get checkoutDurationWeek => '7 дней доступа';

  @override
  String get checkoutDurationMonth => '30 дней доступа';

  @override
  String get checkoutDurationQuarter => '90 дней доступа';

  @override
  String get checkoutDurationHalfYear => '180 дней доступа';

  @override
  String get paywallEveryMonth => 'каждый месяц';

  @override
  String get paywallEveryHalfYear => 'каждые 6 месяцев';

  @override
  String get checkoutYandex => 'Яндекс ID';

  @override
  String get checkoutTabAccount => 'Вход';

  @override
  String get checkoutTabPayment => 'Оплата';

  @override
  String get checkoutTabDone => 'Готово';

  @override
  String get checkoutSignInTitle => 'Войдите в аккаунт';

  @override
  String get checkoutSignInSubtitle =>
      'Выберите аккаунт, который используете в приложении.';

  @override
  String get checkoutWaitingTitle => 'Проверяем оплату';

  @override
  String get checkoutIssueTitle => 'Проверьте статус оплаты';

  @override
  String get checkoutWaitingSubtitle =>
      'Результат появится здесь после проверки платежа.';

  @override
  String get checkoutAccountPaid => 'Премиум подключён к аккаунту';

  @override
  String checkoutStageLabel(int step, String title) {
    return 'Шаг $step из 3: $title';
  }

  @override
  String get checkoutStageCompleted => 'Завершён';

  @override
  String get referralSettingsTitle => 'Пригласить друга';

  @override
  String get referralSettingsSubtitle => '2 дня Премиума каждому';

  @override
  String get referralPlansTitle => 'Ввести промокод';

  @override
  String get referralPlansSubtitle => 'Код друга или код из акции';

  @override
  String get referralModalTitle => '2 дня Премиума каждому';

  @override
  String referralEqualReward(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days дня',
      many: '$days дней',
      few: '$days дня',
      one: '$days дню',
    );
    return 'По $_temp0 Premium вам и другу после активации кода';
  }

  @override
  String referralRules(int inviter, int friend) {
    return 'Друг активирует ваш код — вам +$inviter дня, ему +$friend дня Премиума.';
  }

  @override
  String get referralYourCode => 'Ваш код';

  @override
  String get referralCopyCode => 'Скопировать код';

  @override
  String get referralShareButton => 'Отправить приглашение';

  @override
  String get referralInviteCopied => 'Приглашение скопировано';

  @override
  String referralStatsInvited(int count) {
    return 'Активировали код: $count';
  }

  @override
  String referralStatsDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days дня',
      many: '$days дней',
      few: '$days дня',
      one: '$days день',
    );
    return 'Начислено: $_temp0';
  }

  @override
  String get referralEnterCodeTitle => 'Код от друга';

  @override
  String get referralEnterCodeHint => 'Код или ссылка';

  @override
  String get referralCodeOnce => 'Один код на аккаунт';

  @override
  String get referralActivateButton => 'Активировать';

  @override
  String get referralActivating => 'Активируем…';

  @override
  String referralSuccessDays(int days, String code) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days дня',
      many: '$days дней',
      few: '$days дня',
      one: '$days день',
    );
    return 'Начислено $_temp0 по промокоду $code';
  }

  @override
  String get referralSignInRequired => 'Войдите в аккаунт и повторите попытку.';

  @override
  String get referralSignInButton => 'Войти и получить код';

  @override
  String get referralErrorSelf => 'Это ваш код. Введите код друга.';

  @override
  String get referralErrorAlreadyUsed => 'Вы уже активировали код приглашения.';

  @override
  String get referralErrorNotFound => 'Код не найден. Проверьте его.';

  @override
  String get referralErrorInvalid =>
      'Введите код латиницей или вставьте ссылку приглашения.';

  @override
  String get referralErrorRateLimited =>
      'Слишком много попыток. Повторите позже.';

  @override
  String get referralClaimPending =>
      'Начисление ещё идёт. Попробуйте позже с тем же кодом.';

  @override
  String get referralClaimError =>
      'Не удалось проверить код. Попробуйте ещё раз.';

  @override
  String referralShareText(String code, String link, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days дня',
      many: '$days дней',
      few: '$days дня',
      one: '$days день',
    );
    return 'ПДД Россия: $_temp0 Премиума по коду $code. Введите код в настройках приложения или откройте ссылку: $link';
  }

  @override
  String get referralCodeCopied => 'Код скопирован';

  @override
  String get referralCopyError => 'Не удалось скопировать';

  @override
  String get referralLoadError => 'Не удалось загрузить ваш код';

  @override
  String get referralRetryButton => 'Повторить';

  @override
  String get promoTitle => 'Ввести промокод';

  @override
  String get promoFieldTitle => 'Промокод';

  @override
  String get promoDescription => 'Код друга или код из акции';

  @override
  String get promoTerms =>
      'Код друга — один раз, в первые 7 дней после регистрации.';

  @override
  String get promoReferralTerms =>
      'Друг может активировать код в первые 7 дней после регистрации. Один код друга на аккаунт.';

  @override
  String get promoReferralIneligible =>
      'Код друга доступен только в первые 7 дней после регистрации.';

  @override
  String get promoUnavailable => 'Этот промокод сейчас недоступен.';

  @override
  String get promoExpired => 'Срок действия промокода истёк.';

  @override
  String get promoNotStarted => 'Акция ещё не началась.';

  @override
  String get promoExhausted => 'Лимит активаций этого промокода исчерпан.';

  @override
  String get promoAlreadyApplied =>
      'Этот код уже был активирован. Повторно дни не начисляются.';

  @override
  String get appName => 'ПДД Россия 2027';

  @override
  String roadSignsFolkPrompt(String name) {
    return 'Какой знак в народе называют «$name»?';
  }

  @override
  String roadSignsTitlePrompt(String title) {
    return 'Какой из этих знаков — «$title»?';
  }

  @override
  String roadSignsMeaningPrompt(String meaning) {
    return 'Какой из этих знаков означает: «$meaning»?';
  }

  @override
  String get roadSignsMeaning2_1 =>
      'Предоставляет право преимущественного проезда нерегулируемых перекрестков';

  @override
  String get roadSignsMeaning2_2 =>
      'Обозначает конец дороги с преимущественным правом проезда';

  @override
  String get roadSignsMeaning2_4 =>
      'Обязывает уступить дорогу ТС на пересекаемой дороге';

  @override
  String get roadSignsMeaning2_5 =>
      'Запрещает движение без обязательной остановки перед стоп-линией';

  @override
  String get roadSignsMeaning2_6 =>
      'Запрещает въезд на узкий участок дороги, если это затруднит встречное движение';

  @override
  String get roadSignsMeaning2_7 =>
      'Предоставляет преимущество по отношению к встречным ТС на узком участке дороги';

  @override
  String get roadSignsMeaning3_1 =>
      'Запрещает въезд всех транспортных средств в данном направлении';

  @override
  String get roadSignsMeaning3_2 =>
      'Запрещает движение всех транспортных средств в обоих направлениях';

  @override
  String get roadSignsMeaning3_3 =>
      'Запрещает движение любых механических транспортных средств';

  @override
  String get roadSignsMeaning3_4 =>
      'Запрещает движение грузовиков с разрешенной максимальной массой более 3,5 т';

  @override
  String get roadSignsMeaning3_5 => 'Запрещает движение мотоциклов любого типа';

  @override
  String get roadSignsMeaning3_6 =>
      'Запрещает движение любых тракторов и самоходных машин';

  @override
  String get roadSignsMeaning3_7 =>
      'Запрещает движение грузовиков и тракторов с любыми прицепами, а также буксировку';

  @override
  String get roadSignsMeaning3_10 =>
      'Запрещает перемещение пешеходов, а также лиц на СИМ';

  @override
  String get roadSignsMeaning3_18_1 =>
      'Запрещает поворот направо на ближайшем пересечении дорог';

  @override
  String get roadSignsMeaning3_18_2 =>
      'Запрещает поворот налево на ближайшем пересечении дорог';

  @override
  String get roadSignsMeaning3_19 =>
      'Запрещает только разворот (при этом поворот налево разрешен)';

  @override
  String get roadSignsMeaning3_20 =>
      'Запрещает обгон транспортных средств, кроме тихоходных и двухколесных';

  @override
  String get roadSignsMeaning3_22 =>
      'Запрещает грузовым авто с массой более 3,5 т обгон любых ТС';

  @override
  String get roadSignsMeaning3_24 =>
      'Запрещает движение со скоростью выше числа, указанного на знаке';

  @override
  String get roadSignsMeaning3_27 =>
      'Запрещает как остановку, так и стоянку любых транспортных средств';

  @override
  String get roadSignsMeaning3_28 =>
      'Запрещает исключительно стоянку ТС (кратковременная остановка разрешена)';

  @override
  String get roadSignsMeaning4_1_1 => 'Предписывает двигаться только прямо';

  @override
  String get roadSignsMeaning4_1_2 => 'Предписывает двигаться только направо';

  @override
  String get roadSignsMeaning4_1_3 =>
      'Предписывает двигаться только налево или на разворот';

  @override
  String get roadSignsMeaning4_1_4 =>
      'Предписывает двигаться только прямо или направо';

  @override
  String get roadSignsMeaning4_1_5 =>
      'Предписывает двигаться только прямо или налево (а также на разворот)';

  @override
  String get roadSignsMeaning4_1_6 =>
      'Предписывает двигаться только направо или налево (а также на разворот)';

  @override
  String get roadSignsMeaning4_2_1 =>
      'Разрешает объезд препятствия только с правой стороны';

  @override
  String get roadSignsMeaning4_2_2 =>
      'Разрешает объезд препятствия только с левой стороны';

  @override
  String get roadSignsMeaning4_2_3 =>
      'Разрешает объезд препятствия с любой удобной стороны';

  @override
  String get roadSignsMeaning4_3 =>
      'Предписывает движение по кругу в направлении стрелок';

  @override
  String get roadSignsMeaning4_6 =>
      'Запрещает движение со скоростью менее указанной на знаке';

  @override
  String get roadSignsMeaning5_1 =>
      'Обозначает дорогу с высшим скоростным режимом для автомобилей';

  @override
  String get roadSignsMeaning5_3 =>
      'Обозначает дорогу только для автомобилей, автобусов и мотоциклов';

  @override
  String get roadSignsMeaning5_5 =>
      'Обозначает дорогу с движением по всей ширине в одну сторону';

  @override
  String get roadSignsMeaning5_11_1 =>
      'Обозначает дорогу с полосой для встречного маршрутного транспорта';

  @override
  String get roadSignsMeaning5_14_1 =>
      'Обозначает специальную выделенную полосу для маршрутного транспорта';

  @override
  String get roadSignsMeaning5_19_1 =>
      'Обозначает место организованного наземного перехода дороги';

  @override
  String get roadSignsMeaning5_20 =>
      'Обозначает точные границы искусственной неровности';

  @override
  String get roadSignsMeaning5_21 =>
      'Обозначает въезд на территорию с особым режимом для пешеходов';

  @override
  String get roadSignsMeaning5_27 =>
      'Обозначает начало участка с запретом стоянки';

  @override
  String get roadSignsMeaning5_31 =>
      'Обозначает начало участка с лимитом максимальной скорости';

  @override
  String get roadSignsMeaning6_4 =>
      'Обозначает площадку для стоянки (парковки) автомобилей';

  @override
  String get roadSignsMeaning6_8_1 =>
      'Обозначает дорогу, не имеющую сквозного проезда';

  @override
  String get roadSignsMeaning6_16 =>
      'Указывает место остановки перед светофором или регулировщиком';

  @override
  String get roadSignsMeaning8_8 =>
      'Указывает, что услуги предоставляются исключительно за плату';

  @override
  String get supportAttachmentSticker => '[Стикер]';

  @override
  String get supportAttachmentVoice => '[Голосовое сообщение]';

  @override
  String get supportAttachmentDocument => '[Документ]';

  @override
  String get supportAttachmentOther => '[Вложение]';

  @override
  String get homeWidgetName => 'Серия занятий';

  @override
  String get homeWidgetDescription =>
      'Текущая серия и личный рекорд на главном экране.';

  @override
  String get homeWidgetCurrent => 'Дней подряд';

  @override
  String get homeWidgetBest => 'Рекорд дней';

  @override
  String get homeWidgetDone => 'Сегодня засчитано';

  @override
  String get homeWidgetContinue => 'Сохрани серию сегодня';

  @override
  String get homeWidgetStart => 'Начни новую серию';

  @override
  String get homeWidgetFlameName => 'Серия · Огонёк';

  @override
  String get homeWidgetFlameDescription =>
      'Дни подряд и личный рекорд. В широком виджете видны занятия за последние семь дней.';

  @override
  String get homeWidgetMinimalName => 'Серия · Минимал';

  @override
  String get homeWidgetMinimalDescription =>
      'Лаконичная серия и рекорд. Фон меняется после занятия.';

  @override
  String get homeWidgetRecordName => 'Серия · Рекорд';

  @override
  String get homeWidgetRecordDescription =>
      'Серия, рекорд и прогресс. Оранжевый фон за занятие сегодня.';

  @override
  String get addToFavorites => 'Добавить в избранное';

  @override
  String get removeFromFavorites => 'Убрать из избранного';

  @override
  String get gamePaintGoldMetallic => 'золотой металлик';

  @override
  String get gamePaintCarbon => 'карбон';

  @override
  String get gamePaintRuby => 'рубиновый';

  @override
  String gameGaragePaintSeasonHint(int rank) {
    return 'Откроется за Топ-$rank сезона';
  }

  @override
  String get ratingLeagueCadet => 'Курсант';

  @override
  String get ratingLeagueDriver => 'Водитель';

  @override
  String get ratingLeagueConfident => 'Уверенный';

  @override
  String get ratingLeaguePro => 'Профи';

  @override
  String get ratingLeagueInstructor => 'Инструктор';

  @override
  String get ratingLeagueLegend => 'Легенда ПДД';

  @override
  String get gameRankPending =>
      'Игровые очки ждут отправки. Повторим автоматически.';

  @override
  String get gameRankUnverified =>
      'Последний результат игры сохранён на устройстве. Рейтинг его не засчитал.';

  @override
  String get ratingTitle => 'Рейтинг';

  @override
  String get ratingTabLeague => 'Лига';

  @override
  String get ratingTabSeason => 'Сезон';

  @override
  String get ratingTabSchool => 'Моя группа';

  @override
  String ratingSeasonTitle(String season) {
    return 'Сезон · $season';
  }

  @override
  String get ratingHallOfFame => 'Зал славы';

  @override
  String get ratingHallOfFameEmpty =>
      'Зал славы появится после завершения первого сезона';

  @override
  String ratingDailyProgress(String points, int runs, int percent) {
    return 'Сегодня: $points · Игры $runs/4 ($percent%)';
  }

  @override
  String get ratingComboDone => 'Комбо дня ✓';

  @override
  String get ratingComboPending => 'Комбо дня: учёба + игра (+150)';

  @override
  String get ratingZonePromote => 'Зона повышения';

  @override
  String get ratingZoneStay => 'Сохранение лиги';

  @override
  String get ratingZoneDemote => 'Зона вылета';

  @override
  String get ratingCohortJoinHint =>
      'Решите билет или сыграйте, чтобы попасть в рейтинг этой недели.';

  @override
  String get ratingModeWeek => 'Неделя';

  @override
  String get ratingModeMonth => 'Месяц';

  @override
  String get ratingSchoolEmpty =>
      'В группе автошколы пока нет очков на этой неделе';

  @override
  String get ratingGuestTitle => 'Соревнуйтесь в лигах ПДД';

  @override
  String get ratingGuestHint =>
      'Войдите в аккаунт, чтобы копить очки за игры и билеты, подниматься по лигам и получать призы';

  @override
  String get ratingSignInAction => 'Войти и начать';

  @override
  String get ratingHowItWorks => 'Как начисляются очки';

  @override
  String get ratingRulesTitle => 'Правила рейтинга';

  @override
  String get ratingRulesBody =>
      '• Учёба: новые вопросы (+15), билеты (+120 / +250), ошибки (+30) и экзамен (+250 / +400).\n• Игры: очки за заезды (до 2 500/день).\n• Бонусы: +150 за «Комбо дня» (учёба + игра) и серия дней до ×1.30.\n• Лиги и сезон: 6 лиг с еженедельными группами; сезон длится месяц.';

  @override
  String get ratingSeasonRewardsTitle => 'Награды за Топ-5 сезона';

  @override
  String get ratingSeasonRewardsSubtitle =>
      'Призы начисляются в конце месяца; за лиги и недели наград нет';

  @override
  String get ratingSeasonRewardsTop3Places => '1–3 место';

  @override
  String get ratingSeasonRewardsTop3Desc =>
      'Значок Зала славы «Топ-3» и 3 покраски Гаража: золото, карбон и рубин';

  @override
  String get ratingSeasonRewardsTop5Places => '4–5 место';

  @override
  String get ratingSeasonRewardsTop5Desc =>
      'Значок Зала славы «Топ-5» и 2 покраски Гаража: золото и карбон';

  @override
  String get ratingResultSeasonBadgeTop3 => 'Значок Зала славы «Топ-3»';

  @override
  String get ratingResultSeasonBadgeTop5 => 'Значок Зала славы «Топ-5»';

  @override
  String get ratingResultWeekTitle => 'Итоги недели';

  @override
  String get ratingResultSeasonTitle => 'Итоги сезона';

  @override
  String ratingResultPromoted(String league) {
    return 'Повышение! Новая лига — «$league»';
  }

  @override
  String ratingResultStayed(String league) {
    return 'Вы сохранили место в лиге «$league»';
  }

  @override
  String ratingResultDemoted(String league) {
    return 'Переход в лигу «$league»';
  }

  @override
  String ratingResultSoftReset(String league) {
    return 'Новый месяц! Старт сезона в лиге «$league»';
  }

  @override
  String ratingResultPlace(int rank, int total) {
    return '$rank место из $total';
  }

  @override
  String get ratingResultMedalGold => 'Золотая медаль недели';

  @override
  String get ratingResultMedalSilver => 'Серебряная медаль недели';

  @override
  String get ratingResultMedalBronze => 'Бронзовая медаль недели';

  @override
  String ratingResultFuelBoost(int hours) {
    return 'Безлимит «Живого города» на $hours ч';
  }

  @override
  String ratingResultPaintUnlocked(String paint) {
    return 'Открыта покраска в Гараже: $paint';
  }

  @override
  String get ratingResultContinue => 'Отлично!';

  @override
  String get ratingProfileCardTitle => 'Лига и трофеи';

  @override
  String ratingMedalsSummary(int gold, int silver, int bronze) {
    return 'Медали: 🥇 $gold · 🥈 $silver · 🥉 $bronze';
  }

  @override
  String ratingBestSeasonRank(int rank) {
    return 'Лучший сезон: #$rank';
  }

  @override
  String ratingFuelBoostBadge(int hours) {
    return 'Безлимит топлива: ещё $hours ч';
  }

  @override
  String ratingHomeLeaguePlace(String league, int rank) {
    return '$league · #$rank';
  }

  @override
  String ratingHomeLeagueStart(String league) {
    return 'Лига «$league»';
  }

  @override
  String get ratingReminderTitle => 'Финал недели уже близко!';

  @override
  String get ratingReminderBodyPromote =>
      'До итогов меньше 4 часов — вы рядом с зоной повышения!';

  @override
  String ratingReminderBodyDemote(String league) {
    return 'До итогов меньше 4 часов — удержите место в лиге «$league»!';
  }

  @override
  String get settingsRatingReminders => 'Напоминания о рейтинге недели';

  @override
  String get settingsRatingRemindersHint =>
      'В воскресенье вечером, если вы рядом с границей лиги';

  @override
  String ratingPointsToast(int points) {
    return '+$points в рейтинг';
  }

  @override
  String ratingTodayPoints(String points) {
    return 'Сегодня: +$points';
  }

  @override
  String get ratingComboShort => 'Комбо +150';

  @override
  String ratingEndsInDaysHours(int days, int hours) {
    return '$days д. $hours ч.';
  }

  @override
  String ratingEndsInHours(int hours) {
    return '$hours ч.';
  }

  @override
  String get ratingTop5Prizes => 'Призы Топ-5';

  @override
  String get ratingRuleStudyTitle => 'Учёба';

  @override
  String get ratingRuleStudyDesc =>
      'Новые вопросы (+15), билеты (+120 / +250), ошибки (+30) и экзамен (+250 / +400)';

  @override
  String get ratingRuleGamesTitle => 'Игры';

  @override
  String get ratingRuleGamesDesc =>
      'Очки за «Живой город» и мини-игры — до 2 500 в день';

  @override
  String get ratingRuleBonusTitle => 'Комбо и серия';

  @override
  String get ratingRuleBonusDesc =>
      '+150 за учёбу и игру в один день и бонус серии до ×1.3';

  @override
  String get ratingRuleLeaguesTitle => 'Лиги и сезон';

  @override
  String get ratingRuleLeaguesDesc =>
      '6 лиг каждую неделю. Топ-5 месяца получает значок Зала славы и покраски в Гараж';

  @override
  String get ratingMetricPlace => 'Место';

  @override
  String get ratingMetricCombo => 'Комбо';

  @override
  String get ratingMetricFuel => 'Топливо';

  @override
  String get ratingMetricTimeLeft => 'До итогов';

  @override
  String get ratingWeeklyPointsHeader => 'Очки за неделю';

  @override
  String get ratingWeekScoreLabel => 'за неделю';

  @override
  String get ratingSeasonScoreLabel => 'за сезон';

  @override
  String ratingEndsInDays(int days) {
    return '$days дн.';
  }

  @override
  String ratingFuelBoostShort(int hours) {
    return '$hours ч';
  }

  @override
  String ratingLeagueOfTotal(int tier, int total) {
    return '$tier из $total';
  }

  @override
  String get ratingRuleNewQuestions => 'Новые вопросы';

  @override
  String get ratingRuleTicketsPass => 'Билет / без ошибок';

  @override
  String get ratingRuleMistakeFix => 'Работа над ошибками';

  @override
  String get ratingRuleExamPass => 'Экзамен / без ошибок';

  @override
  String get ratingRuleGamesCap => 'До 2 500 / день';

  @override
  String get ratingRuleComboLabel => 'Учёба + игра';

  @override
  String get ratingRuleStreakLabel => 'Серия дней';

  @override
  String get ratingRuleStreakValue => 'до ×1.3';

  @override
  String get ratingRuleLeaguesWeekly => '6 лиг';

  @override
  String get ratingRuleLeaguesWeeklyValue => 'раз в неделю';

  @override
  String get ratingRuleSeasonTop5 => 'Сезон · Топ-5';

  @override
  String get ratingRuleSeasonTop5Value => 'значок и покраски';

  @override
  String get ratingRewardTop3Badge => 'Значок Топ-3';

  @override
  String get ratingRewardTop5Badge => 'Значок Топ-5';

  @override
  String get ratingRuleGamesAndBonuses => 'Игры и бонусы';

  @override
  String get lavaSubscribe => 'Подписка с автопродлением через Lava.top';

  @override
  String get lavaOn => 'Автопродление включено';

  @override
  String get lavaOff => 'Автопродление отключено';

  @override
  String get lavaStop => 'Отключить автопродление';

  @override
  String get lavaConfirm => 'Отключить автопродление?';

  @override
  String get lavaUnknown =>
      'Попробуйте ещё раз или отключите автопродление в разделе «Мои покупки» на Lava.top.';

  @override
  String get lavaKeep => 'Оставить как есть';

  @override
  String get lavaConfirmAction => 'Отключить автопродление';

  @override
  String lavaRetain(String date) {
    return 'Новых списаний не будет. Премиум останется до $date.';
  }

  @override
  String lavaNext(String date) {
    return 'Следующее списание — $date';
  }

  @override
  String lavaMonthly(String price) {
    return '$price в месяц';
  }

  @override
  String lavaPeriod(String price, int days) {
    return '$price каждые $days дней';
  }

  @override
  String get lavaChecking => 'Загружаем данные подписки…';

  @override
  String get lavaStopping => 'Отключаем автопродление…';

  @override
  String get lavaUnconfirmed => 'Отключение не подтверждено';

  @override
  String get lavaRetry => 'Повторить';

  @override
  String get lavaErrorTitle => 'Статус подписки недоступен';

  @override
  String get lavaManage => 'Управлять подпиской';

  @override
  String get subscriptionSupportAction => 'Техподдержка';

  @override
  String get subscriptionStatusActive => 'Активен';

  @override
  String subscriptionUntilDate(String date) {
    return 'До $date';
  }

  @override
  String get subscriptionNoRenewalTitle => 'Без автопродления';

  @override
  String get subscriptionNoRenewalNote => 'Новых списаний не будет';

  @override
  String get subscriptionStoreHintApple =>
      'Управление и отмена подписки — в настройках Apple ID';

  @override
  String get subscriptionStoreHintGoogle =>
      'Управление и отмена подписки — в Google Play';

  @override
  String gameGaragePaintLeagueHint(String league) {
    return 'Откроется в лиге «$league»';
  }

  @override
  String get ratingLeaguesAction => 'Лиги';

  @override
  String get ratingLeaguesSheetTitle => 'Лиги и награды';

  @override
  String ratingLeagueBannerMeta(int tier, int total, String timeLeft) {
    return 'Лига $tier из $total · $timeLeft';
  }

  @override
  String ratingLeagueStep(int tier) {
    return 'Лига $tier';
  }

  @override
  String get ratingLeagueCurrentBadge => 'Сейчас';

  @override
  String get ratingLeaguesResetNote => 'Итоги в воскресенье в 23:59 МСК';

  @override
  String ratingPromoteToLeague(String league) {
    return 'В лигу «$league»';
  }

  @override
  String ratingDemoteToLeague(String league) {
    return 'Понижение в «$league»';
  }

  @override
  String get ratingStartWeekTitle => 'Наберите первые очки';

  @override
  String get ratingActionSolveTicket => 'Решить билет';

  @override
  String get ratingActionPlay => 'Играть';

  @override
  String ratingShareRankText(
    int rank,
    String league,
    String appName,
    String url,
  ) {
    return 'Я на $rank-м месте в лиге «$league» в $appName! Попробуй обогнать: $url';
  }

  @override
  String ratingShareLeagueText(String league, String appName, String url) {
    return 'Соревнуюсь в лиге «$league» в $appName! Присоединяйся: $url';
  }

  @override
  String ratingLeagueStepOfTotal(int tier, int total) {
    return 'Моя лига · $tier из $total';
  }

  @override
  String ratingLeagueHeroHoldTop(int rank, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'удержитесь в топ-$count',
      one: 'сохраните лидерство',
    );
    return '$rank-е место. Для повышения $_temp0.';
  }

  @override
  String ratingLeagueHeroAimTop(int rank, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'войдите в топ-$count',
      one: 'займите первое место',
    );
    return '$rank-е место. Для повышения $_temp0.';
  }

  @override
  String ratingLeagueHeroDemote(int rank, int count) {
    return '$rank-е место. Чтобы остаться в лиге, войдите в топ-$count.';
  }

  @override
  String ratingLeagueHeroMaxSafe(int rank) {
    return '$rank-е место в высшей лиге.';
  }

  @override
  String get ratingLeagueRankUnavailable => 'Место в группе пока неизвестно.';

  @override
  String get ratingLeagueHereBadge => 'Вы здесь';

  @override
  String ratingLeagueGarageReward(String paint) {
    return 'Цвет авто: $paint';
  }

  @override
  String get ratingLeagueRewardUnlocked => 'Открыто';

  @override
  String get mobilePromoApply => 'Применить промокод';

  @override
  String get mobilePromoApplied => 'Промокод применён';

  @override
  String get mobilePromoRejected => 'Не удалось применить код к этому тарифу';

  @override
  String get mobilePromoFormat =>
      'От 3 до 36 символов — латинские буквы, цифры, - и _';

  @override
  String get mobileLocalCard => 'Карта РФ';

  @override
  String get mobileForeignCard => 'Иностранная карта';

  @override
  String get mobileSwitchCard => 'Сменить карту';

  @override
  String get mobileSwitchNote =>
      'Если деньги не списались, выберите другую карту. Не оплачивайте прежний счёт.';

  @override
  String get mobileTitle => 'Оформить Премиум';

  @override
  String get mobileMonth => '1 месяц';

  @override
  String get mobileHalfYear => '6 месяцев';

  @override
  String mobileSubscribe(String rate) {
    return 'Подписаться за $rate';
  }

  @override
  String get mobileRenewal => 'Автопродление можно отключить в профиле';

  @override
  String get mobileProcessing => 'Ждём подтверждения оплаты';

  @override
  String get mobileShortWait => 'Тарифы появятся через несколько секунд';

  @override
  String get mobileRejected =>
      'Lava не приняла запрос. Проверьте почту для чека или укажите другую.';

  @override
  String get mobileLinkUnavailable => 'Lava не вернула ссылку на оплату';

  @override
  String get mobileActivating => 'Платёж подтверждён. Подключаем Премиум';

  @override
  String get mobileStatusDelayed =>
      'Статус пока недоступен. Повторно платить не нужно.';

  @override
  String get mobileAlreadyPaid =>
      'Если деньги списались, повторно платить не нужно.';

  @override
  String get mobileOpenError => 'Не удалось открыть оплату';

  @override
  String get mobileUnavailable =>
      'Не удалось загрузить данные. Проверьте подключение.';

  @override
  String get mobilePriceChanged => 'Стоимость изменилась. Проверьте тариф.';

  @override
  String get mobileFailed => 'Оплата не прошла. Попробуйте ещё раз.';

  @override
  String get mobileContinue => 'Продолжить оплату';

  @override
  String get onboardingSkip => 'Пропустить';

  @override
  String get onboardingPlanSaveFailed => 'Не удалось сохранить план занятий.';

  @override
  String get onboardingContinue => 'Далее';

  @override
  String get onboardingContinueFree => 'Продолжить без Премиума';

  @override
  String onboardingStepSemantics(int step, int total) {
    return 'Шаг $step из $total';
  }

  @override
  String onboardingHeroTitle(String office) {
    return 'Сдайте теорию $office\nс первого раза';
  }

  @override
  String onboardingHeroSubtitle(int questions) {
    return '$questions вопросов 2027 с разборами, без рекламы';
  }

  @override
  String get onboardingSmartTitle => 'Сразу видно,\nчто подтянуть';

  @override
  String onboardingSmartSubtitle(int topics) {
    return '$topics тем, разбор ошибок, 3D-город и 6 игр';
  }

  @override
  String get onboardingProgressExample => 'Пример прогресса';

  @override
  String get onboardingTopicCrossroads => 'Проезд перекрёстков';

  @override
  String get onboardingTopicRegulator => 'Сигналы регулировщика';

  @override
  String get onboardingTopicParking => 'Остановка и стоянка';

  @override
  String get onboardingTopicSigns => 'Дорожные знаки';

  @override
  String onboardingTopicScore(int done, int total) {
    return '$done из $total';
  }

  @override
  String get onboardingSetupTitle => 'Категория и темп';

  @override
  String get onboardingSetupPaceOnlyTitle => 'Темп занятий';

  @override
  String get onboardingCategorySection => 'Категория';

  @override
  String get onboardingCategoryAbTitle => 'A, B';

  @override
  String get onboardingCategoryAbSubtitle => 'Легковые и мото';

  @override
  String get onboardingCategoryCdTitle => 'C, D';

  @override
  String get onboardingCategoryCdSubtitle => 'Грузовики и автобусы';

  @override
  String get onboardingPaceSection => 'Время в день';

  @override
  String onboardingPaceMinutes(int minutes) {
    return '$minutes мин в день';
  }

  @override
  String get onboardingPaceCalmSub => '~4 недели';

  @override
  String get onboardingPaceOptimalSub => '~18 дней';

  @override
  String get onboardingPaceIntensiveSub => '~10 дней';

  @override
  String onboardingPlanReadyTitle(String date) {
    return 'Примерный план\nдо $date';
  }

  @override
  String onboardingPlanReadySubtitle(String category, int minutes) {
    return 'Категория $category · $minutes мин в день';
  }

  @override
  String onboardingPlanReadyPaceOnlySubtitle(int minutes) {
    return '$minutes мин в день';
  }

  @override
  String onboardingPlanItemTickets(int tickets, int questions) {
    return '$tickets билетов и $questions вопросов 2027';
  }

  @override
  String onboardingPlanItemExam(String office, int extra) {
    return 'Экзамен как в $office: +$extra вопросов за ошибку';
  }

  @override
  String get onboardingPlanItemOffline =>
      'Билеты доступны офлайн и без рекламы';

  @override
  String get onboardingForecastToday => 'Сегодня';

  @override
  String get debugSection => 'Отладка';

  @override
  String get debugRestartOnboarding => 'Открыть предпросмотр онбординга';
}
