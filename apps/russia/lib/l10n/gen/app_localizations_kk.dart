// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Kazakh (`kk`).
class AppLocalizationsKk extends AppLocalizations {
  AppLocalizationsKk([String locale = 'kk']) : super(locale);

  @override
  String get premiumTrialButton => '3 күн тегін пайдалану';

  @override
  String premiumTrialTerms(String price, String store) {
    return 'Алғашқы 3 күн тегін. Содан кейін жазылым автоматты түрде ұзартылып, әр 3 ай сайын $price алынады. Ақша алынбауы үшін жазылымнан $store арқылы алдын ала бас тартыңыз.';
  }

  @override
  String get premiumOfferChanged =>
      'Ұсыныс шарттары өзгерді. Бағаны тексеріп, қайта растаңыз.';

  @override
  String premiumExistingOrder(String plan, String price) {
    return 'Бұрын жасалған тапсырыс: $plan · $price';
  }

  @override
  String get exam => 'Емтихан';

  @override
  String get topics => 'Тақырыптар';

  @override
  String get tickets => 'Билеттер';

  @override
  String get studyStatistics => 'Статистика';

  @override
  String statisticsCorrectOf(int count, int total) {
    return 'Дұрыс $count / $total';
  }

  @override
  String get statisticsByDay => 'Күндік жауаптар';

  @override
  String statisticsPeriod(int days) {
    return '$days күн';
  }

  @override
  String statisticsPeriodTotal(int days) {
    return '$days күнде';
  }

  @override
  String get statisticsToday => 'бүгін';

  @override
  String get statisticsYesterday => 'кеше';

  @override
  String get statisticsPassed => 'Тапсырылды';

  @override
  String statisticsTicket(int number) {
    return '№$number билет';
  }

  @override
  String get statisticsAnswers => 'Жауаптар';

  @override
  String statisticsAllTopics(int count) {
    return 'Барлық тақырыптар ($count)';
  }

  @override
  String get statisticsWrong => 'Қате';

  @override
  String get statisticsUnanswered => 'Жауап жоқ';

  @override
  String get passedQuestions => 'сұрақтар өтті';

  @override
  String get passedTickets => 'билеттер өтті';

  @override
  String get examReadiness => 'Емтиханға дайындық';

  @override
  String get training => 'Жаттығу';

  @override
  String get pdd => 'Жол жүрісі қағидалары';

  @override
  String get signs => 'Жол белгілері';

  @override
  String get video => 'Таспа';

  @override
  String get rules => 'Ережелер';

  @override
  String get signsAndMarkup => 'Белгілер мен таңбалау';

  @override
  String get settings => 'Баптаулар';

  @override
  String get showHint => 'Кеңесті көрсету';

  @override
  String get premiumBadgeShort => 'PRO';

  @override
  String get videoHint => 'Бейнеталдау';

  @override
  String get videoHintShort => 'Бейне';

  @override
  String get aiTutorPremiumRequired => 'AI-чат Премиуммен қолжетімді';

  @override
  String get videoHintPremiumRequired => 'Бейнеталдау Премиуммен қолжетімді';

  @override
  String get videoHintSeek => 'Бейнені айналдыру';

  @override
  String get videoHintError => 'Бейнені ойнату мүмкін болмады';

  @override
  String get videoHintPause => 'Кідірту';

  @override
  String get videoHintResume => 'Жалғастыру';

  @override
  String get comment => 'Түсініктеме';

  @override
  String get pddPoints => 'Жол қозғалысы ережелері';

  @override
  String get myAnswers => 'Менің жауаптарым';

  @override
  String get favorites => 'Таңдаулы';

  @override
  String get questionAddedToFavorites => 'Сұрақ Таңдаулыларға қосылды';

  @override
  String get correctAnswer => 'Дұрыс жауап';

  @override
  String get yourAnswer => 'Сіздің жауабыңыз';

  @override
  String get ticket => 'билет';

  @override
  String get question => 'сұрақ';

  @override
  String get goalText =>
      'Сіз үйренген сайын, үлгеріміңіз толтырылады. Сіздің мақсатыңыз барлық билеттерді толтыру!';

  @override
  String get goalTextTopics =>
      'Сіз үйренген сайын сіздің үлгеріміңіз толтырылады. Сіздің мақсатыңыз - барлық тақырыптарды аяқтау!';

  @override
  String get confirmAnswer => 'Жауап беру';

  @override
  String get nextQuestion => 'Келесі сұрақ';

  @override
  String get resetStats => 'Статистиканы тазарту';

  @override
  String get resetStatsConfirm =>
      'Барлық статистиканы өшіргіңіз келетініне сенімдісіз бе?';

  @override
  String get yes => 'Иә';

  @override
  String get no => 'Жоқ';

  @override
  String get cancel => 'Болдырмау';

  @override
  String get back => 'Артқа';

  @override
  String get category => 'Санат';

  @override
  String get categoryAB => 'AB';

  @override
  String get categoryCD => 'CD';

  @override
  String get sound => 'Дыбыс';

  @override
  String get examPassed => 'Емтихан өтті!';

  @override
  String get examFailed => 'Емтихан сәтсіз аяқталды';

  @override
  String get continueSession => 'Жалғастыру';

  @override
  String continueSessionSubtitle(String title, int index, int total) {
    return '$title · $index / $total сұрақ';
  }

  @override
  String get continueSessionDismiss => 'Жою';

  @override
  String get reportQuestionTooltip => 'Қате туралы хабарлау';

  @override
  String get reportQuestionBody =>
      'Бұл сұрақта не дұрыс емес? Қате, қате жауап, қате сурет - өз сөзіңізбен жазыңыз.';

  @override
  String get reportQuestionHint => 'Мысалы: В жауабында қате бар';

  @override
  String get reportSend => 'Жіберу';

  @override
  String get reportSending => 'Жіберілуде…';

  @override
  String get reportSent => 'Рахмет! Хабар жіберілді';

  @override
  String get reportFailed =>
      'Жіберілмеді. Интернетті тексеріп, әрекетті қайталаңыз';

  @override
  String get correctAnswers => 'Дұрыс жауаптар';

  @override
  String get wrongAnswers => 'Дұрыс емес жауаптар';

