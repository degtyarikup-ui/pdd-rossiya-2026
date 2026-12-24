// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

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
  String get passedQuestions => 'пройдено вопросов';

  @override
  String get passedTickets => 'билетов пройдено';

  @override
  String get examReadiness => 'Готовность к экзамену';

  @override
  String get training => 'Обучение';

  @override
  String get pdd => 'Теория';

  @override
  String get signs => 'Знаки';

  @override
  String get video => 'Лента';

  @override
  String get rules => 'Справочник';

  @override
  String get signsAndMarkup => 'Знаки и разметка';

  @override
  String get settings => 'Настройки';

  @override
  String get showHint => 'Показать подсказку';

  @override
  String get comment => 'Комментарий';

  @override
  String get pddPoints => 'Теория';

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
  String get categoryAB => 'B';

  @override
  String get categoryCD => 'C';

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
  String get progressAllDone => 'Все вопросы пройдены верно';

  @override
  String examQuestionsBadge(int count) {
    return '$count вопросов';
  }

  @override
  String examMinutesBadge(int count) {
    return '$count минут';
  }

  @override
  String get streakStartHint =>
      'Начните тренировку сегодня, чтобы зажечь огонёк';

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
  String get studentSchoolAccount => 'Аккаунт ПДД Израиль';

  @override
  String get studentSchoolNameRequired => 'Укажите имя для списка группы.';

  @override
  String get schoolPortalLogin => 'Кабинет автошколы';

  @override
  String get schoolPortalBrand => 'ПДД Израиль';

  @override
  String get schoolPortalEnter => 'Войти в кабинет';

  @override
  String get schoolPortalSwitch => 'Сменить аккаунт';

  @override
  String get continueButton => 'Продолжить';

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
  String get voicePlaybackUnavailable =>
      'Не удалось воспроизвести озвучку. Попробуйте ещё раз.';

  @override
  String get ticketCategorySetting => 'Категория прав';

  @override
  String get dataSection => 'Данные';

  @override
  String get resetStatsDetail =>
      'Будут очищены прогресс по вопросам, результаты экзаменов и избранные вопросы.';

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
  String get nothingFoundTryAnother =>
      'Ничего не найдено. Попробуйте другое слово.';

  @override
  String get pddSearchEmpty =>
      'Ничего не найдено. Попробуйте номер раздела или ключевое слово.';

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
  String get zoomIn => 'Увеличить';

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
  String get examResultTimeout =>
      'Время вышло. Попробуйте снова в спокойном темпе.';

  @override
  String valueOfTotal(int value, int total) {
    return '$value из $total';
  }

  @override
  String get examAdditionalBlock => 'Дополнительный блок';

  @override
  String get examTimeSpent => 'Затраченное время';

  @override
  String get examMainBlockErrors => 'Ошибок';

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
  String get notificationsHint =>
      'Каждый день в 20:00, если вы ещё не занимались';

  @override
  String get studyVoiceOn => 'Выключить озвучку вопросов';

  @override
  String get studyVoiceOff => 'Включить озвучку вопросов';

  @override
  String get studyVoiceUnavailable =>
      'Для этого языка нет системного голоса. Установите голос в настройках устройства.';

  @override
  String get feedSignIn => 'Войти';

  @override
  String get studyRatingUnavailable =>
      'Не удалось загрузить рейтинг. Проверьте подключение к интернету.';

  @override
  String studyRatingStaleAt(String time) {
    return 'Нет связи. Показан рейтинг на $time.';
  }

  @override
  String get studyRatingYou => 'Вы';

  @override
  String get pddSettingsItem => 'Вопросы и ответы, знаки и разметка';

  @override
  String get appLoading => 'Загрузка…';

  @override
  String get appLoadingFailed => 'Не удалось открыть приложение';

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
  String get payRestoreSuccess => 'Покупки восстановлены.';

  @override
  String get payRestoreNone =>
      'Подходящих покупок не нашлось. Войдите в тот аккаунт магазина, с которого платили.';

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
  String get reviewAccount => 'Вход для проверки';

  @override
  String get reviewCode => 'Код доступа';

  @override
  String get authGoogle => 'Продолжить с Google';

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
  String get studyCorrectShort => 'Верно';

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
  String get webQuarter => '6 месяцев';

  @override
  String get webPaymentSoon => 'Оплата скоро появится';

  @override
  String get webPaymentInfo => 'Оплата на сайте пока недоступна.';

  @override
  String get webWeek => '1 месяц';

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
      'Для оплаты войдите через Google или Apple: тестовый вход оплату не принимает.';

  @override
  String get webPayLiveBody =>
      'Укажите почту для чека. Дальше откроется оплата через СБП — по QR-коду или в приложении банка. Премиум включится сразу после оплаты.';

  @override
  String get webPayProceed => 'Перейти к оплате';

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
  String get achievementTitleRank => 'Покоритель рейтинга';

  @override
  String get achievementDescRank => 'Лучшее место в недельном рейтинге';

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
  String get paywallMethodSbp => 'СБП';

  @override
  String get paywallStoreApple => 'настройках Apple ID';

  @override
  String get paywallTitle => 'Готовьтесь\nбез ограничений';

  @override
  String get paywallPlanHalfYear => '6 месяцев';

  @override
  String get paywallPlanMonth => '1 месяц';

  @override
  String get paywallEveryHalfYear => 'каждые 6 месяцев';

  @override
  String get paywallEveryMonth => 'каждый месяц';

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
  String studySecondsLeft(int seconds) {
    return '$seconds с';
  }

  @override
  String get studyRetry => 'Повторить';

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
  String studyWeeklyScore(int score) {
    return 'Очки за неделю: $score';
  }

  @override
  String get avatarOwnPhoto => 'Моё фото';

  @override
  String get avatarCone => 'Дорожный конус';

  @override
  String get paymentRegionUnavailable => 'Оплата недоступна в вашем регионе';

  @override
  String get languageSetting => 'Язык';

  @override
  String get languageSystem => 'По умолчанию (системный)';

  @override
  String get interfaceSection => 'Интерфейс';

  @override
  String get premiumAccessTitle => 'Премиум-доступ';

  @override
  String premiumBannerValidUntil(String date) {
    return 'Действует\nдо $date';
  }

  @override
  String get premiumBannerActive => 'АКТИВЕН';

  @override
  String get profileProviderGoogle => 'Google Аккаунт';

  @override
  String get profileSignedOut => 'Вы вышли из аккаунта';

  @override
  String get profileDeleteConfirmTitle => 'Удалить аккаунт?';

  @override
  String get profileDeleteConfirmBody =>
      'Профиль и привязка Premium к нему будут удалены навсегда. Чтобы остановить списания, отдельно отмените подписку в Google Play или App Store, где вы её оформили.';

  @override
  String get profileDeleteConfirmAction => 'Удалить';

  @override
  String get profileSignOutAction => 'Выйти из аккаунта';

  @override
  String get profileDeleteAccountAction => 'Удалить аккаунт и данные';

  @override
  String get subscriptionNoExpiry => 'Бессрочно';

  @override
  String get subscriptionManageAppStore => 'Управлять в App Store';

  @override
  String get subscriptionManageGooglePlay => 'Управлять в Google Play';

  @override
  String get restorePurchases => 'Восстановить покупки';

  @override
  String get feedLoadFailed => 'Не удалось загрузить вопросы';

  @override
  String get feedEmpty => 'Нет вопросов для отображения';

  @override
  String get feedSwipeHint => 'Свайпай';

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
  String get aiGoPremium => 'С Premium можно задать ИИ больше вопросов в день';

  @override
  String get supportChatTitle => 'Поддержка';

  @override
  String get supportChatSubtitle => 'Поддержка ПДД Израиль';

  @override
  String get supportChatTelegramNotice =>
      'Отправляя сообщение, вы разрешаете передать текст и фото в закрытую группу поддержки в Telegram для ответа.';

  @override
  String get supportChatTelegramSend => 'Отправить в поддержку через Telegram';

  @override
  String get supportChatPlaceholder => 'Напишите сообщение...';

  @override
  String get supportChatEmptyTitle => 'Чат с поддержкой';

  @override
  String get supportChatEmptySubtitle =>
      'Напишите любой вопрос о билетах, правилах или приложении — мы поможем разобраться.';

  @override
  String get supportChatRetry => 'Повторить';

  @override
  String get supportManagerName => 'Менеджер Сергей';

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
  String get studyRatingReload => 'Обновить';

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
  String get aiSignInRequired => 'Войдите в аккаунт для вопросов ИИ';

  @override
  String get aiQuotaWait =>
      'Дневной лимит ИИ исчерпан. Попробуйте после обновления лимита.';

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
  String get premiumBannerSubtitle =>
      'Лента без лимита, озвучка и больше вопросов ИИ';

  @override
  String get premiumPlansTitle => 'Выберите свой Премиум';

  @override
  String get examQuestionUnit => 'вопросов';

  @override
  String get examMinuteUnit => 'минут';

  @override
  String get premiumBenefitAiTitle => 'ИИ-инструктор';

  @override
  String get premiumBenefitAiDetail => 'больше вопросов в день';

  @override
  String get premiumBenefitVoiceTitle => 'Качественная';

  @override
  String get premiumBenefitVoiceDetail => 'системная озвучка';

  @override
  String get premiumBenefitFeedTitle => 'Безлимитная';

  @override
  String get premiumBenefitFeedDetail => 'лента вопросов';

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
  String inboxHomeAlert(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'У вас $count новых уведомления',
      many: 'У вас $count новых уведомлений',
      few: 'У вас $count новых уведомления',
      one: 'У вас новое уведомление',
    );
    return '$_temp0';
  }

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
  String get checkoutDurationQuarter => '90 дней доступа';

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
  String get referralPlansTitle => 'Ввести промокод';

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
    return 'ПДД Израиль: $_temp0 Премиума по коду $code. Введите код в настройках приложения или откройте ссылку: $link';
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
  String get appName => 'ПДД Израиль';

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
  String get addToFavorites => 'Добавить в избранное';

  @override
  String get removeFromFavorites => 'Убрать из избранного';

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
  String get ratingTitle => 'Рейтинг';

  @override
  String get ratingTabLeague => 'Лига';

  @override
  String get ratingTabSchool => 'Моя группа';

  @override
  String get ratingCohortJoinHint =>
      'Решите билет, чтобы попасть в рейтинг этой недели.';

  @override
  String get ratingSchoolEmpty =>
      'В группе автошколы пока нет очков на этой неделе';

  @override
  String get ratingGuestTitle => 'Соревнуйтесь в лигах ПДД';

  @override
  String get ratingGuestHint =>
      'Войдите, чтобы копить очки за занятия и подниматься по лигам';

  @override
  String get ratingSignInAction => 'Войти и начать';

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
  String get ratingResultContinue => 'Отлично!';

  @override
  String ratingHomeLeaguePlace(String league, int rank) {
    return '$league · #$rank';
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
  String ratingEndsInDaysHours(int days, int hours) {
    return '$days д. $hours ч.';
  }

  @override
  String ratingEndsInHours(int hours) {
    return '$hours ч.';
  }

  @override
  String get ratingMetricPlace => 'Место';

  @override
  String get ratingMetricTimeLeft => 'До итогов';

  @override
  String get ratingWeeklyPointsHeader => 'Очки за неделю';

  @override
  String ratingEndsInDays(int days) {
    return '$days дн.';
  }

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
  String get ratingLeaguesAction => 'Лиги';

  @override
  String get ratingLeaguesResetNote => 'Итоги недели в воскресенье';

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
  String get mobilePromoApply => 'Применить промокод';

  @override
  String get mobilePromoApplied => 'Промокод применён';

  @override
  String get mobilePromoRejected => 'Не удалось применить код к этому тарифу';

  @override
  String get mobilePromoFormat =>
      'От 3 до 36 символов — латинские буквы, цифры, - и _';

  @override
  String get mobileLocalCard => 'Банковская карта';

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
  String get onboardingHeroTitle => 'Теория вождения в Израиле';

  @override
  String get onboardingHeroSubtitle =>
      'Тренируйтесь на вопросах из базы Минтранса Израиля';

  @override
  String get onboardingSmartTitle => 'Что стоит подтянуть?';

  @override
  String onboardingSmartSubtitle(int topics) {
    return 'Следите за прогрессом по $topics темам и разбирайте ошибки';
  }

  @override
  String get onboardingProgressExample => 'Пример прогресса';

  @override
  String get studyTopicTrafficLaws => 'Правила';

  @override
  String get studyTopicSafety => 'Безопасность';

  @override
  String get studyTopicVehicle => 'Устройство автомобиля';

  @override
  String get studyTopicSigns => 'Знаки и разметка';

  @override
  String onboardingTopicScore(int done, int total) {
    return '$done из $total';
  }

  @override
  String get onboardingSetupTitle => 'Ваш план занятий';

  @override
  String get onboardingSetupPaceOnlyTitle => 'Темп занятий';

  @override
  String get onboardingCategorySection => 'Категория прав';

  @override
  String get licenseCar => 'Легковая';

  @override
  String get licenseMotorcycle => 'Мотоцикл';

  @override
  String get licenseTruck => 'Грузовик';

  @override
  String get licenseHeavyTruck => 'Тяжёлый грузовик';

  @override
  String get licenseBus => 'Автобус';

  @override
  String get licenseTractor => 'Трактор';

  @override
  String onboardingMistakeLimit(int count) {
    return 'до $count';
  }

  @override
  String get onboardingMistakeUnit => 'ошибок';

  @override
  String get onboardingSeePlan => 'Показать план';

  @override
  String get onboardingConfirmPlan => 'Сохранить план';

  @override
  String get onboardingPaceSection => 'Сколько времени в день?';

  @override
  String onboardingPaceMinutes(int minutes) {
    return '$minutes мин в день';
  }

  @override
  String get onboardingPaceCalmSub => '≈ 4 недели';

  @override
  String get onboardingPaceOptimalSub => '≈ 18 дней';

  @override
  String get onboardingPaceIntensiveSub => '≈ 10 дней';

  @override
  String onboardingPlanReadyTitle(String date) {
    return 'План занятий\nдо $date';
  }

  @override
  String onboardingPlanReadySubtitle(String category, int minutes) {
    return 'Категория $category · $minutes мин в день';
  }

  @override
  String onboardingPlanReadyPaceOnlySubtitle(int minutes) {
    return '$minutes мин в день';
  }

  @override
  String onboardingPlanItemTickets(int tickets, int questions) {
    return 'Билетов — $tickets, вопросов — $questions';
  }

  @override
  String onboardingPlanItemExam(int count, int minutes, int limit) {
    return 'Экзамен · $count вопросов за $minutes минут, до $limit ошибок';
  }

  @override
  String get onboardingPlanItemOffline =>
      'Билеты доступны офлайн и без рекламы';

  @override
  String get onboardingForecastToday => 'Сегодня';

  @override
  String get debugSection => 'Отладка';

  @override
  String get debugRestartOnboarding => 'Открыть предпросмотр онбординга';

  @override
  String get independentNotice =>
      'Независимое приложение. Не представляет государственные органы Израиля. Вопросы сгруппированы для тренировки. Текст базы 2019–2021 гг. может отличаться от экзамена.';

  @override
  String get ministrySource => 'Минтранс Израиля · CC BY · Источник';

  @override
  String get contactSupportDirectly =>
      'Чат пока недоступен. Напишите нам на почту или в Telegram.';

  @override
  String feedQuestionBadge(int ticket, int number) {
    return 'Билет $ticket · Вопрос $number';
  }

  @override
  String feedQuestionNumber(int number) {
    return 'Вопрос $number';
  }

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
      'Никнейм и фото профиля видны другим участникам рейтинга.';

  @override
  String get profileSave => 'Сохранить';

  @override
  String get profileSaveError =>
      'Не удалось сохранить профиль. Попробуйте ещё раз.';

  @override
  String get premiumBadgeShort => 'PRO';
}