  @override
  String shareCardCorrectWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'дұрыс',
      one: 'дұрыс',
    );
    return '$_temp0';
  }

  @override
  String shareCardWrongWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'қате',
      one: 'қате',
    );
    return '$_temp0';
  }

  @override
  String get timeLeft => 'Уақыт қалды';

  @override
  String get minutes => 'мин';

  @override
  String get search => 'Іздеу';

  @override
  String get noImage => 'Сурет жоқ';

  @override
  String get mistakes => 'Қателермен жұмыс';

  @override
  String progressRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Емтиханға дейін $count сұрақ қалды',
      one: 'Емтиханға дейін $count сұрақ қалды',
    );
    return '$_temp0';
  }

  @override
  String get progressDone => 'өтті';

  @override
  String get progressCorrect => 'дұрыс';

  @override
  String get progressWrong => 'қателер';

  @override
  String get progressTickets => 'билеттер';

  @override
  String progressStreakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count күн',
      one: '$count күн',
    );
    return '$_temp0';
  }

  @override
  String progressRecord(int count) {
    return 'Рекорд $count';
  }

  @override
  String get progressAllDone => 'Барлық сұрақтар дұрыс өтті';

  @override
  String get homePassedQuestions => 'Өтілген сұрақтар';

  @override
  String get homeCorrectSolved => 'Дұрыс шешті';

  @override
  String get homePassedTickets => 'Тапсырылған билеттер';

  @override
  String examQuestionsBadge(int count) {
    return '$count сұрақ';
  }

  @override
  String examMinutesBadge(int count) {
    return '$count минут';
  }

  @override
  String examReadinessPercent(int percent) {
    return '$percent% Емтиханға дайындық';
  }

  @override
  String get streakStart => 'Серияны бастаңыз';

  @override
  String get streakStartHint =>
      'Бүгін жаттығуды немесе ойынды бастаңыз — жалын жанады';

  @override
  String streakDaysWord(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'күн қатарынан',
      one: 'күн қатарынан',
    );
    return '$_temp0';
  }

  @override
  String get studentSchoolTitle => 'Менің автомектебім';

  @override
  String get studentSchoolJoinTitle => 'Топқа қосылу';

  @override
  String get studentSchoolTeacher => 'Оқытушы';

  @override
  String get studentSchoolName => 'Топтағы атыңыз';

  @override
  String get studentSchoolCode => 'Топ коды';

  @override
  String get studentSchoolFind => 'Топты табу';

  @override
  String get studentSchoolCodeHint => 'Шақырудағы код';

  @override
  String get studentSchoolJoin => 'Топқа қосылу';

  @override
  String get studentSchoolTransfer => 'Осы топқа ауысу';

  @override
  String studentSchoolTransferNote(String group) {
    return '«$group» тобынан шығасыз.';
  }

  @override
  String get studentSchoolConsent =>
      'Мектепке оқу тарихымды, соның ішінде топқа қосылғанға дейінгі жауаптарым мен сынақ емтихандарымды көруге рұқсат беремін.';

  @override
  String get studentSchoolJoined => 'Топқа қосылдыңыз';

  @override
  String get studentSchoolStudy => 'Оқуға өту';

  @override
  String get studentSchoolLeave => 'Топтан шығу';

  @override
  String studentSchoolLeaveTitle(String group) {
    return '«$group» тобынан шығасыз ба?';
  }

  @override
  String get studentSchoolLeaveNote =>
      'Мектеп оқу статистикаңызды көре алмайды.';

  @override
  String get studentSchoolAnother => 'Басқа код енгізу';

  @override
  String get studentSchoolUnavailable =>
      'Шақыру жарамсыз. Кодты тексеріңіз немесе оқытушыдан жаңа сілтеме сұраңыз.';

  @override
  String get studentSchoolConflict =>
      'Топ өзгерді. Топты тексеріп, қайта растаңыз.';

  @override
  String get studentSchoolLimit =>
      'Әрекет тым көп. Бес минуттан кейін қайталаңыз.';

  @override
  String get studentSchoolAccount => 'Ресей ЖҚЕ аккаунты';

  @override
  String get studentSchoolNameRequired => 'Топ тізіміне атыңызды енгізіңіз.';

  @override
  String get schoolPortalLogin => 'Автомектеп кабинеті';

  @override
  String get schoolPortalBrand => 'Ресей ЖҚЕ';

  @override
  String get schoolPortalEnter => 'Кабинетке кіру';

  @override
  String get schoolPortalSwitch => 'Аккаунтты ауыстыру';

  @override
  String get continueButton => 'Жалғастыру';

  @override
  String get streakBarrierLabel => 'Сериялар';

  @override
  String get personalRecord => 'Жеке рекорд';

  @override
  String get streakTitle => 'Күндер сериясы';

  @override
  String get streakToday => 'Бүгін есептелді';

  @override
  String get streakTodayPending => 'Бүгін әлі айналыспадыңыз';

  @override
  String get streakNewRecord => 'Жаңа рекорд';

  @override
  String streakNextGoal(int count, int goal) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$goal күнге дейін тағы $count күн',
      one: '$goal күнге дейін тағы $count күн',
    );
    return '$_temp0';
  }

  @override
  String get streakGoalReached => 'Барлық мақсат орындалды — қарқынды сақтаңыз';

  @override
  String streakCalendarMonthActiveDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count белсенді күн',
      one: '$count белсенді күн',
    );
    return '$_temp0';
  }

  @override
  String get streakCalendarPrevMonth => 'Алдыңғы ай';

  @override
  String get streakCalendarNextMonth => 'Келесі ай';

  @override
  String get streakCalendarToday => 'Бүгін';

  @override
  String get streakCalendarStudied => 'Айналысқан күн';

  @override
  String get weekdayMon => 'Дс';

  @override
  String get weekdayTue => 'Сс';

  @override
  String get weekdayWed => 'Ср';

  @override
  String get weekdayThu => 'Бс';

  @override
  String get weekdayFri => 'Жм';

  @override
  String get weekdaySat => 'Сн';

  @override
  String get weekdaySun => 'Жс';

  @override
  String get linkOpenFailed => 'Сілтемені ашу мүмкін болмады';

  @override
  String get telegramOpenFailed => 'Telegram ашылмады';

  @override
  String get techSupport => 'Техникалық қолдау';

  @override
  String get termsOfUse => 'Пайдалану шарттары';

  @override
  String get privacyPolicy => 'Құпиялылық саясаты';

  @override
  String get preparation => 'Дайындық';

  @override
  String get soundsAndNotificationsSection => 'Дыбыстар мен хабарландырулар';

  @override
  String get soundEffects => 'Дыбыстық әсерлер';

  @override
  String get voicePremium => 'Премиум дыбыстау';

  @override
  String get voicePremiumRequired => 'Дыбыстау Премиуммен қолжетімді';

  @override
  String get voiceSpeed => 'Дыбыстау жылдамдығы';

  @override
  String get voiceSpeedHint => 'Жылдамдықты өзгерту үшін басып тұрыңыз';

  @override
  String voiceSpeedValue(String speed) {
    return 'Жылдамдық ${speed}x';
  }

  @override
  String get voiceSpeedDescription =>
      'Өзіңізге ыңғайлы қарқынды таңдаңыз. Жылдамдық барлық сұрақтар үшін сақталады.';

  @override
  String get voicePlaybackUnavailable =>
      'Дыбыстауды ойнату мүмкін болмады. Қайталап көріңіз.';

  @override
  String get ticketCategorySetting => 'Санат';

  @override
  String get ticketCategoryHint =>
      'A/B – жеңіл автомобильдер мен мотоциклдер, C/D – жүк көліктері мен автобустар';

  @override
  String get dataSection => 'Деректер';

  @override
  String get resetStatsDetail =>
      'Екі санаттағы жауаптар, билеттер бойынша үлгерім, емтихан нәтижелері, таңдаулылар, аяқталмаған сабақтар мен марафондар жойылады. Оқу тарихы, ағымдағы және ең ұзақ күндер сериясы мен жетістіктер статистикасы да өшіріледі. Синхрондаудан кейін бұл өзгеріс басқа құрылғыларға да қолданылады.';

  @override
  String get reset => 'Тазарту';

  @override
  String get statsReset => 'Статистика тазартылды';

  @override
  String get searchByQuestionOrTopic => 'Сұрақ немесе тақырып бойынша іздеу';

  @override
  String get emptyHere => 'Әзірге бұл жерде бос';

  @override
  String get favoritesEmptyHint =>
      'Күрделі сұрақтарды жұлдызшамен белгілеңіз, олар жылдам қарап шығу үшін бір жерде жиналады.';

  @override
  String get favoritesSearchEmpty =>
      'Бұл сұрау үшін ештеңе табылмады. Сұрақтың бір бөлігін немесе тақырыптың атауын қолданып көріңіз.';

  @override
  String get favoritesSubtitle => 'Жеке қиын сұрақтар';

  @override
  String favoritesCountHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сұрақ',
      one: '$count сұрақ',
    );
    return 'Қазір таңдаулыда $_temp0 бар. Бұл режимді емтихан алдында жеке жинақ ретінде пайдаланыңыз.';
  }

  @override
  String get practiceAllFavorites => 'Барлық таңдаулылар арқылы өтіңіз';

  @override
  String get noTopic => 'Тақырып жоқ';

  @override
  String get favoriteQuestion => 'Таңдаулы сұрақ';

  @override
  String ticketNumber(Object number) {
    return '$number-билет';
  }

  @override
  String get mistakesTitle => 'Қателермен жұмыс';

  @override
  String get noMistakesYet => 'Әлі қателер жоқ';

  @override
  String get mistakesEmptyHint =>
      'Қате жауаптар пайда болған кезде, мұнда қателерді қайталап, әлсіз тақырыптар бойынша жалпы тесттерден өтуге болады.';

  @override
  String get repeatAllMistakes => 'Барлық қателерді қайталаңыз';

  @override
  String get mistakeReview => 'Қатені талдау';

  @override
  String get mistakeLabel => 'Қате';

  @override
  String get mistakesSmartSectionTitle => 'Жиі қателер бойынша тесттер';

  @override
  String get frequentMistakesTestTitle => 'Жиі қателер бойынша жалпы тест';

  @override
  String frequentMistakesTestSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сұрақ',
      one: '$count сұрақ',
    );
    return '$_temp0 — әлсіз тақырыптар мен ұқсас жағдайлар';
  }

  @override
  String get frequentMistakesDrillTitle => 'Барлық уақыттағы қиын сұрақтар';

  @override
  String frequentMistakesDrillSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сұрақ',
      one: '$count сұрақ',
    );
    return 'Ең жиі қателескен $_temp0';
  }

  @override
  String get weakTopicsTitle => 'Әлсіз тақырыптар';

  @override
  String get weakTopicsSubtitle => 'Қиын ережелер бойынша жалпы тесттер';

  @override
  String weakTopicMistakeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count қате',
      one: '$count қате',
    );
    return '$_temp0';
  }

  @override
  String weakTopicTestMeta(int testCount, int totalCount) {
    return 'Тест: $totalCount ішінен $testCount';
  }

  @override
  String weakTopicFullTestMeta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сұрақ',
      one: '$count сұрақ',
    );
    return 'Тест: $_temp0';
  }

  @override
  String showAllWeakTopics(int count) {
    return 'Барлық тақырыпты көрсету ($count)';
  }

  @override
  String get hideExtraWeakTopics => 'Жасыру';

  @override
  String get currentMistakesTitle => 'Ағымдағы қателер';

  @override
  String get activeMistakesClearedTitle => 'Ағымдағы қателер түзетілді';

  @override
  String get activeMistakesClearedHint =>
      'Жоғарыдағы жалпы тесттермен қиын тақырыптарды бекітіңіз.';

  @override
  String mistakeRepeatCount(int count) {
    return 'Қателер: $count';
  }

  @override
  String questionsCountBadge(int count) {
    return '$count сұр.';
  }

  @override
  String get nothingFoundTryAnother =>
      'Ештеңе табылмады. Басқа сөзді қолданып көріңіз.';

  @override
  String get pddSearchEmpty =>
      'Ештеңе табылмады. Бөлім нөмірін немесе кілт сөзді қолданып көріңіз.';

  @override
  String get onboardingTitle => 'Сіз немен жүруді жоспарлап отырсыз?';

  @override
  String get categoryABDesc => 'автомобиль, мотоцикл';

  @override
  String get categoryCDDesc => 'жүк көлігі, автобус';

  @override
  String get ttsAnswerOptions => 'Жауап опциялары';

  @override
  String get ttsAnswer => 'Жауап';

  @override
  String get noQuestions => 'Сұрақтар жоқ';

  @override
  String get hint => 'Кеңес';

  @override
  String questionOfTotal(int current, int total) {
    return '$current / $total сұрақ';
  }

  @override
  String get finishButton => 'Аяқталды';

  @override
  String get hideHint => 'Кеңесті жасыру';

  @override
  String get myMistakes => 'Менің қателіктерім';

  @override
  String get noQuestionsToReview => 'Қарап шығуға сұрақтар жоқ';

  @override
  String get examReview => 'Емтиханды талдау';

  @override
  String get zoomIn => 'Үлкейту';

  @override
  String get trainingResultPerfect => 'Бірде-бір қате емес - оны жалғастырыңыз';

  @override
  String get trainingResultWithMistakes =>
      'Қате жіберген сұрақтарды қайталаңыз';

  @override
  String get trainingRepeatMistakes => 'Қателерді қайталаңыз';

  @override
  String get done => 'Дайын';

  @override
  String get close => 'Жабу';

  @override
  String get next => 'Келесі';

  @override
  String get notAnsweredThisQuestion => 'Сіз бұл сұраққа жауап бермедіңіз';

  @override
  String get description => 'Сипаттама';

  @override
  String get folkNameLabel => 'Халықтық атауы';

  @override
  String get examAdditionalTitle => 'Қосымша сұрақтар';

  @override
  String examAdditionalQuestionOfTotal(int current, int total) {
    return 'Қосымша $current / $total сұрақ';
  }

  @override
  String get examFailedAdditional => 'Қосымша блокта қате жіберуге болмайды.';

  @override
  String examFailedLimit(int count) {
    return 'Рұқсат етілген қате саны ($count) асып кетті.';
  }

  @override
  String get examResultTimeout =>
      'Уақыт бітті. Жай қарқынмен қайталап көріңіз.';

  @override
  String get examResultPassed =>
      'Өте жақсы нәтиже. Оны билеттермен бекітуге болады.';

  @override
  String get examResultFailed => 'Қателерді шешіп, әлсіз жерлерін қайталаңыз.';

  @override
  String valueOfTotal(int value, int total) {
    return '$value / $total';
  }

  @override
  String examFailedByBlock(int count) {
    return 'Бір тақырыптық блоктағы қателер саны — $count.';
  }

  @override
  String get examAdditionalBlock => 'Қосымша блок';

  @override
  String examAdditionalBlockValue(int count, int errors) {
    return '$count сұрақтар, қателер: $errors';
  }

  @override
  String get examTimeSpent => 'Өткізілген уақыт';

  @override
  String get examMainBlockErrors => 'Негізгі блоктағы қателер';

  @override
  String get backToTraining => 'Жаттығу дегенге қайта келу';

  @override
  String get share => 'Бөлісу';

  @override
  String get copiedToClipboard => 'Буферге көшірілді';

  @override
  String examShareText(
    String result,
    int correct,
    int total,
    String title,
    String url,
  ) {
    return '$result\nДұрыс жауаптар: $correct / $total\n\n$title\n$url';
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
    return '«$game» ойынындағы нәтижем: $score';
  }

  @override
  String gameShareDetails(int correct, int total, int combo) {
    return 'Дұрыс жауаптар: $total ішінен $correct · Үздік серия: ×$combo';
  }

  @override
  String gameShareDetailsCity(String distance, int correct, int total) {
    return 'Қашықтық: $distance · Дұрыс жауаптар: $total ішінен $correct';
  }

  @override
  String gameShareDetailsScoreOnly(int score) {
    return 'Ұпай: $score';
  }

  @override
  String get notifStreakTitle1 => 'Серия қауіп төніп тұр';

  @override
  String get notifStreakBody1 => 'Жаттығу жасаңыз және жарқырауды сақтаңыз 🔥';

  @override
  String get notifStreakTitle2 => 'Мақсатқа жақын қалдыңыз, берілмеңіз';

  @override
  String get notifStreakBody2 => 'Әр күн сізді емтиханға жақындатады';

  @override
  String get notifStreakTitle3 => '🔥 Жарық сөнгелі жатыр';

  @override
  String get notifStreakBody3 =>
      'Кіріңіз және бірнеше сұрақтарға жауап беріңіз';

  @override
  String get notifStreakTitle4 => 'Күн бітуге жақын';

  @override
  String get notifStreakBody4 => 'Бүгін жаттығу болған жоқ';

  @override
  String get notifStreakTitle5 => 'Рекордыңызға қауіп төніп тұр';

  @override
  String get notifStreakBody5 => 'Оны бір әрекетте сақтаңыз';

  @override
  String get notifStreakTitle6 => 'Емтихан көрінгеннен де жақын';

  @override
  String get notifStreakBody6 => 'Бүгін жаттығу';

  @override
  String get notifChannelName => 'Серия туралы еске салғыштар';

  @override
  String get notifChannelDesc => 'Жаттығулар сериясын жоғалтпау үшін';

  @override
  String get dataLoadError =>
      'Деректерді жүктеу мүмкін болмады. Байланысты тексеріп, әрекетті қайталаңыз.';

  @override
  String get themeSetting => 'Тақырып';

  @override
  String get themeSystem => 'Жүйелік';

  @override
  String get themeLight => 'Ашық';

  @override
  String get themeDark => 'Күңгірт';

  @override
  String get themeChoose => 'Тақырып';

  @override
  String get notificationsSetting => 'Күнделікті еске салғыш';

  @override
  String get notificationsHint => 'Серия жабылмаса күн сайын 20:00';

  @override
  String get game => 'Ойын';

  @override
  String get gameSimulator => '3D симуляторы';

  @override
  String get gameLeaderboard => 'Көшбасшылар тақтасы';

  @override
  String get gameScore => 'Ұпай';

  @override
  String get gameDistance => 'Қашықтық';

  @override
  String get gameOver => 'Жүріс аяқталды';

  @override
  String get gameRestart => 'Қайталап көріңіз';

  @override
  String get gameExit => 'Шығу';

  @override
  String get gameLeft => 'Солға';

  @override
  String get gameRight => 'Оңға';

  @override
  String get gameGas => 'ГАЗ';

  @override
  String get gameSpeedUnit => 'км/сағ';

  @override
  String get gameMeters => 'м';

  @override
  String get gameKilometers => 'км';

  @override
  String get gameSeconds => 'с';

  @override
  String get gameMistake => 'Қате';

  @override
  String get gameCorrect => 'Дұрыс!';

  @override
  String get gameContinue => 'Жүруді жалғастыру';

  @override
  String get gameFinishRide => 'Жүрісті аяқтау';

  @override
  String get gameResolving => 'Газ — жүру · көрсеткілер — бұру';

  @override
  String get gamesGarageTitle => 'Гараж';

  @override
  String get gameCarMini => 'Мини';

  @override
  String get gamesGaragePreview => 'Гаражды алдын ала қарау';

  @override
  String get gamesGaragePreviewActual => 'Ағымдағы прогресс';

  @override
  String get gamesGaragePreviewNew => 'Жаңа ойыншы';

  @override
  String get gamesGaragePreviewEarned => 'Барлық стандартты көлік';

  @override
  String gamesGarageDebugAnswers(int count) {
    return 'Қаладағы дұрыс жауаптар: $count';
  }

  @override
  String gamesGarageOdometer(String distance) {
    return 'Жүріс: $distance';
  }

  @override
  String gamesGaragePaywallCar(String name) {
    return '«$name» көлігін Премиуммен ашыңыз';
  }

  @override
  String get gamesGarageLocked => 'Құлыптаулы';

  @override
  String get gamesGarageUnlockInCity => '«Тірі қаладағы» дұрыс жауаптар';

  @override
  String get gamesGarageLoadFailed =>
      'Гаражды ашу мүмкін болмады. Қайталап көріңіз.';

  @override
  String get gamesGarageSave => 'Сақтау';

  @override
  String get gamesGarageSaveFailed =>
      'Таңдауды сақтау мүмкін болмады. Қайталап көріңіз.';

  @override
  String get gameGarage => 'Көлік таңдау';

  @override
  String get gameCarHatch => 'Хэтчбек';

  @override
  String get gameCarSedan => 'Седан';

  @override
  String get gameCarSuv => 'Жол талғамайтын көлік';

  @override
  String get gameCarPickup => 'Пикап';

  @override
  String get gameCarCoupe => 'Купе';

  @override
  String get gameCarWagon => 'Универсал';

  @override
  String get gameCarCyber => 'Кибертранспорт';

  @override
  String get gamePaintRed => 'қызыл';

  @override
  String get gamePaintBlue => 'көк';

  @override
  String get gamePaintGreen => 'жасыл';

  @override
  String get gamePaintSand => 'құмды';

  @override
  String get gamePaintWhite => 'ақ';

  @override
  String get gamePaintPink => 'қызғылт';

  @override
  String get gamePaintLeopard => 'қабылан өрнегі';

  @override
  String get gamePaintBlack => 'қара';

  @override
  String get gamePaintSilver => 'күміс';

  @override
  String get gamePaintOrange => 'қызғылт сары';

  @override
  String get gamePaintPurple => 'күлгін';

  @override
  String get gamePaintTeal => 'көгілдір';

  @override
  String get gamePaintYellow => 'сары';

  @override
  String get gamePaintWine => 'қою қызыл';

  @override
  String get gamePaintGold => 'алтын';

  @override
  String gameGarageNextCar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Келесі көлік $count дұрыс жауаптан кейін',
      one: 'Келесі көлік $count дұрыс жауаптан кейін',
    );
    return '$_temp0';
  }

  @override
  String get gameGaragePremiumCar =>
      'Премиум барлық көліктер мен барлық түстердің құлпын ашады';

  @override
  String get gameAchievementsTitle => 'Жетістіктер';

  @override
  String get gameAchievementsHint =>
      'Марапаттар тек «Тірі қаладағы» дұрыс жауаптар үшін беріледі.';

  @override
  String get gameUnlockCar => 'Жаңа көлік';

  @override
  String get gameUnlockPaint => 'Жаңа түс';

  @override
  String get gameSoundOn => 'Ойын дыбыстарын өшіру';

  @override
  String get gameSoundOff => 'Ойын дыбыстарын қосу';

  @override
  String get gameVoiceOn => 'Сұрақтарды дыбыстауды өшіру';

  @override
  String get gameVoiceOff => 'Сұрақтарды дыбыстауды қосу';

  @override
  String get gameVoiceUnavailable =>
      'Бұл тіл үшін жүйелік дауыс жоқ. Құрылғы параметрлерінде дауысты орнатыңыз.';

  @override
  String gameAchievementCount(int correct, int total) {
    return '$correct / $total';
  }

  @override
  String gameAchievementModel(String name) {
    return 'Жаңа көлік: $name';
  }

  @override
  String gameAchievementPaint(String name) {
    return 'Жаңа түс: $name';
  }

  @override
  String gameAchievementProgress(int correct, int total) {
    return 'Дұрыс жауаптар: $correct / $total';
  }

  @override
  String gameAchievementAnswers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дұрыс жауап',
      one: '$count дұрыс жауап',
    );
    return '$_temp0';
  }

  @override
  String gameAchievementRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Марапатқа дейін $count дұрыс жауап',
      one: 'Марапатқа дейін $count дұрыс жауап',
    );
    return '$_temp0';
  }

  @override
  String get gameAchievementsComplete => 'Барлық марапаттар алынды';

  @override
  String get gameRevealPaintTitle => 'Жаңа түс!';

  @override
  String gameRevealPaintBody(String name) {
    return '$name түсі барлық көліктерге қолжетімді.';
  }

  @override
  String get gamePaintAllCars => 'Ашылған түстер барлық көліктерге қолжетімді';

  @override
  String get gameRevealTitle => 'Жаңа көлік!';

  @override
  String get gameRevealTap => 'Қақпаны басыңыз';

  @override
  String get gameRevealChoose => 'Таңдау';

  @override
  String get gameRevealClose => 'Жабу';

  @override
  String get feedLockedTitle => 'Арна жүйеге кіргеннен кейін ашылады';

  @override
  String get feedLockedBody =>
      'Күнделікті ережелер, белгілер және кеңестер бар қысқа карталар. Жүйеге кірсеңіз, арнаңыз, әрекеттер сериясы және орындалу барысы кез келген құрылғыда сізбен бірге болады.';

  @override
  String get feedSignIn => 'Жүйеге кіру';

  @override
  String get gameSceneTitle => 'Ауа-райы және маусым';

  @override
  String get gameSceneWeather => 'Ауа райы';

  @override
  String get gameSceneSeason => 'Жыл мезгілі';

  @override
  String get gameSceneAuto => 'Авто';

  @override
  String get gameSceneClear => 'Ашық';

  @override
  String get gameSceneOvercast => 'Бұлтты';

  @override
  String get gameScenePrecip => 'Жауын-шашын';

  @override
  String get gameSceneCalendar => 'Күнтізбе бойынша';

  @override
  String get gameDebugUnlimitedFuel => 'Шексіз жүрістер';

  @override
  String get gameDebugMenuTitle => 'Хабарландыруларды тексеру';

  @override
  String get gameDebugRewardCar => 'Көлікті көрсету';

  @override
  String get gameDebugRewardPaint => 'Түсті көрсету';

  @override
  String get gameDebugRewardQueue => 'Кезекті көрсету';

  @override
  String get gameDebugRewardHint => 'Тек алдын ала қарау — прогресс өзгермейді';

  @override
  String get gameDebugPerfShow => 'FPS пен жадты көрсету';

  @override
  String get gameDebugPerfHide => 'FPS пен жадты жасыру';

  @override
  String get gameDebugTier => 'Графика деңгейі';

  @override
  String get gameDebugTierHint =>
      'Авто бейнечип бойынша таңдайды; «Төмен» — бюджеттік телефонды имитациялайды (тегістеу ойынды қайта іске қосқаннан кейін)';

  @override
  String get gameDebugTierLow => 'Төмен';

  @override
  String get gameDebugTierMid => 'Орташа';

  @override
  String get gameDebugTierHigh => 'Жоғары';

  @override
  String get gameDebugPerfMemoryFootprint => 'RAM';

  @override
  String gameDebugPerfObjects(int nodes, int resources) {
    return 'Түйіндер: $nodes; ресурстар: $resources';
  }

  @override
  String gameDebugPerfRetained(int question, int scenes, int streets) {
    return 'Сұрақ: $question; сақталған сахналар: $scenes, көшелер: $streets';
  }

  @override
  String get gameDebugPerf => 'Өнімділік есептегіші';

  @override
  String get gameDebugPerfHint =>
      'Секундына кадр, басу кідірісі, графика жүктемесі';

  @override
  String get gameDebugUnlimitedFuelHint => 'Жүріс мүмкіндіктері жұмсалмайды';

  @override
  String get gameSceneSummer => 'Жаз';

  @override
  String get gameSceneAutumn => 'Күз';

  @override
  String get gameSceneWinter => 'Қыс';

  @override
  String get gameCollision => 'Соқтығыс';

  @override
  String get gameOffroad => 'Жиектас · жолға қарай бұрылыңыз';

  @override
  String get gamePriorityViolation => 'Сіз жол бермедіңіз';

  @override
  String get gameWrongManeuver => 'Маневр тапсырмаға сәйкес келмейді';

  @override
  String get gameOncoming => 'Келе жатқан жолақ! Оңға оралыңыз';

  @override
  String get gameOneWayAgainst =>
      'Бір жақты қозғалыс! Сіз ағынға қарсы жүресіз';

  @override
  String get gameRoadworksHit => 'Сіз жол жұмысы аймағына кірдіңіз';

  @override
  String get gameCorrectAnswers => 'Дұрыс жауаптар';

  @override
  String gameAnswersOf(int correct, int total) {
    return '$correct / $total';
  }

  @override
  String get gameNoViolations => 'Бұзушылықтар жоқ';

  @override
  String get gameYourCar => 'Сіздің көлігіңіз';

  @override
  String get gameSpeeding => 'Жылдамдықты асыру';

  @override
  String get gameOvertakingProhibited => 'Мұнда басып озуға тыйым салынады';

  @override
  String get gameStopViolation => 'Сіз дұрыс жерде тоқтаған жоқсыз';

  @override
  String get gameRedLightViolation => 'Тыйым салу сигналы арқылы жүру';

  @override
  String get gameRailwayViolation =>
      'Өткел жабық - айналып өтуге және кетуге болмайды';

  @override
  String get gamePedestrianYield => 'Жаяу жүргіншіге жол беріңіз';

  @override
  String gameSpeedLimitLabel(int limit) {
    return 'Шектеу $limit км/сағ';
  }

  @override
  String get gameBrake => 'Тоқтаған кезде кері тежеңіз';

  @override
  String get gameNewRecord => 'Жаңа рекорд!';

  @override
  String gameBestScore(int score) {
    return 'Рекорд $score';
  }

  @override
  String get gameGasHint => 'Басып ұстап тұрыңыз - бұл газ';

  @override
  String get gameWeeklyRating => 'Апта рейтингі';

  @override
  String get gameLobbyStart => 'Жүрісті бастау';

  @override
  String get gameLobbyContinue => 'Жүрісті жалғастыру';

  @override
  String get gameLobbyNewRun => 'Жаңа жүріс';

  @override
  String get gameLobbyNewRunTitle => 'Жаңа жүрісті бастау керек пе?';

  @override
  String get gameLobbyNewRunBody =>
      'Ағымдағы жүріс аяқталып, жаңасы бірінші сұрақтан басталады.';

  @override
  String get gameLobbyNewRunConfirm => 'Қайта бастау';

  @override
  String get gameLobbyChangeCar => 'Өзгерту';

  @override
  String get gameLobbyRecord => 'Рекорд';

  @override
  String get gameLobbyColour => 'Түс';

  @override
  String get gameLobbyRating => 'Рейтинг';

  @override
  String get gameLobbyColoursHint =>
      '«Тірі қаладағы» дұрыс жауаптар үшін ашылған түстер барлық көліктерге қолжетімді';

  @override
  String get gameRatingHint =>
      'Аптадағы барлық ойындардың ұпайлары. Кестеде үздік 100 ойыншы көрсетілген.';

  @override
  String get gameRatingEmpty =>
      'Осы аптада әлі ешкім ойнаған жоқ. Бірінші болыңыз!';

  @override
  String get gameRatingUnavailable =>
      'Рейтинг жүктелмеді. Интернетті тексеріңіз.';

  @override
  String gameRatingStaleAt(String time) {
    return 'Байланыс жоқ. $time уақыттағы рейтинг көрсетілген.';
  }

  @override
  String get gameRatingYou => 'Сіз';

  @override
  String gameRatingRuns(int count) {
    return 'Ойналған ойындар: $count';
  }

  @override
  String gameRatingEndsIn(int days) {
    return 'Аптаның соңына дейін: $days күн.';
  }

  @override
  String get gameAuthRequired => 'Ойын жүйеге кіргеннен кейін қол жетімді';

  @override
  String get gameAuthRequiredHint =>
      'Ұпай жинау және апта сайынғы рейтингтерге қатысу үшін жүйеге кіріңіз.';

  @override
  String get gameSignIn => 'Жүйеге кіріңіз және өтіңіз';

  @override
  String gamePenaltyHint(int points) {
    return 'Бұзушылық: −$points ұпай';
  }

  @override
  String get pddSettingsItem => 'Ережелер, белгілер және таңбалау';

  @override
  String get gameLockedTitle => 'Рульге отыруға дайынсыз ба?';

  @override
  String get gameLockedHint =>
      'Тірі қала, жолдағы жол полициясының билеттері және аптаның рейтингі. Жүйеге кіріңіз, кеттік.';

  @override
  String get gameFuel => 'Жүрістер';

  @override
  String get gameFuelUnlimited => 'Шексіз жүрістер';

  @override
  String get gameFuelEmptyTitle => 'Жүріс мүмкіндіктері таусылды';

  @override
  String gameFuelRefillIn(String time) {
    return '$time кейін жаңа жүріс';
  }

  @override
  String get gameFuelPremiumPitch => 'Жазылыммен жүрістер шектелмейді';

  @override
  String get gameFuelBuyPremium => 'Премиумды қосыңыз';

  @override
  String get gameFuelWait => 'Күте тұрыңыз';

  @override
  String get gameViolations => 'Бұзушылықтар';

  @override
  String get gameOverDescription =>
      'Осы жүрістегі барлық сұрақ аяқталды. Қате жауаптар «Қателер» бөлімінде — оларды талдап, қайта көріңіз.';

  @override
  String get gameYou => 'Сіз';

  @override
  String get gameStop => 'ТОҚТАТУ';

  @override
  String get appLoading => 'Жүктелуде…';

  @override
  String get appLoadingFailed => 'Қолданбаны ашу мүмкін болмады';

  @override
  String get gameReturning => 'Қолданбаға оралу…';

  @override
  String get gameLoading => 'Ойын жүктелуде';

  @override
  String get gameLoadError =>
      'Жүрісті жалғастыру мүмкін болмады. Тренажерді қайта іске қосыңыз немесе мәзірге оралыңыз.';

  @override
  String get authSuccess => 'Жүйеге кіру сәтті';

  @override
  String get authFailed => 'Кіру орындалмады. Қайталап көріңіз.';

  @override
  String get authErrorCancelled =>
      'Кіру аяқталмады. Есептік жазбаны қайта таңдаңыз.';

  @override
  String get authErrorApple =>
      'Apple арқылы кіру сәтсіз болды. Баптаулардан Apple аккаунтыңызды тексеріңіз.';

  @override
  String get authErrorProvider => 'Кіру сәтсіз болды. Қайталап көріңіз.';

  @override
  String get authErrorGoogleServices =>
      'Google арқылы кіру қолжетімсіз. Google Play қызметтерін тексеріңіз.';

  @override
  String get authErrorGooglePopup =>
      'Google терезесі ашылмады. Осы сайтта қалқымалы терезелерге рұқсат беріп, қайта кіріп көріңіз.';

  @override
  String get authErrorNetwork => 'Байланыс жоқ, басқа желіге қосылып көріңіз';

  @override
  String get authErrorTimeout => 'Жауап уақытында келмеді. Қайталап көріңіз.';

  @override
  String get authErrorAppKey =>
      'Қолданбаның бұл нұсқасы ескірген. Оны дүкенде жаңартып, қайта кіріңіз.';

  @override
  String get authErrorCredential =>
      'Кіруді растау мүмкін болмады. Аккаунтыңызды қайта таңдаңыз.';

  @override
  String get authErrorServer =>
      'Кіру уақытша қолжетімсіз. Бірнеше минуттан кейін қайталап көріңіз.';

  @override
  String get authErrorResponse => 'Кіру аяқталмады. Қайталап көріңіз.';

  @override
  String get authRetry => 'Қайталау';

  @override
  String get paySuccessActivated => 'Премиум қосылды. Рақмет!';

  @override
  String get payRestoreSuccess => 'Сатып алулар қалпына келтірілді.';

  @override
  String get payRestoreNone =>
      'Сатып алулар табылмады. Төлеген дүкен есептік жазбасына кіріңіз.';

  @override
  String get payErrorPricesLoading =>
      'Бағалар әлі жүктелуде. Бір секунд күтіп, қайта басыңыз.';

  @override
  String payErrorStoreUnavailable(String store) {
    return '$store қазір қолжетімсіз. Кейінірек қайталап көріңіз.';
  }

  @override
  String payErrorStoreRefused(String store) {
    return 'Төлем өтпеді. $store дүкеніндегі төлем әдісін тексеріңіз.';
  }

  @override
  String get payErrorSwitchedToSbp =>
      'Google Play төлемді өткізе алмады. Төлем СБП арқылы болатындай ауыстырдық — түймені қайта басыңыз.';

  @override
  String get purchaseStorePending =>
      'Дүкен алдыңғы сатып алудың аяқталуын күтуде. Оны Google Play арқылы аяқтаңыз немесе төлемнің расталуын күтіңіз.';

  @override
  String get purchaseAccountMismatch =>
      'Бұл сатып алу басқа ПДД аккаунтына тіркелген. Сатып алу үшін пайдаланған аккаунтқа кіріп, сатып алуды қалпына келтіріңіз.';

  @override
  String get payErrorGeneric =>
      'Сатып алу аяқталмады. Ақша алынса, «Қалпына келтіру» түймесін басыңыз.';

  @override
  String get payErrorUnexpected => 'Бірдеңе дұрыс болмады. Қайталап көріңіз.';

  @override
  String get authSessionTemporary =>
      'Жүйеге кіру аяқталды. Телефон сеансты сақтай алмады: қайта іске қосқаннан кейін жүйеге қайта кіру керек.';

  @override
  String authDiagnosticCode(String code) {
    return 'Қолдау коды: $code';
  }

  @override
  String get authTitle => 'Жүйеге кіру';

  @override
  String get authDescription =>
      'Құрылғыны өзгерту немесе қайта орнату кезінде премиум қолжетімділікті және статистиканы сақтаңыз';

  @override
  String get authAppleSafariHint =>
      'Деректерді енгізбей Face ID арқылы кіру үшін шолғыш мәзірі арқылы сайтты Safari жүйесінде ашыңыз. Кірістірілген шолғыш Apple электрондық поштаңыз бен құпия сөзіңізді сұрауы мүмкін.';

  @override
  String get authApple => 'Apple ID арқылы жалғастырыңыз';

  @override
  String get authGoogle => 'Google арқылы жалғастырыңыз';

  @override
  String get authYandex => 'Яндекс идентификаторымен жалғастырыңыз';

  @override
  String get authTelegram => 'Telegram арқылы жалғастырыңыз';

  @override
  String get authTelegramWaitingTitle => 'Telegram арқылы растау';

  @override
  String authTelegramWaitingDesc(String botName) {
    return 'Telegram ашылуда... Есептік жазбаға кіру үшін @$botName ботында «Бастау» түймесін басыңыз.';
  }

  @override
  String get authTelegramOpenAgain => 'Telegram-ды қайта ашу';

  @override
  String get authDebug => 'Сынақ аккаунтымен кіру';

  @override
  String get authDevQuickLogin => 'Сынақ үшін жылдам кіру';

  @override
  String get authDevSelectAccount => 'Сынақ аккаунтын таңдаңыз';

  @override
  String get authDevTester1 => '1-сынаушы (код: DEVTEST1)';

  @override
  String get authDevTester2 => '2-сынаушы (код: DEVTEST2)';

  @override
  String get authDevTester1Name => '1-сынаушы';

  @override
  String get authDevTester2Name => '2-сынаушы';

  @override
  String get accountDeleted => 'Есептік жазба мен деректер жойылды';

  @override
  String get accountDeleteFailed =>
      'Есептік жазба жойылмады. Байланысты тексеріп, әрекетті қайталаңыз.';

  @override
  String get gameControlsTitle => 'Басқару';

  @override
  String get gameControlsSimple => 'Қарапайым басқару элементтері';

  @override
  String get gameControlsSimpleHint =>
      'Көрсеткілер - жолақ өзгереді және бұрылады, машина өзі жүреді';

  @override
  String get gameControlsFree => 'Еркін бақылау';

  @override
  String get gameControlsFreeHint =>
      'Көрсеткілер руль дөңгелегін сіз ұстап тұрғанда айналдырады';

  @override
  String get gameTipGas =>
      'Газ педалін басып тұрыңыз — көлік жүреді. Жіберсеңіз, біртіндеп тоқтайды';

  @override
  String get gameTipSteer =>
      'Бұрылу үшін көрсеткіні басып тұрыңыз. Жіберсеңіз, көлік өз жолағында түзеледі';

  @override
  String get gameTipTurn =>
      'Қиылыста көлік бұрылып жатқанда көрсеткіні ұстаңыз, содан кейін жіберіңіз - ол өздігінен түзетіледі';

  @override
  String get gameTipNext => 'Келесі';

  @override
  String get gameTipDone => 'Кеттік';

  @override
  String get gamePause => 'Кідірту';

  @override
  String get gamePauseSound => 'Дыбыстар';

  @override
  String get gamePauseVoice => 'Дауыс';

  @override
  String get gameExitToMenu => 'Мәзірге шығу';

  @override
  String get gameLobbyControls => 'Басқару';

  @override
  String gameRunProgress(int n, int total) {
    return '$n / $total сұрақ';
  }

  @override
  String get gameCorrectAnswer => 'Дұрыс жауап';

  @override
  String get gameTimeUp => 'Уақыт бітті';

  @override
  String gamePenaltyPoints(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '−$points ұпай',
      one: '−$points ұпай',
    );
    return '$_temp0';
  }

  @override
  String gameRunMistakes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Жүрісте $count қате',
      one: 'Жүрісте $count қате',
    );
    return '$_temp0';
  }

  @override
  String get gameReviewMistakes => 'Қателерді талдау';

  @override
  String get notifGameRunTitle => 'Жаңа жүріс дайын';

  @override
  String get notifGameRunBody =>
      'Рульге отырыңыз: емтихан билеттерінің қиылыстары күтіп тұр.';

  @override
  String get notifGameChannelName => 'Ойын';

  @override
  String get notifGameChannelDesc =>
      'Ойындағы жүріс мүмкіндіктері қалпына келгенде';

  @override
  String gameRunMistakesButton(int count) {
    return 'Қателер $count';
  }

  @override
  String get gameCorrectShort => 'Бұл дұрыс';

  @override
  String gameRunsPill(int runs, int max) {
    return 'Жүрістер: $runs / $max';
  }

  @override
  String get gameRunsUnlimitedPill => 'Жүрістер ∞';

  @override
  String get gameRunsTitle => 'Жүрістер';

  @override
  String gameRunsExplain(int questions, int max, int minutes) {
    return 'Бір жүріс — жолдағы $questions сұрақ. Қорда ең көбі $max жүріс болады. Алғашқы жүріс жұмсалғаннан кейін $minutes минуттан соң барлық жүріс қалпына келеді.';
  }

  @override
  String gameRunsNextIn(String time) {
    return '$time кейін келесі жүріс';
  }

  @override
  String get gameRunsFull => 'Қор толы - сіз бара аласыз';

  @override
  String get gameRunsPremium => 'Премиуммен жүрістер шектеусіз';

  @override
  String get gameRunsGetPremium => 'Премиум арқылы шектеусіз';

  @override
  String gameLobbyRunLength(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сұрақ',
      one: '$count сұрақ',
    );
    return '$_temp0';
  }

  @override
  String gameLobbyProgress(int n, int total) {
    return '$n / $total өтті';
  }

  @override
  String get gameLobbyNewCar => 'ЖАҢА';

  @override
  String get gameRunsReady => 'Дайын';

  @override
  String get gameRunsUntil => 'келесі жүріске дейін';

  @override
  String get gameUturn => 'Кері бұрылу';

  @override
  String get purchaseVerificationPending =>
      'Төлем өтті, бірақ қолжетімділік әлі расталмады. Қайта төлемеңіз: интернет қосулы кезде «Қалпына келтіру» түймесін басыңыз.';

  @override
  String get notifAdminChannelName => 'Қолданба хабарламалары';

  @override
  String get noticeImageBanner => 'Ақпараттық баннер';

  @override
  String get noticeAcknowledge => 'Түсінікті';

  @override
  String get noticeOpen => 'Ашу';

  @override
  String get pushMessagesSetting => 'Қолданба жаңалықтары';

  @override
  String get pushMessagesHint =>
      'Жаңартулар мен маңызды оқиғалар туралы хабарландыруларды жіберіңіз';

  @override
  String get gameKeyboardHint =>
      '↑ / W - газ ↓ / S / кеңістік - тежегіш ← → / A D - бұрылыстар';

  @override
  String get webQuarter => '3 ай';

  @override
  String get webPaymentSoon => 'Төлем жақында келеді';

  @override
  String get webPaymentInfo =>
      'Автоматты жаңартусыз 3 айға қол жеткізу. Сайттағы төлем әлі қосылмаған.';

  @override
  String get webWeek => '1 апта';

  @override
  String get webPayButton => 'СБП арқылы төлеу';

  @override
  String get webPayInfo =>
      'Автоматты жаңартусыз бір реттік төлем. Премиум телефондағы қолданбада да ашылады - оған сол есептік жазбамен кіріңіз.';

  @override
  String get sbpPayInfoApp =>
      'Автоматты жаңартусыз бір реттік төлем. Премиум төлемнен кейін бірден іске қосылады және осы есептік жазба арқылы барлық құрылғыларда жұмыс істейді.';

  @override
  String get webPayTariffs => 'Тарифтер';

  @override
  String get webPayEmailTitle => 'СБП арқылы төлеу';

  @override
  String get webPayEmailBody =>
      'Біз жақын күндері СБП арқылы төлемді қосамыз. Электрондық поштаңызды қалдырыңыз, ол жұмыс істеп тұрған кезде сізге жазамыз. Оған чек келеді.';

  @override
  String get webPayEmailHint => 'Электрондық пошта';

  @override
  String get webPayEmailInvalid =>
      'Электрондық пошта мекенжайыңызды тексеріңіз';

  @override
  String get webPayNotify => 'Маған хабарлаңыз';

  @override
  String get webPayFailed =>
      'Төлемді ашу мүмкін болмады. Интернетті тексеріп, қайталап көріңіз.';

  @override
  String get webPayNoConnection => 'Байланыс жоқ, басқа желіге қосылып көріңіз';

  @override
  String get webPayCheckUnreachable =>
      'Байланыс жоқ — төлемді тексеру мүмкін болмады. Төлеген болсаңыз, Премиум өзі қосылады';

  @override
  String get webPayNeedsAccount =>
      'Төлеу үшін Google, Yandex немесе Apple арқылы кіріңіз: сынақ логин төлемді қабылдамайды.';

  @override
  String get webPayLiveBody =>
      'Чек алу үшін электрондық поштаңызды көрсетіңіз. Содан кейін СБП арқылы QR-кодпен немесе банк қолданбасында төлем жасау беті ашылады. Премиум төлемнен кейін бірден қосылады.';

  @override
  String get webPayProceed => 'Төлемді жалғастырыңыз';

  @override
  String get webPaySuccess => 'Төлем аяқталды - Премиум кіреді. Рақмет сізге!';

  @override
  String get webPayPending =>
      'Төлем өңделуде. Премиум бірнеше минутта өзі қосылады — қайта төлеудің қажеті жоқ.';

  @override
  String get webPayCanceled => 'Төлем аяқталмады. Ақша алынған жоқ.';

  @override
  String webPaySaved(String email) {
    return 'Рахмет! Төлем жасау мүмкіндігі іске қосылғанда, $email мекенжайына хабарлаймыз';
  }

  @override
  String premiumOneTimeInfo(String date) {
    return 'Қол жеткізу $date дейін жарамды және автоматты түрде жаңартылмайды.';
  }

  @override
  String get appUpdateTitle => 'Жаңарту шығарылды';

  @override
  String get appUpdateBody =>
      'Жаңа нұсқада жақсартулар мен түзетулер бар. Оларды пайдалану үшін қолданбаны жаңартыңыз.';

  @override
  String appUpdateVersion(String version) {
    return '$version нұсқасы';
  }

  @override
  String get appUpdateAction => 'Жаңарту';

  @override
  String get appUpdateLater => 'Кейінірек';

  @override
  String get appUpdateReadyTitle => 'Жаңарту дайын';

  @override
  String get appUpdateReadyBody =>
      'Жаңа нұсқа әлдеқашан жүктеп алынған. Оны орнату үшін қолданбаны қайта іске қосыңыз.';

  @override
  String get appUpdateRestart => 'Қайта іске қосыңыз';

  @override
  String get appUpdateOpenFailed =>
      'Жаңартуды ашу мүмкін болмады. Тағы жасауды сәл кейінірек көріңізді өтінеміз.';

  @override
  String get gameUnavailable => 'Ойын бұл құрылғыда әлі қолжетімсіз';

  @override
  String get profile => 'Профиль';

  @override
  String get signInCardTitle => 'Есептік жазбаға кіріңіз';

  @override
  String get signInCardSubtitle => 'Прогресс пен премиумды сақтаңыз';

  @override
  String get achievementAwardTitle => 'Жаңа жетістік';

  @override
  String achievementAwardPosition(int position, int total) {
    return '$total ішінен $position';
  }

  @override
  String get achievements => 'Жетістіктер';

  @override
  String achievementsEarnedCount(int count, int total) {
    return '$count / $total';
  }

  @override
  String achievementLevelFormat(int level, int total) {
    return 'Дең. $level / $total';
  }

  @override
  String achievementSemanticsLabel(String title, int level, int total) {
    return '$title, $level деңгейі, барлығы $total';
  }

  @override
  String achievementProgressFormat(int current, int target) {
    return '$current / $target';
  }

  @override
  String get achievementTitleStreak => 'Үзіліссіз';

  @override
  String get achievementTitleCoverage => 'Эрудит';

  @override
  String get achievementTitleTickets => 'Билет арқылы билет';

  @override
  String get achievementTitleAttempts => 'Шаршамайтын';

  @override
  String get achievementTitleExams => 'Емтихан алушы';

  @override
  String get achievementTitleFlawless => 'Бір қатесіз';

  @override
  String get achievementTitleMistakes => 'Қателермен жұмыс';

  @override
  String get achievementTitleGame => 'Жарысшы';

  @override
  String get achievementDescStreak =>
      'Әрекеттермен қатар күндердің ең жақсы сызығы';

  @override
  String get achievementDescCoverage => 'Базадағы әртүрлі сұрақтарды шешті';

  @override
  String get achievementDescTickets => '«Өтті» деп шешілген билеттер';

  @override
  String get achievementDescAttempts =>
      'Көшірмелерді қоса алғанда, жалпы жауаптар';

  @override
  String get achievementDescExams => 'Сынақ емтихандары өтті';

  @override
  String get achievementDescFlawless => 'Емтихандар қатесіз өтті';

  @override
  String get achievementDescMistakes =>
      'Мен қателескен, содан кейін дұрыс жауап берген сұрақтар';

  @override
  String get achievementDescGame =>
      '«Жанды қалада» бір жүрісте 100, 200, 300 және 450 ұпай жинаңыз.';

  @override
  String get achievementTitleRank => 'Рейтинг жеңімпазы';

  @override
  String get achievementDescRank =>
      'Ойынның апталық рейтингіндегі ең жақсы орын';

  @override
  String achievementRankTop(int count) {
    return 'Топ-$count';
  }

  @override
  String get achievementRankFirst => '1 орын';

  @override
  String get achievementMetalBronze => 'Қола';

  @override
  String get achievementMetalSilver => 'Күміс';

  @override
  String get achievementMetalGold => 'Алтын';

  @override
  String get achievementMetalPlatinum => 'Платина';

  @override
  String get paywallPriceUnavailable => 'Баға жүктелмеді';

  @override
  String get paywallLoadingPrice => 'Баға жүктелуде…';

  @override
  String get paywallReloadPrice => 'Бағаны жаңарту';

  @override
  String get paywallLava => 'Lava.top арқылы төлеу';

  @override
  String get paywallLink => 'Сілтемені ашу';

  @override
  String get paywallPlatega => 'Platega арқылы төлеу';

  @override
  String get paywallSubscribe => 'Жазылу';

  @override
  String get paywallStoreGoogle => 'Google Play';

  @override
  String get paywallPayMethod => 'Төлем әдісі';

  @override
  String get paywallMethodSbp => 'СБП';

  @override
  String get paywallStoreApple => 'Apple ID параметрлері';

  @override
  String get paywallTitle => 'Шектеусіз\nдайындалыңыз';

  @override
  String get paywallFreeNote =>
      'Билеттер, емтихан және жол жүру ережелері тегін қалады';

  @override
  String get paywallFeatureFeed => 'Шексіз сұрақтар арнасы';

  @override
  String get paywallFeatureAi =>
      'ЖИ түсіндірмелері: тәулігіне 200 сұраққа дейін';

  @override
  String get paywallFeatureVoice => 'Орыс тіліндегі студиялық дыбыстау';

  @override
  String get paywallFeatureGame => 'Ойындағы шексіз жүрістер';

  @override
  String get paywallPlanQuarter => '3 ай';

  @override
  String get paywallPlanWeek => '1 апта';

  @override
  String get paywallEveryQuarter => 'әр 3 ай сайын';

  @override
  String get paywallEveryWeek => 'апта сайын';

  @override
  String get paywallBadgeBest => 'Пайдалы';

  @override
  String paywallRenewal(String store) {
    return 'Автоматты түрде жаңартылады. $store ішінде кез келген уақытта бас тарта аласыз.';
  }

  @override
  String get paywallTerms => 'Шарттар';

  @override
  String get paywallPrivacy => 'Құпиялық';

  @override
  String get paywallRestore => 'Қалпына келтіру';

  @override
  String get gameSourceImage => 'Түпнұсқа сұрақ суреті';

  @override
  String get gameSourceImageUnavailable => 'Бұл сұрақта сурет жоқ';

  @override
  String get navGames => 'Ойындар';

  @override
  String get gameTrafficControllerTitle => 'Реттеуші';

  @override
  String get gameBestScoreLabel => 'Рекорд';

  @override
  String get gameComboLabel => 'Макс. комбо';

  @override
  String get gameSolvedLabel => 'Шешілді';

  @override
  String get gameCombo => 'Комбо';

  @override
  String get gameLives => 'Өмір';

  @override
  String get gameActionStraight => 'Тіке';

  @override
  String get gameActionRight => 'Оңға';

  @override
  String get gameActionLeft => 'Солға';

  @override
  String get gameActionUTurn => 'Кері бұрылу';

  @override
  String get gameActionStand => 'Тоқтау';

  @override
  String get gameVehicleCar => 'Автокөлік';

  @override
  String get gameVehicleTram => 'Трамвай';

  @override
  String get gameCameraOverview => 'Қарау';

  @override
  String get gameCameraDriver => 'Көлік жүргізу';

  @override
  String get gameOverTitle => 'Ойын аяқталды';

  @override
  String get gameOverNewRecord => 'Жаңа рекорд!';

  @override
  String get gamePlayAgain => 'Қайта ойнаңыз';

  @override
  String get gameWrong => 'Бұзушылық!';

  @override
  String get gameWhistleNote =>
      'Инспектордың ысқырығы: реттеушінің сигналы бұл бағытта жүруге тыйым салады.';

  @override
  String get gameSignSwiperTitle => 'Белгі-свайпер';

  @override
  String get gameSwipedLabel => 'Сырғытулар';

  @override
  String get gameSignSwiperNext => 'Келесі белгі';

  @override
  String get gameSignSwiperCategoryAll => 'Барлық санаттар';

  @override
  String get gameMistakesReview => 'Қателерді талдау';

  @override
  String get gameNoMistakes => 'Керемет жұмыс! Бір қате емес.';

  @override
  String get gameAccuracyLabel => 'Дәлдік';

  @override
  String gameQuestionCategory(String category) {
    return 'Бұл белгі \"$category\" ретінде жіктеледі ме?';
  }

  @override
  String gameQuestionName(String name) {
    return 'Бұл белгі \"$name\" деп аталады ма?';
  }

  @override
  String gameQuestionFolkName(String name) {
    return 'Бұл белгі халық арасында «$name» деп аталады ма?';
  }

  @override
  String get gameQuestionPriorityAdvantage =>
      'Бұл белгіде сіздің жол құқығыңыз бар ма?';

  @override
  String get gameQuestionProhibitsEntry =>
      'Бұл белгінің астында кіруге рұқсат етілген бе?';

  @override
  String get gameQuestionProhibitsOvertaking =>
      'Барлық көліктерді басып озуға рұқсат етілген бе?';

  @override
  String get gameQuestionProhibitsParking =>
      'Бұл белгінің астында тұрақ қоюға болады ма?';

  @override
  String get gameQuestionProhibitsStopping =>
      'Бұл белгінің астында тоқтауға рұқсат етілген бе?';

  @override
  String gameComboStreak(int count) {
    return '$count қатарынан!';
  }

  @override
  String get gameSoonBadge => 'Жақында';

  @override
  String get gameRoundaboutTitle => 'Айналмалы қозғалыс 3D';

  @override
  String get gameCrossroadsPriorityTitle => 'Қиылысты реттеңіз';

  @override
  String get gameCrossroadsPromptWhoGoesFirst => 'Кім бірінші өтеді?';

  @override
  String gameCrossroadsPromptWhoGoesNext(int step) {
    return 'Келесі ($step-ші) кім өтеді?';
  }

  @override
  String gameCrossroadsStepOf(int current, int total) {
    return '$current / $total қадам';
  }

  @override
  String get gameCrossroadsCollision => 'Жол апаты! Кезекті бұзу';

  @override
  String gameCrossroadsShouldGo(String name) {
    return 'Қазір өтетін: $name';
  }

  @override
  String get gameCrossroadsHowTo =>
      'Көліктерді кезекпен қойыңыз: дәл қазір өтетінін басыңыз.';

  @override
  String get gameCrossroadsTapHint =>
      'Көлікті немесе оның үстіндегі белгіні басыңыз. Сахнаны саусақпен бұруға, екі саусақпен жақындатуға болады.';

  @override
  String get gameCrossroadsResetCamera => 'Камераны қайтару';

  @override
  String get gameCrossroadsNextCrossroad => 'Келесі';

  @override
  String get gameCrossroadsRepeatCrossroad => 'Қайталау';

  @override
  String get gameCrossroadsModeArcade => 'Аркада';

  @override
  String get gameCrossroadsModeTraining => 'Тренинг';

  @override
  String get gameCrossroadsCatAll => 'Барлығы';

  @override
  String get gameCrossroadsCatSigns => 'Басымдық белгілері';

  @override
  String get gameCrossroadsCatTrafficLights => 'Бағдаршамдар';

  @override
  String get gameCrossroadsCatHard => 'Күрделі жағдайлар';

  @override
  String get gameCrossroadsCatRoundabout => 'Айналмалы қозғалыс';

  @override
  String get gameCrossroadsCatRegulator => 'Реттеуші';

  @override
  String get gameCrossroadsCatBicycles => 'Велосипедшілер';

  @override
  String get gameCrossroadsModeBlitz => 'Блиц';

  @override
  String get gameCrossroadsModePractice => 'Жаттығу';

  @override
  String get gameCrossroadsTopics => 'Тақырыптар';

  @override
  String get gameCrossroadsSolved => 'Шешілді';

  @override
  String get gameCrossroadsTryAgain => 'Қайта көру';

  @override
  String get crossroadsHardSituationBadge => '⚡ Күрделі жағдай • 3× ұпай';

  @override
  String get crossroadsHardBonusBadge => '⚡ Күрделі жағдай · ұпай ×3';

  @override
  String get crossroadsTimeBonus10s => '+10 сек';

  @override
  String get crossroadsPedestrian => 'Жаяу жүргінші';

  @override
  String get crossroadsReasonPedestrianViolation =>
      'Жүріс бөлігінен өтіп бара жатқан жаяу жүргіншіге жол бермедіңіз (ЖЖЕ 13.1-тармағы). Бұрылған кезде жүргізуші жаяу жүргіншілерге жол беруге міндетті!';

  @override
  String get crossroadsArticlePedestrian => 'ЖЖЕ 13.1-тармағы';

  @override
  String gameCrossroadsSolvedCount(int count) {
    return 'Шешілген: $count';
  }

  @override
  String get gameCrossroadsExplanationTitle =>
      'Ресей Федерациясының жол қозғалысы ережелеріне сәйкес жағдайды талдау';

  @override
  String get gameCrossroadsCompleteTitle => 'Қиылыс тапсырмасы орындалды!';

  @override
  String get gameGestureRightArm => 'Қол алға';

  @override
  String get gameGestureHandsSides => 'Қолдар екі жаққа созылған';

  @override
  String get gameGestureArmUp => 'Қол жоғары көтерілген';

  @override
  String get gameApproachLeft => 'Сол жағы';

  @override
  String get gameApproachFront => 'Кеуде';

  @override
  String get gameApproachRight => 'Оң жақ';

  @override
  String get gameApproachBack => 'Арқа';

  @override
  String gameSecondsLeft(int seconds) {
    return '$seconds с';
  }

  @override
  String get gameSignsLoadError => 'Белгілер жүктелмеді';

  @override
  String get gameRetry => 'Қайталау';

  @override
  String get gameRestartRound => 'Қайтадан бастаңыз';

  @override
  String get gameSignYes => 'ИӘ';

  @override
  String get gameSignNo => 'ЖОҚ';

  @override
  String get gameSignCan => 'БОЛАДЫ';

  @override
  String get gameSignCannot => 'БОЛМАЙДЫ';

  @override
  String get gameUnderstood => 'Түсінікті';

  @override
  String get gamePddOfficialText =>
      'Ресей Федерациясының жол қозғалысы ережелері:';

  @override
  String get gamePromptWhereCanGo => 'Қайда баруға болады?';

  @override
  String get gameCaptionGesture => 'Қимыл';

  @override
  String get gameCaptionApproach => 'Сізге қарай бұрылған';

  @override
  String get gameAnswerWrong => 'Дұрыс емес';

  @override
  String get achievementTitleTrafficController => 'Сигнал шебері';

  @override
  String get achievementDescTrafficController =>
      '«Реттеуші» ойынында бір раундта 150, 300, 600 және 900 ұпай жинаңыз.';

  @override
  String get achievementTitleSignSwiper => 'Белгілер білгірі';

  @override
  String get achievementDescSignSwiper =>
      '«Белгі-свайпер» ойынында бір раундта 100, 200, 300 және 450 ұпай жинаңыз.';

  @override
  String get achievementTitleQuiz => 'Квиз білгірі';

  @override
  String get achievementDescQuiz =>
      '«Квизде» қатарынан 10, 25, 50 және 100 дұрыс жауап беріңіз.';

  @override
  String get achievementTitleViolator => 'Инспектор';

  @override
  String get achievementDescViolator =>
      '«Ереже бұзушы» ойынында 25, 100, 250 және 500 бұзушыны ұстаңыз.';

  @override
  String get achievementTitleParking => 'Тұрақ шебері';

  @override
  String get achievementDescParking =>
      '«Тұрақ» ойынында 5, 20, 50 және 100 рет көлік қойыңыз.';

  @override
  String get achievementTitleCrossroads => 'Қиылыс шебері';

  @override
  String get achievementDescCrossroads =>
      '«Қиылысты реттеңіз» ойынында 10, 30, 75 және 150 қиылысты реттеңіз.';

  @override
  String get achievementTitleMarathon => 'Марафоншы';

  @override
  String get achievementDescMarathon =>
      'Бір марафонда 50, 150, 400 және 800 сұраққа жауап беріңіз.';

  @override
  String get achievementTitlePerfect => 'ЖҚЕ үздігі';

  @override
  String get achievementDescPerfect =>
      'Бірде-бір қатесіз шешілген билеттер. Соңғы деңгей — барлық билеттер.';

  @override
  String get achievementTitleExamReady => 'Емтиханға дайын';

  @override
  String get achievementDescExamReady =>
      'Қатарынан 3, 5, 10 және 20 сынақ емтиханын құламай тапсырыңыз.';

  @override
  String get achievementTitleSignsExpert => 'Тірі анықтамалық';

  @override
  String get achievementDescSignsExpert =>
      'Анықтамалықта 20, 60, 150 және 300 түрлі белгіні ашыңыз.';

  @override
  String get achievementTitleEarlyBird => 'Ерте тұрған';

  @override
  String get achievementDescEarlyBird =>
      'Таңғы 5-тен 9-ға дейін оқыған күндер.';

  @override
  String get achievementTitleNightDriver => 'Түнгі жүргізуші';

  @override
  String get achievementDescNightDriver =>
      '22:00-ден 4:00-ге дейін оқыған күндер.';

  @override
  String get achievementTitleComeback => 'Қайта оралу';

  @override
  String get achievementDescComeback =>
      'Бір апта не одан ұзақ үзілістен кейін оқуға қайта оралыңыз.';

  @override
  String get gameTrafficSignalQuestion => 'Сигнал нені рұқсат етеді?';

  @override
  String get gameTrafficHintButton => 'Кеңес';

  @override
  String get gameTrafficHintTitle => 'Қалай есте сақтау керек';

  @override
  String get gameTrafficHintPaused => 'Уақыт үзілісте';

  @override
  String get gameTrafficHintScope =>
      'Өз жолағыңызды, жол белгілері мен таңбаларын ескеріңіз.';

  @override
  String get gameTrafficHintArmUp =>
      'Таяқ жоғары қаратылған - ол барлығына тұруды айтады.';

  @override
  String get gameTrafficHintForwardFront =>
      'Егер таяқ аузыңызға қараса, оңға бұрылыңыз.';

  @override
  String get gameTrafficHintForwardRight =>
      'Таяқша оңға бағытталса — жүруге болмайды.';

  @override
  String get gameTrafficHintForwardLeft =>
      'Таяқша солға бағытталса — жүруге болады.';

  @override
  String get gameTrafficHintBack => 'Артқы жағы қабырға.';

  @override
  String get gameTrafficHintWall => 'Кеуде мен арқа жүргізуші үшін қабырға.';

  @override
  String get gameTrafficHintSide =>
      'Жол диспетчері бүйірде тұрды - жол түзу және оңға ашық болды.';

  @override
  String get gameTrafficHintTramLeft =>
      'Трамвай қолдан қолға - тек солға қарай жүреді.';

  @override
  String get gameTrafficHintTramStraight =>
      'Трамвай қолынан қолға өтеді - тек түзу.';

  @override
  String get gameTrafficHintForbidden => 'Сигнал қозғалысқа тыйым салады.';

  @override
  String gameTrafficHintAllowed(String directions) {
    return 'Сигнал мүмкіндік береді: $directions.';
  }

  @override
  String get gameSignScenario1_1_0Prompt =>
      'Шлагбаумы бар өткел туралы ескерту белгісі?';

  @override
  String get gameSignScenario1_1_0Explanation =>
      'Иә. Алда шлагбаумы бар темір жол өткелі.';

  @override
  String get gameSignScenario1_1_1Prompt =>
      'Өтпей тұрып 80 м басып озуға болады ма?';

  @override
  String get gameSignScenario1_1_1Explanation =>
      'Жоқ. Өткелде және оған 100 м қалғанда басып озуға тыйым салынады (11.4 тармақ).';

  @override
  String get gameSignScenario1_1_2Prompt =>
      'Мен көлігімді өткелден 30 метр қалдыра аламын ба?';

  @override
  String get gameSignScenario1_1_2Explanation =>
      'Жоқ. Өткелден 50 м жақын жерде тұрақ қоюға тыйым салынады (12.5 тармақ).';

  @override
  String get gameSignScenario1_2_0Prompt => 'Алда бөгетсіз өткел бар ма?';

  @override
  String get gameSignScenario1_2_0Explanation =>
      'Иә. Белгі тосқауылсыз өту туралы ескертеді.';

  @override
  String get gameSignScenario1_2_1Prompt => 'Мен өткелде бұрыла аламын ба?';

  @override
  String get gameSignScenario1_2_1Explanation =>
      'Жоқ. Өткелде бұрылуға және кері бұруға тыйым салынады (8.11–8.12-тармақтар).';

  @override
  String get gameSignScenario1_3_1_0Prompt =>
      'Өткелде бір ғана темір жол бар ма?';

  @override
  String get gameSignScenario1_3_1_0Explanation =>
      'Иә. Бұл белгі бір жолды, тосқауылсыз өтуді білдіреді.';

  @override
  String get gameSignScenario1_3_1_1Prompt =>
      'Бұл белгі өткелден 150–300 м бұрын қойылған ба?';

  @override
  String get gameSignScenario1_3_1_1Explanation =>
      'Жоқ. 1.3.1 белгісі өткелдің алдында тікелей қойылады.';

  @override
  String get gameSignScenario1_5_0Prompt =>
      'Трамвай деподан емес, қиылыстан тыс жолды кесіп өтеді. Мен жол беруім керек пе?';

  @override
  String get gameSignScenario1_5_0Explanation =>
      'Иә. Қиылыстан тыс жерде трамвай деподан шығуды қоспағанда, басымдыққа ие (18.1 тармақ).';

  @override
  String get gameSignScenario1_5_1Prompt =>
      'Трамвай деподан шығады. Ол көліктерге жол беруі керек пе?';

  @override
  String get gameSignScenario1_5_1Explanation =>
      'Иә. Деподан шыққан кезде трамвай басқа көліктерге жол береді (18.1-тармақ).';

  @override
  String get gameSignScenario1_6_0Prompt =>
      'Бағдаршамсыз, тең құқықты қиылыста оң жақтағы көлікке жол беру керек пе?';

  @override
  String get gameSignScenario1_6_0Explanation =>
      'Иә. Маңыздылығы бірдей бақыланбайтын қиылыста оң жақтағы көліктерге жол беріңіз (13.11-тармақ).';

  @override
  String get gameSignScenario1_6_1Prompt =>
      'Бағдаршамсыз тең құқықты қиылыста басып озуға бола ма?';

  @override
  String get gameSignScenario1_6_1Explanation =>
      'Жоқ. Бақыланбайтын қиылыста басып озуға тек негізгі жолда жүргенде ғана рұқсат етіледі (11.4-тармақ).';

  @override
  String get gameSignScenario1_7_0Prompt => 'Алда айналма жол бар ма?';

  @override
  String get gameSignScenario1_7_0Explanation =>
      'Иә. Айналмалы жолға жақындағанда белгі ескертеді.';

  @override
  String get gameSignScenario1_7_1Prompt =>
      'Айналмалы жол дәл осы белгіден басталады ма?';

  @override
  String get gameSignScenario1_7_1Explanation =>
      'Жоқ. Бұл ескерту. Шеңбердегі қозғалыс бағыты 4.3 белгісімен белгіленеді.';

  @override
  String get gameSignScenario1_11_1_0Prompt =>
      'Жол тек 70 м жерде көрінсе, бұрылуға бола ма?';

  @override
  String get gameSignScenario1_11_1_0Explanation =>
      'Жоқ. Бұрылу үшін көріну әр бағытта кемінде 100 м болуы керек (8.11-тармақ).';

  @override
  String get gameSignScenario1_11_1_1Prompt =>
      'Қауіпті бұрылыс жасамас бұрын қауіпсіз жылдамдықты таңдау керек пе?';

  @override
  String get gameSignScenario1_11_1_1Explanation =>
      'Иә. Жылдамдық жолдың бұрылысы мен көріну мүмкіндігін ескере отырып таңдалады (10.1-тармақ).';

  @override
  String get gameSignScenario1_23_0Prompt =>
      'Балалар бұл жерде кенеттен жолға шығып кетуі мүмкін бе?';

  @override
  String get gameSignScenario1_23_0Explanation =>
      'Иә. Белгі жолда балалар пайда болуы мүмкін аймақ туралы ескертеді.';

  @override
  String get gameSignScenario1_23_1Prompt =>
      'Бұл белгі балаларға кез келген жерден жолды кесіп өтуге рұқсат ете ме?';

  @override
  String get gameSignScenario1_23_1Explanation =>
      'Жоқ. Белгі жүргізушілерге ескертеді, бірақ жолды кесіп өту ережелерін өзгертпейді.';

  @override
  String get gameSignScenario1_25_0Prompt =>
      'Сары фонда уақытша белгі, егер олар қайшы келсе, тұрақты белгіден маңыздырақ па?';

  @override
  String get gameSignScenario1_25_0Explanation =>
      'Иә. Уақытша және тұрақты белгілердің арасында қайшылық болса, уақытша талап орындалады.';

  @override
  String get gameSignScenario1_25_1Prompt =>
      'Жол жұмысы белгісіне тоқтау керек пе?';

  @override
  String get gameSignScenario1_25_1Explanation =>
      'Жоқ. Белгінің өзі тоқтауды қажет етпейді. Жол жұмыстарын ескеріп, қауіпсіз жылдамдықты таңдау керек.';

  @override
  String get gameSignScenario2_1_0Prompt =>
      'Бағдаршамсыз сізде екінші реттегі көліктің үстінен өту құқығыңыз бар ма?';

  @override
  String get gameSignScenario2_1_0Explanation =>
      'Иә. Бақыланбайтын қиылыста негізгі жол екінші жолға артықшылық береді (13.9-тармақ).';

  @override
  String get gameSignScenario2_1_1Prompt =>
      'Егер сіз үлкен жолда жүрсеңіз, қызыл жарықпен жүруге бола ма?';

  @override
  String get gameSignScenario2_1_1Explanation =>
      'Жоқ. Сигналды қиылыста сіз бағдаршам бойынша жүруіңіз керек (6.15-тармақ).';

  @override
  String get gameSignScenario2_1_2Prompt =>
      'Көлігімді елді мекеннен тыс басты жолға қоя аламын ба?';

  @override
  String get gameSignScenario2_1_2Explanation =>
      'Жоқ. Мұндай жолдарда елді мекеннен тыс жолдың бөлігінде көлікті қоюға тыйым салынады (12.5-тармақ).';

  @override
  String get gameSignScenario2_2_0Prompt =>
      'Белгі негізгі жолдың соңын белгілей ме?';

  @override
  String get gameSignScenario2_2_0Explanation =>
      'Иә. «Басты жол» белгісінің артықшылығы аяқталады.';

  @override
  String get gameSignScenario2_2_1Prompt =>
      'Бұл белгінің өзі сізді тоқтатуды талап ете ме?';

  @override
  String get gameSignScenario2_2_1Explanation =>
      'Жоқ. Бұл негізгі жол мәртебесін жояды. Жол жүру тәртібі басқа белгілермен және ережелермен белгіленеді.';

  @override
  String get gameSignScenario2_3_1_0Prompt =>
      'Бағдаршамсыз сіз өтіп бара жатқан жолдан көлік сізге жол беруі керек пе?';

  @override
  String get gameSignScenario2_3_1_0Explanation =>
      'Иә. Белгі негізгі жолдың қосалқы жолмен қиылысын көрсетеді (13.9-тармақ).';

  @override
  String get gameSignScenario2_3_1_1Prompt =>
      'Бағдаршам жоқ болса, қосалқы жолдан оң жақтағы көлікке жол беру керек пе?';

  @override
  String get gameSignScenario2_3_1_1Explanation =>
      'Жоқ. Сізде артықшылық бар: сіз негізгі жолдасыз. Мұнда «оң жақтан араласу» ережесі қолданылмайды.';

  @override
  String get gameSignScenario2_4_0Prompt =>
      'Бағдаршамсыз өтіп бара жатқан жолда көліктерге жол беру керек пе?';

  @override
  String get gameSignScenario2_4_0Explanation =>
      'Иә. Бұл белгі сізден өтіп бара жатқан жолда көліктерге жол беруді талап етеді. 8.13 белгісінде - негізгі жолда автомобильдер.';

  @override
  String get gameSignScenario2_4_1Prompt =>
      'Жол ашық. Сізге әлі де осы белгіде тоқтау керек пе?';

  @override
  String get gameSignScenario2_4_1Explanation =>
      'Жоқ. Ешкімге кедергі жасамасаңыз, міндетті аялдама болмайды.';

  @override
  String get gameSignScenario2_4_2Prompt =>
      'Екеуі де қосалқы жолақта: сіз түзусіз, қарсы қозғалыс сол жақта. Ол берілу керек пе?';

  @override
  String get gameSignScenario2_4_2Explanation =>
      'Иә. Бірдей басымдылықпен қарсы келе жатқан көлік солға бұрылып, тура келе жатқанға жол береді (13.12-тармақ).';

  @override
  String get gameSignScenario2_5_0Prompt =>
      'Жол ашық болса да, ТОҚТАУ алдында тоқтау керек пе?';

  @override
  String get gameSignScenario2_5_0Explanation =>
      'Иә. Аялдама сызығының алдына, ал егер жоқ болса, сіз өтіп бара жатқан жолдың шетіне тоқтаңыз. Тоқтау сызығы жоқ өткелде – белгінің алдында.';

  @override
  String get gameSignScenario2_5_1Prompt =>
      'Барлығы анық көрініп тұрса, ТОҚТАТУ-ды тоқтатпай жүргізуге бола ма?';

  @override
  String get gameSignScenario2_5_1Explanation =>
      'Жоқ. Белгі жол ашық болса да толық тоқтауды талап етеді.';

  @override
  String get gameSignScenario2_6_0Prompt =>
      'Кіру қарсы келе жатқан көліктерге кедергі жасайды. Мен жол беруім керек пе?';

  @override
  String get gameSignScenario2_6_0Explanation =>
      'Иә. Қарсы көлік қозғалысына кедергі келтіретін болса, тар аумаққа кіруге болмайды.';

  @override
  String get gameSignScenario2_6_1Prompt =>
      'Бұл белгі сізге кездескен адамдардан артықшылық береді ме?';

  @override
  String get gameSignScenario2_6_1Explanation =>
      'Жоқ. Қарсы келе жатқан көліктің жүру құқығы бар.';

  @override
  String get gameSignScenario2_7_0Prompt =>
      'Тар аймақта артықшылығыңыз бар ма?';

  @override
  String get gameSignScenario2_7_0Explanation =>
      'Иә. Бұл белгі сізге қарсы келе жатқан көліктерден артықшылық береді.';

  @override
  String get gameSignScenario2_7_1Prompt =>
      'Бұл белгі қарсы келе жатқан көлікке жол құқығын бере ме?';

  @override
  String get gameSignScenario2_7_1Explanation =>
      'Жоқ. Сіздің бағытта қозғалатын көлік басымдыққа ие.';

  @override
  String get gameSignScenario3_1_0Prompt =>
      'Бұл белгі тұрақты таксилерге кіруге тыйым сала ма?';

  @override
  String get gameSignScenario3_1_0Explanation =>
      'Иә. Такси мен көлікті ортақ пайдалану тыйымға сәйкес келуі керек. Ерекшелік - маршруттық тасымалдау.';

  @override
  String get gameSignScenario3_1_1Prompt =>
      'Сіз белгінің артында тұрып жатқандықтан ғана кіре аласыз ба?';

  @override
  String get gameSignScenario3_1_1Explanation =>
      'Жоқ. Тұрғындар үшін ерекшелік жоқ. Бұл белгіні «Жол қозғалысына тыйым салынады» белгісімен шатастырмаңыз.';

  @override
  String get gameSignScenario3_1_2Prompt =>
      'Маршруттық автобус өз бағытына кіре ала ма?';

  @override
  String get gameSignScenario3_1_2Explanation =>
      'Иә. Бұл белгіге тыйым салу маршруттық көліктерге қолданылмайды.';

  @override
  String get gameSignScenario3_2_0Prompt =>
      'Сіз осы белгі аймағындағы үйіңізге бара аласыз ба?';

  @override
  String get gameSignScenario3_2_0Explanation =>
      'Иә. Тұрғындарға үйге кіруге рұқсат етілген. Оған ең жақын қиылысқа кіріп, шығу керек.';

  @override
  String get gameSignScenario3_2_1Prompt =>
      'Бұл аймақ арқылы қарапайым көлікпен жүруге бола ма?';

  @override
  String get gameSignScenario3_2_1Explanation =>
      'Жоқ. Белгі қозғалысқа тыйым салады. Тұрғындар мен қызметтік көліктердің өтуі межелі жерге жету үшін ерекше жағдайлар болып табылады.';

  @override
  String get gameSignScenario3_2_2Prompt =>
      'Белгі I топтағы мүгедек және «Мүгедек» белгісі бар жүргізушінің жүруіне тыйым сала ма?';

  @override
  String get gameSignScenario3_2_2Explanation =>
      'Жоқ. Бұл белгі I–II топтағы мүгедектердің немесе оларды тасымалдайтындардың және «Мүгедек» белгісі бар мүгедек балалардың көліктеріне қолданылмайды.';

  @override
  String get gameSignScenario3_4_0Prompt =>
      'Бұл белгі жеңіл көліктерге тыйым сала ма?';

  @override
  String get gameSignScenario3_4_0Explanation =>
      'Жоқ. Ол жүк көліктерінің, тракторлардың және өздігінен жүретін көліктердің қозғалысын шектейді.';

  @override
  String get gameSignScenario3_4_1Prompt =>
      'Бұл белгінің астынан рұқсат етілген салмағы 5 тонна қарапайым жүк көлігі өте ала ма?';

  @override
  String get gameSignScenario3_4_1Explanation =>
      'Иә. Көрсетілген белгі 8 тонна шекті көрсетеді. Рұқсат етілген максималды салмағы 5 тоннадан аспайды.';

  @override
  String get gameSignScenario3_18_1_0Prompt =>
      'Бұл белгі солға бұруға тыйым сала ма?';

  @override
  String get gameSignScenario3_18_1_0Explanation =>
      'Жоқ. Ол тек жолдардың ең жақын қиылысында оңға бұрылуға тыйым салады.';

  @override
  String get gameSignScenario3_18_1_1Prompt =>
      'Ең жақын қиылыстан оңға бұрылуға бола ма?';

  @override
  String get gameSignScenario3_18_1_1Explanation =>
      'Жоқ. Жақын қиылыстан оңға бұрылуға тыйым салынады.';

  @override
  String get gameSignScenario3_18_2_0Prompt =>
      'Бұл белгі кері бұрылуға тыйым сала ма?';

  @override
  String get gameSignScenario3_18_2_0Explanation =>
      'Жоқ. Ол солға бұруға тыйым салады, бірақ кері бұрылуға тыйым салмайды.';

  @override
  String get gameSignScenario3_18_2_1Prompt =>
      'Ең жақын қиылыстан солға бұрыла аламын ба?';

  @override
  String get gameSignScenario3_18_2_1Explanation =>
      'Жоқ. Жақын қиылыста солға бұрылуға тыйым салынады.';

  @override
  String get gameSignScenario3_19_0Prompt =>
      'Бұл белгі солға бұруға тыйым сала ма?';

  @override
  String get gameSignScenario3_19_0Explanation =>
      'Жоқ. Ол тек бұрылуға тыйым салады.';

  @override
  String get gameSignScenario3_19_1Prompt =>
      'Бұл белгі белсенді жерде бұрыла аламын ба?';

  @override
  String get gameSignScenario3_19_1Explanation =>
      'Жоқ. Бұрылысқа тыйым салынады.';

  @override
  String get gameSignScenario3_20_0Prompt =>
      'Бұл белгі тиісті белгісі бар баяу жүретін көлікті басып озуға мүмкіндік бере ме?';

  @override
  String get gameSignScenario3_20_0Explanation =>
      'Иә. Төмен жылдамдықтағы көліктер 3.20 белгісінің тыйым салуынан ерекшелік болып табылады. Басқа басып озуға тыйым салулар мен белгілерді де ескеру қажет.';

  @override
  String get gameSignScenario3_20_1Prompt =>
      'Тек 25 км/сағ жылдамдықпен келе жатқан қарапайым көлікті басып озуға бола ма?';

  @override
  String get gameSignScenario3_20_1Explanation =>
      'Жоқ. Төмен жылдамдық жеңіл көлікті баяу жүретін көлікке айналдырмайды.';

  @override
  String get gameSignScenario3_20_2Prompt =>
      'Бұл белгі арбасыз мотоциклді басып озуға мүмкіндік береді ме?';

  @override
  String get gameSignScenario3_20_2Explanation =>
      'Иә. Бүйірлік тіркемесі жоқ екі доңғалақты мотоциклдер бұл белгіге тыйым салудан ерекшелік болып табылады.';

  @override
  String get gameSignScenario3_24_0Prompt =>
      'Белгідегі нөмір максималды жылдамдық шегі ме?';

  @override
  String get gameSignScenario3_24_0Explanation =>
      'Иә. Сіз бұдан жылдам жүре алмайсыз. Көріну нашар болса, қауіпсіз жылдамдық төмен болуы мүмкін.';

  @override
  String get gameSignScenario3_24_1Prompt =>
      'Бұл белгі сізге көрсетілген саннан баяу жүруді талап ете ме?';

  @override
  String get gameSignScenario3_24_1Explanation =>
      'Жоқ. Бұл ең төменгі жылдамдық шегі емес, максималды жылдамдық шегі.';

  @override
  String get gameSignScenario3_27_0Prompt =>
      'Жолаушыны шығару үшін қарапайым көлікті бір минутқа тоқтатуға бола ма?';

  @override
  String get gameSignScenario3_27_0Explanation =>
      'Жоқ. Белгі тоқтауға және тұраққа қоюға тыйым салады. Жолаушыны түсіру де аялдама.';

  @override
  String get gameSignScenario3_27_1Prompt =>
      '«Мүгедек» белгісінің өзі осы жерде тоқтауға мүмкіндік бере ме?';

  @override
  String get gameSignScenario3_27_1Explanation =>
      'Жоқ. Жеңілдіктің өзі «Тоқтауға болмайды» белгісін жоймайды. Ерекшелік 8.18 пластинасында көрсетілуі мүмкін.';

  @override
  String get gameSignScenario3_27_2Prompt =>
      'Осы белгінің астына кәдімгі көлікті қоя аламын ба?';

  @override
  String get gameSignScenario3_27_2Explanation =>
      'Жоқ. Бұл белгі тоқтауға да, тұраққа да тыйым салады.';

  @override
  String get gameSignScenario3_28_0Prompt =>
      'Жолаушыны түсіру үшін тоқтай аламын ба?';

  @override
  String get gameSignScenario3_28_0Explanation =>
      'Иә. Белгі тұраққа тыйым салады, бірақ тоқтатуға мүмкіндік береді. Отырғызу, түсіру немесе тиеу үшін қажетті уақыт 5 минуттан асуы мүмкін.';

  @override
  String get gameSignScenario3_28_1Prompt =>
      'Кәдімгі көлікті 20 минутқа қондырмай немесе тиеусіз қалдыра аламын ба?';

  @override
  String get gameSignScenario3_28_1Explanation =>
      'Жоқ. Бұл тұрақ: отырғызуға, түсіруге немесе тиеуге байланысты емес 5 минуттан астам аялдама (1.2-тармақ).';

  @override
  String get gameSignScenario3_28_2Prompt =>
      'Бұл тыйым жәрдемақы алуға құқығы бар «Мүгедек» белгісі бар көлікке қатысты ма?';

  @override
  String get gameSignScenario3_28_2Explanation =>
      'Жоқ. Егер сізде тегін автотұраққа және «Мүгедек» белгісіне құқығыңыз болса, мұндай мүгедектер мен мүгедек балаларды тасымалдауды қоса алғанда, ерекшелік қарастырылған.';

  @override
  String get gameSignScenario3_29_0Prompt =>
      'Тақ және жұп күндердегі тыйым салу белгілері екі жағында орналасқан. Мен 21:00-ден 24:00-ге дейін тұрақ қоя аламын ба?';

  @override
  String get gameSignScenario3_29_0Explanation =>
      'Иә. Белгілердің бұл тіркесімімен сағат 21:00-ден 24:00-ге дейін ауыстыру уақыты, бұл кезде екі жағынан да тұраққа рұқсат етіледі.';

  @override
  String get gameSignScenario3_29_1Prompt =>
      'Бұл белгі жолаушыны алып кету үшін 3 минут тоқтауға тыйым сала ма?';

  @override
  String get gameSignScenario3_29_1Explanation =>
      'Жоқ. Ол тек тақ нөмірлерге тұрақ қоюға тыйым салады. Тоқтауға рұқсат етіледі.';

  @override
  String get gameSignScenario3_31_0Prompt =>
      'Бұл белгі басып озу мен жылдамдықты шектейді ме?';

  @override
  String get gameSignScenario3_31_0Explanation =>
      'Иә. Ол 3.16, 3.20, 3.22, 3.24 және 3.26–3.30 белгілерінің әрекетін аяқтайды.';

  @override
  String get gameSignScenario3_31_1Prompt =>
      'Бұл белгі бағдаршамдар мен белгілерді жоққа шығарады ма?';

  @override
  String get gameSignScenario3_31_1Explanation =>
      'Жоқ. Бағдаршамдар мен белгілер жұмысын жалғастыруда.';

  @override
  String get gameSignScenario4_1_1_0Prompt =>
      'Белгі сайттың басында орналасқан. Мен аулаға оңға бұрылсам бола ма?';

  @override
  String get gameSignScenario4_1_1_0Explanation =>
      'Иә. Учаскенің басында белгі ең жақын қиылысқа дейін жарамды, бірақ іргелес аумаққа оңға бұрылуға мүмкіндік береді.';

  @override
  String get gameSignScenario4_1_1_1Prompt =>
      'Белгі қиылыстың алдында орналасқан. Солға бұрыла аламын ба?';

  @override
  String get gameSignScenario4_1_1_1Explanation =>
      'Жоқ. Жолдардың ең жақын қиылысында тек түзу қозғалысқа рұқсат етіледі.';

  @override
  String get gameSignScenario4_1_2_0Prompt =>
      'Келесі қиылыста оңға бұрылу керек пе?';

  @override
  String get gameSignScenario4_1_2_0Explanation =>
      'Иә. Кәдімгі көлік үшін белгі тек оңға бұрылуға мүмкіндік береді.';

  @override
  String get gameSignScenario4_1_2_1Prompt =>
      'Ең жақын қиылыста тура жүре аламын ба?';

  @override
  String get gameSignScenario4_1_2_1Explanation =>
      'Жоқ. Белгі тек оңға қарай мүмкіндік береді.';

  @override
  String get gameSignScenario4_1_3_0Prompt =>
      'Бұл белгі кері бұрылуға мүмкіндік береді ме?';

  @override
  String get gameSignScenario4_1_3_0Explanation =>
      'Иә. Солға бұрылуға рұқсат беретін белгі кері бұрылуға да мүмкіндік береді.';

  @override
  String get gameSignScenario4_1_3_1Prompt =>
      'Ең жақын қиылыста тура жүре аламын ба?';

  @override
  String get gameSignScenario4_1_3_1Explanation =>
      'Жоқ. Белгі солға және кері бұрылуға мүмкіндік береді.';

  @override
  String get gameSignScenario4_1_4_0Prompt =>
      'Мен тура немесе оңға жүре аламын ба?';

  @override
  String get gameSignScenario4_1_4_0Explanation =>
      'Иә. Белгі осы екі бағытқа да мүмкіндік береді.';

  @override
  String get gameSignScenario4_1_4_1Prompt =>
      'Ең жақын қиылыста бұрыла аламын ба?';

  @override
  String get gameSignScenario4_1_4_1Explanation =>
      'Жоқ. Тек алға және оңға ғана рұқсат етіледі.';

  @override
  String get gameSignScenario4_1_5_0Prompt =>
      'Мен сол жақ жолақтан бұрыла аламын ба?';

  @override
  String get gameSignScenario4_1_5_0Explanation =>
      'Иә. Рұқсат етілген солға бұрылу сонымен қатар кері бұрылуға мүмкіндік береді.';

  @override
  String get gameSignScenario4_1_5_1Prompt =>
      'Ең жақын қиылыстан оңға бұрылуға бола ма?';

  @override
  String get gameSignScenario4_1_5_1Explanation =>
      'Жоқ. Белгі тура алға, солға және кері бұрылуға мүмкіндік береді.';

  @override
  String get gameSignScenario4_2_1_0Prompt =>
      'Оң жақтағы кедергіні айналып өту керек пе?';

  @override
  String get gameSignScenario4_2_1_0Explanation =>
      'Иә. Айналып өту тек көрсеткімен көрсетілген бағытта ғана рұқсат етіледі.';

  @override
  String get gameSignScenario4_2_1_1Prompt =>
      'Қарсы келе жатқан адамдар болмаса, сол жақтағы кедергіні айналып өтуге бола ма?';

  @override
  String get gameSignScenario4_2_1_1Explanation =>
      'Жоқ. Қарсы қозғалыстың болмауы белгіленген айналма бағытты жоймайды.';

  @override
  String get gameSignScenario4_3_0Prompt =>
      'Жебелердің бағытымен жүру керек пе?';

  @override
  String get gameSignScenario4_3_0Explanation =>
      'Иә. Белгі айналмалы қозғалыстың бағытын көрсетеді.';

  @override
  String get gameSignScenario4_3_1Prompt =>
      'Жебелерге қарсы шеңбер бойымен жүре аласыз ба?';

  @override
  String get gameSignScenario4_3_1Explanation =>
      'Жоқ. Олар тек көрсеткілермен көрсетілген бағытта шеңбер бойымен қозғалады.';

  @override
  String get gameSignScenario4_6_0Prompt =>
      'Бұл белгі ең төменгі жылдамдықты белгілейді ме?';

  @override
  String get gameSignScenario4_6_0Explanation =>
      'Иә. Максималды шектеу мен қауіпсіздікті сақтай отырып, белгіленген немесе одан жоғары жылдамдықпен жүргізуге болады.';

  @override
  String get gameSignScenario4_6_1Prompt =>
      'Бұл белгі максималды жылдамдықты белгілейді ме?';

  @override
  String get gameSignScenario4_6_1Explanation =>
      'Жоқ. Бұл ең төменгі жылдамдық. Максимум 3.24 белгісімен шектеледі.';

  @override
  String get gameSignScenario5_1_0Prompt =>
      'Тіркемесіз жеңіл автокөлік: автомобиль жолындағы жалпы шек 110 км/сағ?';

  @override
  String get gameSignScenario5_1_0Explanation =>
      'Иә. Тіркемесі жоқ жеңіл автокөліктің жалпы шегі 110 км/сағ. Белгілер басқа шекті белгілеуі мүмкін (10.3-тармақ).';

  @override
  String get gameSignScenario5_1_1Prompt =>
      'Сіз автожолда кері бұрыла аласыз ба?';

  @override
  String get gameSignScenario5_1_1Explanation =>
      'Жоқ. Автомагистральда кері қозғалысқа тыйым салынады (16.1-тармақ).';

  @override
  String get gameSignScenario5_1_2Prompt =>
      'Автомобиль жолда мопедпен жүруге болады ма?';

  @override
  String get gameSignScenario5_1_2Explanation =>
      'Жоқ. Автомобиль жолдарында мопедтердің жүруіне тыйым салынады (16.1-тармақ).';

  @override
  String get gameSignScenario5_3_0Prompt =>
      'Бұл жолда кері жүруге тыйым салынады ма?';

  @override
  String get gameSignScenario5_3_0Explanation =>
      'Иә. Автомобильдерге арналған жолда 16-бөлімнің тыйымдары тас жолдағы сияқты қолданылады (16.3-тармақ).';

  @override
  String get gameSignScenario5_3_1Prompt =>
      'Демалу үшін жол жиегіне тоқтай аламын ба?';

  @override
  String get gameSignScenario5_3_1Explanation =>
      'Жоқ. Арнайы жерлерде әдейі тоқтауға рұқсат етіледі. Мәжбүрлеп тоқтату - бұл бөлек жағдай.';

  @override
  String get gameSignScenario5_5_0Prompt =>
      'Қауіпсіз болса және орын рұқсат етсе, бір бағыттағы жолда сақтық көшірме жасауға болады ма?';

  @override
  String get gameSignScenario5_5_0Explanation =>
      'Иә. Белгінің өзі бұған тыйым салмайды. Қиылыстарда, өткелдерде және 8.11–8.12-тармақтарда көрсетілген басқа жерлерде артқа жүруге болмайды.';

  @override
  String get gameSignScenario5_5_1Prompt =>
      'Мен бұрылып, бір жақты қозғалысқа қарсы жүре аламын ба?';

  @override
  String get gameSignScenario5_5_1Explanation =>
      'Жоқ. Бұл белгіленген бағытқа қарсы қозғалыс.';

  @override
  String get gameSignScenario5_5_2Prompt =>
      'Елді мекенде бір жақты жолға жолаушылар көлігін сол жаққа қоюға бола ма?';

  @override
  String get gameSignScenario5_5_2Explanation =>
      'Иә. Жеңіл автомобильдер үшін бұл басқа тыйымдар болмаған жағдайда рұқсат етіледі (12.1-тармақ).';

  @override
  String get gameSignScenario5_14_1_0Prompt =>
      'Бұл жолақты таксилер мен мектеп автобустары пайдалана ала ма?';

  @override
  String get gameSignScenario5_14_1_0Explanation =>
      'Иә. 18.2-тармақ жолаушылар таксилері мен мектеп автобустарына рұқсат береді. Велосипедшілер бұл жолақты тек оң жақта пайдалана алады.';

  @override
  String get gameSignScenario5_14_1_1Prompt =>
      'Қарапайым жеңіл автомобиль жол бойындағы автобус жолағымен жүруі мүмкін бе?';

  @override
  String get gameSignScenario5_14_1_1Explanation =>
      'Жоқ. Қарапайым көліктерге жолақпен жүруге тыйым салынады. Бұрылыс үшін жолақтарды өзгерту, мезгіл-мезгіл белгілермен кіру және түсіру белгілі бір ерекшеліктер болып табылады.';

  @override
  String get gameSignScenario5_15_1_0Prompt =>
      'Сол жақ жолақтағы сол жақ көрсеткі де кері бұрылуға мүмкіндік береді ме?';

  @override
  String get gameSignScenario5_15_1_0Explanation =>
      'Иә. Егер белгі одан солға бұрылуға мүмкіндік берсе, ең сол жақ жолақтан бұрылысқа рұқсат етіледі.';

  @override
  String get gameSignScenario5_19_1_0Prompt =>
      'Бағдаршамсыз жолдан өтіп бара жатқан жаяу жүргіншіге жол беру керек пе?';

  @override
  String get gameSignScenario5_19_1_0Explanation =>
      'Иә. Реттелмейтін өткелде жаяу жүргіншілерге жолды кесіп өтуге немесе жол бөлігіне кіруге жол беру керек (14.1-тармақ).';

  @override
  String get gameSignScenario5_19_1_1Prompt =>
      'Жаяу жүргіншілер өткелінде кері жүре аласыз ба?';

  @override
  String get gameSignScenario5_19_1_1Explanation =>
      'Жоқ. Өткелде кері жүруге де, бұрылуға да тыйым салынады (8.11–8.12 тармақтары).';

  @override
  String get gameSignScenario5_19_1_2Prompt =>
      'Өткелге 3 м қалғанда тоқтай аламын ба?';

  @override
  String get gameSignScenario5_19_1_2Explanation =>
      'Жоқ. Өткелде және оның алдында 5 метрден жақын жерде тоқтауға тыйым салынады (12.4-тармақ).';

  @override
  String get gameSignScenario5_20_0Prompt =>
      'Белгі жылдамдықты төмендетудің басталуын көрсетеді ме?';

  @override
  String get gameSignScenario5_20_0Explanation =>
      'Иә. Ол жасанды кедір-бұдырдың ең жақын шекарасында орнатылады.';

  @override
  String get gameSignScenario5_20_1Prompt =>
      'Жылдамдықты бұзбай тұрып тоқтату керек пе?';

  @override
  String get gameSignScenario5_20_1Explanation =>
      'Жоқ. Белгі тоқтауды қажет етпейді. Өту үшін қауіпсіз жылдамдықты таңдаңыз.';

  @override
  String get gameSignScenario5_21_0Prompt =>
      'Тұрғын аудандарда жаяу жүргіншілерге басымдық беріледі ме?';

  @override
  String get gameSignScenario5_21_0Explanation =>
      'Иә. Жаяу жүргіншілер тротуармен және жолдың бойымен жүре алады, бірақ көліктерге негізсіз кедергі жасамауы керек (17.1-тармақ).';

  @override
  String get gameSignScenario5_21_1Prompt =>
      'Тұрғын үй аумағы арқылы 30 км/сағ жылдамдықпен жүруге бола ма?';

  @override
  String get gameSignScenario5_21_1Explanation =>
      'Жоқ. Тұрғын аудандарда және аулада шек 20 км/сағ (10.2 тармақ).';

  @override
  String get gameSignScenario5_21_2Prompt =>
      'Маршрутты қысқарту үшін тұрғын үй аумағы арқылы жүруге бола ма?';

  @override
  String get gameSignScenario5_21_2Explanation =>
      'Жоқ. Тұрғын үй аумағында көлік қозғалысына тыйым салынады (17.2-тармақ).';

  @override
  String get gameSignScenario5_23_1_0Prompt =>
      'Осы белгіден кейін жалпы жылдамдық шегі 60 км/сағ?';

  @override
  String get gameSignScenario5_23_1_0Explanation =>
      'Иә. Елді мекеннің ережелері осыдан басталады. Егер басқасы белгіленбесе, жалпы шек 60 км/сағ құрайды (10.2-тармақ).';

  @override
  String get gameSignScenario5_23_1_1Prompt =>
      'Осы белгіден кейін басқа белгілерсіз бірден 90 км/сағ жылдамдықпен жүруге бола ма?';

  @override
  String get gameSignScenario5_23_1_1Explanation =>
      'Жоқ. Жалпы елді мекен шегі 60 км/сағ.';

  @override
  String get gameSignScenario5_25_0Prompt =>
      'Бұл белгінің өзі 60 км/сағ шегін енгізе ме?';

  @override
  String get gameSignScenario5_25_0Explanation =>
      'Жоқ. Белгіленген жолда елді мекеннің ережелері қолданылмайды. Жылдамдық жолға, көлікке және басқа белгілерге байланысты.';

  @override
  String get gameSignScenario5_25_1Prompt =>
      'Көгілдір елді мекен белгісі бұрын белгіленген жылдамдық шегінен бас тарта ма?';

  @override
  String get gameSignScenario5_25_1Explanation =>
      'Жоқ. Белгінің өзі басқа белгімен белгіленген жылдамдық шегінен бас тартпайды.';

  @override
  String get gameSignScenario6_2_0Prompt =>
      'Бұл белгідегі жылдамдық ұсыныс па?';

  @override
  String get gameSignScenario6_2_0Explanation =>
      'Иә. Белгі жылдамдықты ұсынады, бірақ міндетті шектеулер мен қауіпсіздік талаптарын жоймайды.';

  @override
  String get gameSignScenario6_2_1Prompt =>
      'Сізге дәл көрсетілген жылдамдықпен жүру керек пе?';

  @override
  String get gameSignScenario6_2_1Explanation =>
      'Жоқ. Бұл қажетті жылдамдық емес, ұсынылған жылдамдық.';

  @override
  String get gameSignScenario6_3_1_0Prompt =>
      'Бұл белгі бұрылатын орынды көрсете ме?';

  @override
  String get gameSignScenario6_3_1_0Explanation =>
      'Иә. Мұнда бұрылыс үшін орын бар.';

  @override
  String get gameSignScenario6_3_1_1Prompt =>
      'Осы жерден аулаға солға бұрылуға бола ма?';

  @override
  String get gameSignScenario6_3_1_1Explanation =>
      'Жоқ. Белгі кері бұрылу орнын белгілейді және солға бұрылуға тыйым салады.';

  @override
  String get gameSignScenario6_4_0Prompt =>
      'Бұл белгі автотұрақты көрсетеді ме?';

  @override
  String get gameSignScenario6_4_0Explanation =>
      'Иә. Белгі автотұрақты көрсетеді. Белгілер кімге, қашан және қалай тұраққа рұқсат етілгенін түсіндіре алады.';

  @override
  String get gameSignScenario6_4_1Prompt =>
      'Бұл белгінің алдында тоқтау керек пе?';

  @override
  String get gameSignScenario6_4_1Explanation =>
      'Жоқ. Ол тоқтауды талап етпей, қайда қою керектігін көрсетеді.';

  @override
  String get gameSignScenario6_16_0Prompt =>
      'Белгі бағдаршамда тоқтайтын жерді көрсетеді ме?';

  @override
  String get gameSignScenario6_16_0Explanation =>
      'Иә. Бағдаршамнан немесе жол диспетчерінен тыйым салатын белгі болған кезде белгінің алдына тоқтаңыз (6.13-бөлім).';

  @override
  String get gameSignScenario6_16_1Prompt =>
      'Бағдаршам жасыл, жол диспетчері жоқ. Белгі тоқтауыңызды талап ете ме?';

  @override
  String get gameSignScenario6_16_1Explanation =>
      'Жоқ. «Тоқтату сызығы» белгісінің өзі рұқсат беру сигналы берілген кезде тоқтауды қажет етпейді.';

  @override
  String get gameSignScenario7_1_0Prompt =>
      'Белгі жедел жәрдем станциясын көрсетеді ме?';

  @override
  String get gameSignScenario7_1_0Explanation =>
      'Иә. Ол сізге фельдшерлік пункттің қайда екенін айтады.';

  @override
  String get gameSignScenario7_1_1Prompt =>
      'Бұл белгінің өзі жылдамдықты 20 км/сағ деп шектей ме?';

  @override
  String get gameSignScenario7_1_1Explanation =>
      'Жоқ. Қызмет көрсету белгілері жылдамдықты шектемейді.';

  @override
  String get gameSignScenario7_3_0Prompt =>
      'Белгі жанармай құю станциясын көрсете ме?';

  @override
  String get gameSignScenario7_3_0Explanation =>
      'Иә. Белгі жанармай құю станциясын көрсетеді.';

  @override
  String get gameSignScenario7_3_1Prompt =>
      'Бұл белгі жанармай құю бекетінен жолда қалдырғанда басымдық бере ме?';

  @override
  String get gameSignScenario7_3_1Explanation =>
      'Жоқ. Көрші аумақтан шыққан кезде жол қозғалысына қатысушыларға жол беру керек (8.3-тармақ).';

  @override
  String get gameSignScenario8_1_1_0Prompt =>
      'Белгі шектеу басталатын орынға дейінгі қашықтықты көрсете ме?';

  @override
  String get gameSignScenario8_1_1_0Explanation =>
      'Иә. Белгі бір ғана қашықтықты көрсетеді: белгіден қауіпті аймаққа, объектіге немесе шектеу басталатын орынға дейін.';

  @override
  String get gameSignScenario8_1_1_1Prompt =>
      'Белгі белгінің қамту аймағының ұзындығын көрсетеді ме?';

  @override
  String get gameSignScenario8_1_1_1Explanation =>
      'Жоқ. Қамту аймағының ұзындығы 8.2.1 пластинасында көрсетілген.';

  @override
  String get gameSignScenario8_2_1_0Prompt =>
      'Белгі қауіпті аймақтың немесе қамту аймағының ұзындығын көрсете ме?';

  @override
  String get gameSignScenario8_2_1_0Explanation =>
      'Иә. Бұл белгі аймағының немесе ауданының ұзындығы.';

  @override
  String get gameSignScenario8_2_1_1Prompt =>
      'Белгі белгіленген қашықтықтан кейін ғана жұмыс істей бастайды ма?';

  @override
  String get gameSignScenario8_2_1_1Explanation =>
      'Жоқ. Пластина оның басына дейінгі қашықтықты емес, аймақтың ұзындығын көрсетеді.';

  @override
  String get gameSignScenario8_2_3_0Prompt =>
      'Төмен көрсеткі тоқтау немесе тұраққа тыйым салудың аяқталуын білдіре ме?';

  @override
  String get gameSignScenario8_2_3_0Explanation =>
      'Иә. Ол 3.27–3.30 белгілерінің қамту аймағының аяқталуын көрсетеді.';

  @override
  String get gameSignScenario8_2_3_1Prompt =>
      'Бұрынғы тұраққа тыйым салу осы белгіден кейін де жалғаса ма?';

  @override
  String get gameSignScenario8_2_3_1Explanation =>
      'Жоқ. Шектелген аймақ аяқталады. Басқа тоқтату және тұрақ ережелері өзгеріссіз қалады.';

  @override
  String get gameSignScenario8_4_1_0Prompt =>
      'Бұл нөмір рұқсат етілген салмағы 3,5 тоннадан асатын жүк көліктеріне қатысты ма?';

  @override
  String get gameSignScenario8_4_1_0Explanation =>
      'Иә. Оның ішінде тіркемесі бар осындай жүк көліктері. Нақты салмақ емес, рұқсат етілген максималды салмақ есепке алынады.';

  @override
  String get gameSignScenario8_4_1_1Prompt =>
      'Бұл белгі жеңіл көліктерге қатысты ма?';

  @override
  String get gameSignScenario8_4_1_1Explanation =>
      'Жоқ. Бұл белгі рұқсат етілген максималды салмағы 3,5 тоннадан асатын жүк көліктеріне қолданылады.';

  @override
  String get gameSignScenario8_4_3_0Prompt =>
      'Нөмір салмағы 3,5 тоннаға дейінгі жеңіл және жүк көліктеріне қатысты ма?';

  @override
  String get gameSignScenario8_4_3_0Explanation =>
      'Иә. Жүк көлігінің рұқсат етілген максималды салмағы ескеріледі.';

  @override
  String get gameSignScenario8_4_3_1Prompt => 'Бұл белгі автобусқа қатысты ма?';

  @override
  String get gameSignScenario8_4_3_1Explanation =>
      'Жоқ. Бұл нөмір 3,5 тоннаға дейінгі жеңіл және жүк көліктеріне қолданылады.';

  @override
  String get gameSignScenario8_17_0Prompt =>
      'Тұрақ белгісі «Мүгедек» белгісі бар көліктерге арналған орындарды белгілей ме?';

  @override
  String get gameSignScenario8_17_0Explanation =>
      'Иә. Орындар мүгедек балаларды тасымалдайтындарды қоса алғанда, «Мүгедек» сәйкестендіру белгісі бар осындай тұраққа құқығы бар автокөліктерге арналған.';

  @override
  String get gameSignScenario8_17_1Prompt =>
      'Мен кәдімгі көлікті «Мүгедек» белгісінсіз 10 минутқа қалдыра аламын ба?';

  @override
  String get gameSignScenario8_17_1Explanation =>
      'Жоқ. Бұл тұрақтар жәрдемақы алуға құқығы бар «Мүгедек» белгісі бар көліктерге арналған.';

  @override
  String get gameSignScenario5_15_1_1Prompt =>
      'Ортаңғы жолақтан жебе тек алға қарай. Солға бұрыла аламын ба?';

  @override
  String get gameSignScenario5_15_1_1Explanation =>
      'Жоқ. Бұл жолақтан тек алға жүруге рұқсат етіледі. Бұрылу үшін алдын ала қолайлы жолақты алу керек.';

  @override
  String get gamesRoadSignsTitle => 'Квиз';

  @override
  String get gamesViolatorTitle => 'Ереже бұзушы';

  @override
  String get gamesParkingTitle => 'Тұрақ';

  @override
  String get driveMode => 'Жүріс режимі';

  @override
  String get driveFree => 'Еркін жүріс';

  @override
  String get driveExam => 'Емтихан';

  @override
  String get driveSprint => 'Vice City';

  @override
  String get driveFreeHint => 'Жаныңыз таусылғанша ұпай жинаңыз';

  @override
  String driveExamHint(int count) {
    return 'ЖҚЕ бойынша $count сұраққа жауап беріңіз';
  }

  @override
  String driveSprintHint(int seconds) {
    return 'Сұрақсыз $seconds с спринт';
  }

  @override
  String driveLocked(int streak) {
    return 'Қатарынан $streak рет дұрыс жауап беріңіз';
  }

  @override
  String get driveStartExam => 'Емтиханды бастау';

  @override
  String get driveMissions => 'Тапсырмалар';

  @override
  String get driveNewMissions => 'Орындалғандарын ауыстыру';

  @override
  String get driveVoice => 'Сұрақтарды дыбыстау';

  @override
  String get driveGestures => 'Сырғытып басқару';

  @override
  String get driveChangeLane => 'Жолақты ауыстыру';

  @override
  String get driveEnabled => 'Қосулы';

  @override
  String get driveDisabled => 'Өшірулі';

  @override
  String get driveDebug => 'Жөндеу';

  @override
  String get driveCollectStars => 'Жұлдыз жинаңыз';

  @override
  String get driveCorrect => 'Дұрыс жауап беріңіз';

  @override
  String get driveOvertake => 'Жақыннан басып озу';

  @override
  String get driveCameras => 'Камера алдында жылдамдықты асырмаңыз';

  @override
  String get driveYield => 'Арнайы көлікке жол беріңіз';

  @override
  String get driveYieldOk => 'Арнайы көлікке жол берілді';

  @override
  String get driveGreen => 'Жасыл жарықта өтіңіз';

  @override
  String get driveUseTurbo => 'Турбоны қосыңыз';

  @override
  String get driveTravel => 'Жалпы қашықтық, м';

  @override
  String get driveFork => 'Айрықтарда бағыт таңдаңыз';

  @override
  String get driveBus => 'А жолағын бос қалдырыңыз';

  @override
  String get driveRankNovice => 'Жаңадан бастаушы';

  @override
  String get driveRankCadet => 'Курсант';

  @override
  String get driveRankDriver => 'Жүргізуші';

  @override
  String get driveRankExperienced => 'Тәжірибелі';

  @override
  String get driveRankPro => 'Кәсіпқой';

  @override
  String get driveRankInstructor => 'Нұсқаушы';

  @override
  String get driveRankExpert => 'ЖҚЕ сарапшысы';

  @override
  String get driveRankMaster => 'ЖҚЕ шебері';

  @override
  String get driveStart => 'Бастау';

  @override
  String get drivePace => 'Қарқын';

  @override
  String get driveBoost => 'Үдеу';

  @override
  String get drivePro => 'Кәсіпқой';

  @override
  String get driveLegend => 'Аңыз';

  @override
  String get driveExpress => 'Экспресс';

  @override
  String get driveStarLane => 'Жұлдыздар ×2';

  @override
  String get driveDetour => 'Айналма жол';

  @override
  String get driveSlalom => 'Слалом';

  @override
  String get driveChase => 'Қуғын';

  @override
  String get driveFestival => 'Фестиваль';

  @override
  String get driveGarageTitle => 'Гараж';

  @override
  String get driveGarageCars => 'Көліктер';

  @override
  String get driveGaragePaint => 'Түстер';

  @override
  String get driveGarageTuning => 'Тюнинг';

  @override
  String get driveGarageBack => 'Артқа';

  @override
  String get driveGaragePrev => 'Алдыңғы көлік';

  @override
  String get driveGarageNext => 'Келесі көлік';

  @override
  String get driveGarageRotate => 'Көлікті бұру';

  @override
  String get driveGarageChoose => 'Таңдау';

  @override
  String get driveGarageApply => 'Қолдану';

  @override
  String get driveGarageBuy => 'Сатып алу';

  @override
  String get driveGarageDone => 'Дайын';

  @override
  String get driveGarageAll => 'Барлық көлікке';

  @override
  String get driveGarageMax => 'Макс.';

  @override
  String get driveGarageSpeed => 'Жылдамдық';

  @override
  String get driveGarageControl => 'Басқару';

  @override
  String get driveGarageBonus => 'Бонустар';

  @override
  String get driveGarageEngine => 'Қозғалтқыш';

  @override
  String get driveGarageSuspension => 'Аспа';

  @override
  String get driveGarageEngineInfo => 'Жылдамдық +2,5%, турбо уақыты +10%';

  @override
  String get driveGarageSuspensionInfo => 'Басқару +7%, сырғанау 10% қысқа';

  @override
  String get driveGarageBonusInfo => 'Жұлдыздар +6%, бонус уақыты +12%';

  @override
  String driveGarageRankRequired(String rank) {
    return 'Қажетті атақ: $rank';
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
  String get driveGarageMiniPerk => 'Турбо 15% жылдам қуатталады';

  @override
  String get driveGarageHatchPerk => 'Жолда 20% көбірек жұлдыз';

  @override
  String get driveGarageSedanPerk => 'Дұрыс жауапқа 35% көбірек жұлдыз';

  @override
  String get driveGarageCoupePerk => 'Турбо 35% жылдам қуатталады';

  @override
  String get driveGarageWagonPerk => 'Бастапқы қорғаныс қалқаны';

  @override
  String get driveGarageSuvPerk => 'Үш өмірдің орнына төрт өмір';

  @override
  String get driveGaragePickupPerk => 'Турбо мен бонустар 40% ұзағырақ';

  @override
  String get driveGarageCyberPerk => '7 м магнит пен жолда 25% артық жұлдыз';

  @override
  String get driveGaragePddBlue => 'Көк';

  @override
  String get driveGarageRacingRed => 'Қызыл';

  @override
  String get driveGarageNeonLime => 'Лайм';

  @override
  String get driveGarageEmerald => 'Зүбәржат';

  @override
  String get driveGarageCyberGold => 'Алтын';

  @override
  String get driveGarageHotPink => 'Қызғылт';

  @override
  String get driveGarageStealthBlack => 'Қара';

  @override
  String get driveGarageLeopard => 'Қабылан';

  @override
  String get drivePlayBrake => 'Тежегіш';

  @override
  String get drivePlayTurbo => 'Турбо';

  @override
  String get drivePlayLane => 'Жолақты таңдаңыз';

  @override
  String get drivePlayBlocked => 'Жолақты ауыстырыңыз';

  @override
  String get drivePlayMissionDone => 'Тапсырма орындалды';

  @override
  String get driveStars => 'Жұлдыздар';

  @override
  String driveResultRewards(int count) {
    return 'Жүрістегі жұлдыздар · $count';
  }

  @override
  String driveResultQuestion(int ticket, int number) {
    return '$ticket-билет · $number-сұрақ';
  }

  @override
  String get driveResultClosedLane => 'Жабық жолақ';

  @override
  String get driveSteer => 'Жолақты ауыстыру үшін жанға сырғытыңыз';

  @override
  String get driveTurboReady => 'Турбо дайын. Жоғары сырғытыңыз';

  @override
  String get driveJump => 'Секіру';

  @override
  String get driveFlip => 'Сальто';

  @override
  String get driveRoll => 'Бойлық айналым';

  @override
  String get driveSpin => '360° бұрылыс';

  @override
  String get driveSlow => 'Жылдамдықты азайтыңыз';

  @override
  String get driveSpeedOK => 'Жылдамдық қалыпты';

  @override
  String get driveSpeeding => 'Жылдамдықты асыру';

  @override
  String get driveLaneClear => 'Жолақ бос';

  @override
  String get driveMoveLeft => 'Сол жақ жолаққа ауысыңыз';

  @override
  String get driveIce => 'Көктайғақ';

  @override
  String get driveWater => 'Суда сырғанау';

  @override
  String get driveBrakeNow => 'Қызыл шам. Тежеңіз';

  @override
  String get driveWaitGreen => 'Жасыл шамды күтіңіз';

  @override
  String get driveGo => 'Жүре беріңіз';

  @override
  String get driveRed => 'Қызыл шам';

  @override
  String get driveSlowed => 'Бекет. Жылдамдық төмендеді';

  @override
  String get driveHeart => 'Қосымша өмір';

  @override
  String get driveNear => 'Басып озу';

  @override
  String get driveRam => 'Соққы';

  @override
  String get driveFinish => 'Жүріс аяқталды';

  @override
  String get driveSprintFinish => 'Спринт аяқталды';

  @override
  String get driveExamFinish => 'Емтихан тапсырылды';

  @override
  String get driveGold => 'Алтын медаль';

  @override
  String get driveSilver => 'Күміс медаль';

  @override
  String get driveReverse => 'Кері басқару';

  @override
  String get driveFlat => 'Дөңгелек тесілді';

  @override
  String get driveFog => 'Тұман';

  @override
  String get driveTraffic => 'Қарқынды қозғалыс';

  @override
  String get driveShield => 'Қалқан';

  @override
  String get driveNitro => 'Нитро';

  @override
  String get driveMagnet => 'Магнит';

  @override
  String get driveRings => 'Сақиналардан өтіңіз';

  @override
  String get driveEscape => 'Бекеттерді айналып өтіңіз';

  @override
  String get driveWave => 'Жұлдыздарды жинаңыз';

  @override
  String get gamesDriveTitle => 'Драйв';

  @override
  String get gameParkingTouch => 'Соқтығыс!';

  @override
  String get gameParkingParked => 'Тұраққа қойылды';

  @override
  String get gameParkingFindSpot => 'Тұруға болатын орынды табыңыз';

  @override
  String get gameParkingBusStop =>
      'Аялдамадан 15 м-ден жақын жерде тоқтауға болмайды';

  @override
  String get gameParkingNoStopping => '3.27 белгісі: тоқтауға тыйым салынған';

  @override
  String get gameParkingJunction =>
      'Қиылыстан 5 м-ден жақын жерде тоқтауға болмайды';

  @override
  String gameParkingLevel(int number) {
    return '$number-деңгей';
  }

  @override
  String get gameParkingNext => 'Әрі қарай';

  @override
  String get gameParkingLevels => 'Деңгейлер';

  @override
  String get gamesSignsTitle => 'Бұл — белгі';

  @override
  String get gamesCrossroadsTitle => 'Қиылыс';

  @override
  String get gamesPlay => 'Ойнау';

  @override
  String get gamesWeeklyScoreLabel => 'Осы аптада';

  @override
  String gamesWeeklyScore(int score) {
    return 'Апталық ұпай: $score';
  }

  @override
  String gamesRecordScore(String score) {
    return 'Рекорд: $score';
  }

  @override
  String gamesRunsFraction(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count/$max жүріс',
      one: '$count/$max жүріс',
    );
    return '$_temp0';
  }

  @override
  String gamesRefillIn(String time) {
    return 'Жүрістердің қалпына келуіне: $time';
  }

  @override
  String get gamesPremiumBadge => 'Премиум';

  @override
  String get gamesPremiumHint => 'Премиуммен қолжетімді';

  @override
  String paywallLockedGame(String game) {
    return '«$game» ойыны Премиуммен қолжетімді';
  }

  @override
  String get gamesResumeRide => 'Жүрісті жалғастыру';

  @override
  String get gamesBeta => 'Бета';

  @override
  String get gameCityTitle => 'Тірі қала';

  @override
  String gamesRunsAvailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count жүріс қолжетімді',
      one: '$count жүріс қолжетімді',
    );
    return '$_temp0';
  }

  @override
  String get profileNickname => 'Лақап ат';

  @override
  String get profileNicknameError =>
      '1–30 таңба енгізіңіз. < және > белгілерін қолданбаңыз';

  @override
  String get profilePhotoPick => 'Фото таңдау';

  @override
  String get profilePhotoProvider => 'Аккаунт фотосы';

  @override
  String get profilePhotoError =>
      'Фотоны ашу мүмкін болмады. Басқа сурет таңдаңыз.';

  @override
  String get profileVisibility =>
      'Рейтингте лақап атыңыз бен аватарыңыз басқа ойыншыларға көрінеді.';

  @override
  String get profileSave => 'Сақтау';

  @override
  String get profileSaveError =>
      'Профильді сақтау мүмкін болмады. Қайталап көріңіз.';

  @override
  String get avatarChoiceTitle => 'Аватар';

  @override
  String get avatarOwnPhoto => 'Менің фотом';

  @override
  String get avatarCone => 'Жол конусы';

  @override
  String get gasStationName => 'GasLukPuk';

  @override
  String get gameRatingAllGames =>
      'Барлық ойындардың ұпайлары · шағын ойындар: 5 дұрыс жауап пен 75% дәлдік';

  @override
  String get paymentRegionUnavailable => 'Сіздің аймағыңызда төлем мүмкін емес';

  @override
  String gameCurrentCombo(int count) {
    return 'Комбо $count';
  }

  @override
  String gameRatingResultsIn(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days күн',
      one: '$days күн',
    );
    String _temp1 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours сағат',
      one: '$hours сағат',
    );
    return 'Рейтинг қорытындысы: $_temp0 $_temp1';
  }

  @override
  String get languageSetting => 'Тіл';

  @override
  String get languageRu => 'Русский';

  @override
  String get languageEn => 'English';

  @override
  String get languageKk => 'Қазақша';

  @override
  String get languageSystem => 'Әдепкі (жүйелік)';

  @override
  String get interfaceSection => 'Интерфейс';

  @override
  String get gameScoreRulesTitle => 'Ұпай қалай есептеледі';

  @override
  String get gameScoreRulesBody =>
      'Әр дұрыс жауап ұпай береді. Қатарынан дұрыс жауаптар шағын бонус қосады; кеңес қолданғанда сыйақының жартысы сақталады. Қате серияны тоқтатады, бірақ жиналған ұпай сақталады.';

  @override
  String gameScoreRewardLine(String game, int min, int max) {
    return '$game: әр дұрыс жауапқа $min–$max ұпай';
  }

  @override
  String gameScoreDailyBudget(int earned, int limit) {
    return 'Бүгінгі рейтинг ұпайы: $earned / $limit';
  }

  @override
  String gameScoreDailyLimitExplanation(int limit) {
    return 'Күніне жалпы рейтингке $limit ұпайға дейін жинауға болады. Одан кейін жеке рекорд пен жаттығу үшін ойнай беріңіз. Шектеу Мәскеу уақытымен түн ортасында жаңарады.';
  }

  @override
  String get premiumAccessTitle => 'Премиум қолжетімділік';

  @override
  String get premiumBannerSubtitleUnlimited =>
      'Шексіз лента, жүрістер және көбірек ЖИ';

  @override
  String premiumBannerValidUntil(String date) {
    return 'Жарамды\n$date дейін';
  }

  @override
  String premiumBannerCardsLeft(int remaining, int limit) {
    return 'Тегін карточкалар қалды: $remaining / $limit';
  }

  @override
  String get premiumBannerActive => 'БЕЛСЕНДІ';

  @override
  String get profileProviderGoogle => 'Google аккаунты';

  @override
  String get profileProviderYandex => 'Яндекс ID';

  @override
  String get profileSignedOut => 'Сіз аккаунттан шықтыңыз';

  @override
  String get profileDeleteConfirmTitle => 'Аккаунтты жою керек пе?';

  @override
  String get profileDeleteConfirmBody =>
      'Бұл әрекет профиліңізді және аккаунтқа байланған премиум қолжетімділікті мәңгілікке жояды.';

  @override
  String get profileDeleteConfirmAction => 'Жою';

  @override
  String get profileSignOutAction => 'Аккаунттан шығу';

  @override
  String get profileDeleteAccountAction => 'Аккаунт пен деректерді жою';

  @override
  String get subscriptionNoExpiry => 'Мерзімсіз';

  @override
  String get subscriptionActiveTitle => 'Премиум қолжетімділік белсенді';

  @override
  String subscriptionValidUntil(String date) {
    return '$date дейін жарамды';
  }

  @override
  String get subscriptionPerkFeedTitle => 'Шексіз ақылды арна';

  @override
  String get subscriptionPerkFeedDescription =>
      'Барлық сұрақтар мен санаттар шектеусіз қолжетімді';

  @override
  String get subscriptionPerkAiTitle => 'Әр сұраққа AI талдауы';

  @override
  String get subscriptionPerkAiDescription =>
      'Тәулігіне 200 ЖИ сұрағына дейін. Шек UTC бойынша түн ортасында жаңарады.';

  @override
  String get subscriptionPerkVoiceTitle => 'Орыс тіліндегі студиялық дыбыстау';

  @override
  String get subscriptionPerkVoiceDescription =>
      'Сұрақтар мен билеттерді орыс тілінде студиялық дыбыстау';

  @override
  String subscriptionCancelInfoApple(String date) {
    return 'Автоматты жаңартуды кез келген уақытта өшіріп, жазылымды Apple ID аккаунтының параметрлерінде өзгертуге болады. Бас тартсаңыз, қолжетімділік $date дейін сақталады.';
  }

  @override
  String subscriptionCancelInfoGoogle(String date) {
    return 'Автоматты жаңартуды кез келген уақытта өшіріп, төлем әдісін Google Play ішінде өзгертуге болады. Бас тартсаңыз, жазылым $date дейін белсенді болып қалады.';
  }

  @override
  String get subscriptionManageAppStore => 'App Store-да басқару';

  @override
  String get subscriptionManageGooglePlay => 'Google Play-де басқару';

  @override
  String get restorePurchases => 'Сатып алуларды қалпына келтіру';

  @override
  String get paywallBadgePremiumActive => 'Премиум белсенді';

  @override
  String paywallBadgeCardsLeft(int remaining, int limit) {
    return '$remaining / $limit карточка қалды';
  }

  @override
  String get paywallBadgeCardsEmpty => 'Тегін карточкалар таусылды';

  @override
  String get yandexUserDefaultName => 'Яндекс пайдаланушысы';

  @override
  String get yandexSignInTitle => 'Яндекс ID арқылы кіру';

  @override
  String get yandexPageLoadFailed =>
      'Яндекске кіру беті жүктелмеді. Байланысты тексеріңіз.';

  @override
  String get yandexPageRetry => 'Қайталау';

  @override
  String get feedLoadFailed => 'Сұрақтарды жүктеу мүмкін болмады';

  @override
  String get feedEmpty => 'Көрсетуге сұрақтар жоқ';

  @override
  String get feedSwipeHint => 'Сырғыт';

  @override
  String get feedTipLabel => 'Кеңес';

  @override
  String feedLimitRemaining(int remaining, int limit) {
    return '$remaining / $limit';
  }

  @override
  String streakBadge(int count) {
    return '$count ҚАТАРЫНАН';
  }

  @override
  String get streakTitle5 => 'Керемет бастама!';

  @override
  String get streakSubtitle5 => 'Қозғалтқыш қызды, жалғастыра бер!';

  @override
  String get streakTitle10 => 'Қатесіз ағында!';

  @override
  String get streakSubtitle10 => 'Жолды тамаша сезінесің!';

  @override
  String get streakTitle20 => 'Отты форсаж!';

  @override
  String get streakSubtitle20 => 'Билет сайын! Инспектор таңғалды!';

  @override
  String get streakTitle50 => 'Автомектептің аңызы!';

  @override
  String get streakSubtitle50 => 'Енді жолда сені ешнәрсе тоқтата алмайды!';

  @override
  String get streakTitle100 => 'Ғарыштық деңгей!';

  @override
  String get streakSubtitle100 => 'Емтиханды көзің жұмық та тапсырасың!';

  @override
  String get premiumCelebrationPurchasedTitle => 'Премиум ашылды!';

  @override
  String get premiumCelebrationGrantedTitle => 'Сізге Премиум берілді!';

  @override
  String get premiumCelebrationPurchasedBody =>
      'Қолдауыңызға рахмет! Барлық мүмкіндіктер ашылды.';

  @override
  String get premiumCelebrationGrantedBody =>
      'Барлық мүмкіндіктер ашылды — пайдаланыңыз!';

  @override
  String premiumCelebrationUntil(String date) {
    return '$date дейін қолжетімді';
  }

  @override
  String get premiumCelebrationLifetime => 'Мерзімсіз қолжетімділік';

  @override
  String get premiumCelebrationAction => 'Керемет!';

  @override
  String get aiSheetTitle => 'AI-автонұсқаушы';

  @override
  String get aiAnalysisTitle => 'AI талдауы';

  @override
  String get aiLoadError =>
      'Жауапты алу мүмкін болмады. Интернет байланысын тексеріп, қайталап көріңіз.';

  @override
  String get aiLoadFailed => 'Жауапты жүктеу мүмкін болмады';

  @override
  String get aiThinking => 'AI жол жағдайын талдап жатыр...';

  @override
  String get aiTyping => 'Нейрожелі жауап жазып жатыр...';

  @override
  String get aiInputHint => 'Нейрожеліге сұрақ қойыңыз...';

  @override
  String aiLimitExhausted(int limit) {
    return '$limit сұрақ лимиті таусылды';
  }

  @override
  String get aiGoPremium => 'Premium — тәулігіне 200 ЖИ сұрағына дейін';

  @override
  String get crossroadsReasonRedLight =>
      'Тыйым салатын бағдаршам сигналында өту (ЖЖЕ 6.2-тармағы). Қызыл жанғанда қозғалуға қатаң тыйым салынады!';

  @override
  String get crossroadsReasonEarlyExit =>
      'Тым ерте шығу: жол бермедіңіз және қиылысты қозғалыстағы көліктер босатқанын күтпедіңіз! (ЖЖЕ 13.8-тармағы)';

  @override
  String get crossroadsArticleRedLight => 'ЖЖЕ 6.2-тармағы';

  @override
  String get crossroadsArticleEarlyExit => 'ЖЖЕ 13.8-тармағы';

  @override
  String get supportChatTitle => 'Қолдау';

  @override
  String get supportChatSubtitle => 'Әдетте бірнеше минут ішінде жауап береміз';

  @override
  String get supportChatPlaceholder => 'Хабарлама жазыңыз...';

  @override
  String get supportChatEmptyTitle => 'Қолдау чаты';

  @override
  String get supportChatEmptySubtitle =>
      'Билеттер, ережелер немесе қолданба туралы кез келген сұрақ қойыңыз — көмектесеміз.';

  @override
  String get supportChatSendFailed => 'Хабарлама жіберілмеді';

  @override
  String get supportChatRetry => 'Қайталау';

  @override
  String get supportChatStaff => 'Қолдау';

  @override
  String get supportManagerName => 'Менеджер Сергей';

  @override
  String get supportChatAttachPhoto => 'Фотосурет қосу';

  @override
  String get supportChatCamera => 'Суретке түсіру';

  @override
  String get supportChatGallery => 'Галереядан таңдау';

  @override
  String get supportChatPhoto => 'Фотосурет';

  @override
  String get supportChatImageLoadFailed => 'Фотосуретті жүктеу мүмкін болмады';

  @override
  String get supportChatClosed =>
      'Өтініш аяқталды. Сұрақтарыңыз болса, осында жаза беріңіз.';

  @override
  String get supportChatImageTooLarge => 'Сурет тым үлкен (макс. 10 МБ)';

  @override
  String get supportChatEmailTooltip => 'Поштаға жазу';

  @override
  String get supportChatTelegramTooltip => 'Telegram-ға жазу';

  @override
  String supportChatEmailCopied(String email) {
    return 'Пошта көшірілді: $email';
  }

  @override
  String supportChatEmailOpenFailed(String email) {
    return 'Поштаны ашу немесе мекенжайды көшіру мүмкін болмады. Бізге жазыңыз: $email';
  }

  @override
  String appVersion(String version) {
    return '$version нұсқасы';
  }

  @override
  String get driverTip1Title => 'Арақашықтық — кемінде 3 секунд';

  @override
  String get driverTip1Body =>
      'Алдыңғы көлік өткен бағдардан кемінде 3 секунд кейін өтіңіз. Жаңбыр мен көктайғақта аралықты ұлғайтыңыз.';

  @override
  String get driverTip2Title => 'Шалшықтан бірқалыпты өтіңіз';

  @override
  String get driverTip2Body =>
      'Шалшыққа дейін жылдамдықты азайтыңыз. Дөңгелек жолға ілініспесе, газды жай босатыңыз; күрт тежемеңіз.';

  @override
  String get driverTip3Title => 'Соқыр аймақты тексеріңіз';

  @override
  String get driverTip3Body =>
      'Айналарды жолға шығарда реттеңіз. Жолақ ауыстырмас бұрын айналарды тексеріп, иық арқылы қысқа көз тастаңыз.';

  @override
  String get driverTip4Title => 'Шеңберге кіргенде оңға сигнал беріңіз';

  @override
  String get driverTip4Body =>
      'Ресейде шеңберге кіріп, одан шыққанда оңға сигнал беріңіз. Шеңберде жолақ ауыстырғанда да сигнал қажет.';

  @override
  String get driverTip5Title => 'Мұзда күрт әрекет жасамаңыз';

  @override
  String get driverTip5Body =>
      'Жылдамдықты алдын ала азайтыңыз. Руль мен педальдарды бірқалыпты қолданып, арақашықтықты ұлғайтыңыз.';

  @override
  String get driverTip6Title => 'ABS болса, тежегішті басып ұстаңыз';

  @override
  String get driverTip6Body =>
      'Шұғыл тежегенде педальды қатты басып, ұстап тұрыңыз. Педальдың дірілі — ABS жүйесінің қалыпты жұмысы.';

  @override
  String get driverTip7Title => 'Тоқтау сызығына дейін тоқтаңыз';

  @override
  String get driverTip7Body =>
      'Тыйым салатын сигналда тоқтау сызығына немесе 6.16 белгісіне дейін тоқтаңыз. Жаяу өткелге кірмеңіз.';

  @override
  String get driverTip8Title => 'Жүк көлігіне тым жақындамаңыз';

  @override
  String get driverTip8Body =>
      'Алдағы жолды көру үшін жеткілікті аралық қалдырыңыз. Жол көрінбесе, басып озуды бастамаңыз.';

  @override
  String get driverTip9Title => 'Еңісте төмен түскен көлік жол береді';

  @override
  String get driverTip9Body =>
      '1.13 не 1.14 белгісі бар еңісте кедергі қарсы көлікпен өтуге бөгет болса, төмен түсіп келе жатқан жүргізуші жол береді.';

  @override
  String get driverTip10Title => 'Жасыл жанса да, жолды тексеріңіз';

  @override
  String get driverTip10Body =>
      'Қиылыстан өтіп үлгермеген көліктер мен өткелден өтуді аяқтап жатқан жаяу жүргіншілерге жол беріңіз.';

  @override
  String get driverTip11Title => 'Бұрылыстың алдында баяулаңыз';

  @override
  String get driverTip11Body =>
      'Бұрылысқа дейін түзу жолда жылдамдықты азайтыңыз. Тайғақ жолда күрт әрекетсіз бұрылыңыз.';

  @override
  String get driverTip12Title => 'Бұрылысты күткенде дөңгелекті түзу ұстаңыз';

  @override
  String get driverTip12Body =>
      'Солға бұрылуды күткенде дөңгелекті түзу ұстаңыз: арттан соққы болса, қарсы жолаққа шығу қаупі азаяды.';

  @override
  String get driverTip13Title => 'Жүк көлігінің соқыр аймағында қалмаңыз';

  @override
  String get driverTip13Body =>
      'Кабина жанында немесе тіркеменің дәл артында жүрмеңіз: жүк көлігінің жүргізушісі сізді көрмеуі мүмкін.';

  @override
  String get driverTip14Title => 'Өткелде көрші көлік тежесе, сіз де тежеңіз';

  @override
  String get driverTip14Body =>
      'Сіз де жылдамдықты азайтыңыз немесе тоқтаңыз. Жаяу жүргіншілерге жол берген соң ғана жүріңіз.';

  @override
  String get driverTip15Title => 'Бұрылып жатқан жүк көлігін оңнан айналмаңыз';

  @override
  String get driverTip15Body =>
      'Оңға бұрылғанда тіркеме ішкі жаққа ығысады. Жүк көлігі мен жиектас арасындағы саңылауға кірмеңіз.';

  @override
  String get driverTip16Title => 'Әйнек буланса, ауа үрлеуді қосыңыз';

  @override
  String get driverTip16Body =>
      'Ауа ағынын алдыңғы әйнекке бағыттаңыз, кондиционерді қосып, ауа айналымын өшіріңіз.';

  @override
  String get driverTip17Title => 'Еңісте көлікті бекітіңіз';

  @override
  String get driverTip17Body =>
      'Тұрақ тежегішін қосып, беріліс не P таңдаңыз. Оң жиектаста: төменде дөңгелек оған қарай, жоғарыда одан кері.';

  @override
  String get driverTip18Title => 'Тұманда алыс жарықты өшіріңіз';

  @override
  String get driverTip18Body =>
      'Жақын жарықты қосып, жылдамдықты азайтыңыз және аралықты ұлғайтыңыз. Көріну жақсарғанда тұман шамдарын өшіріңіз.';

  @override
  String get driverTip19Title => 'Апат белгісі: кемінде 15 не 30 м';

  @override
  String get driverTip19Body =>
      'Ресейде елді мекенде — кемінде 15 м, одан тыс — 30 м. Көріну нашар болса, белгіні алысырақ қойыңыз.';

  @override
  String get driverTip20Title => 'Ұйқы келсе, тоқтаңыз';

  @override
  String get driverTip20Body =>
      'Қауіпсіз жерде тоқтап, ұйықтап алыңыз. Әр 2 сағат сайын кемінде 15 минут демалыс жоспарлаңыз.';

  @override
  String get driverTipCategorySafety => 'Қауіпсіздік';

  @override
  String get driverTipCategoryWeather => 'Ауа райы';

  @override
  String get driverTipCategoryWinter => 'Қысқы жүргізу';

  @override
  String get driverTipCategoryRules => 'ЖҚЕ';

  @override
  String get driverTipCategoryHighway => 'Тас жол';

  @override
  String get driverTipCategoryManeuver => 'Манёврлер';

  @override
  String get driverTipCategoryParking => 'Тұрақ';

  @override
  String get driverTipCategoryComfort => 'Жайлылық';

  @override
  String get driverTipCategoryFuel => 'Үнемдеу';

  @override
  String get driverTipCategoryMirrors => 'Айналар';

  @override
  String get driverTipCategoryOther => 'Кеңестер';

  @override
  String get gameIllegalManeuver => 'Манёвр жасау ережесін бұзу';

  @override
  String get gameResultRanking => 'Рейтинг';

  @override
  String get gameResultNoRuns => 'Жүріс мүмкіндіктері таусылды';

  @override
  String get gameRatingLoading => 'Рейтинг жүктелуде…';

  @override
  String get gameRatingReload => 'Жаңарту';

  @override
  String get gameRatingPendingRun =>
      'Осы ойындағы ұпайлар мәзірге шыққаннан кейін рейтингке қосылады.';

  @override
  String get gameRatingNotRanked => 'Рейтингке кіру үшін ойнаңыз';

  @override
  String get gameRatingSignIn => 'Рейтингке қатысу үшін аккаунтқа кіріңіз';

  @override
  String get gameCrossroadsCrash => 'Жол апаты';

  @override
  String aiCorrectAnswer(String answer) {
    return 'Дұрыс жауап: **$answer**';
  }

  @override
  String get aiOfficialComment => 'Ресми түсіндірме';

  @override
  String get aiNoOfficialComment => 'Бұл сұраққа ресми түсіндірме жоқ.';

  @override
  String get aiSuggestRule => 'Бұл сұраққа қандай ереже қолданылады?';

  @override
  String get aiSuggestWhy => 'Неліктен осы жауап дұрыс?';

  @override
  String get aiSuggestExceptions => 'Бұл ережеде ерекшеліктер бар ма?';

  @override
  String get aiSignInRequired =>
      'ЖИ-ге сұрақ қою үшін есептік жазбаға кіріңіз. Ресми түсіндірмелер кірусіз қолжетімді.';

  @override
  String get aiQuotaWait =>
      'ЖИ сұрақтарының күндік шегі аяқталды. Шек жаңарғаннан кейін қайталаңыз.';

  @override
  String get subscriptionPerkGameDescription =>
      '«Жанды қалада» жүрістердің қалпына келуін күтпей ойнау';

  @override
  String get purchaseLegacyOwnerRequired =>
      'Бұрынғы App Store сатып алуын аккаунтқа байланыстыру үшін қолдау қызметі иесін растауы керек. Қайта төлемеңіз: Apple түбіртегін тіркеп, қолдау қызметіне жазыңыз.';

  @override
  String get profileAppleRevokeInstructions =>
      'Аккаунт деректері жойылды. Бұрын Apple арқылы кірген болсаңыз, Apple Account баптауларындағы «Apple арқылы кіру» бөлімін ашып, осы қолданбаны таңдап, Apple ID пайдалануды тоқтатыңыз.';

  @override
  String get profileAppleOpenSettings => 'Apple Account баптаулары';

  @override
  String get aiTemporaryWait =>
      'ЖИ уақытша қолжетімсіз. Кейінірек қайталап көріңіз.';

  @override
  String webPayCreationReview(String order) {
    return 'Бұл төлемді тексеру қажет. Қайта төлемеңіз. Баптаулар → Қолдау бөлімін ашып, тапсырыс нөмірін көрсетіңіз: $order';
  }

  @override
  String webPayCreationPending(String order) {
    return 'Төлем сұрауы әлі өңделуде. Қайта төлем жасамаңыз. Тапсырыс: $order. Төлем беті ашылмаса, Баптаулар → Қолдау бөліміне жазыңыз.';
  }

  @override
  String get profileAppleRevokePending =>
      'Аккаунт деректері жойылды. Apple рұқсатын қайтарып алу сұрауы сақталды. Apple сервисі қайта қолжетімді болғанда, рұқсат автоматты түрде қайтарылып алынады.';

  @override
  String get notificationPromptTitle => 'Маңыздысын өткізіп алмаңыз';

  @override
  String get notificationPromptBody =>
      'Серияңыз үзілмеуі үшін сабақтар туралы еске саламыз және қолданбаның жаңа мүмкіндіктері туралы айтамыз. Баптауларда өшіруге болады.';

  @override
  String get notificationPromptEnable => 'Хабарландыруларды қосу';

  @override
  String get notificationPromptLater => 'Қазір емес';

  @override
  String get signSwiperIncorrect => 'Қате · −1 өмір';

  @override
  String signSwiperCorrectAnswer(String answer) {
    return 'Дұрыс жауап: $answer';
  }

  @override
  String get gameAnswerDetails => 'Жауап мәліметтері';

  @override
  String get gameAnswerCorrectStatus => 'Жауабыңыз дұрыс';

  @override
  String get gameAnswerWrongStatus => 'Жауабыңыз қате';

  @override
  String gameYourChoiceSign(String number) {
    return 'Сіздің таңдауыңыз: $number белгісі';
  }

  @override
  String get gameCorrectAnswerSection => 'Дұрыс жауап:';

  @override
  String get gameChooseCorrectSignPrompt =>
      'Осы белгілердің қайсысы сипаттамаға сәйкес келеді?';

  @override
  String get gameViolatorSelectTitle => 'Қандай ереже бұзылды?';

  @override
  String get gameViolatorModeBlitz => 'Блиц 60 сек';

  @override
  String get gameViolatorModePatrol => 'Шексіз патруль';

  @override
  String get gamePedestrianYieldViolation => 'Жаяу жүргіншіге жол бермеді';

  @override
  String get gameSolidLineViolation => 'Тұтас таңба сызығын кесу';

  @override
  String get gameWrongLaneTurnViolation => 'Шеткі емес жолақтан бұрылу';

  @override
  String get gamePrioritySignViolation =>
      'Басымдық белгісі бойынша жол бермеді';

  @override
  String get gameArrowYieldViolation =>
      'Қызыл жанғанда бағыттауыш бойынша жол бермей бұрылу';

  @override
  String get gameWaffleBlockViolation =>
      'Кептеліс кезінде қиылыста тоқтау (13.2-т.)';

  @override
  String get gameEmergencyYieldViolation => 'Арнайы көлікке жол бермеді';

  @override
  String get gameNoLightsViolation => 'Түнде жарықсыз жүру';

  @override
  String get gameWeatherSpeedViolation =>
      'Ауа райына сай емес жылдамдық / тайғанау';

  @override
  String get gameViolatorLifeRestored =>
      'x5 сериясы! Өмір қалпына келтірілді (+1 ❤️)';

  @override
  String get gameViolatorPhaseDusk => 'Қиылыстағы іңір';

  @override
  String get gameViolatorPhaseNight => 'Түнгі патруль: мұқият болыңыз';

  @override
  String get gameViolatorPhaseRain => 'Нөсер: тайғақ асфальт';

  @override
  String get gameViolatorEmergencyExempt =>
      'Жалған шақыру! Арнайы көлікке өтуге құқығы бар';

  @override
  String get gameViolatorMissedLifeWarning => 'Ереже бұзушы жіберіп алынды!';

  @override
  String get gameViolatorCaught => 'Ереже бұзушы анықталды!';

  @override
  String get gameViolatorFalseAlarm => 'Жалған шақыру! Көлік ереже сақтауда';

  @override
  String get gameViolatorWrongQualification => 'Ереже бұзу түрі қате таңдалды';

  @override
  String get gameViolatorMissed => 'Ереже бұзушы жіберіп алынды!';

  @override
  String get gameViolatorTapHint => 'Жол ережесін бұзған көлікті түртіңіз';

  @override
  String get gameViolatorsCaughtStat => 'Анықталған бұзушылар';

  @override
  String get premiumBannerSubtitle =>
      'Біздің қосымшамен емтиханды бірінші реттен тапсырыңыз';

  @override
  String get premiumPlansTitle => 'Премиум тарифін таңдаңыз';

  @override
  String get premiumRatingValue => '4,7';

  @override
  String get premiumRatingLabel => 'орташа рейтинг';

  @override
  String get premiumPassRateValue => '96,8%';

  @override
  String get premiumPassRateLabel => 'емтихан тапсырғандар';

  @override
  String get premiumBenefitGamesTitle => 'Шектеусіз';

  @override
  String get premiumBenefitGamesDetail => 'қолжетімділік\nбарлық ойындарға';

  @override
  String get premiumBenefitAiTitle => 'ЖИ нұсқаушысы';

  @override
  String get premiumBenefitAiDetail => 'сұрақтарды талдау үшін';

  @override
  String get premiumBenefitVoiceTitle => 'Сапалы';

  @override
  String get premiumBenefitVoiceDetail => 'орысша дыбыстау';

  @override
  String get premiumBenefitFeedTitle => 'Шектеусіз';

  @override
  String get premiumBenefitFeedDetail => 'сұрақтар лентасы';

  @override
  String roadSignsQuestionNumber(int number) {
    return '$number-сұрақ';
  }

  @override
  String roadSignsOption(int number) {
    return '$number-нұсқа';
  }

  @override
  String roadSignsSignNumber(String number) {
    return '$number белгісі';
  }

  @override
  String get roadSignsChooseHint => 'Сәйкес белгіні басыңыз';

  @override
  String roadSignsCorrectPoints(int points) {
    return 'Дұрыс! +$points';
  }

  @override
  String get roadSignsWrongFeedback => 'Қате · −1 өмір';

  @override
  String get gameLifeLost => 'Бір өмір жоғалды';

  @override
  String get rateUs => 'Бізді бағалаңыз';

  @override
  String get rateUsOpenFailed => 'Дүкенді ашу мүмкін болмады. Қайта көріңіз.';

  @override
  String get marathon => 'Марафон';

  @override
  String get marathonResumeTitle => 'Марафонды жалғастырасыз ба?';

  @override
  String marathonProgress(int answered, int total) {
    return '$total ішінен $answered';
  }

  @override
  String get marathonRestart => 'Бастапқы күйге қайтарып, қайта бастау';

  @override
  String get marathonCompleted => 'Марафон аяқталды!';

  @override
  String get marathonViewResults => 'Нәтижені көру';

  @override
  String get marathonOpenFailed =>
      'Марафонды ашу мүмкін болмады. Қайта көріңіз.';

  @override
  String get marathonSaveFailed =>
      'Марафонды сақтау мүмкін болмады. Шығудан бұрын қайта көріңіз.';

  @override
  String get crossroadsNobodyMoves => 'Ешкім жүрмейді';

  @override
  String get crossroadsReasonOfficer =>
      'Реттеушінің сигналы бұл маневрге тыйым салады. Рұқсат сигналын күтіңіз. Маяк пен сирена реттеушінің сигналын елемеуге құқық бермейді.';

  @override
  String get crossroadsArticleOfficer =>
      'РФ ЖЖЕ 6.10, 6.15 және 3.1-тармақтары';

  @override
  String get crossroadsReasonCanGo =>
      'Реттеуші бір немесе бірнеше қатысушыға жүруге рұқсат беріп тұр. Қазір жүре алатын қатысушыны таңдаңыз.';

  @override
  String get violatorClassificationTitle => 'Бұзушылықты таңдаңыз';

  @override
  String get violatorRedLight => 'Қызыл сигналға өту';

  @override
  String get violatorPedestrianYield => 'Жаяу жүргіншіге жол бермеу';

  @override
  String get violatorSolidLine => '1.1 тұтас сызықты кесу';

  @override
  String get violatorWrongLaneTurn => 'Тиісті емес жолақтан бұрылу';

  @override
  String get violatorPrioritySign => '2.4 «Жол беріңіз» белгісі';

  @override
  String get violatorArrowYield => 'Қызылда бағыттауышпен жол бермеу';

  @override
  String get violatorWaffleBlock => 'Қиылыстағы кептеліс';

  @override
  String get violatorEmergencyYield => 'Арнайы көлікке жол бермеу';

  @override
  String get violatorNoLights => 'Түнде жарықсыз жүру';

  @override
  String get violatorWeatherSpeed => 'Ауа райына сай емес жылдамдық';

  @override
  String get inboxTitle => 'Хабарламалар';

  @override
  String get inboxEmpty =>
      'Мұнда қолданба жаңалықтары мен жазылымыңыз туралы хабарлар пайда болады';

  @override
  String inboxUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count оқылмаған',
      one: '$count оқылмаған',
    );
    return '$_temp0';
  }

  @override
  String get inboxPremiumStartedTitle => 'Премиум қосылды';

  @override
  String inboxPremiumStartedBody(String date) {
    return 'Премиум $date дейін жарамды. Бізбен дайындалғаныңызға рақмет!';
  }

  @override
  String get inboxPremiumStartedForever =>
      'Премиум мерзімсіз жарамды. Бізбен дайындалғаныңызға рақмет!';

  @override
  String get inboxPremiumEndedTitle => 'Премиум мерзімі аяқталды';

  @override
  String inboxPremiumEndedBody(String date) {
    return 'Премиум мерзімі $date аяқталды. Шектеусіз мүмкіндіктерді қайтару үшін оны ұзартыңыз.';
  }

  @override
  String get inboxRenew => 'Ұзарту';

  @override
  String inboxUpdateTitle(String version) {
    return '$version нұсқасы шықты';
  }

  @override
  String get inboxUpdateBody =>
      'Жаңа мүмкіндіктер мен түзетулерді алу үшін қолданбаны жаңартыңыз.';

  @override
  String get inboxUpdateAction => 'Жаңарту';

  @override
  String get inboxOpen => 'Ашу';

  @override
  String get inboxPictureTitle => 'Жаңа хабарлама';

  @override
  String get trainingKeyboardHint =>
      'Сандар — жауап · Enter — жалғастыру · ←/→ — сұрақтар · Esc — артқа';

  @override
  String get examKeyboardHint =>
      'Сандар — жауап · ←/→ — сұрақтар · Esc — артқа';

  @override
  String get gameParkingSearchMission =>
      'Бос орынды тауып, өзіңіз тұрыңыз — кеңессіз';

  @override
  String get gameParkingMissionHotel => 'Қонақүй кіреберісіне келу';

  @override
  String get gameParkingMissionBayForward => 'Боксқа алға жүріп кіру';

  @override
  String get gameParkingMissionAngle => 'Қиғаш тұраққа алға жүріп кіру';

  @override
  String get gameParkingMissionFuel =>
      'Бак қақпағы оң жақта: колонка оң жақта болуы керек';

  @override
  String get gameParkingMissionWash => 'Көлік жуу боксына алға жүріп кіру';

  @override
  String get gameParkingMissionBayReverse => 'Орынға артпен кіру';

  @override
  String get gameParkingMissionParallel => 'Артпен параллель тұрақ';

  @override
  String get gameParkingMissionParallelLeft =>
      'Бір бағытты жол: сол жақта параллель тұрақ';

  @override
  String get gameParkingMissionGarage => 'Гаражға артпен кіру';

  @override
  String get gameParkingMissionGate => 'Аулаға артпен кіру';

  @override
  String get gameParkingMissionBackAngle => 'Кері бұрышты тұрақ: артпен кіру';

  @override
  String get gameParkingMissionCamp => 'Ағаштар арасындағы алаңға артпен кіру';

  @override
  String get gameParkingMissionThreePoint => 'Үш тәсілмен бұрылу';

  @override
  String get gameParkingMissionDriveway =>
      'Оң жақтағы кіреберіске артпен кіріп бұрылу';

  @override
  String get gameParkingMissionTwoStep =>
      'Тар өткел: алға жүріп екі әрекетпен кіру';

  @override
  String get gameParkingMissionColumns => 'Бағаналар арасына артпен кіру';

  @override
  String get gameParkingMissionPassage =>
      'Үйлер арасындағы тар өткел арқылы аулаға';

  @override
  String get gameParkingMissionExam =>
      'Емтихан: тіректер бойынша параллель тұрақ';

  @override
  String get gameParkingMissionExit => 'Тротуар жанындағы тар тұрақтан шығу';

  @override
  String get gameParkingMissionYard => 'Аулада тұруға болатын орынды табыңыз';

  @override
  String get gameParkingDisabled =>
      'Мүгедектерге арналған орын: 6.4 белгісі 8.17 тақтайшасымен';

  @override
  String get gameParkingCrosswalk =>
      'Өткелге 5 м-ден жақын тұруға болмайды (12.4-т.)';

  @override
  String get gameParkingDriveway =>
      'Аулаға кіреберісті жабуға болмайды (12.4-т.)';

  @override
  String get gameParkingSignHotel => 'ҚОНАҚҮЙ';

  @override
  String get gameParkingSignSchool => 'АВТОМЕКТЕП';

  @override
  String get gameParkingSignMarket => 'СУПЕРМАРКЕТ';

  @override
  String get gameParkingSignFuel => 'ЖҚС';

  @override
  String get gameParkingSignShop => 'ДҮКЕН';

  @override
  String get gameParkingSignWash => 'ЖУУ';

  @override
  String get gameParkingSignOffice => 'БИЗНЕС-ОРТАЛЫҚ';

  @override
  String get gameParkingSignStation => 'ВОКЗАЛ';

  @override
  String get gameParkingSignCafe => 'ДӘМХАНА';

  @override
  String get gameParkingSignExam => 'АВТОДРОМ';

  @override
  String get gameParkingSignExit => 'ШЫҒУ';

  @override
  String get gameParkingSignMall => 'САУДА ОРТАЛЫҒЫ';

  @override
  String get gameParkingSignSchoolBuilding => 'МЕКТЕП';

  @override
  String get progressSyncDeferred =>
      'Үлгеріміңіз осы құрылғыда сақталды. Сервер қолжетімді болғанда синхрондау жалғасады.';

  @override
  String get checkoutStepReturn => 'Қолданбаға оралыңыз';

  @override
  String get checkoutAccount => 'Премиум осы аккаунтқа қосылады';

  @override
  String get checkoutChangeAccount => 'Кіруге оралу';

  @override
  String get checkoutExistingPremium =>
      'Сізде Премиум бар. Сатып алу қазіргі қолжетімділік мерзімінен кейін таңдалған мерзімді қосады. Бұл төлем App Store немесе Google Play автоматты ұзартуын өшірмейді.';

  @override
  String get checkoutChoosePlan => 'Қолжетімділік мерзімін таңдаңыз';

  @override
  String get checkoutReceiptEmailLabel => 'Чекке арналған пошта';

  @override
  String get checkoutPaymentTerms =>
      'Автоматты ұзартусыз бір реттік төлем. «СБП арқылы төлеу» түймесін басу арқылы пайдаланушы келісімін қабылдайсыз. Төлем Platega қорғалған бетінде ашылады; комиссия болуы мүмкін жалпы сома банкте растағанға дейін көрсетіледі.';

  @override
  String get checkoutUnavailable =>
      'СБП қолжетімділігін растау мүмкін болмады. Байланысты тексеріп, төлем қолжетімділігін жаңартыңыз.';

  @override
  String get checkoutRetryAvailability => 'СБП қолжетімділігін тексеру';

  @override
  String get checkoutCheck => 'Төлемді тексеру';

  @override
  String get checkoutContinue => 'Осы төлемге оралу';

  @override
  String get checkoutChooseAgain => 'Тарифті қайта таңдау';

  @override
  String get checkoutPaid => 'Төлем расталды. Премиум аккаунтыңызға қосылды.';

  @override
  String get checkoutReturn =>
      'Телефоныңызда қолданбаны ашып, жоғарыда көрсетілген аккаунтқа кіріңіз. Интернетке қосылғанда мәртебе автоматты түрде жаңарады. Бұл бетті жабуға болады.';

  @override
  String get checkoutCanceled =>
      'Бұл төлем аяқталмаған немесе қайтарылған. Ақша есептен шығарылса, қайта төлемес бұрын тапсырыс нөмірімен қолдау қызметіне хабарласыңыз.';

  @override
  String get checkoutCheckFailed =>
      'Төлемді тексеру мүмкін болмады. Интернетті тексеріп, төлемді бастаған аккаунтқа кіргеніңізге көз жеткізіңіз. Нәтиже тексерілгенше қайта төлемеңіз.';

  @override
  String get checkoutCreateRetry =>
      'Төлем сұрауының нәтижесін алу мүмкін болмады. Тариф пен пошта сақталды: төлемді қалпына келтіру үшін сол сұрауды қайталаңыз. Мәселе шешілмесе, қолдау қызметіне хабарласыңыз.';

  @override
  String get checkoutRetryCreate => 'Сол сұрауды қайталау';

  @override
  String get checkoutSupport => 'Төлем бойынша қолдау';

  @override
  String checkoutOrder(String order) {
    return 'Тапсырыс: $order';
  }

  @override
  String get checkoutDurationWeek => '7 күндік қолжетімділік';

  @override
  String get checkoutDurationMonth => '30 күндік қолжетімділік';

  @override
  String get checkoutDurationQuarter => '90 күндік қолжетімділік';

  @override
  String get checkoutDurationHalfYear => '180 күндік қолжетімділік';

  @override
  String get paywallEveryMonth => 'ай сайын';

  @override
  String get paywallEveryHalfYear => 'әр 6 ай сайын';

  @override
  String get checkoutYandex => 'Яндекс ID';

  @override
  String get checkoutTabAccount => 'Кіру';

  @override
  String get checkoutTabPayment => 'Төлем';

  @override
  String get checkoutTabDone => 'Дайын';

  @override
  String get checkoutSignInTitle => 'Аккаунтыңызға кіріңіз';

  @override
  String get checkoutSignInSubtitle =>
      'Қолданбада пайдаланатын аккаунтты таңдаңыз.';

  @override
  String get checkoutWaitingTitle => 'Төлемді тексеріп жатырмыз';

  @override
  String get checkoutIssueTitle => 'Төлем күйін тексеріңіз';

  @override
  String get checkoutWaitingSubtitle =>
      'Төлем тексерілгеннен кейін нәтиже осы жерде көрсетіледі.';

  @override
  String get checkoutAccountPaid => 'Премиум қосылған аккаунт';

  @override
  String checkoutStageLabel(int step, String title) {
    return '3 қадамның $step-қадамы: $title';
  }

  @override
  String get checkoutStageCompleted => 'Аяқталды';

  @override
  String get referralSettingsTitle => 'Дос шақыру';

  @override
  String get referralSettingsSubtitle => 'Екеуіңізге де 2 күн Премиум';

  @override
  String get referralPlansTitle => 'Промокод енгізу';

  @override
  String get referralPlansSubtitle => 'Досыңыздың коды немесе акция коды';

  @override
  String get referralModalTitle => 'Екеуіңізге де 2 күн Премиум';

  @override
  String referralEqualReward(int days) {
    return 'Досыңыз кодты қолданса, екеуіңізге де $days күн Премиум беріледі.';
  }

  @override
  String referralRules(int inviter, int friend) {
    return 'Досыңыз кодты қолданса, сізге $inviter күн, оған $friend күн Премиум беріледі.';
  }

  @override
  String get referralYourCode => 'Сіздің кодыңыз';

  @override
  String get referralCopyCode => 'Кодты көшіру';

  @override
  String get referralShareButton => 'Шақыруды жіберу';

  @override
  String get referralInviteCopied => 'Шақыру көшірілді';

  @override
  String referralStatsInvited(int count) {
    return 'Кодты қолданғандар: $count';
  }

  @override
  String referralStatsDays(int days) {
    return 'Берілді: $days күн';
  }

  @override
  String get referralEnterCodeTitle => 'Досыңыздың коды';

  @override
  String get referralEnterCodeHint => 'Код немесе сілтеме';

  @override
  String get referralCodeOnce => 'Бір аккаунтқа бір код';

  @override
  String get referralActivateButton => 'Іске қосу';

  @override
  String get referralActivating => 'Іске қосылуда…';

  @override
  String referralSuccessDays(int days, String code) {
    return '«$code» промокоды бойынша $days күн қосылды';
  }

  @override
  String get referralSignInRequired => 'Аккаунтқа кіріп, қайталап көріңіз.';

  @override
  String get referralSignInButton => 'Код алу үшін кіріңіз';

  @override
  String get referralErrorSelf =>
      'Бұл сіздің кодыңыз. Досыңыздың кодын енгізіңіз.';

  @override
  String get referralErrorAlreadyUsed =>
      'Шақыру кодын бұрын қолданып қойғансыз.';

  @override
  String get referralErrorNotFound => 'Код табылмады. Кодты тексеріңіз.';

  @override
  String get referralErrorInvalid =>
      'Кодты латын әріптерімен енгізіңіз немесе шақыру сілтемесін қойыңыз.';

  @override
  String get referralErrorRateLimited =>
      'Әрекет тым көп. Кейінірек қайталаңыз.';

  @override
  String get referralClaimPending =>
      'Сыйлық әлі есептеліп жатыр. Кейін осы кодпен қайта көріңіз.';

  @override
  String get referralClaimError =>
      'Кодты тексеру мүмкін болмады. Қайта көріңіз.';

  @override
  String referralShareText(String code, String link, int days) {
    return 'Ресейдің жол қозғалысы ережелері: $code коды арқылы $days күн Премиум алыңыз. Кодты қолданба баптауларында енгізіңіз немесе сілтемені ашыңыз: $link';
  }

  @override
  String get referralCodeCopied => 'Код көшірілді';

  @override
  String get referralCopyError => 'Көшіру мүмкін болмады';

  @override
  String get referralLoadError => 'Кодыңызды жүктеу мүмкін болмады';

  @override
  String get referralRetryButton => 'Қайталау';

  @override
  String get promoTitle => 'Промокод енгізу';

  @override
  String get promoFieldTitle => 'Промокод';

  @override
  String get promoDescription => 'Досыңыздың коды немесе акция коды';

  @override
  String get promoTerms =>
      'Дос кодын тіркелгеннен кейінгі алғашқы 7 күнде бір рет қолдануға болады.';

  @override
  String get promoReferralTerms =>
      'Досыңыз кодты тіркелгеннен кейінгі алғашқы 7 күнде белсендіре алады. Бір аккаунтқа бір дос коды.';

  @override
  String get promoReferralIneligible =>
      'Дос кодын тіркелгеннен кейінгі алғашқы 7 күнде ғана қолдануға болады.';

  @override
  String get promoUnavailable => 'Бұл промокод қазір қолжетімсіз.';

  @override
  String get promoExpired => 'Промокодтың мерзімі аяқталды.';

  @override
  String get promoNotStarted => 'Акция әлі басталған жоқ.';

  @override
  String get promoExhausted => 'Бұл промокодты белсендіру лимиті таусылды.';

  @override
  String get promoAlreadyApplied =>
      'Бұл код бұрын белсендірілген. Қосымша күндер қайта есептелмейді.';

  @override
  String get appName => 'Ресей ЖҚЕ 2027';

  @override
  String roadSignsFolkPrompt(String name) {
    return 'Қай белгіні халық арасында «$name» деп атайды?';
  }

  @override
  String roadSignsTitlePrompt(String title) {
    return 'Осы белгілердің қайсысы — «$title»?';
  }

  @override
  String roadSignsMeaningPrompt(String meaning) {
    return 'Қай белгі «$meaning» дегенді білдіреді?';
  }

  @override
  String get roadSignsMeaning2_1 =>
      'Реттелмейтін қиылыстардан басымдықпен өту құқығын береді';

  @override
  String get roadSignsMeaning2_2 =>
      'Басымдық берілген жолдың аяқталғанын білдіреді';

  @override
  String get roadSignsMeaning2_4 =>
      'Қиылысатын жолдағы көлік құралдарына жол беруді міндеттейді';

  @override
  String get roadSignsMeaning2_5 =>
      'Тоқтау сызығының алдында толық тоқтауды міндеттейді';

  @override
  String get roadSignsMeaning2_6 =>
      'Қарсы қозғалысқа кедергі келтіретін болса, жолдың тар бөлігіне кіруге тыйым салады';

  @override
  String get roadSignsMeaning2_7 =>
      'Жолдың тар бөлігінде қарсы келе жатқан көліктерге қатысты басымдық береді';

  @override
  String get roadSignsMeaning3_1 =>
      'Барлық көлік құралдарының осы бағытта кіруіне тыйым салады';

  @override
  String get roadSignsMeaning3_2 =>
      'Барлық көлік құралдарының екі бағытта да жүруіне тыйым салады';

  @override
  String get roadSignsMeaning3_3 =>
      'Барлық механикалық көлік құралдарының жүруіне тыйым салады';

  @override
  String get roadSignsMeaning3_4 =>
      'Рұқсат етілген ең жоғары массасы 3,5 т-дан асатын жүк көліктерінің жүруіне тыйым салады';

  @override
  String get roadSignsMeaning3_5 =>
      'Кез келген түрдегі мотоциклдердің жүруіне тыйым салады';

  @override
  String get roadSignsMeaning3_6 =>
      'Барлық тракторлар мен өздігінен жүретін машиналардың жүруіне тыйым салады';

  @override
  String get roadSignsMeaning3_7 =>
      'Тіркемесі бар жүк көліктері мен тракторлардың жүруіне, сондай-ақ сүйретуге тыйым салады';

  @override
  String get roadSignsMeaning3_10 =>
      'Жаяу жүргіншілер мен жеке мобильділік құралдарын пайдаланушылардың жүруіне тыйым салады';

  @override
  String get roadSignsMeaning3_18_1 =>
      'Жолдардың ең жақын қиылысында оңға бұрылуға тыйым салады';

  @override
  String get roadSignsMeaning3_18_2 =>
      'Жолдардың ең жақын қиылысында солға бұрылуға тыйым салады';

  @override
  String get roadSignsMeaning3_19 =>
      'Тек кері бұрылуға тыйым салады, солға бұрылуға рұқсат етіледі';

  @override
  String get roadSignsMeaning3_20 =>
      'Баяу жүретін және екі дөңгелекті көліктерден басқа көліктерді басып озуға тыйым салады';

  @override
  String get roadSignsMeaning3_22 =>
      'Массасы 3,5 т-дан асатын жүк көліктерінің кез келген көлікті басып озуына тыйым салады';

  @override
  String get roadSignsMeaning3_24 =>
      'Белгіде көрсетілген жылдамдықтан асыруға тыйым салады';

  @override
  String get roadSignsMeaning3_27 =>
      'Тоқтауға да, тұраққа қоюға да тыйым салады';

  @override
  String get roadSignsMeaning3_28 =>
      'Тұраққа қоюға тыйым салады, қысқа уақытқа тоқтауға рұқсат етіледі';

  @override
  String get roadSignsMeaning4_1_1 => 'Тек тура жүруді міндеттейді';

  @override
  String get roadSignsMeaning4_1_2 => 'Тек оңға бұрылуды міндеттейді';

  @override
  String get roadSignsMeaning4_1_3 =>
      'Тек солға немесе кері бұрылуды міндеттейді';

  @override
  String get roadSignsMeaning4_1_4 => 'Тек тура немесе оңға жүруді міндеттейді';

  @override
  String get roadSignsMeaning4_1_5 =>
      'Тек тура жүруді, солға немесе кері бұрылуды міндеттейді';

  @override
  String get roadSignsMeaning4_1_6 =>
      'Тек оңға, солға немесе кері бұрылуды міндеттейді';

  @override
  String get roadSignsMeaning4_2_1 =>
      'Кедергіні тек оң жағынан айналып өтуге рұқсат береді';

  @override
  String get roadSignsMeaning4_2_2 =>
      'Кедергіні тек сол жағынан айналып өтуге рұқсат береді';

  @override
  String get roadSignsMeaning4_2_3 =>
      'Кедергіні кез келген жағынан айналып өтуге рұқсат береді';

  @override
  String get roadSignsMeaning4_3 =>
      'Шеңбер бойымен көрсеткілер бағытында жүруді міндеттейді';

  @override
  String get roadSignsMeaning4_6 =>
      'Белгіде көрсетілген жылдамдықтан төмен жүруге тыйым салады';

  @override
  String get roadSignsMeaning5_1 =>
      'Жеңіл көліктерге ең жоғары жылдамдық режимі белгіленген жолды білдіреді';

  @override
  String get roadSignsMeaning5_3 =>
      'Тек автомобильдерге, автобустарға және мотоциклдерге арналған жолды білдіреді';

  @override
  String get roadSignsMeaning5_5 =>
      'Бүкіл ені бойынша қозғалыс бір бағытта жүретін жолды білдіреді';

  @override
  String get roadSignsMeaning5_11_1 =>
      'Маршруттық көліктерге арналған қарсы бағыттағы жолағы бар жолды білдіреді';

  @override
  String get roadSignsMeaning5_14_1 =>
      'Маршруттық көліктерге арналған арнайы жолақты білдіреді';

  @override
  String get roadSignsMeaning5_19_1 =>
      'Жаяу жүргіншілердің жолды кесіп өтуіне арналған жерүсті өткелін білдіреді';

  @override
  String get roadSignsMeaning5_20 =>
      'Жасанды кедір-бұдырдың нақты шекараларын білдіреді';

  @override
  String get roadSignsMeaning5_21 =>
      'Жаяу жүргіншілерге қатысты ерекше тәртібі бар аумаққа кіруді білдіреді';

  @override
  String get roadSignsMeaning5_27 =>
      'Тұраққа қоюға тыйым салынған аймақтың басталуын білдіреді';

  @override
  String get roadSignsMeaning5_31 =>
      'Ең жоғары жылдамдық шектелген аймақтың басталуын білдіреді';

  @override
  String get roadSignsMeaning6_4 =>
      'Көліктерді тұраққа қоюға арналған алаңды білдіреді';

  @override
  String get roadSignsMeaning6_8_1 => 'Өтпелі жолы жоқ жолды білдіреді';

  @override
  String get roadSignsMeaning6_16 =>
      'Бағдаршам немесе реттеуші алдында тоқтайтын орынды көрсетеді';

  @override
  String get roadSignsMeaning8_8 =>
      'Қызметтердің тек ақылы түрде көрсетілетінін білдіреді';

  @override
  String get supportAttachmentSticker => '[Стикер]';

  @override
  String get supportAttachmentVoice => '[Дауыстық хабарлама]';

  @override
  String get supportAttachmentDocument => '[Құжат]';

  @override
  String get supportAttachmentOther => '[Тіркеме]';

  @override
  String get homeWidgetName => 'Оқу сериясы';

  @override
  String get homeWidgetDescription =>
      'Басты экранда қазіргі серия мен жеке рекордыңызды көріңіз.';

  @override
  String get homeWidgetCurrent => 'Қатарынан күн';

  @override
  String get homeWidgetBest => 'Рекорд күн';

  @override
  String get homeWidgetDone => 'Бүгін орындалды';

  @override
  String get homeWidgetContinue => 'Бүгін серияны жалғастыр';

  @override
  String get homeWidgetStart => 'Жаңа серияны баста';

  @override
  String get homeWidgetFlameName => 'Серия · Жалын';

  @override
  String get homeWidgetFlameDescription =>
      'Қатарынан оқыған күндеріңіз бен жеке рекордыңыз. Кең виджетте соңғы жеті күндегі сабақтар белгіленеді.';

  @override
  String get homeWidgetMinimalName => 'Серия · Минимал';

  @override
  String get homeWidgetMinimalDescription =>
      'Ықшам серия мен рекорд. Сабақтан кейін фон өзгереді.';

  @override
  String get homeWidgetRecordName => 'Серия · Рекорд';

  @override
  String get homeWidgetRecordDescription =>
      'Серия, рекорд және прогресс. Бүгін оқысаңыз, фон қызғылт сары болады.';

  @override
  String get addToFavorites => 'Таңдаулыларға қосу';

  @override
  String get removeFromFavorites => 'Таңдаулылардан алып тастау';

  @override
  String get gamePaintGoldMetallic => 'алтын металлик';

  @override
  String get gamePaintCarbon => 'карбон';

  @override
  String get gamePaintRuby => 'рубин';

  @override
  String gameGaragePaintSeasonHint(int rank) {
    return 'Маусымның үздік $rank-тігінде ашылады';
  }

  @override
  String get ratingLeagueCadet => 'Курсант';

  @override
  String get ratingLeagueDriver => 'Жүргізуші';

  @override
  String get ratingLeagueConfident => 'Сенімді';

  @override
  String get ratingLeaguePro => 'Профи';

  @override
  String get ratingLeagueInstructor => 'Инструктор';

  @override
  String get ratingLeagueLegend => 'ЖҚЕ аңызы';

  @override
  String get gameRankPending =>
      'Ойын ұпайлары жіберіледі. Қайтадан автоматты түрде жібереміз.';

  @override
  String get gameRankUnverified =>
      'Соңғы ойын нәтижесі құрылғыда сақталды, бірақ рейтингке кірмеді.';

  @override
  String get ratingTitle => 'Рейтинг';

  @override
  String get ratingTabLeague => 'Лига';

  @override
  String get ratingTabSeason => 'Маусым';

  @override
  String get ratingTabSchool => 'Менің тобым';

  @override
  String ratingSeasonTitle(String season) {
    return 'Маусым · $season';
  }

  @override
  String get ratingHallOfFame => 'Даңқ залы';

  @override
  String get ratingHallOfFameEmpty =>
      'Даңқ залы алғашқы маусым аяқталған соң ашылады';

  @override
  String ratingDailyProgress(String points, int runs, int percent) {
    return 'Бүгін: $points · Ойындар $runs/4 ($percent%)';
  }

  @override
  String get ratingComboDone => 'Күн комбосы ✓';

  @override
  String get ratingComboPending => 'Күн комбосы: оқу + ойын (+150)';

  @override
  String get ratingZonePromote => 'Жоғарылау аймағы';

  @override
  String get ratingZoneStay => 'Лиганы сақтау';

  @override
  String get ratingZoneDemote => 'Төмендеу аймағы';

  @override
  String get ratingCohortJoinHint =>
      'Осы аптаның рейтингіне кіру үшін билет шешіңіз немесе ойын ойнаңыз.';

  @override
  String get ratingModeWeek => 'Апта';

  @override
  String get ratingModeMonth => 'Ай';

  @override
  String get ratingSchoolEmpty =>
      'Автомектеп тобында бұл аптада әзірге ұпай жоқ';

  @override
  String get ratingGuestTitle => 'ЖҚЕ лигаларында жарысыңыз';

  @override
  String get ratingGuestHint =>
      'Ойындар мен билеттерден ұпай жинау, лигаларға көтерілу және сыйлық алу үшін кіріңіз';

  @override
  String get ratingSignInAction => 'Кіру және бастау';

  @override
  String get ratingHowItWorks => 'Ұпай қалай есептеледі';

  @override
  String get ratingRulesTitle => 'Рейтинг ережелері';

  @override
  String get ratingRulesBody =>
      '• Оқу: жаңа сұрақтар (+15), билеттер (+120 / +250), қатемен жұмыс (+30) және емтихан (+250 / +400).\n• Ойындар: раундтар үшін ұпай (тәулігіне 2 500-ге дейін).\n• Бонустар: +150 «Күн комбосы» (оқу + ойын) және ×1.30 дейінгі серия.\n• Лигалар мен маусым: апта сайынғы 6 лига; маусым ай сайын өтеді.';

  @override
  String get ratingSeasonRewardsTitle => 'Маусымның үздік 5-тігіне сыйлықтар';

  @override
  String get ratingSeasonRewardsSubtitle =>
      'Сыйлықтар ай соңында беріледі; апталық лигаларда жүлде жоқ';

  @override
  String get ratingSeasonRewardsTop3Places => '1–3 орын';

  @override
  String get ratingSeasonRewardsTop3Desc =>
      'Даңқ залының «Үздік-3» белгісі және 3 Гараж түсі: алтын, карбон, рубин';

  @override
  String get ratingSeasonRewardsTop5Places => '4–5 орын';

  @override
  String get ratingSeasonRewardsTop5Desc =>
      'Даңқ залының «Үздік-5» белгісі және 2 Гараж түсі: алтын мен карбон';

  @override
  String get ratingResultSeasonBadgeTop3 => 'Даңқ залының «Үздік-3» белгісі';

  @override
  String get ratingResultSeasonBadgeTop5 => 'Даңқ залының «Үздік-5» белгісі';

  @override
  String get ratingResultWeekTitle => 'Апта қорытындысы';

  @override
  String get ratingResultSeasonTitle => 'Маусым қорытындысы';

  @override
  String ratingResultPromoted(String league) {
    return 'Жоғарылау! Жаңа лига — «$league»';
  }

  @override
  String ratingResultStayed(String league) {
    return 'Сіз «$league» лигасында қалдыңыз';
  }

  @override
  String ratingResultDemoted(String league) {
    return '«$league» лигасына өту';
  }

  @override
  String ratingResultSoftReset(String league) {
    return 'Жаңа ай! Маусым «$league» лигасынан басталады';
  }

  @override
  String ratingResultPlace(int rank, int total) {
    return '$total ішінен $rank-орын';
  }

  @override
  String get ratingResultMedalGold => 'Аптаның алтын медалі';

  @override
  String get ratingResultMedalSilver => 'Аптаның күміс медалі';

  @override
  String get ratingResultMedalBronze => 'Аптаның қола медалі';

  @override
  String ratingResultFuelBoost(int hours) {
    return '«Тірі қала» шексіздігі $hours сағатқа';
  }

  @override
  String ratingResultPaintUnlocked(String paint) {
    return 'Гаражда жаңа түс ашылды: $paint';
  }

  @override
  String get ratingResultContinue => 'Керемет!';

  @override
  String get ratingProfileCardTitle => 'Лига және жүлделер';

  @override
  String ratingMedalsSummary(int gold, int silver, int bronze) {
    return 'Медальдар: 🥇 $gold · 🥈 $silver · 🥉 $bronze';
  }

  @override
  String ratingBestSeasonRank(int rank) {
    return 'Үздік маусым: #$rank';
  }

  @override
  String ratingFuelBoostBadge(int hours) {
    return 'Шексіз отын: тағы $hours сағ';
  }

  @override
  String ratingHomeLeaguePlace(String league, int rank) {
    return '$league · #$rank';
  }

  @override
  String ratingHomeLeagueStart(String league) {
    return '«$league» лигасы';
  }

  @override
  String get ratingReminderTitle => 'Апта финалы жақындады!';

  @override
  String get ratingReminderBodyPromote =>
      'Аяқталуына 4 сағаттан аз қалды — жоғарылау аймағына жақынсыз!';

  @override
  String ratingReminderBodyDemote(String league) {
    return 'Аяқталуына 4 сағаттан аз қалды — «$league» лигасындағы орныңызды сақтаңыз!';
  }

  @override
  String get settingsRatingReminders => 'Апталық рейтинг еске салғыштары';

  @override
  String get settingsRatingRemindersHint =>
      'Жексенбі кешке лига шекарасына жақын болсаңыз ескертеді';

  @override
  String ratingPointsToast(int points) {
    return 'Рейтингке +$points';
  }

  @override
  String ratingTodayPoints(String points) {
    return 'Бүгін: +$points';
  }

  @override
  String get ratingComboShort => 'Комбо +150';

  @override
  String ratingEndsInDaysHours(int days, int hours) {
    return '$days к. $hours с.';
  }

  @override
  String ratingEndsInHours(int hours) {
    return '$hours с.';
  }

  @override
  String get ratingTop5Prizes => 'Үздік 5 жүлдесі';

  @override
  String get ratingRuleStudyTitle => 'Оқу';

  @override
  String get ratingRuleStudyDesc =>
      'Жаңа сұрақтар (+15), билеттер (+120 / +250), қателер (+30) және емтихан (+250 / +400)';

  @override
  String get ratingRuleGamesTitle => 'Ойындар';

  @override
  String get ratingRuleGamesDesc =>
      '«Тірі қала» мен мини-ойындардағы ұпай — тәулігіне 2 500-ге дейін';

  @override
  String get ratingRuleBonusTitle => 'Комбо мен серия';

  @override
  String get ratingRuleBonusDesc =>
      'Бір күнде оқу мен ойын үшін +150 және ×1.3 дейінгі серия бонусы';

  @override
  String get ratingRuleLeaguesTitle => 'Лигалар мен маусым';

  @override
  String get ratingRuleLeaguesDesc =>
      'Апта сайын 6 лига. Айдың үздік 5-тігіне Даңқ залы белгісі мен Гараж түстері';

  @override
  String get ratingMetricPlace => 'Орын';

  @override
  String get ratingMetricCombo => 'Комбо';

  @override
  String get ratingMetricFuel => 'Отын';

  @override
  String get ratingMetricTimeLeft => 'Аяқталуы';

  @override
  String get ratingWeeklyPointsHeader => 'Апталық ұпай';

  @override
  String get ratingWeekScoreLabel => 'апта ішінде';

  @override
  String get ratingSeasonScoreLabel => 'маусымда';

  @override
  String ratingEndsInDays(int days) {
    return '$days к.';
  }

  @override
  String ratingFuelBoostShort(int hours) {
    return '$hours с';
  }

  @override
  String ratingLeagueOfTotal(int tier, int total) {
    return '$tier / $total';
  }

  @override
  String get ratingRuleNewQuestions => 'Жаңа сұрақтар';

  @override
  String get ratingRuleTicketsPass => 'Билет / қатесіз';

  @override
  String get ratingRuleMistakeFix => 'Қатемен жұмыс';

  @override
  String get ratingRuleExamPass => 'Емтихан / қатесіз';

  @override
  String get ratingRuleGamesCap => 'Күніне 2 500 дейін';

  @override
  String get ratingRuleComboLabel => 'Оқу + ойын';

  @override
  String get ratingRuleStreakLabel => 'Күндер сериясы';

  @override
  String get ratingRuleStreakValue => '×1.3 дейін';

  @override
  String get ratingRuleLeaguesWeekly => '6 лига';

  @override
  String get ratingRuleLeaguesWeeklyValue => 'апта сайын';

  @override
  String get ratingRuleSeasonTop5 => 'Маусым · Үздік 5';

  @override
  String get ratingRuleSeasonTop5Value => 'белгі мен түстер';

  @override
  String get ratingRewardTop3Badge => 'Үздік 3 белгісі';

  @override
  String get ratingRewardTop5Badge => 'Үздік 5 белгісі';

  @override
  String get ratingRuleGamesAndBonuses => 'Ойындар мен бонустар';

  @override
  String get lavaSubscribe =>
      'Lava.top арқылы автоматты түрде ұзартылатын жазылым';

  @override
  String get lavaOn => 'Автоматты ұзарту қосулы';

  @override
  String get lavaOff => 'Автоматты ұзарту өшірулі';

  @override
  String get lavaStop => 'Автоматты ұзартуды өшіру';

  @override
  String get lavaConfirm => 'Автоматты ұзартуды өшіресіз бе?';

  @override
  String get lavaUnknown =>
      'Қайталап көріңіз немесе Lava.top сайтындағы «Менің сатып алуларым» бөлімінде автоматты ұзартуды өшіріңіз.';

  @override
  String get lavaKeep => 'Өзгертпеу';

  @override
  String get lavaConfirmAction => 'Автоматты ұзартуды өшіру';

  @override
  String lavaRetain(String date) {
    return 'Бұдан былай төлем алынбайды. Премиум $date дейін сақталады.';
  }

  @override
  String lavaNext(String date) {
    return 'Келесі төлем — $date';
  }

  @override
  String lavaMonthly(String price) {
    return 'Айына $price';
  }

  @override
  String lavaPeriod(String price, int days) {
    return 'Әр $days күн сайын $price';
  }

  @override
  String get lavaChecking => 'Жазылым деректері жүктелуде…';

  @override
  String get lavaStopping => 'Автоматты ұзарту өшірілуде…';

  @override
  String get lavaUnconfirmed => 'Өшіру расталмады';

  @override
  String get lavaRetry => 'Қайталау';

  @override
  String get lavaErrorTitle => 'Жазылым күйі қолжетімсіз';

  @override
  String get lavaManage => 'Жазылымды басқару';

  @override
  String get subscriptionSupportAction => 'Қолдау қызметі';

  @override
  String get subscriptionStatusActive => 'Белсенді';

  @override
  String subscriptionUntilDate(String date) {
    return '$date дейін';
  }

  @override
  String get subscriptionNoRenewalTitle => 'Автоматты ұзарту жоқ';

  @override
  String get subscriptionNoRenewalNote => 'Бұдан былай төлем алынбайды';

  @override
  String get subscriptionStoreHintApple =>
      'Жазылымды Apple ID баптауларында басқаруға болады';

  @override
  String get subscriptionStoreHintGoogle =>
      'Жазылымды Google Play ішінде басқаруға болады';

  @override
  String gameGaragePaintLeagueHint(String league) {
    return '«$league» лигасында ашылады';
  }

  @override
  String get ratingLeaguesAction => 'Лигалар';

  @override
  String get ratingLeaguesSheetTitle => 'Лигалар мен сыйлықтар';

  @override
  String ratingLeagueBannerMeta(int tier, int total, String timeLeft) {
    return '$tier/$total лига · $timeLeft';
  }

  @override
  String ratingLeagueStep(int tier) {
    return '$tier-лига';
  }

  @override
  String get ratingLeagueCurrentBadge => 'Қазір';

  @override
  String get ratingLeaguesResetNote =>
      'Қорытынды жексенбіде Мәскеу уақытымен 23:59-да шығады';

  @override
  String ratingPromoteToLeague(String league) {
    return '«$league» лигасына';
  }

  @override
  String ratingDemoteToLeague(String league) {
    return '«$league» лигасына түсу';
  }

  @override
  String get ratingStartWeekTitle => 'Алғашқы ұпайыңызды жинаңыз';

  @override
  String get ratingActionSolveTicket => 'Билет шешу';

  @override
  String get ratingActionPlay => 'Ойнау';

  @override
  String ratingShareRankText(
    int rank,
    String league,
    String appName,
    String url,
  ) {
    return 'Мен $appName қолданбасында «$league» лигасында $rank-орындамын! Басып озып көр: $url';
  }

  @override
  String ratingShareLeagueText(String league, String appName, String url) {
    return '$appName қолданбасында «$league» лигасында жарысамын! Қосыл: $url';
  }

  @override
  String ratingLeagueStepOfTotal(int tier, int total) {
    return 'Менің лигам · $tier/$total';
  }

  @override
  String ratingLeagueHeroHoldTop(int rank, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'үздік $count қатарында қалыңыз',
      one: 'бірінші орынды сақтаңыз',
    );
    return 'Сіз $rank-орындасыз. Келесі лигаға өту үшін $_temp0.';
  }

  @override
  String ratingLeagueHeroAimTop(int rank, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'үздік $count қатарына кіріңіз',
      one: 'бірінші орынға шығыңыз',
    );
    return 'Сіз $rank-орындасыз. Келесі лигаға өту үшін $_temp0.';
  }

  @override
  String ratingLeagueHeroDemote(int rank, int count) {
    return 'Сіз $rank-орындасыз. Лигада қалу үшін үздік $count қатарына кіріңіз.';
  }

  @override
  String ratingLeagueHeroMaxSafe(int rank) {
    return 'Ең жоғары лигада $rank-орындасыз.';
  }

  @override
  String get ratingLeagueRankUnavailable => 'Топтағы орныңыз әзірге белгісіз.';

  @override
  String get ratingLeagueHereBadge => 'Сіз осындасыз';

  @override
  String ratingLeagueGarageReward(String paint) {
    return 'Көлік түсі: $paint';
  }

  @override
  String get ratingLeagueRewardUnlocked => 'Ашылды';

  @override
  String get mobilePromoApply => 'Промокодты қолдану';

  @override
  String get mobilePromoApplied => 'Промокод қолданылды';

  @override
  String get mobilePromoRejected => 'Промокод осы тарифке қолданылмады';

  @override
  String get mobilePromoFormat =>
      '3–36 таңба — латын әріптері, сандар, - және _';

  @override
  String get mobileLocalCard => 'РФ картасы';

  @override
  String get mobileForeignCard => 'Шетел картасы';

  @override
  String get mobileSwitchCard => 'Картаны өзгерту';

  @override
  String get mobileSwitchNote =>
      'Ақша алынбаса, басқа картаны таңдаңыз. Алдыңғы шотты төлемеңіз.';

  @override
  String get mobileTitle => 'Премиумды қосу';

  @override
  String get mobileMonth => '1 ай';

  @override
  String get mobileHalfYear => '6 ай';

  @override
  String mobileSubscribe(String rate) {
    return 'Жазылу · $rate';
  }

  @override
  String get mobileRenewal => 'Автоматты ұзартуды профильде өшіруге болады';

  @override
  String get mobileProcessing => 'Төлемнің расталуын күтіп отырмыз';

  @override
  String get mobileShortWait => 'Тарифтер бірнеше секундтан кейін шығады';

  @override
  String get mobileRejected =>
      'Lava сұрауды қабылдамады. Чекке арналған поштаны тексеріңіз немесе басқа мекенжайды көрсетіңіз.';

  @override
  String get mobileLinkUnavailable => 'Lava төлем сілтемесін жібермеді';

  @override
  String get mobileActivating => 'Төлем расталды. Премиум қосылуда';

  @override
  String get mobileStatusDelayed => 'Күйі әзірге белгісіз. Қайта төлемеңіз.';

  @override
  String get mobileAlreadyPaid => 'Ақша алынса, қайта төлемеңіз.';

  @override
  String get mobileOpenError => 'Төлем бетін ашу мүмкін болмады';

  @override
  String get mobileUnavailable => 'Деректер жүктелмеді. Байланысты тексеріңіз.';

  @override
  String get mobilePriceChanged => 'Баға өзгерді. Тарифті тексеріңіз.';

  @override
  String get mobileFailed => 'Төлем өтпеді. Қайталап көріңіз.';

  @override
  String get mobileContinue => 'Төлемді жалғастыру';

  @override
  String get onboardingSkip => 'Өткізу';

  @override
  String get onboardingPlanSaveFailed => 'Оқу жоспарын сақтау мүмкін болмады.';

  @override
  String get onboardingContinue => 'Келесі';

  @override
  String get onboardingContinueFree => 'Премиумсыз жалғастыру';

  @override
  String onboardingStepSemantics(int step, int total) {
    return '$total қадамның $step-і';
  }

  @override
  String onboardingHeroTitle(String office) {
    return '$office теория емтиханын\nбірінші реттен тапсырыңыз';
  }

  @override
  String onboardingHeroSubtitle(int questions) {
    return 'Түсіндірмесі бар 2027 жылғы $questions сұрақ. Жарнамасыз.';
  }

  @override
  String get onboardingSmartTitle => 'Әлсіз тақырыптар\nбірден көрінеді';

  @override
  String onboardingSmartSubtitle(int topics) {
    return '$topics тақырып, қатемен жұмыс, 3D қала және 6 ойын.';
  }

  @override
  String get onboardingProgressExample => 'Прогресс үлгісі';

  @override
  String get onboardingTopicCrossroads => 'Жол қиылыстары';

  @override
  String get onboardingTopicRegulator => 'Реттеуші сигналдары';

  @override
  String get onboardingTopicParking => 'Тоқтау мен тұрақ';

  @override
  String get onboardingTopicSigns => 'Жол белгілері';

  @override
  String onboardingTopicScore(int done, int total) {
    return '$done / $total';
  }

  @override
  String get onboardingSetupTitle => 'Санат пен қарқын';

  @override
  String get onboardingSetupPaceOnlyTitle => 'Оқу қарқыны';

  @override
  String get onboardingCategorySection => 'Санат';

  @override
  String get onboardingCategoryAbTitle => 'A, B';

  @override
  String get onboardingCategoryAbSubtitle => 'Жеңіл көлік, мото';

  @override
  String get onboardingCategoryCdTitle => 'C, D';

  @override
  String get onboardingCategoryCdSubtitle => 'Жүк көлігі, автобус';

  @override
  String get onboardingPaceSection => 'Күндік уақыт';

  @override
  String onboardingPaceMinutes(int minutes) {
    return 'Күніне $minutes мин';
  }

  @override
  String get onboardingPaceCalmSub => '~4 апта';

  @override
  String get onboardingPaceOptimalSub => '~18 күн';

  @override
  String get onboardingPaceIntensiveSub => '~10 күн';

  @override
  String onboardingPlanReadyTitle(String date) {
    return 'Болжамды жоспар\n$date дейін';
  }

  @override
  String onboardingPlanReadySubtitle(String category, int minutes) {
    return '$category санаты · күніне $minutes мин';
  }

  @override
  String onboardingPlanReadyPaceOnlySubtitle(int minutes) {
    return 'Күніне $minutes мин';
  }

  @override
  String onboardingPlanItemTickets(int tickets, int questions) {
    return '2027 жылғы $tickets билет пен $questions сұрақ';
  }

  @override
  String onboardingPlanItemExam(String office, int extra) {
    return '$office емтиханының симуляциясы: әр қате үшін +$extra сұрақ';
  }

  @override
  String get onboardingPlanItemOffline =>
      'Билеттер офлайн және жарнамасыз қолжетімді';

  @override
  String get onboardingForecastToday => 'Бүгін';

  @override
  String get debugSection => 'Жөндеу';

  @override
  String get debugRestartOnboarding => 'Онбордингті алдын ала көру';
}
