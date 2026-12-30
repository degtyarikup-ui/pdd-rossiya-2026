// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get premiumTrialButton => 'Try 3 days free';

  @override
  String premiumTrialTerms(String price, String store) {
    return 'Free for 3 days, then $price every 3 months with automatic renewal. Cancel in advance in $store to avoid a charge.';
  }

  @override
  String get premiumOfferChanged =>
      'The offer has changed. Review the price and confirm again.';

  @override
  String premiumExistingOrder(String plan, String price) {
    return 'Existing order: $plan · $price';
  }

  @override
  String get exam => 'Exam';

  @override
  String get topics => 'Topics';

  @override
  String get tickets => 'Tickets';

  @override
  String get studyStatistics => 'Statistics';

  @override
  String statisticsCorrectOf(int count, int total) {
    return 'Correct $count of $total';
  }

  @override
  String get statisticsByDay => 'Daily answers';

  @override
  String statisticsPeriod(int days) {
    return '${days}d';
  }

  @override
  String statisticsPeriodTotal(int days) {
    return 'Last $days days';
  }

  @override
  String get statisticsToday => 'today';

  @override
  String get statisticsYesterday => 'yesterday';

  @override
  String get statisticsPassed => 'Passed';

  @override
  String statisticsTicket(int number) {
    return 'Ticket #$number';
  }

  @override
  String get statisticsAnswers => 'Answered';

  @override
  String statisticsAllTopics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All $count topics',
      one: 'All $count topic',
    );
    return '$_temp0';
  }

  @override
  String get statisticsWrong => 'Incorrect';

  @override
  String get statisticsUnanswered => 'Not answered';

  @override
  String get passedQuestions => 'questions passed';

  @override
  String get passedTickets => 'tickets passed';

  @override
  String get examReadiness => 'Readiness for the exam';

  @override
  String get training => 'Training';

  @override
  String get pdd => 'Traffic Rules';

  @override
  String get signs => 'Road Signs';

  @override
  String get video => 'Feed';

  @override
  String get rules => 'Rules';

  @override
  String get signsAndMarkup => 'Signs and markings';

  @override
  String get settings => 'Settings';

  @override
  String get showHint => 'Show hint';

  @override
  String get premiumBadgeShort => 'PRO';

  @override
  String get videoHint => 'Video explanation';

  @override
  String get videoHintShort => 'Video';

  @override
  String get aiTutorPremiumRequired => 'AI chat is available with Premium';

  @override
  String get videoHintPremiumRequired =>
      'Video explanations are available with Premium';

  @override
  String get videoHintSeek => 'Seek video';

  @override
  String get videoHintError => 'Video could not be played';

  @override
  String get videoHintPause => 'Pause';

  @override
  String get videoHintResume => 'Resume';

  @override
  String get comment => 'Comment';

  @override
  String get pddPoints => 'Traffic rules';

  @override
  String get myAnswers => 'My answers';

  @override
  String get favorites => 'Favorites';

  @override
  String get questionAddedToFavorites => 'Question added to Favorites';

  @override
  String get correctAnswer => 'Correct answer';

  @override
  String get yourAnswer => 'Your answer';

  @override
  String get ticket => 'ticket';

  @override
  String get question => 'question';

  @override
  String get goalText =>
      'As you learn, your progress will fill up. Your goal is to fill in all the tickets!';

  @override
  String get goalTextTopics =>
      'As you learn, your progress will fill in. Your goal is to complete all topics!';

  @override
  String get confirmAnswer => 'Answer';

  @override
  String get nextQuestion => 'Next question';

  @override
  String get resetStats => 'Reset statistics';

  @override
  String get resetStatsConfirm =>
      'Are you sure you want to reset all statistics?';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get cancel => 'Cancel';

  @override
  String get back => 'Back';

  @override
  String get category => 'Category';

  @override
  String get categoryAB => 'AB';

  @override
  String get categoryCD => 'CD';

  @override
  String get sound => 'Sound';

  @override
  String get examPassed => 'Exam passed!';

  @override
  String get examFailed => 'Exam failed';

  @override
  String get continueSession => 'Continue';

  @override
  String continueSessionSubtitle(String title, int index, int total) {
    return '$title · question $index of $total';
  }

  @override
  String get continueSessionDismiss => 'Remove';

  @override
  String get reportQuestionTooltip => 'Report an error';

  @override
  String get reportQuestionBody =>
      'What\'s wrong with this question? A typo, wrong answer, wrong picture - write in your own words.';

  @override
  String get reportQuestionHint =>
      'For example: there is a typo in the second answer';

  @override
  String get reportSend => 'Submit';

  @override
  String get reportSending => 'Sending…';

  @override
  String get reportSent => 'Thank you! Message sent';

  @override
  String get reportFailed => 'Failed to send. Check the Internet and try again';

  @override
  String get correctAnswers => 'Correct answers';

  @override
  String get wrongAnswers => 'Incorrect answers';

  @override
  String shareCardCorrectWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'correct',
      one: 'correct',
    );
    return '$_temp0';
  }

  @override
  String shareCardWrongWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mistakes',
      one: 'mistake',
    );
    return '$_temp0';
  }

  @override
  String get timeLeft => 'Time left';

  @override
  String get minutes => 'min';

  @override
  String get search => 'Search';

  @override
  String get noImage => 'No picture';

  @override
  String get mistakes => 'Mistakes';

  @override
  String progressRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions left until the exam',
      one: '$count question left until the exam',
    );
    return '$_temp0';
  }

  @override
  String get progressDone => 'passed';

  @override
  String get progressCorrect => 'correct';

  @override
  String get progressWrong => 'errors';

  @override
  String get progressTickets => 'tickets';

  @override
  String progressStreakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String progressRecord(int count) {
    return 'Record $count';
  }

  @override
  String get progressAllDone => 'All questions passed correctly';

  @override
  String get homePassedQuestions => 'Questions passed';

  @override
  String get homeCorrectSolved => 'Correctly solved';

  @override
  String get homePassedTickets => 'Tickets handed in';

  @override
  String examQuestionsBadge(int count) {
    return '$count questions';
  }

  @override
  String examMinutesBadge(int count) {
    return '$count minutes';
  }

  @override
  String examReadinessPercent(int percent) {
    return '$percent% Readiness for the exam';
  }

  @override
  String get streakStart => 'Start the series';

  @override
  String get streakStartHint =>
      'Start a training session or game today to light your flame';

  @override
  String streakDaysWord(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days in a row',
      one: 'day in a row',
    );
    return '$_temp0';
  }

  @override
  String get studentSchoolTitle => 'My driving school';

  @override
  String get studentSchoolJoinTitle => 'Join a group';

  @override
  String get studentSchoolTeacher => 'Instructor';

  @override
  String get studentSchoolName => 'Your name in the group';

  @override
  String get studentSchoolCode => 'Group code';

  @override
  String get studentSchoolFind => 'Find group';

  @override
  String get studentSchoolCodeHint => 'Code from your invitation';

  @override
  String get studentSchoolJoin => 'Join group';

  @override
  String get studentSchoolTransfer => 'Switch to this group';

  @override
  String studentSchoolTransferNote(String group) {
    return 'You will leave “$group”.';
  }

  @override
  String get studentSchoolConsent =>
      'Allow this school to see my study history, including answers and mock exams from before I joined.';

  @override
  String get studentSchoolJoined => 'You’re in the group';

  @override
  String get studentSchoolStudy => 'Continue studying';

  @override
  String get studentSchoolLeave => 'Leave group';

  @override
  String studentSchoolLeaveTitle(String group) {
    return 'Leave “$group”?';
  }

  @override
  String get studentSchoolLeaveNote =>
      'The school will lose access to your study history.';

  @override
  String get studentSchoolAnother => 'Enter another code';

  @override
  String get studentSchoolUnavailable =>
      'This invitation is no longer valid. Check the code or ask your instructor for a new link.';

  @override
  String get studentSchoolConflict =>
      'Your membership changed. Check the group and confirm again.';

  @override
  String get studentSchoolLimit =>
      'Too many attempts. Try again in five minutes.';

  @override
  String get studentSchoolAccount => 'PDD Russia account';

  @override
  String get studentSchoolNameRequired => 'Enter a name for the group roster.';

  @override
  String get schoolPortalLogin => 'Driving school portal';

  @override
  String get schoolPortalBrand => 'PDD Russia';

  @override
  String get schoolPortalEnter => 'Enter school portal';

  @override
  String get schoolPortalSwitch => 'Switch account';

  @override
  String get continueButton => 'Continue';

  @override
  String get streakBarrierLabel => 'Series';

  @override
  String get personalRecord => 'Personal best';

  @override
  String get streakTitle => 'Day streak';

  @override
  String get streakToday => 'Today counts';

  @override
  String get streakTodayPending => 'No activity yet today';

  @override
  String get streakNewRecord => 'New record';

  @override
  String streakNextGoal(int count, int goal) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more days to $goal',
      one: '$count more day to $goal',
    );
    return '$_temp0';
  }

  @override
  String get streakGoalReached => 'Every goal reached — keep the pace';

  @override
  String streakCalendarMonthActiveDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active days',
      one: '$count active day',
    );
    return '$_temp0';
  }

  @override
  String get streakCalendarPrevMonth => 'Previous month';

  @override
  String get streakCalendarNextMonth => 'Next month';

  @override
  String get streakCalendarToday => 'Today';

  @override
  String get streakCalendarStudied => 'Day studied';

  @override
  String get weekdayMon => 'Mon';

  @override
  String get weekdayTue => 'Tue';

  @override
  String get weekdayWed => 'Wed';

  @override
  String get weekdayThu => 'Thu';

  @override
  String get weekdayFri => 'Fri';

  @override
  String get weekdaySat => 'Sat';

  @override
  String get weekdaySun => 'Sun';

  @override
  String get linkOpenFailed => 'Failed to open link';

  @override
  String get telegramOpenFailed => 'Failed to open Telegram';

  @override
  String get techSupport => 'Technical support';

  @override
  String get termsOfUse => 'Terms of Use';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get preparation => 'Preparation';

  @override
  String get soundsAndNotificationsSection => 'Sounds and notifications';

  @override
  String get soundEffects => 'Sound effects';

  @override
  String get voicePremium => 'Premium narration';

  @override
  String get voicePremiumRequired => 'Narration is available with Premium';

  @override
  String get voiceSpeed => 'Narration speed';

  @override
  String get voiceSpeedHint => 'Hold to change speed';

  @override
  String voiceSpeedValue(String speed) {
    return 'Speed ${speed}x';
  }

  @override
  String get voiceSpeedDescription =>
      'Choose a comfortable pace. Your speed is saved for all questions.';

  @override
  String get voicePlaybackUnavailable =>
      'Narration could not be played. Please try again.';

  @override
  String get ticketCategorySetting => 'Category';

  @override
  String get ticketCategoryHint =>
      'A/B – cars and motorcycles, C/D – trucks and buses';

  @override
  String get dataSection => 'Data';

  @override
  String get resetStatsDetail =>
      'Both categories will lose answers, ticket progress, exam results, favorites, unfinished sessions and marathons. Study history, current and longest streaks and achievement statistics will also be cleared. The reset will apply to other devices after syncing.';

  @override
  String get reset => 'Reset';

  @override
  String get statsReset => 'Statistics reset';

  @override
  String get searchByQuestionOrTopic => 'Search by question or topic';

  @override
  String get emptyHere => 'Empty here for now';

  @override
  String get favoritesEmptyHint =>
      'Mark difficult questions with a star, and they will be collected in one place for quick review.';

  @override
  String get favoritesSearchEmpty =>
      'Nothing was found for this request. Try part of the question wording or the title of the topic.';

  @override
  String get favoritesSubtitle => 'Personal difficult questions';

  @override
  String favoritesCountHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '$count question',
    );
    return 'Currently in favorites: $_temp0. Use this mode as your personal study set before the exam.';
  }

  @override
  String get practiceAllFavorites => 'Go through all favorites';

  @override
  String get noTopic => 'No topic';

  @override
  String get favoriteQuestion => 'Favorite question';

  @override
  String ticketNumber(Object number) {
    return 'Ticket $number';
  }

  @override
  String get mistakesTitle => 'Working on errors';

  @override
  String get noMistakesYet => 'No errors yet';

  @override
  String get mistakesEmptyHint =>
      'When incorrect answers appear, here you can review errors and take general tests on weak topics.';

  @override
  String get repeatAllMistakes => 'Repeat all errors';

  @override
  String get mistakeReview => 'Error analysis';

  @override
  String get mistakeLabel => 'Error';

  @override
  String get mistakesSmartSectionTitle => 'Tests on frequent errors';

  @override
  String get frequentMistakesTestTitle => 'General test on frequent errors';

  @override
  String frequentMistakesTestSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '$count question',
    );
    return '$_temp0 — weak topics and similar situations';
  }

  @override
  String get frequentMistakesDrillTitle => 'Hardest questions over time';

  @override
  String frequentMistakesDrillSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '$count question',
    );
    return '$_temp0 you missed most often';
  }

  @override
  String get weakTopicsTitle => 'Weak topics';

  @override
  String get weakTopicsSubtitle => 'General tests on challenging rules';

  @override
  String weakTopicMistakeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errors',
      one: '$count error',
    );
    return '$_temp0';
  }

  @override
  String weakTopicTestMeta(int testCount, int totalCount) {
    return 'Test: $testCount of $totalCount';
  }

  @override
  String weakTopicFullTestMeta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Test: $count questions',
      one: 'Test: $count question',
    );
    return '$_temp0';
  }

  @override
  String showAllWeakTopics(int count) {
    return 'Show all topics ($count)';
  }

  @override
  String get hideExtraWeakTopics => 'Show less';

  @override
  String get currentMistakesTitle => 'Current errors';

  @override
  String get activeMistakesClearedTitle => 'Current errors cleared';

  @override
  String get activeMistakesClearedHint =>
      'Reinforce challenging topics with the general tests above.';

  @override
  String mistakeRepeatCount(int count) {
    return 'Errors: $count';
  }

  @override
  String questionsCountBadge(int count) {
    return '$count q.';
  }

  @override
  String get nothingFoundTryAnother => 'Nothing found. Try another word.';

  @override
  String get pddSearchEmpty =>
      'Nothing found. Try the section number or keyword.';

  @override
  String get onboardingTitle => 'What are you planning to ride?';

  @override
  String get categoryABDesc => 'car, motorcycle';

  @override
  String get categoryCDDesc => 'truck, bus';

  @override
  String get ttsAnswerOptions => 'Answer options';

  @override
  String get ttsAnswer => 'Answer';

  @override
  String get noQuestions => 'No questions';

  @override
  String get hint => 'Hint';

  @override
  String questionOfTotal(int current, int total) {
    return 'Question $current of $total';
  }

  @override
  String get finishButton => 'Complete';

  @override
  String get hideHint => 'Hide hint';

  @override
  String get myMistakes => 'My mistakes';

  @override
  String get noQuestionsToReview => 'No questions to review';

  @override
  String get examReview => 'Exam analysis';

  @override
  String get zoomIn => 'Enlarge';

  @override
  String get trainingResultPerfect => 'Not a single mistake - keep it up';

  @override
  String get trainingResultWithMistakes =>
      'Repeat the questions where you made mistakes';

  @override
  String get trainingRepeatMistakes => 'Repeat mistakes';

  @override
  String get done => 'Done';

  @override
  String get close => 'Close';

  @override
  String get next => 'Next';

  @override
  String get notAnsweredThisQuestion => 'You did not answer this question';

  @override
  String get description => 'Description';

  @override
  String get folkNameLabel => 'Common name';

  @override
  String get examAdditionalTitle => 'Additional questions';

  @override
  String examAdditionalQuestionOfTotal(int current, int total) {
    return 'Additional question $current of $total';
  }

  @override
  String get examFailedAdditional =>
      'You must answer every additional question correctly.';

  @override
  String examFailedLimit(int count) {
    return 'You exceeded the limit of $count mistakes.';
  }

  @override
  String get examResultTimeout => 'Time\'s up. Try again at a relaxed pace.';

  @override
  String get examResultPassed =>
      'Excellent result. You can secure it with tickets.';

  @override
  String get examResultFailed => 'Analyze mistakes and repeat weak points.';

  @override
  String valueOfTotal(int value, int total) {
    return '$value of $total';
  }

  @override
  String examFailedByBlock(int count) {
    return 'You made $count mistakes in the same topic block.';
  }

  @override
  String get examAdditionalBlock => 'Additional block';

  @override
  String examAdditionalBlockValue(int count, int errors) {
    return '$count questions, errors: $errors';
  }

  @override
  String get examTimeSpent => 'Time spent';

  @override
  String get examMainBlockErrors => 'Errors in the main block';

  @override
  String get backToTraining => 'Return to training';

  @override
  String get share => 'Share';

  @override
  String get copiedToClipboard => 'Copied to clipboard';

  @override
  String examShareText(
    String result,
    int correct,
    int total,
    String title,
    String url,
  ) {
    return '$result\nCorrect answers: $correct of $total\n\n$title\n$url';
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
    return 'My score in $game: $score';
  }

  @override
  String gameShareDetails(int correct, int total, int combo) {
    return 'Correct answers: $correct of $total · Best streak: ×$combo';
  }

  @override
  String gameShareDetailsCity(String distance, int correct, int total) {
    return 'Distance: $distance · Correct answers: $correct of $total';
  }

  @override
  String gameShareDetailsScoreOnly(int score) {
    return 'Score: $score';
  }

  @override
  String get notifStreakTitle1 => 'The series is under threat';

  @override
  String get notifStreakBody1 => 'Practice and keep the light burning 🔥';

  @override
  String get notifStreakTitle2 => 'You\'re too close to give up';

  @override
  String get notifStreakBody2 => 'Every day brings you closer to the exam';

  @override
  String get notifStreakTitle3 => '🔥 The light is about to go out';

  @override
  String get notifStreakBody3 => 'Come in and answer a couple of questions';

  @override
  String get notifStreakTitle4 => 'The day is almost over';

  @override
  String get notifStreakBody4 => 'And there was no training today';

  @override
  String get notifStreakTitle5 => 'Your record is at risk';

  @override
  String get notifStreakBody5 => 'Save it in one go';

  @override
  String get notifStreakTitle6 => 'The exam is closer than it seems';

  @override
  String get notifStreakBody6 => 'Practice today';

  @override
  String get notifChannelName => 'Series reminders';

  @override
  String get notifChannelDesc => 'So you don\'t lose your practice streak';

  @override
  String get dataLoadError =>
      'Failed to load data. Check your connection and try again.';

  @override
  String get themeSetting => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeChoose => 'Theme';

  @override
  String get notificationsSetting => 'Daily reminder';

  @override
  String get notificationsHint =>
      'Every day at 20:00, if you have not yet kept your streak today';

  @override
  String get game => 'Game';

  @override
  String get gameSimulator => '3D Simulator';

  @override
  String get gameLeaderboard => 'Leaderboard';

  @override
  String get gameScore => 'Score';

  @override
  String get gameDistance => 'Distance';

  @override
  String get gameOver => 'Run completed';

  @override
  String get gameRestart => 'Try again';

  @override
  String get gameExit => 'Exit';

  @override
  String get gameLeft => 'Left';

  @override
  String get gameRight => 'Right';

  @override
  String get gameGas => 'GAS';

  @override
  String get gameSpeedUnit => 'km/h';

  @override
  String get gameMeters => 'm';

  @override
  String get gameKilometers => 'km';

  @override
  String get gameSeconds => 's';

  @override
  String get gameMistake => 'Error';

  @override
  String get gameCorrect => 'Correct!';

  @override
  String get gameContinue => 'Continue driving';

  @override
  String get gameFinishRide => 'Finish run';

  @override
  String get gameResolving => 'Gas - drive · arrows - steer';

  @override
  String get gamesGarageTitle => 'Garage';

  @override
  String get gameCarMini => 'Mini';

  @override
  String get gamesGaragePreview => 'Garage preview';

  @override
  String get gamesGaragePreviewActual => 'Current progress';

  @override
  String get gamesGaragePreviewNew => 'New player';

  @override
  String get gamesGaragePreviewEarned => 'All standard cars';

  @override
  String gamesGarageDebugAnswers(int count) {
    return 'Correct city answers: $count';
  }

  @override
  String gamesGarageOdometer(String distance) {
    return 'Mileage: $distance';
  }

  @override
  String gamesGaragePaywallCar(String name) {
    return 'Unlock $name with Premium';
  }

  @override
  String get gamesGarageLocked => 'Locked';

  @override
  String get gamesGarageUnlockInCity => 'Correct answers in Living City';

  @override
  String get gamesGarageLoadFailed => 'Could not open the garage. Try again.';

  @override
  String get gamesGarageSave => 'Save';

  @override
  String get gamesGarageSaveFailed =>
      'Could not save your selection. Try again.';

  @override
  String get gameGarage => 'Select a car';

  @override
  String get gameCarHatch => 'Hatchback';

  @override
  String get gameCarSedan => 'Sedan';

  @override
  String get gameCarSuv => 'SUV';

  @override
  String get gameCarPickup => 'Pickup';

  @override
  String get gameCarCoupe => 'Coupe';

  @override
  String get gameCarWagon => 'Station wagon';

  @override
  String get gameCarCyber => 'Cybertruck';

  @override
  String get gamePaintRed => 'red';

  @override
  String get gamePaintBlue => 'blue';

  @override
  String get gamePaintGreen => 'green';

  @override
  String get gamePaintSand => 'sand';

  @override
  String get gamePaintWhite => 'white';

  @override
  String get gamePaintPink => 'pink';

  @override
  String get gamePaintLeopard => 'leopard print';

  @override
  String get gamePaintBlack => 'black';

  @override
  String get gamePaintSilver => 'silver';

  @override
  String get gamePaintOrange => 'orange';

  @override
  String get gamePaintPurple => 'purple';

  @override
  String get gamePaintTeal => 'turquoise';

  @override
  String get gamePaintYellow => 'yellow';

  @override
  String get gamePaintWine => 'burgundy';

  @override
  String get gamePaintGold => 'gold';

  @override
  String gameGarageNextCar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Next car in $count correct answers',
      one: 'Next car in $count correct answer',
    );
    return '$_temp0';
  }

  @override
  String get gameGaragePremiumCar =>
      'All cars and all colors are available with premium';

  @override
  String get gameAchievementsTitle => 'Achievements';

  @override
  String get gameAchievementsHint =>
      'Earn rewards with correct answers in Living City only.';

  @override
  String get gameUnlockCar => 'New car';

  @override
  String get gameUnlockPaint => 'New colour';

  @override
  String get gameSoundOn => 'Turn off game sounds';

  @override
  String get gameSoundOff => 'Turn on game sounds';

  @override
  String get gameVoiceOn => 'Turn off question narration';

  @override
  String get gameVoiceOff => 'Turn on question narration';

  @override
  String get gameVoiceUnavailable =>
      'No system voice is available for this language. Install a voice in your device settings.';

  @override
  String gameAchievementCount(int correct, int total) {
    return '$correct / $total';
  }

  @override
  String gameAchievementModel(String name) {
    return 'New car: $name';
  }

  @override
  String gameAchievementPaint(String name) {
    return 'New colour: $name';
  }

  @override
  String gameAchievementProgress(int correct, int total) {
    return 'Correct answers: $correct / $total';
  }

  @override
  String gameAchievementAnswers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count correct answers',
      one: '$count correct answer',
    );
    return '$_temp0';
  }

  @override
  String gameAchievementRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count correct answers until the next reward',
      one: '$count correct answer until the next reward',
    );
    return '$_temp0';
  }

  @override
  String get gameAchievementsComplete => 'All rewards earned';

  @override
  String get gameRevealPaintTitle => 'New colour!';

  @override
  String gameRevealPaintBody(String name) {
    return 'The $name colour is now available for every car.';
  }

  @override
  String get gamePaintAllCars => 'Unlocked colours are available for every car';

  @override
  String get gameRevealTitle => 'New car!';

  @override
  String get gameRevealTap => 'Tap the gate';

  @override
  String get gameRevealChoose => 'Select';

  @override
  String get gameRevealClose => 'Close';

  @override
  String get feedLockedTitle => 'The feed will open after logging in';

  @override
  String get feedLockedBody =>
      'Short cards with rules, signs and tips for every day. Sign in and your feed, activity series, and progress will be with you on any device.';

  @override
  String get feedSignIn => 'Sign in';

  @override
  String get gameSceneTitle => 'Weather and season';

  @override
  String get gameSceneWeather => 'Weather';

  @override
  String get gameSceneSeason => 'Time of year';

  @override
  String get gameSceneAuto => 'Auto';

  @override
  String get gameSceneClear => 'Clear';

  @override
  String get gameSceneOvercast => 'Cloudy';

  @override
  String get gameScenePrecip => 'Precipitation';

  @override
  String get gameSceneCalendar => 'By calendar';

  @override
  String get gameDebugUnlimitedFuel => 'Unlimited runs';

  @override
  String get gameDebugMenuTitle => 'Test notifications';

  @override
  String get gameDebugRewardCar => 'Show car';

  @override
  String get gameDebugRewardPaint => 'Show colour';

  @override
  String get gameDebugRewardQueue => 'Show queue';

  @override
  String get gameDebugRewardHint => 'Preview only — progress stays the same';

  @override
  String get gameDebugPerfShow => 'Show FPS and memory';

  @override
  String get gameDebugPerfHide => 'Hide FPS and memory';

  @override
  String get gameDebugTier => 'Graphics level';

  @override
  String get gameDebugTierHint =>
      'Auto picks by the GPU; “Low” simulates a budget phone (antialiasing applies after a restart)';

  @override
  String get gameDebugTierLow => 'Low';

  @override
  String get gameDebugTierMid => 'Medium';

  @override
  String get gameDebugTierHigh => 'High';

  @override
  String get gameDebugPerfMemoryFootprint => 'RAM';

  @override
  String gameDebugPerfObjects(int nodes, int resources) {
    return 'Nodes: $nodes; resources: $resources';
  }

  @override
  String gameDebugPerfRetained(int question, int scenes, int streets) {
    return 'Question: $question; retained scenes: $scenes, streets: $streets';
  }

  @override
  String get gameDebugPerf => 'Performance counter';

  @override
  String get gameDebugPerfHint =>
      'Frames per second, input delay, graphics load';

  @override
  String get gameDebugUnlimitedFuelHint => 'Runs are not used up';

  @override
  String get gameSceneSummer => 'Summer';

  @override
  String get gameSceneAutumn => 'Autumn';

  @override
  String get gameSceneWinter => 'Winter';

  @override
  String get gameCollision => 'Collision';

  @override
  String get gameOffroad => 'Curb · turn toward the road';

  @override
  String get gamePriorityViolation => 'You failed to give way';

  @override
  String get gameWrongManeuver =>
      'The maneuver does not correspond to the task';

  @override
  String get gameOncoming => 'Oncoming lane! Go back to the right';

  @override
  String get gameOneWayAgainst =>
      'One-way traffic! You are driving against traffic';

  @override
  String get gameRoadworksHit => 'You have entered a road work zone';

  @override
  String get gameCorrectAnswers => 'Correct answers';

  @override
  String gameAnswersOf(int correct, int total) {
    return '$correct from $total';
  }

  @override
  String get gameNoViolations => 'No violations';

  @override
  String get gameYourCar => 'Your car';

  @override
  String get gameSpeeding => 'Speeding';

  @override
  String get gameOvertakingProhibited => 'Overtaking is prohibited here';

  @override
  String get gameStopViolation => 'You have not stopped in the required place';

  @override
  String get gameRedLightViolation => 'Passing through a prohibitory signal';

  @override
  String get gameRailwayViolation =>
      'The crossing is closed - you cannot go around or exit';

  @override
  String get gamePedestrianYield => 'Give way to a pedestrian';

  @override
  String gameSpeedLimitLabel(int limit) {
    return 'Limit $limit km/h';
  }

  @override
  String get gameBrake => 'Brake · back when stopping';

  @override
  String get gameNewRecord => 'New record!';

  @override
  String gameBestScore(int score) {
    return 'Record $score';
  }

  @override
  String get gameGasHint => 'Press and hold - this is gas';

  @override
  String get gameWeeklyRating => 'Rating of the week';

  @override
  String get gameLobbyStart => 'Start run';

  @override
  String get gameLobbyContinue => 'Continue run';

  @override
  String get gameLobbyNewRun => 'New run';

  @override
  String get gameLobbyNewRunTitle => 'Start a new run?';

  @override
  String get gameLobbyNewRunBody =>
      'The current run will end and the new one will start from the first question.';

  @override
  String get gameLobbyNewRunConfirm => 'Start over';

  @override
  String get gameLobbyChangeCar => 'Change';

  @override
  String get gameLobbyRecord => 'Record';

  @override
  String get gameLobbyColour => 'Color';

  @override
  String get gameLobbyRating => 'Rating';

  @override
  String get gameLobbyColoursHint =>
      'Colours earned with correct answers in Living City are available for every car';

  @override
  String get gameRatingHint =>
      'Points from all games this week. The table shows the top 100.';

  @override
  String get gameRatingEmpty =>
      'No one has played this week yet. Be the first!';

  @override
  String get gameRatingUnavailable =>
      'Failed to load rating. Check the Internet.';

  @override
  String gameRatingStaleAt(String time) {
    return 'No connection. Showing the rating as of $time.';
  }

  @override
  String get gameRatingYou => 'You';

  @override
  String gameRatingRuns(int count) {
    return 'Games played: $count';
  }

  @override
  String gameRatingEndsIn(int days) {
    return 'Until the end of the week: $days days.';
  }

  @override
  String get gameAuthRequired => 'The game is available after logging in';

  @override
  String get gameAuthRequiredHint =>
      'Log in to accumulate points and participate in the weekly rating.';

  @override
  String get gameSignIn => 'Enter and drive';

  @override
  String gamePenaltyHint(int points) {
    return 'Violation: −$points points';
  }

  @override
  String get pddSettingsItem => 'Rules, signs and markings';

  @override
  String get gameLockedTitle => 'Ready to get behind the wheel?';

  @override
  String get gameLockedHint =>
      'Lively city, traffic police tickets right on the road and rating of the week. Sign in and let\'s go.';

  @override
  String get gameFuel => 'Runs';

  @override
  String get gameFuelUnlimited => 'Unlimited runs';

  @override
  String get gameFuelEmptyTitle => 'No runs left';

  @override
  String gameFuelRefillIn(String time) {
    return 'New run in $time';
  }

  @override
  String get gameFuelPremiumPitch => 'Get unlimited runs with a subscription';

  @override
  String get gameFuelBuyPremium => 'Connect Premium';

  @override
  String get gameFuelWait => 'Wait';

  @override
  String get gameViolations => 'Violations';

  @override
  String get gameOverDescription =>
      'You have completed all questions in this run. Your incorrect answers are in “Mistakes” — review them and try again.';

  @override
  String get gameYou => 'You';

  @override
  String get gameStop => 'STOP';

  @override
  String get appLoading => 'Loading…';

  @override
  String get appLoadingFailed => 'Could not open the app';

  @override
  String get gameReturning => 'Returning to the app…';

  @override
  String get gameLoading => 'Loading game';

  @override
  String get gameLoadError =>
      'Could not continue the run. Restart the simulator or return to the menu.';

  @override
  String get authSuccess => 'Login successful';

  @override
  String get authFailed => 'Sign-in didn\'t work. Please try again.';

  @override
  String get authErrorCancelled =>
      'Sign-in wasn\'t completed. Choose your account again.';

  @override
  String get authErrorApple =>
      'Apple sign-in failed. Check your Apple Account in Settings.';

  @override
  String get authErrorProvider => 'Sign-in failed. Try again.';

  @override
  String get authErrorGoogleServices =>
      'Google sign-in is unavailable. Check Google Play services.';

  @override
  String get authErrorGooglePopup =>
      'Couldn’t open the Google sign-in window. Allow pop-ups for this site and try again.';

  @override
  String get authErrorNetwork => 'No connection, try another network';

  @override
  String get authErrorTimeout => 'Sign-in took too long. Try again.';

  @override
  String get authErrorAppKey =>
      'This version of the app is out of date. Update it in the store and sign in again.';

  @override
  String get authErrorCredential =>
      'Couldn’t verify your sign-in. Select your account again.';

  @override
  String get authErrorServer =>
      'Sign-in is temporarily unavailable. Try again in a few minutes.';

  @override
  String get authErrorResponse => 'Couldn’t finish signing in. Try again.';

  @override
  String get authRetry => 'Try again';

  @override
  String get paySuccessActivated => 'Premium is on. Thank you!';

  @override
  String get payRestoreSuccess => 'Purchases restored.';

  @override
  String get payRestoreNone =>
      'No purchases found. Sign in to the store account you paid with.';

  @override
  String get payErrorPricesLoading =>
      'Prices are still loading. Wait a second and tap again.';

  @override
  String payErrorStoreUnavailable(String store) {
    return '$store is unavailable. Try again later.';
  }

  @override
  String payErrorStoreRefused(String store) {
    return 'Payment failed. Check your payment method in $store.';
  }

  @override
  String get payErrorSwitchedToSbp =>
      'Google Play couldn\'t process the payment. We\'ve switched you to SBP — tap the button again.';

  @override
  String get purchaseStorePending =>
      'The store is waiting for the previous purchase to finish. Complete it in Google Play or wait for payment confirmation.';

  @override
  String get purchaseAccountMismatch =>
      'This purchase is linked to another PDD account. Sign in to the account you used to make the purchase, then restore it.';

  @override
  String get payErrorGeneric =>
      'Purchase incomplete. If you were charged, tap Restore.';

  @override
  String get payErrorUnexpected => 'Something went wrong. Please try again.';

  @override
  String get authSessionTemporary =>
      'Login completed. The phone was unable to save the session: after restarting, you will need to log in again.';

  @override
  String authDiagnosticCode(String code) {
    return 'Support code: $code';
  }

  @override
  String get authTitle => 'Account login';

  @override
  String get authDescription =>
      'Maintain premium access and statistics when changing or reinstalling your device';

  @override
  String get authAppleSafariHint =>
      'To log in with Face ID without entering data, open the site in Safari through the browser menu. The built-in browser may ask for your Apple email and password.';

  @override
  String get authApple => 'Continue with Apple ID';

  @override
  String get authGoogle => 'Continue with Google';

  @override
  String get authYandex => 'Continue with Yandex ID';

  @override
  String get authTelegram => 'Continue with Telegram';

  @override
  String get authTelegramWaitingTitle => 'Confirmation in Telegram';

  @override
  String authTelegramWaitingDesc(String botName) {
    return 'Opening Telegram... Press the \"Start\" button in @$botName to sign in.';
  }

  @override
  String get authTelegramOpenAgain => 'Open Telegram again';

  @override
  String get authDebug => 'Test sign-in';

  @override
  String get authDevQuickLogin => 'Quick test login';

  @override
  String get authDevSelectAccount => 'Select test account';

  @override
  String get authDevTester1 => 'Tester 1 (code: DEVTEST1)';

  @override
  String get authDevTester2 => 'Tester 2 (code: DEVTEST2)';

  @override
  String get authDevTester1Name => 'Tester 1';

  @override
  String get authDevTester2Name => 'Tester 2';

  @override
  String get accountDeleted => 'Account and data deleted';

  @override
  String get accountDeleteFailed =>
      'Failed to delete account. Check your connection and try again.';

  @override
  String get gameControlsTitle => 'Controls';

  @override
  String get gameControlsSimple => 'Simple controls';

  @override
  String get gameControlsSimpleHint =>
      'Arrows - change lanes and turns, the car drives itself';

  @override
  String get gameControlsFree => 'Free control';

  @override
  String get gameControlsFreeHint =>
      'Arrows turn the steering wheel while you hold them';

  @override
  String get gameTipGas =>
      'Hold the accelerator to drive. Release it to stop smoothly';

  @override
  String get gameTipSteer =>
      'Hold an arrow to turn. Release it to let the car straighten up in its lane';

  @override
  String get gameTipTurn =>
      'At the intersection, hold the arrow while the car turns, then let go - it will straighten itself';

  @override
  String get gameTipNext => 'Next';

  @override
  String get gameTipDone => 'Let\'s go';

  @override
  String get gamePause => 'Pause';

  @override
  String get gamePauseSound => 'Sounds';

  @override
  String get gamePauseVoice => 'Voice';

  @override
  String get gameExitToMenu => 'Exit to menu';

  @override
  String get gameLobbyControls => 'Controls';

  @override
  String gameRunProgress(int n, int total) {
    return 'Question $n from $total';
  }

  @override
  String get gameCorrectAnswer => 'Correct answer';

  @override
  String get gameTimeUp => 'Time\'s up';

  @override
  String gamePenaltyPoints(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '−$points points',
      one: '−$points point',
    );
    return '$_temp0';
  }

  @override
  String gameRunMistakes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mistakes in run',
      one: '$count mistake in run',
    );
    return '$_temp0';
  }

  @override
  String get gameReviewMistakes => 'Troubleshoot errors';

  @override
  String get notifGameRunTitle => 'A new run is ready';

  @override
  String get notifGameRunBody =>
      'Get behind the wheel: intersections from the exam tickets are waiting.';

  @override
  String get notifGameChannelName => 'Game';

  @override
  String get notifGameChannelDesc => 'Notifications when game runs refill';

  @override
  String gameRunMistakesButton(int count) {
    return 'Errors · $count';
  }

  @override
  String get gameCorrectShort => 'Correct';

  @override
  String gameRunsPill(int runs, int max) {
    return 'Runs: $runs of $max';
  }

  @override
  String get gameRunsUnlimitedPill => 'Runs ∞';

  @override
  String get gameRunsTitle => 'Runs';

  @override
  String gameRunsExplain(int questions, int max, int minutes) {
    return 'A run consists of $questions questions on the road. You can hold up to $max runs. All runs refill $minutes minutes after you use the first one.';
  }

  @override
  String gameRunsNextIn(String time) {
    return 'Next run in $time';
  }

  @override
  String get gameRunsFull => 'The stock is full - you can go';

  @override
  String get gameRunsPremium => 'Unlimited runs with Premium';

  @override
  String get gameRunsGetPremium => 'Unlimited with Premium';

  @override
  String gameLobbyRunLength(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '$count question',
    );
    return '$_temp0';
  }

  @override
  String gameLobbyProgress(int n, int total) {
    return 'Passed $n from $total';
  }

  @override
  String get gameLobbyNewCar => 'NEW';

  @override
  String get gameRunsReady => 'Ready';

  @override
  String get gameRunsUntil => 'until the next run';

  @override
  String get gameUturn => 'U-turn';

  @override
  String get purchaseVerificationPending =>
      'Payment went through, but access isn\'t confirmed yet. Don\'t pay again: tap “Restore” while you\'re online.';

  @override
  String get notifAdminChannelName => 'Application messages';

  @override
  String get noticeImageBanner => 'Information banner';

  @override
  String get noticeAcknowledge => 'Got it';

  @override
  String get noticeOpen => 'Open';

  @override
  String get pushMessagesSetting => 'Application news';

  @override
  String get pushMessagesHint =>
      'Push notifications about updates and important events';

  @override
  String get gameKeyboardHint =>
      '↑ / W - gas · ↓ / S / space - brake · ← → / A D - turns';

  @override
  String get webQuarter => '3 months';

  @override
  String get webPaymentSoon => 'Payment coming soon';

  @override
  String get webPaymentInfo =>
      'Access to 3 months without auto-renewal. Payment on the site is not yet connected.';

  @override
  String get webWeek => '1 week';

  @override
  String get webPayButton => 'Pay via SBP';

  @override
  String get webPayInfo =>
      'One-time payment without auto-renewal. Premium will also open in the application on your phone - log in to it with the same account.';

  @override
  String get sbpPayInfoApp =>
      'One-time payment without auto-renewal. Premium will be activated immediately after payment and will work on all your devices with this account.';

  @override
  String get webPayTariffs => 'Tariffs';

  @override
  String get webPayEmailTitle => 'Payment through SBP';

  @override
  String get webPayEmailBody =>
      'We will connect payment through SBP in the coming days. Leave your email and we\'ll write you as soon as it\'s up and running. The receipt will be sent to the same address.';

  @override
  String get webPayEmailHint => 'Email';

  @override
  String get webPayEmailInvalid => 'Check your email address';

  @override
  String get webPayNotify => 'Notify me';

  @override
  String get webPayFailed =>
      'Couldn\'t open the payment. Check your internet and try again.';

  @override
  String get webPayNoConnection => 'No connection, try another network';

  @override
  String get webPayCheckUnreachable =>
      'No connection — couldn’t check your payment. If you paid, Premium will turn on by itself';

  @override
  String get webPayNeedsAccount =>
      'To pay, log in via Google, Yandex or Apple: test login does not accept payment.';

  @override
  String get webPayLiveBody =>
      'Enter your email for the receipt. Next, payment will open through SBP - using a QR code or in the bank’s application. Premium will be activated immediately after payment.';

  @override
  String get webPayProceed => 'Proceed to payment';

  @override
  String get webPaySuccess => 'Payment completed - Premium enabled. Thank you!';

  @override
  String get webPayPending =>
      'The payment is being processed. Premium will turn on by itself within a few minutes — no need to pay again.';

  @override
  String get webPayCanceled =>
      'Payment wasn\'t completed. No money was charged.';

  @override
  String webPaySaved(String email) {
    return 'Thank you! We\'ll email $email when payments become available';
  }

  @override
  String premiumOneTimeInfo(String date) {
    return 'Access is valid until $date and is not automatically renewed.';
  }

  @override
  String get appUpdateTitle => 'Update has been released';

  @override
  String get appUpdateBody =>
      'The new version contains improvements and fixes. Please update the app to use them.';

  @override
  String appUpdateVersion(String version) {
    return 'Version $version';
  }

  @override
  String get appUpdateAction => 'Update';

  @override
  String get appUpdateLater => 'Later';

  @override
  String get appUpdateReadyTitle => 'Update ready';

  @override
  String get appUpdateReadyBody =>
      'New version has already been downloaded. Restart the application to install it.';

  @override
  String get appUpdateRestart => 'Restart';

  @override
  String get appUpdateOpenFailed =>
      'The update could not be opened. Please try again later.';

  @override
  String get gameUnavailable => 'The game is not available on this device yet';

  @override
  String get profile => 'Profile';

  @override
  String get signInCardTitle => 'Login to your account';

  @override
  String get signInCardSubtitle => 'Save progress and premium';

  @override
  String get achievementAwardTitle => 'New achievement';

  @override
  String achievementAwardPosition(int position, int total) {
    return '$position of $total';
  }

  @override
  String get achievements => 'Achievements';

  @override
  String achievementsEarnedCount(int count, int total) {
    return '$count from $total';
  }

  @override
  String achievementLevelFormat(int level, int total) {
    return 'Lv. $level from $total';
  }

  @override
  String achievementSemanticsLabel(String title, int level, int total) {
    return '$title, level $level from $total';
  }

  @override
  String achievementProgressFormat(int current, int target) {
    return '$current from $target';
  }

  @override
  String get achievementTitleStreak => 'No missed days';

  @override
  String get achievementTitleCoverage => 'Erudite';

  @override
  String get achievementTitleTickets => 'Ticket by ticket';

  @override
  String get achievementTitleAttempts => 'Tireless';

  @override
  String get achievementTitleExams => 'Examiner';

  @override
  String get achievementTitleFlawless => 'Without a single error';

  @override
  String get achievementTitleMistakes => 'Work on errors';

  @override
  String get achievementTitleGame => 'Racer';

  @override
  String get achievementDescStreak =>
      'Longest run of consecutive days with practice';

  @override
  String get achievementDescCoverage =>
      'Various questions solved from the database';

  @override
  String get achievementDescTickets => 'Passed tickets';

  @override
  String get achievementDescAttempts => 'Total answers, including repeat ones';

  @override
  String get achievementDescExams => 'Trial exams passed';

  @override
  String get achievementDescFlawless => 'Exams passed without errors';

  @override
  String get achievementDescMistakes =>
      'Questions in which I was wrong and then answered correctly';

  @override
  String get achievementDescGame =>
      'Score 100, 200, 300 and 450 points in a single Living City drive.';

  @override
  String get achievementTitleRank => 'Conqueror of the rating';

  @override
  String get achievementDescRank =>
      'Best place in the weekly rating of the game';

  @override
  String achievementRankTop(int count) {
    return 'Top-$count';
  }

  @override
  String get achievementRankFirst => '1st place';

  @override
  String get achievementMetalBronze => 'Bronze';

  @override
  String get achievementMetalSilver => 'Silver';

  @override
  String get achievementMetalGold => 'Gold';

  @override
  String get achievementMetalPlatinum => 'Platinum';

  @override
  String get paywallPriceUnavailable => 'Couldn’t load the price';

  @override
  String get paywallLoadingPrice => 'Loading price…';

  @override
  String get paywallReloadPrice => 'Reload price';

  @override
  String get paywallLava => 'Pay with Lava.top';

  @override
  String get paywallLink => 'Open link';

  @override
  String get paywallPlatega => 'Pay via Platega';

  @override
  String get paywallSubscribe => 'Subscribe';

  @override
  String get paywallStoreGoogle => 'Google Play';

  @override
  String get paywallPayMethod => 'Payment method';

  @override
  String get paywallMethodSbp => 'SBP';

  @override
  String get paywallStoreApple => 'Apple ID settings';

  @override
  String get paywallTitle => 'Prepare\nwithout limits';

  @override
  String get paywallFreeNote => 'Tickets, exam and traffic rules remain free';

  @override
  String get paywallFeatureFeed => 'Unlimited feed of questions';

  @override
  String get paywallFeatureAi => 'AI explanations: up to 200 questions a day';

  @override
  String get paywallFeatureVoice => 'Russian studio narration';

  @override
  String get paywallFeatureGame => 'Unlimited game runs';

  @override
  String get paywallPlanQuarter => '3 months';

  @override
  String get paywallPlanWeek => '1 week';

  @override
  String get paywallEveryQuarter => 'every 3 months';

  @override
  String get paywallEveryWeek => 'every week';

  @override
  String get paywallBadgeBest => 'Best value';

  @override
  String paywallRenewal(String store) {
    return 'Automatically renewed. You can cancel at any time in $store.';
  }

  @override
  String get paywallTerms => 'Terms';

  @override
  String get paywallPrivacy => 'Privacy';

  @override
  String get paywallRestore => 'Restore';

  @override
  String get gameSourceImage => 'Original question picture';

  @override
  String get gameSourceImageUnavailable =>
      'There is no picture in this question';

  @override
  String get navGames => 'Games';

  @override
  String get gameTrafficControllerTitle => 'Traffic controller';

  @override
  String get gameBestScoreLabel => 'Record';

  @override
  String get gameComboLabel => 'Max. combo';

  @override
  String get gameSolvedLabel => 'Solved';

  @override
  String get gameCombo => 'Combo';

  @override
  String get gameLives => 'Lives';

  @override
  String get gameActionStraight => 'Straight';

  @override
  String get gameActionRight => 'Right';

  @override
  String get gameActionLeft => 'Left';

  @override
  String get gameActionUTurn => 'U-turn';

  @override
  String get gameActionStand => 'Stand';

  @override
  String get gameVehicleCar => 'Car';

  @override
  String get gameVehicleTram => 'Tram';

  @override
  String get gameCameraOverview => 'Review';

  @override
  String get gameCameraDriver => 'Driving';

  @override
  String get gameOverTitle => 'Game over';

  @override
  String get gameOverNewRecord => 'New record!';

  @override
  String get gamePlayAgain => 'Play again';

  @override
  String get gameWrong => 'Violation!';

  @override
  String get gameWhistleNote =>
      'Inspector\'s whistle: movement in this direction is prohibited by the traffic controller\'s signal.';

  @override
  String get gameSignSwiperTitle => 'Sign-Swiper';

  @override
  String get gameSwipedLabel => 'Swipes';

  @override
  String get gameSignSwiperNext => 'Next sign';

  @override
  String get gameSignSwiperCategoryAll => 'All categories';

  @override
  String get gameMistakesReview => 'Error analysis';

  @override
  String get gameNoMistakes => 'Great job! Not a single mistake.';

  @override
  String get gameAccuracyLabel => 'Accuracy';

  @override
  String gameQuestionCategory(String category) {
    return 'Is this sign classified as “$category”?';
  }

  @override
  String gameQuestionName(String name) {
    return 'Is this sign called “$name”?';
  }

  @override
  String gameQuestionFolkName(String name) {
    return 'Is this sign popularly called “$name”?';
  }

  @override
  String get gameQuestionPriorityAdvantage =>
      'Do you have the right of way at this sign?';

  @override
  String get gameQuestionProhibitsEntry => 'Is entry allowed under this sign?';

  @override
  String get gameQuestionProhibitsOvertaking =>
      'Is overtaking of all vehicles allowed?';

  @override
  String get gameQuestionProhibitsParking =>
      'Is parking permitted under this sign?';

  @override
  String get gameQuestionProhibitsStopping =>
      'Is stopping under this sign allowed?';

  @override
  String gameComboStreak(int count) {
    return '$count in a row!';
  }

  @override
  String get gameSoonBadge => 'Coming soon';

  @override
  String get gameRoundaboutTitle => 'Roundabout 3D';

  @override
  String get gameCrossroadsPriorityTitle => 'Clear the intersection';

  @override
  String get gameCrossroadsPromptWhoGoesFirst => 'Who will pass first?';

  @override
  String gameCrossroadsPromptWhoGoesNext(int step) {
    return 'Who goes next? (Step $step)';
  }

  @override
  String gameCrossroadsStepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get gameCrossroadsCollision => 'Accident! Right-of-way violation';

  @override
  String gameCrossroadsShouldGo(String name) {
    return 'Going now: $name';
  }

  @override
  String get gameCrossroadsHowTo =>
      'Put the vehicles in order: tap the one that goes now.';

  @override
  String get gameCrossroadsTapHint =>
      'Tap a car or the pin above it. Drag to rotate the scene, pinch to zoom.';

  @override
  String get gameCrossroadsResetCamera => 'Reset camera';

  @override
  String get gameCrossroadsNextCrossroad => 'Next';

  @override
  String get gameCrossroadsRepeatCrossroad => 'Try again';

  @override
  String get gameCrossroadsModeArcade => 'Arcade';

  @override
  String get gameCrossroadsModeTraining => 'Training';

  @override
  String get gameCrossroadsCatAll => 'All';

  @override
  String get gameCrossroadsCatSigns => 'Priority signs';

  @override
  String get gameCrossroadsCatTrafficLights => 'Traffic lights';

  @override
  String get gameCrossroadsCatHard => 'Hard situations';

  @override
  String get gameCrossroadsCatRoundabout => 'Roundabouts';

  @override
  String get gameCrossroadsCatRegulator => 'Traffic officer';

  @override
  String get gameCrossroadsCatBicycles => 'Cyclists';

  @override
  String get gameCrossroadsModeBlitz => 'Blitz';

  @override
  String get gameCrossroadsModePractice => 'Practice';

  @override
  String get gameCrossroadsTopics => 'Topics';

  @override
  String get gameCrossroadsSolved => 'Solved';

  @override
  String get gameCrossroadsTryAgain => 'Try again';

  @override
  String get crossroadsHardSituationBadge => '⚡ Hard situation • 3× points';

  @override
  String get crossroadsHardBonusBadge => '⚡ Hard situation · points ×3';

  @override
  String get crossroadsTimeBonus10s => '+10 sec';

  @override
  String get crossroadsPedestrian => 'Pedestrian';

  @override
  String get crossroadsReasonPedestrianViolation =>
      'Did not yield to a pedestrian crossing the carriageway (clause 13.1 of the Russian Traffic Regulations). When turning, drivers must yield to pedestrians!';

  @override
  String get crossroadsArticlePedestrian =>
      'Clause 13.1 of the Russian Traffic Regulations';

  @override
  String gameCrossroadsSolvedCount(int count) {
    return 'Cleared: $count';
  }

  @override
  String get gameCrossroadsExplanationTitle =>
      'Analysis of the situation according to the Russian Federation traffic rules';

  @override
  String get gameCrossroadsCompleteTitle => 'Intersection solved!';

  @override
  String get gameGestureRightArm => 'Arm forward';

  @override
  String get gameGestureHandsSides => 'Arms to the sides';

  @override
  String get gameGestureArmUp => 'Arm up';

  @override
  String get gameApproachLeft => 'Left side';

  @override
  String get gameApproachFront => 'Chest';

  @override
  String get gameApproachRight => 'Right side';

  @override
  String get gameApproachBack => 'Back';

  @override
  String gameSecondsLeft(int seconds) {
    return '$seconds s';
  }

  @override
  String get gameSignsLoadError => 'Failed to load signs';

  @override
  String get gameRetry => 'Retry';

  @override
  String get gameRestartRound => 'Start over';

  @override
  String get gameSignYes => 'YES';

  @override
  String get gameSignNo => 'NO';

  @override
  String get gameSignCan => 'ALLOWED';

  @override
  String get gameSignCannot => 'NOT ALLOWED';

  @override
  String get gameUnderstood => 'Got it';

  @override
  String get gamePddOfficialText => 'Russian Traffic Regulations:';

  @override
  String get gamePromptWhereCanGo => 'Where can I go?';

  @override
  String get gameCaptionGesture => 'Gesture';

  @override
  String get gameCaptionApproach => 'Facing you';

  @override
  String get gameAnswerWrong => 'Incorrect';

  @override
  String get achievementTitleTrafficController => 'Signal Master';

  @override
  String get achievementDescTrafficController =>
      'Score 150, 300, 600 and 900 points in a single Traffic Controller game.';

  @override
  String get achievementTitleSignSwiper => 'Sign Master';

  @override
  String get achievementDescSignSwiper =>
      'Score 100, 200, 300 and 450 points in a single game of Sign-Swiper.';

  @override
  String get achievementTitleQuiz => 'Quiz Whiz';

  @override
  String get achievementDescQuiz =>
      'Get a streak of 10, 25, 50 and 100 correct answers in a row in Quiz.';

  @override
  String get achievementTitleViolator => 'Inspector';

  @override
  String get achievementDescViolator =>
      'Catch 25, 100, 250 and 500 offenders in Offender.';

  @override
  String get achievementTitleParking => 'Parking Pro';

  @override
  String get achievementDescParking =>
      'Complete 5, 20, 50 and 100 parking tasks in Parking.';

  @override
  String get achievementTitleCrossroads => 'Traffic Solver';

  @override
  String get achievementDescCrossroads =>
      'Clear 10, 30, 75 and 150 intersections in Clear the intersection.';

  @override
  String get achievementTitleMarathon => 'Marathoner';

  @override
  String get achievementDescMarathon =>
      'Answer 50, 150, 400 and 800 questions in a single marathon.';

  @override
  String get achievementTitlePerfect => 'Straight A\'s';

  @override
  String get achievementDescPerfect =>
      'Tickets solved without a single mistake. The top level is every ticket.';

  @override
  String get achievementTitleExamReady => 'Exam Ready';

  @override
  String get achievementDescExamReady =>
      'Pass 3, 5, 10 and 20 practice exams in a row without failing.';

  @override
  String get achievementTitleSignsExpert => 'Walking Rulebook';

  @override
  String get achievementDescSignsExpert =>
      'Open 20, 60, 150 and 300 different signs in the reference.';

  @override
  String get achievementTitleEarlyBird => 'Early Bird';

  @override
  String get achievementDescEarlyBird =>
      'Days you practised between 5 and 9 a.m.';

  @override
  String get achievementTitleNightDriver => 'Night Driver';

  @override
  String get achievementDescNightDriver =>
      'Days you practised between 10 p.m. and 4 a.m.';

  @override
  String get achievementTitleComeback => 'Comeback';

  @override
  String get achievementDescComeback =>
      'Return to practice after a break of a week or longer.';

  @override
  String get gameTrafficSignalQuestion => 'What does the signal allow?';

  @override
  String get gameTrafficHintButton => 'Hint';

  @override
  String get gameTrafficHintTitle => 'How to remember';

  @override
  String get gameTrafficHintPaused => 'Paused time';

  @override
  String get gameTrafficHintScope => 'Consider your lane, signs and markings.';

  @override
  String get gameTrafficHintArmUp =>
      'The stick is pointed upward - she tells everyone to stand.';

  @override
  String get gameTrafficHintForwardFront =>
      'If the stick points to your mouth, make a right turn.';

  @override
  String get gameTrafficHintForwardRight =>
      'If the stick points to the right, you have no right to drive.';

  @override
  String get gameTrafficHintForwardLeft =>
      'If the stick points to the left, ride like a queen.';

  @override
  String get gameTrafficHintBack => 'The back is a wall.';

  @override
  String get gameTrafficHintWall =>
      'The chest and back are a wall for the driver.';

  @override
  String get gameTrafficHintSide =>
      'The traffic controller stood sideways - the path was open straight and to the right.';

  @override
  String get gameTrafficHintTramLeft =>
      'The tram goes from arm to arm - only to the left.';

  @override
  String get gameTrafficHintTramStraight =>
      'The tram goes from arm to arm - only straight.';

  @override
  String get gameTrafficHintForbidden => 'Signal prohibits movement.';

  @override
  String gameTrafficHintAllowed(String directions) {
    return 'Signal allows: $directions.';
  }

  @override
  String get gameSignScenario1_1_0Prompt =>
      'A sign warning of a crossing with a barrier?';

  @override
  String get gameSignScenario1_1_0Explanation =>
      'Yes. Ahead is a railway crossing with a barrier.';

  @override
  String get gameSignScenario1_1_1Prompt =>
      'Is it possible to overtake 80 meters before the crossing?';

  @override
  String get gameSignScenario1_1_1Explanation =>
      'No. Overtaking is prohibited at a crossing and 100 m before it (clause 11.4).';

  @override
  String get gameSignScenario1_1_2Prompt =>
      'Can I park my car 30 meters from the crossing?';

  @override
  String get gameSignScenario1_1_2Explanation =>
      'No. Parking is prohibited closer than 50 m from the crossing (clause 12.5).';

  @override
  String get gameSignScenario1_2_0Prompt =>
      'Is there a crossing ahead without a barrier?';

  @override
  String get gameSignScenario1_2_0Explanation =>
      'Yes. The sign warns about crossing without a barrier.';

  @override
  String get gameSignScenario1_2_1Prompt =>
      'Can I turn around at the crossing?';

  @override
  String get gameSignScenario1_2_1Explanation =>
      'No. At the crossing, turning and reversing are prohibited (clauses 8.11–8.12).';

  @override
  String get gameSignScenario1_3_1_0Prompt =>
      'Is there only one railway track at the crossing?';

  @override
  String get gameSignScenario1_3_1_0Explanation =>
      'Yes. This sign indicates a crossing with one path, without a barrier.';

  @override
  String get gameSignScenario1_3_1_1Prompt =>
      'Is this sign placed 150–300 m before the crossing?';

  @override
  String get gameSignScenario1_3_1_1Explanation =>
      'No. Sign 1.3.1 is placed immediately before the crossing.';

  @override
  String get gameSignScenario1_5_0Prompt =>
      'The tram crosses the road outside the intersection, not from the depot. Should I give way?';

  @override
  String get gameSignScenario1_5_0Explanation =>
      'Yes. Outside the intersection, the tram has priority except for leaving the depot (clause 18.1).';

  @override
  String get gameSignScenario1_5_1Prompt =>
      'The tram leaves the depot. Should it give way to cars?';

  @override
  String get gameSignScenario1_5_1Explanation =>
      'Yes. When leaving the depot, the tram gives way to other vehicles (clause 18.1).';

  @override
  String get gameSignScenario1_6_0Prompt =>
      'Without a traffic light at an equivalent intersection, do you need to give way to the car on the right?';

  @override
  String get gameSignScenario1_6_0Explanation =>
      'Yes. At an uncontrolled intersection of equal significance, give way to cars on the right (clause 13.11).';

  @override
  String get gameSignScenario1_6_1Prompt =>
      'Is it possible to overtake at an equivalent intersection without a traffic light?';

  @override
  String get gameSignScenario1_6_1Explanation =>
      'No. At an uncontrolled intersection, overtaking is allowed only when driving on the main road (clause 11.4).';

  @override
  String get gameSignScenario1_7_0Prompt => 'Is there a roundabout ahead?';

  @override
  String get gameSignScenario1_7_0Explanation =>
      'Yes. A sign warns you when approaching a roundabout.';

  @override
  String get gameSignScenario1_7_1Prompt =>
      'Does the roundabout start right at this sign?';

  @override
  String get gameSignScenario1_7_1Explanation =>
      'No. This is a warning. The direction of movement on the circle itself is set by sign 4.3.';

  @override
  String get gameSignScenario1_11_1_0Prompt =>
      'Is it possible to turn around if the road is only visible at 70 m?';

  @override
  String get gameSignScenario1_11_1_0Explanation =>
      'No. To turn around, visibility must be at least 100 m in each direction (clause 8.11).';

  @override
  String get gameSignScenario1_11_1_1Prompt =>
      'Before a dangerous turn, should you choose a safe speed?';

  @override
  String get gameSignScenario1_11_1_1Explanation =>
      'Yes. The speed is chosen taking into account the turn and visibility of the road (clause 10.1).';

  @override
  String get gameSignScenario1_23_0Prompt =>
      'Could children suddenly come onto the road here?';

  @override
  String get gameSignScenario1_23_0Explanation =>
      'Yes. The sign warns of an area where children may appear on the road.';

  @override
  String get gameSignScenario1_23_1Prompt =>
      'Does this sign allow children to cross the road anywhere?';

  @override
  String get gameSignScenario1_23_1Explanation =>
      'No. The sign warns drivers, but does not change the rules for crossing the road.';

  @override
  String get gameSignScenario1_25_0Prompt =>
      'A temporary sign on a yellow background is more important than a permanent one if they conflict?';

  @override
  String get gameSignScenario1_25_0Explanation =>
      'Yes. If there is a contradiction between temporary and permanent signs, the temporary requirement is fulfilled.';

  @override
  String get gameSignScenario1_25_1Prompt =>
      'Do you have to stop at a road works sign?';

  @override
  String get gameSignScenario1_25_1Explanation =>
      'No. The sign itself does not require stopping. You need to take roadworks into account and choose a safe speed.';

  @override
  String get gameSignScenario2_1_0Prompt =>
      'Without a traffic light, do you have the right of way over a car with a second priority?';

  @override
  String get gameSignScenario2_1_0Explanation =>
      'Yes. At an uncontrolled intersection, the main road gives priority over the secondary one (clause 13.9).';

  @override
  String get gameSignScenario2_1_1Prompt =>
      'Is it possible to drive on a red light if you are on the main road?';

  @override
  String get gameSignScenario2_1_1Explanation =>
      'No. At a signalized intersection, you must follow the traffic lights (clause 6.15).';

  @override
  String get gameSignScenario2_1_2Prompt =>
      'Is it possible to park a car on the roadway of a main road outside a populated area?';

  @override
  String get gameSignScenario2_1_2Explanation =>
      'No. On such roads, parking on the roadway outside a populated area is prohibited (clause 12.5).';

  @override
  String get gameSignScenario2_2_0Prompt =>
      'Does the sign mark the end of the main road?';

  @override
  String get gameSignScenario2_2_0Explanation =>
      'Yes. The advantage that the “Main Road” sign gave is ending.';

  @override
  String get gameSignScenario2_2_1Prompt =>
      'Does this sign itself require you to stop?';

  @override
  String get gameSignScenario2_2_1Explanation =>
      'No. It revokes the main road status. The order of travel is determined by other signs and rules.';

  @override
  String get gameSignScenario2_3_1_0Prompt =>
      'Without a traffic light, should a car from the road you are crossing have to give way to you?';

  @override
  String get gameSignScenario2_3_1_0Explanation =>
      'Yes. The sign shows the intersection of the main road with the secondary one (clause 13.9).';

  @override
  String get gameSignScenario2_3_1_1Prompt =>
      'Without a traffic light, do you need to give way to a car on the right from a secondary road?';

  @override
  String get gameSignScenario2_3_1_1Explanation =>
      'No. You have the advantage: you are on the main road. The “interference from the right” rule does not apply here.';

  @override
  String get gameSignScenario2_4_0Prompt =>
      'Without a traffic light, do you need to give way to cars on the road you are crossing?';

  @override
  String get gameSignScenario2_4_0Explanation =>
      'Yes. The sign requires you to give way to cars on the road you are crossing. With plate 8.13, you give way to cars on the main road.';

  @override
  String get gameSignScenario2_4_1Prompt =>
      'The road is clear. Do you still need to stop at this sign?';

  @override
  String get gameSignScenario2_4_1Explanation =>
      'No. There is no mandatory stop if you are not disturbing anyone.';

  @override
  String get gameSignScenario2_4_2Prompt =>
      'Both are on the secondary road: you are going straight, and the oncoming car is turning left. Should he give way?';

  @override
  String get gameSignScenario2_4_2Explanation =>
      'Yes. With equal priority, an oncoming car turning left gives way to the one going straight (clause 13.12).';

  @override
  String get gameSignScenario2_5_0Prompt =>
      'Do you need to stop before STOP, even if the road is clear?';

  @override
  String get gameSignScenario2_5_0Explanation =>
      'Yes. Stop in front of the stop line, and if there is none, in front of the edge of the roadway you are crossing. At a crossing without a stop line - in front of the sign.';

  @override
  String get gameSignScenario2_5_1Prompt =>
      'Is it possible to drive STOP without stopping if everything is clearly visible?';

  @override
  String get gameSignScenario2_5_1Explanation =>
      'No. The sign requires a complete stop even when the road is clear.';

  @override
  String get gameSignScenario2_6_0Prompt =>
      'The entry will interfere with the oncoming car. Should I give way?';

  @override
  String get gameSignScenario2_6_0Explanation =>
      'Yes. You must not drive into a narrow area if it will impede oncoming traffic.';

  @override
  String get gameSignScenario2_6_1Prompt =>
      'Does this sign give you an advantage over oncoming vehicles?';

  @override
  String get gameSignScenario2_6_1Explanation =>
      'No. Oncoming traffic has the right of way.';

  @override
  String get gameSignScenario2_7_0Prompt =>
      'Do you have an advantage in a narrow area?';

  @override
  String get gameSignScenario2_7_0Explanation =>
      'Yes. This sign gives you an advantage over oncoming cars.';

  @override
  String get gameSignScenario2_7_1Prompt =>
      'Does this sign give an oncoming car the right of way?';

  @override
  String get gameSignScenario2_7_1Explanation =>
      'No. Transport moving in your direction has priority.';

  @override
  String get gameSignScenario3_1_0Prompt =>
      'Is this sign prohibiting entry for regular taxis?';

  @override
  String get gameSignScenario3_1_0Explanation =>
      'Yes. Taxis and car sharing must comply with the ban. The exception is route transport.';

  @override
  String get gameSignScenario3_1_1Prompt =>
      'Can you move in just because you live behind the sign?';

  @override
  String get gameSignScenario3_1_1Explanation =>
      'No. There is no exception for residents. Do not confuse this sign with sign 3.2 “Movement Prohibition”.';

  @override
  String get gameSignScenario3_1_2Prompt =>
      'Can a shuttle bus enter on its route?';

  @override
  String get gameSignScenario3_1_2Explanation =>
      'Yes. The prohibition of this sign does not apply to route vehicles.';

  @override
  String get gameSignScenario3_2_0Prompt =>
      'Can you drive to your home in the area of ​​this sign?';

  @override
  String get gameSignScenario3_2_0Explanation =>
      'Yes. Residents are allowed access to the house. You need to enter and exit at the intersection closest to it.';

  @override
  String get gameSignScenario3_2_1Prompt =>
      'Is it possible to drive through this zone in a regular car?';

  @override
  String get gameSignScenario3_2_1Explanation =>
      'No. The sign prohibits movement. Residents and service vehicles are exceptions, allowed to reach their destination.';

  @override
  String get gameSignScenario3_2_2Prompt =>
      'A sign prohibits passage for a driver with a group I disability and a “Disabled” sign?';

  @override
  String get gameSignScenario3_2_2Explanation =>
      'No. The sign does not apply to cars of drivers with disabilities of groups I–II or those transporting them and disabled children with the “Disabled” sign.';

  @override
  String get gameSignScenario3_4_0Prompt =>
      'Is this sign prohibiting the movement of passenger cars?';

  @override
  String get gameSignScenario3_4_0Explanation =>
      'No. It restricts the movement of trucks, tractors and self-propelled vehicles.';

  @override
  String get gameSignScenario3_4_1Prompt =>
      'Is it possible for an ordinary truck with a permissible weight of 5 tons to pass this sign?';

  @override
  String get gameSignScenario3_4_1Explanation =>
      'Yes. The sign shown indicates a threshold of 8 tons. The permissible maximum weight of 5 tons does not exceed this.';

  @override
  String get gameSignScenario3_18_1_0Prompt =>
      'Is this sign prohibiting left turns?';

  @override
  String get gameSignScenario3_18_1_0Explanation =>
      'No. It only prohibits turning right at the nearest intersection of roadways.';

  @override
  String get gameSignScenario3_18_1_1Prompt =>
      'Can I turn right at the nearest intersection?';

  @override
  String get gameSignScenario3_18_1_1Explanation =>
      'No. Turning right at the nearest intersection is prohibited.';

  @override
  String get gameSignScenario3_18_2_0Prompt =>
      'Is this sign prohibiting U-turns?';

  @override
  String get gameSignScenario3_18_2_0Explanation =>
      'No. It prohibits a left turn, but does not itself prohibit a U-turn.';

  @override
  String get gameSignScenario3_18_2_1Prompt =>
      'Can I turn left at the nearest intersection?';

  @override
  String get gameSignScenario3_18_2_1Explanation =>
      'No. Turning left at the nearest intersection is prohibited.';

  @override
  String get gameSignScenario3_19_0Prompt =>
      'Is this sign prohibiting left turns?';

  @override
  String get gameSignScenario3_19_0Explanation =>
      'No. It only prohibits turning around.';

  @override
  String get gameSignScenario3_19_1Prompt =>
      'Can you turn around in the area where this sign is active?';

  @override
  String get gameSignScenario3_19_1Explanation => 'No. U-turn is prohibited.';

  @override
  String get gameSignScenario3_20_0Prompt =>
      'Does this sign allow overtaking of a slow-moving vehicle with the appropriate sign?';

  @override
  String get gameSignScenario3_20_0Explanation =>
      'Yes. Low-speed vehicles are an exception to the prohibition of sign 3.20. Other overtaking prohibitions and markings also need to be taken into account.';

  @override
  String get gameSignScenario3_20_1Prompt =>
      'Is it possible to overtake a regular passenger car if it travels only 25 km/h?';

  @override
  String get gameSignScenario3_20_1Explanation =>
      'No. Low speed does not make a passenger car a slow-moving vehicle.';

  @override
  String get gameSignScenario3_20_2Prompt =>
      'Does this sign allow overtaking of a motorcycle without a sidecar?';

  @override
  String get gameSignScenario3_20_2Explanation =>
      'Yes. Two-wheeled motorcycles without a side trailer are an exception to the prohibition of this sign.';

  @override
  String get gameSignScenario3_24_0Prompt =>
      'Is the number on the sign the maximum speed limit?';

  @override
  String get gameSignScenario3_24_0Explanation =>
      'Yes. You cannot go faster than this. If visibility is poor, the safe speed may be lower.';

  @override
  String get gameSignScenario3_24_1Prompt =>
      'Does this sign require you to drive no slower than the indicated number?';

  @override
  String get gameSignScenario3_24_1Explanation =>
      'No. This is a maximum speed limit, not a minimum speed limit.';

  @override
  String get gameSignScenario3_27_0Prompt =>
      'Can a regular car stop for a minute to let a passenger out?';

  @override
  String get gameSignScenario3_27_0Explanation =>
      'No. The sign prohibits stopping and parking. Disembarking a passenger is also a stop.';

  @override
  String get gameSignScenario3_27_1Prompt =>
      'Does the “Disabled Person” sign itself allow you to stop here?';

  @override
  String get gameSignScenario3_27_1Explanation =>
      'No. The benefit itself does not cancel the “No Stopping” sign. An exception may be indicated by plate 8.18.';

  @override
  String get gameSignScenario3_27_2Prompt =>
      'Can I park a regular car under this sign?';

  @override
  String get gameSignScenario3_27_2Explanation =>
      'No. The sign prohibits both stopping and parking.';

  @override
  String get gameSignScenario3_28_0Prompt =>
      'Can I stop to drop off a passenger?';

  @override
  String get gameSignScenario3_28_0Explanation =>
      'Yes. The sign prohibits parking, but allows stopping. The time required for boarding, disembarking or loading may exceed 5 minutes.';

  @override
  String get gameSignScenario3_28_1Prompt =>
      'Can I leave a regular car for 20 minutes, without getting in or loading?';

  @override
  String get gameSignScenario3_28_1Explanation =>
      'No. This is a parking: a stop for more than 5 minutes, not related to boarding, disembarking or loading (clause 1.2).';

  @override
  String get gameSignScenario3_28_2Prompt =>
      'Does this prohibition apply to a car with a \"Disabled Person\" sign that is eligible for the benefit?';

  @override
  String get gameSignScenario3_28_2Explanation =>
      'No. If you have the right to free parking and a “Disabled Person” sign, an exception is provided, including the transportation of such disabled people and children with disabilities.';

  @override
  String get gameSignScenario3_29_0Prompt =>
      'Prohibition signs on even and odd days are on both sides. Can I park from 21:00 to 24:00?';

  @override
  String get gameSignScenario3_29_0Explanation =>
      'Yes. With this combination of signs, from 21:00 to 24:00 is the time of reshuffling, when parking is allowed on both sides.';

  @override
  String get gameSignScenario3_29_1Prompt =>
      'Does this sign prohibit stopping for 3 minutes to pick up a passenger?';

  @override
  String get gameSignScenario3_29_1Explanation =>
      'No. It only prohibits parking on odd-numbered days. Stopping is permitted.';

  @override
  String get gameSignScenario3_31_0Prompt =>
      'Does this sign eliminate overtaking and speed restrictions?';

  @override
  String get gameSignScenario3_31_0Explanation =>
      'Yes. It completes the action of signs 3.16, 3.20, 3.22, 3.24 and 3.26–3.30.';

  @override
  String get gameSignScenario3_31_1Prompt =>
      'Does this sign override traffic signals and markings?';

  @override
  String get gameSignScenario3_31_1Explanation =>
      'No. Traffic lights and markings continue to operate.';

  @override
  String get gameSignScenario4_1_1_0Prompt =>
      'The sign is at the beginning of the site. Can I turn right into the courtyard?';

  @override
  String get gameSignScenario4_1_1_0Explanation =>
      'Yes. At the beginning of the site, the sign is valid until the nearest intersection, but allows a right turn into the adjacent territory.';

  @override
  String get gameSignScenario4_1_1_1Prompt =>
      'The sign is in front of the intersection. Can I turn left?';

  @override
  String get gameSignScenario4_1_1_1Explanation =>
      'No. At the nearest intersection of roadways, only straight traffic is allowed.';

  @override
  String get gameSignScenario4_1_2_0Prompt =>
      'Do you need to turn right at the next intersection?';

  @override
  String get gameSignScenario4_1_2_0Explanation =>
      'Yes. For a regular car, the sign only allows right turns.';

  @override
  String get gameSignScenario4_1_2_1Prompt =>
      'Can you go straight at the nearest intersection?';

  @override
  String get gameSignScenario4_1_2_1Explanation =>
      'No. The sign allows only to the right.';

  @override
  String get gameSignScenario4_1_3_0Prompt => 'Does this sign allow a U-turn?';

  @override
  String get gameSignScenario4_1_3_0Explanation =>
      'Yes. A sign permitting a left turn also permits a U-turn.';

  @override
  String get gameSignScenario4_1_3_1Prompt =>
      'Can you go straight at the nearest intersection?';

  @override
  String get gameSignScenario4_1_3_1Explanation =>
      'No. The sign allows left and U-turn.';

  @override
  String get gameSignScenario4_1_4_0Prompt => 'Can you go straight or right?';

  @override
  String get gameSignScenario4_1_4_0Explanation =>
      'Yes. The sign allows both of these directions.';

  @override
  String get gameSignScenario4_1_4_1Prompt =>
      'Can I turn around at the nearest intersection?';

  @override
  String get gameSignScenario4_1_4_1Explanation =>
      'No. Allowed only straight ahead and to the right.';

  @override
  String get gameSignScenario4_1_5_0Prompt =>
      'Is it possible to turn around from the leftmost lane?';

  @override
  String get gameSignScenario4_1_5_0Explanation =>
      'Yes. A permitted left turn also allows for a U-turn.';

  @override
  String get gameSignScenario4_1_5_1Prompt =>
      'Can I turn right at the nearest intersection?';

  @override
  String get gameSignScenario4_1_5_1Explanation =>
      'No. The sign allows straight ahead, left and U-turn.';

  @override
  String get gameSignScenario4_2_1_0Prompt =>
      'Do you need to go around an obstacle on the right?';

  @override
  String get gameSignScenario4_2_1_0Explanation =>
      'Yes. Detour is allowed only from the direction indicated by the arrow.';

  @override
  String get gameSignScenario4_2_1_1Prompt =>
      'Is it possible to go around an obstacle on the left if there are no oncoming vehicles?';

  @override
  String get gameSignScenario4_2_1_1Explanation =>
      'No. The absence of oncoming traffic does not cancel the prescribed detour direction.';

  @override
  String get gameSignScenario4_3_0Prompt =>
      'Should you drive around in the direction of the arrows?';

  @override
  String get gameSignScenario4_3_0Explanation =>
      'Yes. The sign specifies the direction of the circular motion.';

  @override
  String get gameSignScenario4_3_1Prompt =>
      'Can you drive in a circle against the arrows?';

  @override
  String get gameSignScenario4_3_1Explanation =>
      'No. They drive in a circle only in the direction indicated by the arrows.';

  @override
  String get gameSignScenario4_6_0Prompt =>
      'Does this sign set the minimum speed?';

  @override
  String get gameSignScenario4_6_0Explanation =>
      'Yes. You can drive at the specified speed or higher while respecting the maximum limit and safety.';

  @override
  String get gameSignScenario4_6_1Prompt =>
      'Does this sign indicate the maximum speed?';

  @override
  String get gameSignScenario4_6_1Explanation =>
      'No. This is the minimum speed. The maximum is limited by the sign 3.24.';

  @override
  String get gameSignScenario5_1_0Prompt =>
      'Passenger car without trailer: general limit on the motorway 110 km/h?';

  @override
  String get gameSignScenario5_1_0Explanation =>
      'Yes. The general limit for a passenger car without a trailer is 110 km/h. Signs may set a different limit (clause 10.3).';

  @override
  String get gameSignScenario5_1_1Prompt => 'Can you reverse on the motorway?';

  @override
  String get gameSignScenario5_1_1Explanation =>
      'No. On the highway, reversing is prohibited (clause 16.1).';

  @override
  String get gameSignScenario5_1_2Prompt =>
      'Is a moped allowed on the motorway?';

  @override
  String get gameSignScenario5_1_2Explanation =>
      'No. The movement of mopeds on highways is prohibited (clause 16.1).';

  @override
  String get gameSignScenario5_3_0Prompt =>
      'Is reversing prohibited on this road?';

  @override
  String get gameSignScenario5_3_0Explanation =>
      'Yes. On the road for cars, the prohibitions of section 16 apply, as on the highway (clause 16.3).';

  @override
  String get gameSignScenario5_3_1Prompt =>
      'Can I stop on the side of the road just to relax?';

  @override
  String get gameSignScenario5_3_1Explanation =>
      'No. Intentional stopping is allowed in special areas. A forced stop is a separate case.';

  @override
  String get gameSignScenario5_5_0Prompt =>
      'Is it possible to back up on a one-way road if it is safe and the place allows it?';

  @override
  String get gameSignScenario5_5_0Explanation =>
      'Yes. The sign itself does not prohibit this. You cannot reverse at intersections, crossings and other places listed in clauses 8.11–8.12.';

  @override
  String get gameSignScenario5_5_1Prompt =>
      'Can I turn around and drive against one-way traffic?';

  @override
  String get gameSignScenario5_5_1Explanation =>
      'No. This is movement against the established direction.';

  @override
  String get gameSignScenario5_5_2Prompt =>
      'In a populated area, is it possible to park a passenger car on the left on a one-way road?';

  @override
  String get gameSignScenario5_5_2Explanation =>
      'Yes. For a passenger car this is permitted if there are no other prohibitions (clause 12.1).';

  @override
  String get gameSignScenario5_14_1_0Prompt =>
      'Can taxis and school buses use this lane?';

  @override
  String get gameSignScenario5_14_1_0Explanation =>
      'Yes. Clause 18.2 allows passenger taxis and school buses. Cyclists can only use this lane on the right.';

  @override
  String get gameSignScenario5_14_1_1Prompt =>
      'Is it possible for an ordinary passenger car to drive along the bus lane along the road?';

  @override
  String get gameSignScenario5_14_1_1Explanation =>
      'No. Regular cars are prohibited from driving in the lane. Changing lanes for a turn, entering and disembarking with intermittent markings are certain exceptions.';

  @override
  String get gameSignScenario5_15_1_0Prompt =>
      'Does the left arrow from the leftmost lane also allow for a U-turn?';

  @override
  String get gameSignScenario5_15_1_0Explanation =>
      'Yes. A turn is allowed from the leftmost lane if the sign allows a left turn from it.';

  @override
  String get gameSignScenario5_19_1_0Prompt =>
      'Without a traffic light, do you need to give way to a pedestrian crossing your road?';

  @override
  String get gameSignScenario5_19_1_0Explanation =>
      'Yes. At an unregulated crossing, you must give way to pedestrians crossing or entering the roadway (clause 14.1).';

  @override
  String get gameSignScenario5_19_1_1Prompt =>
      'Can you back up at a pedestrian crossing?';

  @override
  String get gameSignScenario5_19_1_1Explanation =>
      'No. At the crossing, both reversing and turning around are prohibited (clauses 8.11–8.12).';

  @override
  String get gameSignScenario5_19_1_2Prompt =>
      'Can you stop 3 m before crossing?';

  @override
  String get gameSignScenario5_19_1_2Explanation =>
      'No. Stopping is prohibited at the crossing and closer than 5 m in front of it (clause 12.4).';

  @override
  String get gameSignScenario5_20_0Prompt =>
      'Does the sign indicate the start of a speed bump?';

  @override
  String get gameSignScenario5_20_0Explanation =>
      'Yes. It is installed at the nearest border of the artificial roughness.';

  @override
  String get gameSignScenario5_20_1Prompt =>
      'Do you have to stop before an artificial hump?';

  @override
  String get gameSignScenario5_20_1Explanation =>
      'No. The sign does not require stopping. Select a safe speed to travel.';

  @override
  String get gameSignScenario5_21_0Prompt =>
      'Do pedestrians have priority in residential areas?';

  @override
  String get gameSignScenario5_21_0Explanation =>
      'Yes. Pedestrians can walk on the sidewalk and along the roadway, but should not unreasonably interfere with cars (clause 17.1).';

  @override
  String get gameSignScenario5_21_1Prompt =>
      'Is it possible to drive through a residential area at a speed of 30 km/h?';

  @override
  String get gameSignScenario5_21_1Explanation =>
      'No. In residential areas and in the yard the limit is 20 km/h (clause 10.2).';

  @override
  String get gameSignScenario5_21_2Prompt =>
      'Is it possible to drive through a residential area to shorten the route?';

  @override
  String get gameSignScenario5_21_2Explanation =>
      'No. Through traffic in a residential area is prohibited (clause 17.2).';

  @override
  String get gameSignScenario5_23_1_0Prompt =>
      'After this sign the general speed limit is 60 km/h?';

  @override
  String get gameSignScenario5_23_1_0Explanation =>
      'Yes. This is where the rules for the locality begin. The general limit is 60 km/h, unless another is established (clause 10.2).';

  @override
  String get gameSignScenario5_23_1_1Prompt =>
      'Is it possible to drive 90 km/h immediately after this sign without other signs?';

  @override
  String get gameSignScenario5_23_1_1Explanation =>
      'No. The general locality limit is 60 km/h.';

  @override
  String get gameSignScenario5_25_0Prompt =>
      'Does this sign itself introduce a 60 km/h limit?';

  @override
  String get gameSignScenario5_25_0Explanation =>
      'No. On a designated road, the rules for a populated area do not apply. Speed ​​depends on the road, car and other signs.';

  @override
  String get gameSignScenario5_25_1Prompt =>
      'Does a blue populated area sign override a previously set speed limit?';

  @override
  String get gameSignScenario5_25_1Explanation =>
      'No. The sign itself does not override the speed limit set by another sign.';

  @override
  String get gameSignScenario6_2_0Prompt =>
      'Is the speed at this sign a recommendation?';

  @override
  String get gameSignScenario6_2_0Explanation =>
      'Yes. The sign recommends speed, but does not cancel mandatory restrictions and safety requirements.';

  @override
  String get gameSignScenario6_2_1Prompt =>
      'Is it necessary to drive exactly at the specified speed?';

  @override
  String get gameSignScenario6_2_1Explanation =>
      'No. This is a recommended speed, not a required speed.';

  @override
  String get gameSignScenario6_3_1_0Prompt =>
      'Does this sign indicate a turning point?';

  @override
  String get gameSignScenario6_3_1_0Explanation =>
      'Yes. There is room for a turn here.';

  @override
  String get gameSignScenario6_3_1_1Prompt =>
      'Can I turn left into the courtyard here?';

  @override
  String get gameSignScenario6_3_1_1Explanation =>
      'No. The sign marks the place for a U-turn and prohibits turning left.';

  @override
  String get gameSignScenario6_4_0Prompt => 'Does this sign indicate parking?';

  @override
  String get gameSignScenario6_4_0Explanation =>
      'Yes. The sign indicates parking. Signs may clarify who, when and how parking is allowed.';

  @override
  String get gameSignScenario6_4_1Prompt =>
      'Do you have to stop before this sign?';

  @override
  String get gameSignScenario6_4_1Explanation =>
      'No. It indicates where to park, rather than requiring you to stop.';

  @override
  String get gameSignScenario6_16_0Prompt =>
      'Does the sign show where to stop at a traffic signal?';

  @override
  String get gameSignScenario6_16_0Explanation =>
      'Yes. Stop in front of the sign when there is a prohibitory signal from a traffic light or a traffic controller (section 6.13).';

  @override
  String get gameSignScenario6_16_1Prompt =>
      'The traffic light is green, there is no traffic controller. Does the sign require you to stop?';

  @override
  String get gameSignScenario6_16_1Explanation =>
      'No. The “Stop Line” sign itself does not require a stop when the permitting signal is given.';

  @override
  String get gameSignScenario7_1_0Prompt =>
      'Does the sign indicate a first aid station?';

  @override
  String get gameSignScenario7_1_0Explanation =>
      'Yes. It shows where the first aid station is.';

  @override
  String get gameSignScenario7_1_1Prompt =>
      'This sign itself limits the speed to 20 km/h?';

  @override
  String get gameSignScenario7_1_1Explanation =>
      'No. Service signs do not impose speed limits.';

  @override
  String get gameSignScenario7_3_0Prompt =>
      'Does the sign indicate a gas station?';

  @override
  String get gameSignScenario7_3_0Explanation =>
      'Yes. The sign indicates a gas station.';

  @override
  String get gameSignScenario7_3_1Prompt =>
      'Does this sign give you priority when leaving the gas station on the road?';

  @override
  String get gameSignScenario7_3_1Explanation =>
      'No. When leaving the adjacent territory, you must yield to road users (clause 8.3).';

  @override
  String get gameSignScenario8_1_1_0Prompt =>
      'Does the sign show the distance to the place where a restriction begins?';

  @override
  String get gameSignScenario8_1_1_0Explanation =>
      'Yes. The sign shows one distance: from the sign to the dangerous area, object or place where the restriction begins.';

  @override
  String get gameSignScenario8_1_1_1Prompt =>
      'Does the sign indicate the length of the sign\'s coverage area?';

  @override
  String get gameSignScenario8_1_1_1Explanation =>
      'No. The length of the coverage area is indicated by plate 8.2.1.';

  @override
  String get gameSignScenario8_2_1_0Prompt =>
      'Does the sign indicate the length of the hazardous area or coverage area?';

  @override
  String get gameSignScenario8_2_1_0Explanation =>
      'Yes. This is the length of the section or of the sign\'s coverage zone.';

  @override
  String get gameSignScenario8_2_1_1Prompt =>
      'Will the sign begin to operate only after the specified distance?';

  @override
  String get gameSignScenario8_2_1_1Explanation =>
      'No. The plate shows the length of the zone, not the distance to its beginning.';

  @override
  String get gameSignScenario8_2_3_0Prompt =>
      'Does the down arrow mean the end of the stop or stop prohibition?';

  @override
  String get gameSignScenario8_2_3_0Explanation =>
      'Yes. It indicates the end of the coverage area of ​​signs 3.27–3.30.';

  @override
  String get gameSignScenario8_2_3_1Prompt =>
      'Does the previous parking ban continue after this sign?';

  @override
  String get gameSignScenario8_2_3_1Explanation =>
      'No. The restricted zone ends. Other stopping and parking rules remain the same.';

  @override
  String get gameSignScenario8_4_1_0Prompt =>
      'Does the plate apply to trucks with a permissible weight of more than 3.5 tons?';

  @override
  String get gameSignScenario8_4_1_0Explanation =>
      'Yes. Including such trucks with trailers. The permitted maximum weight is taken into account, not the actual weight.';

  @override
  String get gameSignScenario8_4_1_1Prompt =>
      'Does this sign apply to passenger cars?';

  @override
  String get gameSignScenario8_4_1_1Explanation =>
      'No. The plate applies the sign to trucks with a permissible maximum weight of more than 3.5 tons.';

  @override
  String get gameSignScenario8_4_3_0Prompt =>
      'Does the plate apply to passenger cars and trucks up to 3.5 tons inclusive?';

  @override
  String get gameSignScenario8_4_3_0Explanation =>
      'Yes. The permissible maximum weight of the truck is taken into account.';

  @override
  String get gameSignScenario8_4_3_1Prompt => 'Does this sign apply to a bus?';

  @override
  String get gameSignScenario8_4_3_1Explanation =>
      'No. This plate applies to cars and trucks up to and including 3.5 tons.';

  @override
  String get gameSignScenario8_17_0Prompt =>
      'With a parking sign, does the sign designate spaces for cars with a “Disabled” sign?';

  @override
  String get gameSignScenario8_17_0Explanation =>
      'Yes. The spaces are intended for cars entitled to such parking, with the identification sign “Disabled”, including those transporting disabled children.';

  @override
  String get gameSignScenario8_17_1Prompt =>
      'Can I leave a regular car here without a “Disabled” sign for 10 minutes?';

  @override
  String get gameSignScenario8_17_1Explanation =>
      'No. These parking spaces are intended for cars with a \"Disabled Person\" sign that are eligible for benefits.';

  @override
  String get gameSignScenario5_15_1_1Prompt =>
      'From the middle lane, the arrow only goes straight. Can I turn left?';

  @override
  String get gameSignScenario5_15_1_1Explanation =>
      'No. Only straight ahead is allowed from this lane. To turn, you need to take a suitable lane in advance.';

  @override
  String get gamesRoadSignsTitle => 'Quiz';

  @override
  String get gamesViolatorTitle => 'Offender';

  @override
  String get gamesParkingTitle => 'Parking';

  @override
  String get driveMode => 'Run mode';

  @override
  String get driveFree => 'Free ride';

  @override
  String get driveExam => 'Exam';

  @override
  String get driveSprint => 'Vice City';

  @override
  String get driveFreeHint => 'Keep scoring until you run out of lives';

  @override
  String driveExamHint(int count) {
    return 'Answer $count traffic questions';
  }

  @override
  String driveSprintHint(int seconds) {
    return '$seconds s sprint without questions';
  }

  @override
  String driveLocked(int streak) {
    return 'Get $streak correct answers in a row';
  }

  @override
  String get driveStartExam => 'Start exam';

  @override
  String get driveMissions => 'Missions';

  @override
  String get driveNewMissions => 'Replace completed missions';

  @override
  String get driveVoice => 'Read questions aloud';

  @override
  String get driveGestures => 'Swipe controls';

  @override
  String get driveChangeLane => 'Change lanes';

  @override
  String get driveEnabled => 'On';

  @override
  String get driveDisabled => 'Off';

  @override
  String get driveDebug => 'Debug';

  @override
  String get driveCollectStars => 'Collect stars';

  @override
  String get driveCorrect => 'Answer questions correctly';

  @override
  String get driveOvertake => 'Close passes';

  @override
  String get driveCameras => 'Stay within the speed limit at cameras';

  @override
  String get driveYield => 'Yield to emergency vehicles';

  @override
  String get driveYieldOk => 'Yielded to emergency';

  @override
  String get driveGreen => 'Pass green lights';

  @override
  String get driveUseTurbo => 'Use turbo';

  @override
  String get driveTravel => 'Total distance, m';

  @override
  String get driveFork => 'Choose routes at forks';

  @override
  String get driveBus => 'Stay out of the bus lane';

  @override
  String get driveRankNovice => 'Rookie';

  @override
  String get driveRankCadet => 'Cadet';

  @override
  String get driveRankDriver => 'Driver';

  @override
  String get driveRankExperienced => 'Experienced';

  @override
  String get driveRankPro => 'Pro';

  @override
  String get driveRankInstructor => 'Instructor';

  @override
  String get driveRankExpert => 'Road expert';

  @override
  String get driveRankMaster => 'Road master';

  @override
  String get driveStart => 'Start';

  @override
  String get drivePace => 'Pace';

  @override
  String get driveBoost => 'Boost';

  @override
  String get drivePro => 'Pro';

  @override
  String get driveLegend => 'Legend';

  @override
  String get driveExpress => 'Express';

  @override
  String get driveStarLane => 'Stars ×2';

  @override
  String get driveDetour => 'Detour';

  @override
  String get driveSlalom => 'Slalom';

  @override
  String get driveChase => 'Chase';

  @override
  String get driveFestival => 'Festival';

  @override
  String get driveGarageTitle => 'Garage';

  @override
  String get driveGarageCars => 'Cars';

  @override
  String get driveGaragePaint => 'Colors';

  @override
  String get driveGarageTuning => 'Upgrades';

  @override
  String get driveGarageBack => 'Back';

  @override
  String get driveGaragePrev => 'Previous car';

  @override
  String get driveGarageNext => 'Next car';

  @override
  String get driveGarageRotate => 'Rotate car';

  @override
  String get driveGarageChoose => 'Select';

  @override
  String get driveGarageApply => 'Apply';

  @override
  String get driveGarageBuy => 'Buy for';

  @override
  String get driveGarageDone => 'Done';

  @override
  String get driveGarageAll => 'For all cars';

  @override
  String get driveGarageMax => 'Max';

  @override
  String get driveGarageSpeed => 'Speed';

  @override
  String get driveGarageControl => 'Handling';

  @override
  String get driveGarageBonus => 'Bonuses';

  @override
  String get driveGarageEngine => 'Engine';

  @override
  String get driveGarageSuspension => 'Suspension';

  @override
  String get driveGarageEngineInfo => 'Speed +2.5%, turbo duration +10%';

  @override
  String get driveGarageSuspensionInfo => 'Handling +7%, skids 10% shorter';

  @override
  String get driveGarageBonusInfo => 'Stars +6%, bonus duration +12%';

  @override
  String driveGarageRankRequired(String rank) {
    return 'Rank required: $rank';
  }

  @override
  String get driveGarageMini => 'Mini';

  @override
  String get driveGarageHatch => 'Hatchback';

  @override
  String get driveGarageSedan => 'Sedan';

  @override
  String get driveGarageCoupe => 'Coupe';

  @override
  String get driveGarageWagon => 'Wagon';

  @override
  String get driveGarageSuv => 'SUV';

  @override
  String get driveGaragePickup => 'Pickup';

  @override
  String get driveGarageCyber => 'Cybercar';

  @override
  String get driveGarageMiniPerk => 'Turbo charges 15% faster';

  @override
  String get driveGarageHatchPerk => '20% more stars on the road';

  @override
  String get driveGarageSedanPerk => '35% more stars for correct answers';

  @override
  String get driveGarageCoupePerk => 'Turbo charges 35% faster';

  @override
  String get driveGarageWagonPerk => 'Start with a shield';

  @override
  String get driveGarageSuvPerk => 'Four lives instead of three';

  @override
  String get driveGaragePickupPerk => 'Turbo and bonuses last 40% longer';

  @override
  String get driveGarageCyberPerk =>
      '7 m magnet and 25% more stars on the road';

  @override
  String get driveGaragePddBlue => 'Blue';

  @override
  String get driveGarageRacingRed => 'Red';

  @override
  String get driveGarageNeonLime => 'Lime';

  @override
  String get driveGarageEmerald => 'Emerald';

  @override
  String get driveGarageCyberGold => 'Gold';

  @override
  String get driveGarageHotPink => 'Pink';

  @override
  String get driveGarageStealthBlack => 'Black';

  @override
  String get driveGarageLeopard => 'Leopard';

  @override
  String get drivePlayBrake => 'Brake';

  @override
  String get drivePlayTurbo => 'Turbo';

  @override
  String get drivePlayLane => 'Choose a lane';

  @override
  String get drivePlayBlocked => 'Change lanes';

  @override
  String get drivePlayMissionDone => 'Mission complete';

  @override
  String get driveStars => 'Stars';

  @override
  String driveResultRewards(int count) {
    return 'Stars earned · $count';
  }

  @override
  String driveResultQuestion(int ticket, int number) {
    return 'Ticket $ticket · Question $number';
  }

  @override
  String get driveResultClosedLane => 'Closed lane';

  @override
  String get driveSteer => 'Swipe left or right to change lanes';

  @override
  String get driveTurboReady => 'Turbo ready. Swipe up';

  @override
  String get driveJump => 'Jump';

  @override
  String get driveFlip => 'Flip';

  @override
  String get driveRoll => 'Barrel roll';

  @override
  String get driveSpin => '360° spin';

  @override
  String get driveSlow => 'Slow down';

  @override
  String get driveSpeedOK => 'Within the limit';

  @override
  String get driveSpeeding => 'Speeding';

  @override
  String get driveLaneClear => 'Lane clear';

  @override
  String get driveMoveLeft => 'Move left';

  @override
  String get driveIce => 'Ice on the road';

  @override
  String get driveWater => 'Aquaplaning';

  @override
  String get driveBrakeNow => 'Red light. Brake';

  @override
  String get driveWaitGreen => 'Wait for green';

  @override
  String get driveGo => 'Go';

  @override
  String get driveRed => 'Red light';

  @override
  String get driveSlowed => 'Roadblock. Speed reduced';

  @override
  String get driveHeart => 'Extra life';

  @override
  String get driveNear => 'Close pass';

  @override
  String get driveRam => 'Ram';

  @override
  String get driveFinish => 'Run complete';

  @override
  String get driveSprintFinish => 'Sprint complete';

  @override
  String get driveExamFinish => 'Exam passed';

  @override
  String get driveGold => 'Gold medal';

  @override
  String get driveSilver => 'Silver medal';

  @override
  String get driveReverse => 'Reversed steering';

  @override
  String get driveFlat => 'Flat tire';

  @override
  String get driveFog => 'Fog';

  @override
  String get driveTraffic => 'Heavy traffic';

  @override
  String get driveShield => 'Shield';

  @override
  String get driveNitro => 'Nitro';

  @override
  String get driveMagnet => 'Magnet';

  @override
  String get driveRings => 'Drive through the rings';

  @override
  String get driveEscape => 'Dodge the roadblocks';

  @override
  String get driveWave => 'Collect the stars';

  @override
  String get gamesDriveTitle => 'Drive';

  @override
  String get gameParkingTouch => 'Bump!';

  @override
  String get gameParkingParked => 'Parked';

  @override
  String get gameParkingFindSpot => 'Find a space where parking is allowed';

  @override
  String get gameParkingBusStop => 'Not within 15 m of a bus stop';

  @override
  String get gameParkingNoStopping => 'Sign 3.27: no stopping';

  @override
  String get gameParkingJunction => 'Not within 5 m of a junction';

  @override
  String gameParkingLevel(int number) {
    return 'Level $number';
  }

  @override
  String get gameParkingNext => 'Next';

  @override
  String get gameParkingLevels => 'Levels';

  @override
  String get gamesSignsTitle => 'Sign quiz';

  @override
  String get gamesCrossroadsTitle => 'Crossroads';

  @override
  String get gamesPlay => 'Play';

  @override
  String get gamesWeeklyScoreLabel => 'This week';

  @override
  String gamesWeeklyScore(int score) {
    return 'Weekly points: $score';
  }

  @override
  String gamesRecordScore(String score) {
    return 'Best: $score';
  }

  @override
  String gamesRunsFraction(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count/$max runs',
      one: '$count/$max run',
    );
    return '$_temp0';
  }

  @override
  String gamesRefillIn(String time) {
    return 'Runs refill in: $time';
  }

  @override
  String get gamesPremiumBadge => 'Premium';

  @override
  String get gamesPremiumHint => 'Available with Premium';

  @override
  String paywallLockedGame(String game) {
    return '“$game” is available with Premium';
  }

  @override
  String get gamesResumeRide => 'Resume drive';

  @override
  String get gamesBeta => 'Beta';

  @override
  String get gameCityTitle => 'Living City';

  @override
  String gamesRunsAvailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count runs available',
      one: '$count run available',
    );
    return '$_temp0';
  }

  @override
  String get profileNickname => 'Nickname';

  @override
  String get profileNicknameError => 'Enter 1–30 characters without < or >';

  @override
  String get profilePhotoPick => 'Choose photo';

  @override
  String get profilePhotoProvider => 'Account photo';

  @override
  String get profilePhotoError =>
      'Couldn’t open this photo. Choose another image.';

  @override
  String get profileVisibility =>
      'Other players can see your nickname and avatar on the leaderboard.';

  @override
  String get profileSave => 'Save';

  @override
  String get profileSaveError =>
      'Couldn’t save your profile. Please try again.';

  @override
  String get avatarChoiceTitle => 'Avatar';

  @override
  String get avatarOwnPhoto => 'My photo';

  @override
  String get avatarCone => 'Traffic cone';

  @override
  String get gasStationName => 'GazLukPuk';

  @override
  String get gameRatingAllGames =>
      'Points for all games · mini-games: from 5 correct answers and 75% accuracy';

  @override
  String get paymentRegionUnavailable =>
      'Payment is not available in your region';

  @override
  String gameCurrentCombo(int count) {
    return 'Combo $count';
  }

  @override
  String gameRatingResultsIn(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '$days day',
    );
    String _temp1 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '$hours hour',
    );
    return 'Leaderboard ends in: $_temp0 $_temp1';
  }

  @override
  String get languageSetting => 'Language';

  @override
  String get languageRu => 'Русский';

  @override
  String get languageEn => 'English';

  @override
  String get languageKk => 'Қазақша';

  @override
  String get languageSystem => 'System default';

  @override
  String get interfaceSection => 'Interface';

  @override
  String get gameScoreRulesTitle => 'How points work';

  @override
  String get gameScoreRulesBody =>
      'Every correct answer earns points. A streak adds a small bonus; hints keep half the reward. Mistakes reset the streak, but earned points stay.';

  @override
  String gameScoreRewardLine(String game, int min, int max) {
    return '$game: $min–$max points per correct answer';
  }

  @override
  String gameScoreDailyBudget(int earned, int limit) {
    return 'Rating points today: $earned / $limit';
  }

  @override
  String gameScoreDailyLimitExplanation(int limit) {
    return 'Earn up to $limit points towards the combined ranking each day. Then keep playing for personal bests and practice. The limit resets at midnight Moscow time.';
  }

  @override
  String get premiumAccessTitle => 'Premium access';

  @override
  String get premiumBannerSubtitleUnlimited =>
      'Unlimited feed, drives and more AI';

  @override
  String premiumBannerValidUntil(String date) {
    return 'Valid\nuntil $date';
  }

  @override
  String premiumBannerCardsLeft(int remaining, int limit) {
    return 'Free cards left: $remaining of $limit';
  }

  @override
  String get premiumBannerActive => 'ACTIVE';

  @override
  String get profileProviderGoogle => 'Google account';

  @override
  String get profileProviderYandex => 'Yandex ID';

  @override
  String get profileSignedOut => 'You have signed out';

  @override
  String get profileDeleteConfirmTitle => 'Delete account?';

  @override
  String get profileDeleteConfirmBody =>
      'This will permanently delete your profile and the premium access linked to your account.';

  @override
  String get profileDeleteConfirmAction => 'Delete';

  @override
  String get profileSignOutAction => 'Sign out';

  @override
  String get profileDeleteAccountAction => 'Delete account and data';

  @override
  String get subscriptionNoExpiry => 'No expiry date';

  @override
  String get subscriptionActiveTitle => 'Premium access is active';

  @override
  String subscriptionValidUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String get subscriptionPerkFeedTitle => 'Unlimited smart feed';

  @override
  String get subscriptionPerkFeedDescription =>
      'All questions and categories are available without limits';

  @override
  String get subscriptionPerkAiTitle => 'AI explanation for every question';

  @override
  String get subscriptionPerkAiDescription =>
      'Up to 200 AI questions a day. The limit resets at midnight UTC.';

  @override
  String get subscriptionPerkVoiceTitle => 'Russian studio narration';

  @override
  String get subscriptionPerkVoiceDescription =>
      'Studio narration of questions and tickets in Russian';

  @override
  String subscriptionCancelInfoApple(String date) {
    return 'You can turn off auto-renewal or change your subscription at any time in your Apple ID account settings. If you cancel, access will remain until $date.';
  }

  @override
  String subscriptionCancelInfoGoogle(String date) {
    return 'You can turn off auto-renewal or change your payment method at any time in Google Play. If you cancel, your subscription stays active until $date.';
  }

  @override
  String get subscriptionManageAppStore => 'Manage in App Store';

  @override
  String get subscriptionManageGooglePlay => 'Manage in Google Play';

  @override
  String get restorePurchases => 'Restore purchases';

  @override
  String get paywallBadgePremiumActive => 'Premium is active';

  @override
  String paywallBadgeCardsLeft(int remaining, int limit) {
    return '$remaining of $limit cards left';
  }

  @override
  String get paywallBadgeCardsEmpty => 'Free cards are used up';

  @override
  String get yandexUserDefaultName => 'Yandex user';

  @override
  String get yandexSignInTitle => 'Sign in with Yandex ID';

  @override
  String get yandexPageLoadFailed =>
      'The Yandex sign-in page didn’t load. Check your connection.';

  @override
  String get yandexPageRetry => 'Try again';

  @override
  String get feedLoadFailed => 'Couldn\'t load questions';

  @override
  String get feedEmpty => 'No questions to show';

  @override
  String get feedSwipeHint => 'Swipe';

  @override
  String get feedTipLabel => 'Tip';

  @override
  String feedLimitRemaining(int remaining, int limit) {
    return '$remaining of $limit';
  }

  @override
  String streakBadge(int count) {
    return '$count IN A ROW';
  }

  @override
  String get streakTitle5 => 'Perfect start!';

  @override
  String get streakSubtitle5 => 'The engine\'s warm, keep going!';

  @override
  String get streakTitle10 => 'In the flow, no mistakes!';

  @override
  String get streakSubtitle10 => 'You feel the road perfectly!';

  @override
  String get streakTitle20 => 'Full throttle!';

  @override
  String get streakSubtitle20 =>
      'Ticket after ticket! The inspector is stunned!';

  @override
  String get streakTitle50 => 'Driving school legend!';

  @override
  String get streakSubtitle50 => 'Nothing will stop you on the road now!';

  @override
  String get streakTitle100 => 'Out-of-this-world level!';

  @override
  String get streakSubtitle100 =>
      'You\'ll pass the exam even with your eyes closed!';

  @override
  String get premiumCelebrationPurchasedTitle => 'Premium unlocked!';

  @override
  String get premiumCelebrationGrantedTitle => 'You\'ve got Premium!';

  @override
  String get premiumCelebrationPurchasedBody =>
      'Thank you for your support! Everything is unlocked.';

  @override
  String get premiumCelebrationGrantedBody => 'Everything is unlocked — enjoy!';

  @override
  String premiumCelebrationUntil(String date) {
    return 'Access until $date';
  }

  @override
  String get premiumCelebrationLifetime => 'Lifetime access';

  @override
  String get premiumCelebrationAction => 'Great!';

  @override
  String get aiSheetTitle => 'AI driving instructor';

  @override
  String get aiAnalysisTitle => 'AI explanation';

  @override
  String get aiLoadError =>
      'Couldn\'t get a response. Check your internet connection and try again.';

  @override
  String get aiLoadFailed => 'Couldn\'t load the answer';

  @override
  String get aiThinking => 'AI is analyzing the road situation...';

  @override
  String get aiTyping => 'The AI is typing the answer...';

  @override
  String get aiInputHint => 'Ask the AI a question...';

  @override
  String aiLimitExhausted(int limit) {
    return 'The limit of $limit questions is used up';
  }

  @override
  String get aiGoPremium => 'Premium — up to 200 AI questions a day';

  @override
  String get crossroadsReasonRedLight =>
      'Driving through a red light (clause 6.2 of the Russian Traffic Regulations). Driving on red is strictly forbidden!';

  @override
  String get crossroadsReasonEarlyExit =>
      'Entering too early: you did not yield and did not wait for the moving traffic to clear the intersection! (clause 13.8 of the Russian Traffic Regulations)';

  @override
  String get crossroadsArticleRedLight =>
      'Clause 6.2 of the Russian Traffic Regulations';

  @override
  String get crossroadsArticleEarlyExit =>
      'Clause 13.8 of the Russian Traffic Regulations';

  @override
  String get supportChatTitle => 'Support';

  @override
  String get supportChatSubtitle => 'We usually reply within a few minutes';

  @override
  String get supportChatPlaceholder => 'Type a message...';

  @override
  String get supportChatEmptyTitle => 'Support chat';

  @override
  String get supportChatEmptySubtitle =>
      'Ask any question about tickets, rules or the app — we\'re here to help.';

  @override
  String get supportChatSendFailed => 'Failed to send message';

  @override
  String get supportChatRetry => 'Retry';

  @override
  String get supportChatStaff => 'Support';

  @override
  String get supportManagerName => 'Manager Sergei';

  @override
  String get supportChatAttachPhoto => 'Attach photo';

  @override
  String get supportChatCamera => 'Take photo';

  @override
  String get supportChatGallery => 'Choose from gallery';

  @override
  String get supportChatPhoto => 'Photo';

  @override
  String get supportChatImageLoadFailed => 'Could not load the photo';

  @override
  String get supportChatClosed =>
      'Your request is closed. If you have more questions, just write here.';

  @override
  String get supportChatImageTooLarge => 'Image is too large (max 10 MB)';

  @override
  String get supportChatEmailTooltip => 'Write via email';

  @override
  String get supportChatTelegramTooltip => 'Message on Telegram';

  @override
  String supportChatEmailCopied(String email) {
    return 'Email copied: $email';
  }

  @override
  String supportChatEmailOpenFailed(String email) {
    return 'Could not open email or copy the address. Contact us at $email';
  }

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String get driverTip1Title => 'Leave at least a 3-second gap';

  @override
  String get driverTip1Body =>
      'Pass a landmark at least 3 seconds after the car ahead. Allow more time in rain or on ice.';

  @override
  String get driverTip2Title => 'Slow down before puddles';

  @override
  String get driverTip2Body =>
      'Reduce speed before a puddle. If grip is lost, ease off the accelerator; avoid sudden braking.';

  @override
  String get driverTip3Title => 'Check your blind spot';

  @override
  String get driverTip3Body =>
      'Adjust mirrors before driving. Before changing lanes, check them and take a quick look over your shoulder.';

  @override
  String get driverTip4Title => 'Signal right at a roundabout entry';

  @override
  String get driverTip4Body =>
      'In Russia, signal right when entering or leaving a roundabout. Signal lane changes while on it.';

  @override
  String get driverTip5Title => 'Keep movements smooth on ice';

  @override
  String get driverTip5Body =>
      'Slow down early. Use the steering and pedals gently, and leave a larger following gap.';

  @override
  String get driverTip6Title => 'With ABS, hold the brake down';

  @override
  String get driverTip6Body =>
      'In an emergency, press the brake firmly and keep it pressed. Pedal vibration is normal ABS operation.';

  @override
  String get driverTip7Title => 'Stop before the stop line';

  @override
  String get driverTip7Body =>
      'At a prohibiting signal, stop before the line or sign 6.16. Keep the pedestrian crossing clear.';

  @override
  String get driverTip8Title => 'Do not tailgate a truck';

  @override
  String get driverTip8Body =>
      'Leave enough space to see the road ahead. Do not start overtaking if your view is blocked.';

  @override
  String get driverTip9Title => 'On a slope, downhill traffic yields';

  @override
  String get driverTip9Body =>
      'On a slope marked 1.13 or 1.14, if an obstacle prevents passing, the downhill driver must yield.';

  @override
  String get driverTip10Title => 'Green light: check the way is clear';

  @override
  String get driverTip10Body =>
      'Yield to vehicles finishing their passage through the junction and pedestrians still crossing.';

  @override
  String get driverTip11Title => 'Slow down before the bend';

  @override
  String get driverTip11Body =>
      'Reduce speed on the straight before a bend. On slippery roads, avoid sudden movements while turning.';

  @override
  String get driverTip12Title => 'Keep wheels straight while waiting to turn';

  @override
  String get driverTip12Body =>
      'Before turning left, keep the wheels straight. This reduces the risk of being pushed into oncoming traffic.';

  @override
  String get driverTip13Title => 'Stay out of a truck’s blind spots';

  @override
  String get driverTip13Body =>
      'Do not linger beside the cab or close behind the trailer: the truck driver may not see you.';

  @override
  String get driverTip14Title => 'A car slows at a crossing? Slow down too';

  @override
  String get driverTip14Body =>
      'Reduce speed or stop as well. Continue only after yielding to pedestrians.';

  @override
  String get driverTip15Title => 'Do not squeeze past a turning truck';

  @override
  String get driverTip15Body =>
      'A trailer cuts inward on a right turn. Stay out of the gap between the truck and the kerb.';

  @override
  String get driverTip16Title => 'Demist the windscreen before driving';

  @override
  String get driverTip16Body =>
      'Direct airflow to the windscreen, turn on air conditioning and switch off recirculation.';

  @override
  String get driverTip17Title => 'Secure the car when parking on a slope';

  @override
  String get driverTip17Body =>
      'Apply the parking brake and select a gear or P. At a right-side kerb: wheels toward it downhill, away uphill.';

  @override
  String get driverTip18Title => 'Use dipped headlights in fog';

  @override
  String get driverTip18Body =>
      'Slow down and leave more space. Switch fog lights off once visibility improves.';

  @override
  String get driverTip19Title => 'Warning triangle: at least 15 or 30 m';

  @override
  String get driverTip19Body =>
      'In Russia: at least 15 m in a built-up area, 30 m outside one. Place it farther away if visibility is poor.';

  @override
  String get driverTip20Title => 'Feeling sleepy? Stop and rest';

  @override
  String get driverTip20Body =>
      'Stop somewhere safe and take a nap. Plan at least a 15-minute break every 2 hours.';

  @override
  String get driverTipCategorySafety => 'Safety';

  @override
  String get driverTipCategoryWeather => 'Weather';

  @override
  String get driverTipCategoryWinter => 'Winter driving';

  @override
  String get driverTipCategoryRules => 'Traffic rules';

  @override
  String get driverTipCategoryHighway => 'Highway';

  @override
  String get driverTipCategoryManeuver => 'Maneuvers';

  @override
  String get driverTipCategoryParking => 'Parking';

  @override
  String get driverTipCategoryComfort => 'Comfort';

  @override
  String get driverTipCategoryFuel => 'Economy';

  @override
  String get driverTipCategoryMirrors => 'Mirrors';

  @override
  String get driverTipCategoryOther => 'Tips';

  @override
  String get gameIllegalManeuver => 'Illegal maneuver';

  @override
  String get gameResultRanking => 'Ranking';

  @override
  String get gameResultNoRuns => 'No runs left';

  @override
  String get gameRatingLoading => 'Loading rankings…';

  @override
  String get gameRatingReload => 'Refresh';

  @override
  String get gameRatingPendingRun =>
      'Points from this game will be added when you return to the menu.';

  @override
  String get gameRatingNotRanked => 'Play to get on the board';

  @override
  String get gameRatingSignIn => 'Sign in to take part in the rating';

  @override
  String get gameCrossroadsCrash => 'Crash';

  @override
  String aiCorrectAnswer(String answer) {
    return 'Correct answer: **$answer**';
  }

  @override
  String get aiOfficialComment => 'Official explanation';

  @override
  String get aiNoOfficialComment =>
      'No official explanation is available for this question.';

  @override
  String get aiSuggestRule => 'Which rule applies to this question?';

  @override
  String get aiSuggestWhy => 'Why is this answer correct?';

  @override
  String get aiSuggestExceptions => 'Are there exceptions to this rule?';

  @override
  String get aiSignInRequired =>
      'Sign in to ask the AI. Official explanations are available without signing in.';

  @override
  String get aiQuotaWait =>
      'The daily AI limit has been reached. Try again after it resets.';

  @override
  String get subscriptionPerkGameDescription =>
      'City drives without waiting for runs to recharge';

  @override
  String get purchaseLegacyOwnerRequired =>
      'An older App Store purchase needs ownership verification by support. Do not pay again: contact support with your Apple receipt.';

  @override
  String get profileAppleRevokeInstructions =>
      'Your account data has been deleted. For an older Apple sign-in, also open Apple Account settings → “Sign in with Apple”, choose this app and stop using your Apple ID.';

  @override
  String get profileAppleOpenSettings => 'Apple Account settings';

  @override
  String get aiTemporaryWait =>
      'AI is temporarily unavailable. Try again later.';

  @override
  String webPayCreationReview(String order) {
    return 'We need to check this payment. Do not pay again. Open Settings → Support and give this order ID: $order';
  }

  @override
  String webPayCreationPending(String order) {
    return 'Your payment request is still processing. Do not pay again. Order: $order. If the payment page did not open, go to Settings → Support.';
  }

  @override
  String get profileAppleRevokePending =>
      'Your account data has been deleted. The request to revoke Apple access has been saved. We will finish revoking access automatically when Apple is available again.';

  @override
  String get notificationPromptTitle => 'Don\'t miss what matters';

  @override
  String get notificationPromptBody =>
      'We\'ll remind you to practise so your streak keeps going and tell you about new app features. You can turn this off in Settings.';

  @override
  String get notificationPromptEnable => 'Turn on notifications';

  @override
  String get notificationPromptLater => 'Not now';

  @override
  String get signSwiperIncorrect => 'Incorrect · −1 life';

  @override
  String signSwiperCorrectAnswer(String answer) {
    return 'Correct answer: $answer';
  }

  @override
  String get gameAnswerDetails => 'Answer details';

  @override
  String get gameAnswerCorrectStatus => 'Your answer is correct';

  @override
  String get gameAnswerWrongStatus => 'Your answer is incorrect';

  @override
  String gameYourChoiceSign(String number) {
    return 'Your choice: sign $number';
  }

  @override
  String get gameCorrectAnswerSection => 'Correct answer:';

  @override
  String get gameChooseCorrectSignPrompt =>
      'Which of these signs matches the description?';

  @override
  String get gameViolatorSelectTitle => 'What violation occurred?';

  @override
  String get gameViolatorModeBlitz => 'Blitz 60s';

  @override
  String get gameViolatorModePatrol => 'Endless Patrol';

  @override
  String get gamePedestrianYieldViolation => 'Failed to yield to pedestrian';

  @override
  String get gameSolidLineViolation => 'Crossing a solid line';

  @override
  String get gameWrongLaneTurnViolation => 'Turning from the wrong lane';

  @override
  String get gamePrioritySignViolation => 'Failure to yield at priority sign';

  @override
  String get gameArrowYieldViolation =>
      'Failing to yield when turning on arrow with red';

  @override
  String get gameWaffleBlockViolation =>
      'Stopping inside an intersection during gridlock (Cl. 13.2)';

  @override
  String get gameEmergencyYieldViolation =>
      'Failed to yield to emergency vehicle';

  @override
  String get gameNoLightsViolation => 'Driving without lights at night';

  @override
  String get gameWeatherSpeedViolation =>
      'Speed inappropriate for weather / skid';

  @override
  String get gameViolatorLifeRestored => 'Streak x5! Life restored (+1 ❤️)';

  @override
  String get gameViolatorPhaseDusk => 'Dusk at the intersection';

  @override
  String get gameViolatorPhaseNight => 'Night patrol: stay alert';

  @override
  String get gameViolatorPhaseRain => 'Heavy rain: slippery asphalt';

  @override
  String get gameViolatorEmergencyExempt =>
      'False alarm! Emergency vehicle has the right of way';

  @override
  String get gameViolatorMissedLifeWarning => 'Violator missed!';

  @override
  String get gameViolatorCaught => 'Violator identified!';

  @override
  String get gameViolatorFalseAlarm => 'False alarm! Car obeys rules';

  @override
  String get gameViolatorWrongQualification => 'Incorrect violation type';

  @override
  String get gameViolatorMissed => 'Violator missed!';

  @override
  String get gameViolatorTapHint => 'Tap a car that violates traffic rules';

  @override
  String get gameViolatorsCaughtStat => 'Violators identified';

  @override
  String get premiumBannerSubtitle =>
      'Pass your exam the first time with our app';

  @override
  String get premiumPlansTitle => 'Choose your Premium plan';

  @override
  String get premiumRatingValue => '4.7';

  @override
  String get premiumRatingLabel => 'average rating';

  @override
  String get premiumPassRateValue => '96.8%';

  @override
  String get premiumPassRateLabel => 'exam pass rate';

  @override
  String get premiumBenefitGamesTitle => 'Unlimited';

  @override
  String get premiumBenefitGamesDetail => 'access\nto all games';

  @override
  String get premiumBenefitAiTitle => 'AI instructor';

  @override
  String get premiumBenefitAiDetail => 'for question explanations';

  @override
  String get premiumBenefitVoiceTitle => 'High-quality';

  @override
  String get premiumBenefitVoiceDetail => 'Russian voice-over';

  @override
  String get premiumBenefitFeedTitle => 'Unlimited';

  @override
  String get premiumBenefitFeedDetail => 'question feed';

  @override
  String roadSignsQuestionNumber(int number) {
    return 'Question $number';
  }

  @override
  String roadSignsOption(int number) {
    return 'Option $number';
  }

  @override
  String roadSignsSignNumber(String number) {
    return 'Sign $number';
  }

  @override
  String get roadSignsChooseHint => 'Tap the matching sign';

  @override
  String roadSignsCorrectPoints(int points) {
    return 'Correct! +$points';
  }

  @override
  String get roadSignsWrongFeedback => 'Incorrect · −1 life';

  @override
  String get gameLifeLost => 'One life lost';

  @override
  String get rateUs => 'Rate us';

  @override
  String get rateUsOpenFailed => 'Could not open the store. Please try again.';

  @override
  String get marathon => 'Marathon';

  @override
  String get marathonResumeTitle => 'Continue the marathon?';

  @override
  String marathonProgress(int answered, int total) {
    return '$answered of $total';
  }

  @override
  String get marathonRestart => 'Reset and start again';

  @override
  String get marathonCompleted => 'Marathon complete!';

  @override
  String get marathonViewResults => 'View results';

  @override
  String get marathonOpenFailed =>
      'Could not open the marathon. Please try again.';

  @override
  String get marathonSaveFailed =>
      'Could not save the marathon. Please try again before leaving.';

  @override
  String get crossroadsNobodyMoves => 'Nobody may move';

  @override
  String get crossroadsReasonOfficer =>
      'The officer’s signal prohibits this manoeuvre. Wait for permission. Flashing lights and a siren do not override the officer.';

  @override
  String get crossroadsArticleOfficer =>
      'Clauses 6.10, 6.15 and 3.1 of the Russian Traffic Regulations';

  @override
  String get crossroadsReasonCanGo =>
      'The officer permits one or more road users to move. Select someone who may proceed now.';

  @override
  String get violatorClassificationTitle => 'Choose the violation';

  @override
  String get violatorRedLight => 'Running a red light';

  @override
  String get violatorPedestrianYield => 'Failed to yield to pedestrian';

  @override
  String get violatorSolidLine => 'Crossing solid line 1.1';

  @override
  String get violatorWrongLaneTurn => 'Turn from wrong lane';

  @override
  String get violatorPrioritySign => 'Sign 2.4 Yield violation';

  @override
  String get violatorArrowYield => 'Failed to yield on arrow with red';

  @override
  String get violatorWaffleBlock => 'Gridlock on intersection';

  @override
  String get violatorEmergencyYield => 'Failed to yield to emergency vehicle';

  @override
  String get violatorNoLights => 'Driving without lights at night';

  @override
  String get violatorWeatherSpeed => 'Speed inappropriate for weather / skid';

  @override
  String get inboxTitle => 'Notifications';

  @override
  String get inboxEmpty =>
      'App news and messages about your subscription will appear here';

  @override
  String inboxUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread',
      one: '$count unread',
    );
    return '$_temp0';
  }

  @override
  String get inboxPremiumStartedTitle => 'Premium activated';

  @override
  String inboxPremiumStartedBody(String date) {
    return 'Premium is active until $date. Thank you for studying with us!';
  }

  @override
  String get inboxPremiumStartedForever =>
      'Premium is active with no end date. Thank you for studying with us!';

  @override
  String get inboxPremiumEndedTitle => 'Premium has ended';

  @override
  String inboxPremiumEndedBody(String date) {
    return 'Premium expired on $date. Renew it to get unlimited access back.';
  }

  @override
  String get inboxRenew => 'Renew';

  @override
  String inboxUpdateTitle(String version) {
    return 'Version $version is out';
  }

  @override
  String get inboxUpdateBody => 'Update the app to get new features and fixes.';

  @override
  String get inboxUpdateAction => 'Update';

  @override
  String get inboxOpen => 'Open';

  @override
  String get inboxPictureTitle => 'New message';

  @override
  String get trainingKeyboardHint =>
      'Numbers — answer · Enter — continue · ←/→ — questions · Esc — back';

  @override
  String get examKeyboardHint =>
      'Numbers — answer · ←/→ — questions · Esc — back';

  @override
  String get gameParkingSearchMission =>
      'Find a free space and park on your own — no hints';

  @override
  String get gameParkingMissionHotel => 'Drive up to the hotel entrance';

  @override
  String get gameParkingMissionBayForward => 'Nose first into a bay';

  @override
  String get gameParkingMissionAngle => 'Angled parking, nose first';

  @override
  String get gameParkingMissionFuel =>
      'Filler on the right: the pump must be on your right';

  @override
  String get gameParkingMissionWash => 'Nose first into a wash bay';

  @override
  String get gameParkingMissionBayReverse => 'Reverse into a bay';

  @override
  String get gameParkingMissionParallel => 'Parallel parking in reverse';

  @override
  String get gameParkingMissionParallelLeft =>
      'One-way street: parallel parking on the left';

  @override
  String get gameParkingMissionGarage => 'Reverse into the garage';

  @override
  String get gameParkingMissionGate => 'Reverse into the yard';

  @override
  String get gameParkingMissionBackAngle => 'Reverse angled parking';

  @override
  String get gameParkingMissionCamp =>
      'Reverse onto the pitch between the trees';

  @override
  String get gameParkingMissionThreePoint => 'Three-point turn';

  @override
  String get gameParkingMissionDriveway =>
      'U-turn backing into a driveway on the right';

  @override
  String get gameParkingMissionTwoStep =>
      'Narrow drive: nose first in two moves';

  @override
  String get gameParkingMissionColumns => 'Reverse in between the pillars';

  @override
  String get gameParkingMissionPassage =>
      'Into the courtyard through a narrow passage';

  @override
  String get gameParkingMissionExam =>
      'Driving test: parallel parking between posts';

  @override
  String get gameParkingMissionExit => 'Pull out of a tight kerbside space';

  @override
  String get gameParkingMissionYard =>
      'Find a space in the yard where you may park';

  @override
  String get gameParkingDisabled =>
      'A disabled space: sign 6.4 with plate 8.17';

  @override
  String get gameParkingCrosswalk =>
      'No parking within 5 m before a crossing (12.4)';

  @override
  String get gameParkingDriveway => 'Do not block a driveway (12.4)';

  @override
  String get gameParkingSignHotel => 'HOTEL';

  @override
  String get gameParkingSignSchool => 'DRIVING SCHOOL';

  @override
  String get gameParkingSignMarket => 'SUPERMARKET';

  @override
  String get gameParkingSignFuel => 'FUEL';

  @override
  String get gameParkingSignShop => 'SHOP';

  @override
  String get gameParkingSignWash => 'CAR WASH';

  @override
  String get gameParkingSignOffice => 'BUSINESS CENTRE';

  @override
  String get gameParkingSignStation => 'STATION';

  @override
  String get gameParkingSignCafe => 'CAFÉ';

  @override
  String get gameParkingSignExam => 'TEST GROUND';

  @override
  String get gameParkingSignExit => 'EXIT';

  @override
  String get gameParkingSignMall => 'SHOPPING CENTRE';

  @override
  String get gameParkingSignSchoolBuilding => 'SCHOOL';

  @override
  String get progressSyncDeferred =>
      'Progress is saved on this device. Sync will resume when the server is available.';

  @override
  String get checkoutStepReturn => 'Return to the app';

  @override
  String get checkoutAccount => 'Premium will be added to this account';

  @override
  String get checkoutChangeAccount => 'Back to sign in';

  @override
  String get checkoutExistingPremium =>
      'You already have Premium. This purchase adds time after your current access ends. It does not cancel any App Store or Google Play auto-renewal.';

  @override
  String get checkoutChoosePlan => 'Choose your access period';

  @override
  String get checkoutReceiptEmailLabel => 'Email for receipt';

  @override
  String get checkoutPaymentTerms =>
      'One-time payment with no auto-renewal. By choosing “Pay via SBP”, you accept the terms of service. Payment opens on Platega’s secure page; the total, including any fee, is shown before you confirm with your bank.';

  @override
  String get checkoutUnavailable =>
      'SBP availability could not be confirmed. Check your connection and refresh payment availability.';

  @override
  String get checkoutRetryAvailability => 'Check SBP availability';

  @override
  String get checkoutCheck => 'Check payment';

  @override
  String get checkoutContinue => 'Continue this payment';

  @override
  String get checkoutChooseAgain => 'Choose a plan again';

  @override
  String get checkoutPaid =>
      'Payment confirmed. Premium has been added to your account.';

  @override
  String get checkoutReturn =>
      'Open the app on your phone and sign in to the account shown above. Your status updates automatically when online. You can close this page.';

  @override
  String get checkoutCanceled =>
      'This payment was not completed or was refunded. If you see a charge, contact support with the order number before paying again.';

  @override
  String get checkoutCheckFailed =>
      'Could not check payment. Check your connection and make sure you are signed in to the account that started it. Do not pay again until its result is checked.';

  @override
  String get checkoutCreateRetry =>
      'The payment request result could not be received. Your plan and email are retained: retry the same request to recover payment. Contact support if the problem persists.';

  @override
  String get checkoutRetryCreate => 'Retry the same request';

  @override
  String get checkoutSupport => 'Payment support';

  @override
  String checkoutOrder(String order) {
    return 'Order: $order';
  }

  @override
  String get checkoutDurationWeek => '7 days of access';

  @override
  String get checkoutDurationMonth => '30 days of access';

  @override
  String get checkoutDurationQuarter => '90 days of access';

  @override
  String get checkoutDurationHalfYear => '180 days of access';

  @override
  String get paywallEveryMonth => 'every month';

  @override
  String get paywallEveryHalfYear => 'every 6 months';

  @override
  String get checkoutYandex => 'Yandex ID';

  @override
  String get checkoutTabAccount => 'Sign in';

  @override
  String get checkoutTabPayment => 'Payment';

  @override
  String get checkoutTabDone => 'Done';

  @override
  String get checkoutSignInTitle => 'Sign in to your account';

  @override
  String get checkoutSignInSubtitle => 'Choose the account you use in the app.';

  @override
  String get checkoutWaitingTitle => 'Checking your payment';

  @override
  String get checkoutIssueTitle => 'Check your payment status';

  @override
  String get checkoutWaitingSubtitle =>
      'The result will appear here once your payment is verified.';

  @override
  String get checkoutAccountPaid => 'Premium is active on this account';

  @override
  String checkoutStageLabel(int step, String title) {
    return 'Step $step of 3: $title';
  }

  @override
  String get checkoutStageCompleted => 'Completed';

  @override
  String get referralSettingsTitle => 'Invite a friend';

  @override
  String get referralSettingsSubtitle => '2 Premium days each';

  @override
  String get referralPlansTitle => 'Enter a promo code';

  @override
  String get referralPlansSubtitle => 'A friend’s code or a promotional code';

  @override
  String get referralModalTitle => '2 Premium days each';

  @override
  String referralEqualReward(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'You both get $_temp0 of Premium when your friend uses the code.';
  }

  @override
  String referralRules(int inviter, int friend) {
    return 'A friend uses your code — you get $inviter days of Premium, they get $friend.';
  }

  @override
  String get referralYourCode => 'Your code';

  @override
  String get referralCopyCode => 'Copy code';

  @override
  String get referralShareButton => 'Share invitation';

  @override
  String get referralInviteCopied => 'Invitation copied';

  @override
  String referralStatsInvited(int count) {
    return 'Friends who used your code: $count';
  }

  @override
  String referralStatsDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '$days day',
    );
    return 'Earned: $_temp0';
  }

  @override
  String get referralEnterCodeTitle => 'Code from a friend';

  @override
  String get referralEnterCodeHint => 'Code or link';

  @override
  String get referralCodeOnce => 'One code per account';

  @override
  String get referralActivateButton => 'Redeem code';

  @override
  String get referralActivating => 'Redeeming…';

  @override
  String referralSuccessDays(int days, String code) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '$days day',
    );
    return 'You received $_temp0 with promo code $code';
  }

  @override
  String get referralSignInRequired => 'Sign in and try again.';

  @override
  String get referralSignInButton => 'Sign in to get your code';

  @override
  String get referralErrorSelf => 'This is your code. Enter a friend’s code.';

  @override
  String get referralErrorAlreadyUsed => 'You’ve already used an invite code.';

  @override
  String get referralErrorNotFound =>
      'Code not found. Check the code and try again.';

  @override
  String get referralErrorInvalid =>
      'Enter a code using Latin letters or paste an invite link.';

  @override
  String get referralErrorRateLimited => 'Too many attempts. Try again later.';

  @override
  String get referralClaimPending =>
      'Your reward is pending. Try again later with the same code.';

  @override
  String get referralClaimError => 'Couldn’t check the code. Try again.';

  @override
  String referralShareText(String code, String link, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '$days day',
    );
    return 'Russian Traffic Rules: Get $_temp0 of Premium with code $code. Enter it in the app settings or open this link: $link';
  }

  @override
  String get referralCodeCopied => 'Code copied';

  @override
  String get referralCopyError => 'Couldn’t copy';

  @override
  String get referralLoadError => 'Couldn’t load your code';

  @override
  String get referralRetryButton => 'Retry';

  @override
  String get promoTitle => 'Enter a promo code';

  @override
  String get promoFieldTitle => 'Promo code';

  @override
  String get promoDescription => 'A friend’s code or a promotional code';

  @override
  String get promoTerms =>
      'A friend’s code can be used once, within 7 days of signing up.';

  @override
  String get promoReferralTerms =>
      'Your friend can redeem the code within 7 days of signing up. One friend’s code per account.';

  @override
  String get promoReferralIneligible =>
      'Friend codes are only available within 7 days of signing up.';

  @override
  String get promoUnavailable => 'This promo code is currently unavailable.';

  @override
  String get promoExpired => 'This promo code has expired.';

  @override
  String get promoNotStarted => 'This promotion hasn’t started yet.';

  @override
  String get promoExhausted =>
      'This promo code has reached its redemption limit.';

  @override
  String get promoAlreadyApplied =>
      'This code has already been activated. No additional days were added.';

  @override
  String get appName => 'Russian Traffic Rules 2027';

  @override
  String roadSignsFolkPrompt(String name) {
    return 'Which sign is commonly called “$name”?';
  }

  @override
  String roadSignsTitlePrompt(String title) {
    return 'Which of these signs is “$title”?';
  }

  @override
  String roadSignsMeaningPrompt(String meaning) {
    return 'Which sign means “$meaning”?';
  }

  @override
  String get roadSignsMeaning2_1 =>
      'Gives priority at uncontrolled intersections';

  @override
  String get roadSignsMeaning2_2 => 'Marks the end of a priority road';

  @override
  String get roadSignsMeaning2_4 =>
      'Requires you to give way to vehicles on the intersecting road';

  @override
  String get roadSignsMeaning2_5 =>
      'Requires a complete stop before the stop line';

  @override
  String get roadSignsMeaning2_6 =>
      'Prohibits entering a narrow road section if this would impede oncoming traffic';

  @override
  String get roadSignsMeaning2_7 =>
      'Gives priority over oncoming vehicles on a narrow road section';

  @override
  String get roadSignsMeaning3_1 =>
      'Prohibits entry by all vehicles in this direction';

  @override
  String get roadSignsMeaning3_2 =>
      'Prohibits traffic by all vehicles in both directions';

  @override
  String get roadSignsMeaning3_3 => 'Prohibits traffic by all motor vehicles';

  @override
  String get roadSignsMeaning3_4 =>
      'Prohibits trucks with a maximum authorised mass over 3.5 tonnes';

  @override
  String get roadSignsMeaning3_5 =>
      'Prohibits traffic by motorcycles of any type';

  @override
  String get roadSignsMeaning3_6 =>
      'Prohibits traffic by all tractors and self-propelled machines';

  @override
  String get roadSignsMeaning3_7 =>
      'Prohibits trucks and tractors with trailers, as well as towing';

  @override
  String get roadSignsMeaning3_10 =>
      'Prohibits pedestrians and users of personal mobility devices';

  @override
  String get roadSignsMeaning3_18_1 =>
      'Prohibits turning right at the nearest road intersection';

  @override
  String get roadSignsMeaning3_18_2 =>
      'Prohibits turning left at the nearest road intersection';

  @override
  String get roadSignsMeaning3_19 =>
      'Prohibits U-turns only; turning left is allowed';

  @override
  String get roadSignsMeaning3_20 =>
      'Prohibits overtaking, except for slow-moving and two-wheeled vehicles';

  @override
  String get roadSignsMeaning3_22 =>
      'Prohibits trucks over 3.5 tonnes from overtaking any vehicle';

  @override
  String get roadSignsMeaning3_24 =>
      'Prohibits driving faster than the speed shown on the sign';

  @override
  String get roadSignsMeaning3_27 => 'Prohibits both stopping and parking';

  @override
  String get roadSignsMeaning3_28 =>
      'Prohibits parking; brief stops are allowed';

  @override
  String get roadSignsMeaning4_1_1 => 'Requires you to go straight ahead only';

  @override
  String get roadSignsMeaning4_1_2 => 'Requires you to turn right only';

  @override
  String get roadSignsMeaning4_1_3 =>
      'Requires you to turn left or make a U-turn';

  @override
  String get roadSignsMeaning4_1_4 =>
      'Requires you to go straight ahead or turn right';

  @override
  String get roadSignsMeaning4_1_5 =>
      'Requires you to go straight ahead, turn left or make a U-turn';

  @override
  String get roadSignsMeaning4_1_6 =>
      'Requires you to turn right, turn left or make a U-turn';

  @override
  String get roadSignsMeaning4_2_1 =>
      'Allows you to pass an obstruction on the right only';

  @override
  String get roadSignsMeaning4_2_2 =>
      'Allows you to pass an obstruction on the left only';

  @override
  String get roadSignsMeaning4_2_3 =>
      'Allows you to pass an obstruction on either side';

  @override
  String get roadSignsMeaning4_3 =>
      'Requires you to follow the arrows around a roundabout';

  @override
  String get roadSignsMeaning4_6 =>
      'Prohibits driving slower than the speed shown on the sign';

  @override
  String get roadSignsMeaning5_1 =>
      'Marks a road with the highest speed limit for cars';

  @override
  String get roadSignsMeaning5_3 =>
      'Marks a road for cars, buses and motorcycles only';

  @override
  String get roadSignsMeaning5_5 =>
      'Marks a road where traffic uses the full width in one direction';

  @override
  String get roadSignsMeaning5_11_1 =>
      'Marks a road with a contraflow lane for route vehicles';

  @override
  String get roadSignsMeaning5_14_1 =>
      'Marks a dedicated lane for route vehicles';

  @override
  String get roadSignsMeaning5_19_1 =>
      'Marks a designated pedestrian crossing at road level';

  @override
  String get roadSignsMeaning5_20 =>
      'Marks the exact location of an artificial road hump';

  @override
  String get roadSignsMeaning5_21 =>
      'Marks entry to an area with special rules for pedestrians';

  @override
  String get roadSignsMeaning5_27 => 'Marks the start of a no-parking zone';

  @override
  String get roadSignsMeaning5_31 =>
      'Marks the start of a zone with a maximum speed limit';

  @override
  String get roadSignsMeaning6_4 => 'Marks an area for parking vehicles';

  @override
  String get roadSignsMeaning6_8_1 => 'Marks a road with no through route';

  @override
  String get roadSignsMeaning6_16 =>
      'Shows where to stop for a traffic light or traffic controller';

  @override
  String get roadSignsMeaning8_8 =>
      'Indicates that services are provided for a fee only';

  @override
  String get supportAttachmentSticker => '[Sticker]';

  @override
  String get supportAttachmentVoice => '[Voice message]';

  @override
  String get supportAttachmentDocument => '[Document]';

  @override
  String get supportAttachmentOther => '[Attachment]';

  @override
  String get homeWidgetName => 'Study streak';

  @override
  String get homeWidgetDescription =>
      'Your current streak and personal best on your home screen.';

  @override
  String get homeWidgetCurrent => 'Day streak';

  @override
  String get homeWidgetBest => 'Best streak';

  @override
  String get homeWidgetDone => 'Done for today';

  @override
  String get homeWidgetContinue => 'Keep your streak today';

  @override
  String get homeWidgetStart => 'Start a new streak';

  @override
  String get homeWidgetFlameName => 'Streak · Flame';

  @override
  String get homeWidgetFlameDescription =>
      'Your streak and personal best. The wide widget shows which of the last seven days you studied.';

  @override
  String get homeWidgetMinimalName => 'Streak · Minimal';

  @override
  String get homeWidgetMinimalDescription =>
      'A clean streak counter and personal best. The background changes after studying.';

  @override
  String get homeWidgetRecordName => 'Streak · Record';

  @override
  String get homeWidgetRecordDescription =>
      'Your streak, personal best and progress. Orange after studying today.';

  @override
  String get addToFavorites => 'Add to favorites';

  @override
  String get removeFromFavorites => 'Remove from favorites';

  @override
  String get gamePaintGoldMetallic => 'gold metallic';

  @override
  String get gamePaintCarbon => 'carbon';

  @override
  String get gamePaintRuby => 'ruby';

  @override
  String gameGaragePaintSeasonHint(int rank) {
    return 'Unlocks for Season Top $rank';
  }

  @override
  String get ratingLeagueCadet => 'Cadet';

  @override
  String get ratingLeagueDriver => 'Driver';

  @override
  String get ratingLeagueConfident => 'Confident';

  @override
  String get ratingLeaguePro => 'Pro';

  @override
  String get ratingLeagueInstructor => 'Instructor';

  @override
  String get ratingLeagueLegend => 'Traffic Legend';

  @override
  String get gameRankPending =>
      'Game points are pending. We’ll retry automatically.';

  @override
  String get gameRankUnverified =>
      'Your last game result was saved locally but did not count towards the ranking.';

  @override
  String get ratingTitle => 'Rating';

  @override
  String get ratingTabLeague => 'League';

  @override
  String get ratingTabSeason => 'Season';

  @override
  String get ratingTabSchool => 'My group';

  @override
  String ratingSeasonTitle(String season) {
    return 'Season · $season';
  }

  @override
  String get ratingHallOfFame => 'Hall of Fame';

  @override
  String get ratingHallOfFameEmpty =>
      'Hall of Fame will appear after the first season ends';

  @override
  String ratingDailyProgress(String points, int runs, int percent) {
    return 'Today: $points · Games $runs/4 ($percent%)';
  }

  @override
  String get ratingComboDone => 'Daily Combo ✓';

  @override
  String get ratingComboPending => 'Daily Combo: study + game (+150)';

  @override
  String get ratingZonePromote => 'Promotion zone';

  @override
  String get ratingZoneStay => 'Safe zone';

  @override
  String get ratingZoneDemote => 'Demotion zone';

  @override
  String get ratingCohortJoinHint =>
      'Complete a ticket or play a game to join this week’s leaderboard.';

  @override
  String get ratingModeWeek => 'Week';

  @override
  String get ratingModeMonth => 'Month';

  @override
  String get ratingSchoolEmpty =>
      'No points in your driving school group yet this week';

  @override
  String get ratingGuestTitle => 'Compete in Traffic Leagues';

  @override
  String get ratingGuestHint =>
      'Sign in to earn points from games and tickets, climb leagues, and win rewards';

  @override
  String get ratingSignInAction => 'Sign in to start';

  @override
  String get ratingHowItWorks => 'How points are earned';

  @override
  String get ratingRulesTitle => 'Rating rules';

  @override
  String get ratingRulesBody =>
      '• Study: new questions (+15), tickets (+120 / +250), mistake fixes (+30), and exams (+250 / +400).\n• Games: points per run (up to 2,500/day).\n• Bonuses: +150 Daily Combo (study + game) and streak bonus up to ×1.30.\n• Leagues & season: 6 weekly league tiers; seasons run monthly.';

  @override
  String get ratingSeasonRewardsTitle => 'Season Top 5 rewards';

  @override
  String get ratingSeasonRewardsSubtitle =>
      'Awarded at month end; weekly leagues give no prizes';

  @override
  String get ratingSeasonRewardsTop3Places => '1st–3rd';

  @override
  String get ratingSeasonRewardsTop3Desc =>
      'Hall of Fame \"Top 3\" badge & 3 Garage paints: gold, carbon & ruby';

  @override
  String get ratingSeasonRewardsTop5Places => '4th–5th';

  @override
  String get ratingSeasonRewardsTop5Desc =>
      'Hall of Fame \"Top 5\" badge & 2 Garage paints: gold & carbon';

  @override
  String get ratingResultSeasonBadgeTop3 => 'Hall of Fame \"Top 3\" badge';

  @override
  String get ratingResultSeasonBadgeTop5 => 'Hall of Fame \"Top 5\" badge';

  @override
  String get ratingResultWeekTitle => 'Weekly results';

  @override
  String get ratingResultSeasonTitle => 'Season results';

  @override
  String ratingResultPromoted(String league) {
    return 'Promoted to \"$league\"!';
  }

  @override
  String ratingResultStayed(String league) {
    return 'You stayed in \"$league\" league';
  }

  @override
  String ratingResultDemoted(String league) {
    return 'Moved to \"$league\" league';
  }

  @override
  String ratingResultSoftReset(String league) {
    return 'New month! Season starts in \"$league\" league';
  }

  @override
  String ratingResultPlace(int rank, int total) {
    return '#$rank of $total';
  }

  @override
  String get ratingResultMedalGold => 'Weekly Gold Medal';

  @override
  String get ratingResultMedalSilver => 'Weekly Silver Medal';

  @override
  String get ratingResultMedalBronze => 'Weekly Bronze Medal';

  @override
  String ratingResultFuelBoost(int hours) {
    return 'Unlimited Living City for ${hours}h';
  }

  @override
  String ratingResultPaintUnlocked(String paint) {
    return 'Garage paint unlocked: $paint';
  }

  @override
  String get ratingResultContinue => 'Awesome!';

  @override
  String get ratingProfileCardTitle => 'League & Trophies';

  @override
  String ratingMedalsSummary(int gold, int silver, int bronze) {
    return 'Medals: 🥇 $gold · 🥈 $silver · 🥉 $bronze';
  }

  @override
  String ratingBestSeasonRank(int rank) {
    return 'Best season: #$rank';
  }

  @override
  String ratingFuelBoostBadge(int hours) {
    return 'Unlimited fuel: ${hours}h left';
  }

  @override
  String ratingHomeLeaguePlace(String league, int rank) {
    return '$league · #$rank';
  }

  @override
  String ratingHomeLeagueStart(String league) {
    return '\"$league\" league';
  }

  @override
  String get ratingReminderTitle => 'Weekly finale is near!';

  @override
  String get ratingReminderBodyPromote =>
      'Less than 4 hours left — you are close to the promotion zone!';

  @override
  String ratingReminderBodyDemote(String league) {
    return 'Less than 4 hours left — hold your spot in \"$league\" league!';
  }

  @override
  String get settingsRatingReminders => 'Weekly rating reminders';

  @override
  String get settingsRatingRemindersHint =>
      'Sunday evening alert if you are near promotion or demotion';

  @override
  String ratingPointsToast(int points) {
    return '+$points rating';
  }

  @override
  String ratingTodayPoints(String points) {
    return 'Today: +$points';
  }

  @override
  String get ratingComboShort => 'Combo +150';

  @override
  String ratingEndsInDaysHours(int days, int hours) {
    return '${days}d ${hours}h';
  }

  @override
  String ratingEndsInHours(int hours) {
    return '${hours}h';
  }

  @override
  String get ratingTop5Prizes => 'Top 5 prizes';

  @override
  String get ratingRuleStudyTitle => 'Study';

  @override
  String get ratingRuleStudyDesc =>
      'New questions (+15), tickets (+120 / +250), mistakes (+30), and exams (+250 / +400)';

  @override
  String get ratingRuleGamesTitle => 'Games';

  @override
  String get ratingRuleGamesDesc =>
      'Points from Living City and mini-games — up to 2,500/day';

  @override
  String get ratingRuleBonusTitle => 'Combo & streak';

  @override
  String get ratingRuleBonusDesc =>
      '+150 for studying and playing on the same day, plus streak up to ×1.3';

  @override
  String get ratingRuleLeaguesTitle => 'Leagues & season';

  @override
  String get ratingRuleLeaguesDesc =>
      '6 weekly leagues. Monthly Top 5 unlocks Hall of Fame badges and Garage paints';

  @override
  String get ratingMetricPlace => 'Rank';

  @override
  String get ratingMetricCombo => 'Combo';

  @override
  String get ratingMetricFuel => 'Fuel';

  @override
  String get ratingMetricTimeLeft => 'Ends in';

  @override
  String get ratingWeeklyPointsHeader => 'Weekly points';

  @override
  String get ratingWeekScoreLabel => 'this week';

  @override
  String get ratingSeasonScoreLabel => 'this season';

  @override
  String ratingEndsInDays(int days) {
    return '${days}d';
  }

  @override
  String ratingFuelBoostShort(int hours) {
    return '${hours}h';
  }

  @override
  String ratingLeagueOfTotal(int tier, int total) {
    return '$tier of $total';
  }

  @override
  String get ratingRuleNewQuestions => 'New questions';

  @override
  String get ratingRuleTicketsPass => 'Ticket / flawless';

  @override
  String get ratingRuleMistakeFix => 'Mistake review';

  @override
  String get ratingRuleExamPass => 'Exam / flawless';

  @override
  String get ratingRuleGamesCap => 'Up to 2,500 / day';

  @override
  String get ratingRuleComboLabel => 'Study + game';

  @override
  String get ratingRuleStreakLabel => 'Daily streak';

  @override
  String get ratingRuleStreakValue => 'up to ×1.3';

  @override
  String get ratingRuleLeaguesWeekly => '6 leagues';

  @override
  String get ratingRuleLeaguesWeeklyValue => 'weekly';

  @override
  String get ratingRuleSeasonTop5 => 'Season · Top 5';

  @override
  String get ratingRuleSeasonTop5Value => 'badge & paints';

  @override
  String get ratingRewardTop3Badge => 'Top 3 badge';

  @override
  String get ratingRewardTop5Badge => 'Top 5 badge';

  @override
  String get ratingRuleGamesAndBonuses => 'Games & bonuses';

  @override
  String get lavaSubscribe => 'Subscribe with automatic renewal via Lava.top';

  @override
  String get lavaOn => 'Auto-renewal is on';

  @override
  String get lavaOff => 'Auto-renewal is off';

  @override
  String get lavaStop => 'Turn off automatic renewal';

  @override
  String get lavaConfirm => 'Turn off auto-renewal?';

  @override
  String get lavaUnknown =>
      'Try again or turn off auto-renewal in My purchases on Lava.top.';

  @override
  String get lavaKeep => 'Keep auto-renewal';

  @override
  String get lavaConfirmAction => 'Turn off auto-renewal';

  @override
  String lavaRetain(String date) {
    return 'You won’t be charged again. You’ll keep Premium until $date.';
  }

  @override
  String lavaNext(String date) {
    return 'Next charge on $date';
  }

  @override
  String lavaMonthly(String price) {
    return '$price a month';
  }

  @override
  String lavaPeriod(String price, int days) {
    return '$price every $days days';
  }

  @override
  String get lavaChecking => 'Loading your subscription…';

  @override
  String get lavaStopping => 'Turning off auto-renewal…';

  @override
  String get lavaUnconfirmed => 'Cancellation not confirmed';

  @override
  String get lavaRetry => 'Try again';

  @override
  String get lavaErrorTitle => 'Subscription status unavailable';

  @override
  String get lavaManage => 'Manage subscription';

  @override
  String get subscriptionSupportAction => 'Support';

  @override
  String get subscriptionStatusActive => 'Active';

  @override
  String subscriptionUntilDate(String date) {
    return 'Until $date';
  }

  @override
  String get subscriptionNoRenewalTitle => 'No auto-renewal';

  @override
  String get subscriptionNoRenewalNote => 'No further charges';

  @override
  String get subscriptionStoreHintApple =>
      'Manage or cancel your subscription in Apple ID settings';

  @override
  String get subscriptionStoreHintGoogle =>
      'Manage or cancel your subscription in Google Play';

  @override
  String gameGaragePaintLeagueHint(String league) {
    return 'Unlocks in $league league';
  }

  @override
  String get ratingLeaguesAction => 'Leagues';

  @override
  String get ratingLeaguesSheetTitle => 'Leagues & rewards';

  @override
  String ratingLeagueBannerMeta(int tier, int total, String timeLeft) {
    return 'League $tier of $total · $timeLeft';
  }

  @override
  String ratingLeagueStep(int tier) {
    return 'League $tier';
  }

  @override
  String get ratingLeagueCurrentBadge => 'Current';

  @override
  String get ratingLeaguesResetNote => 'Results on Sunday at 23:59 MSK';

  @override
  String ratingPromoteToLeague(String league) {
    return 'To $league';
  }

  @override
  String ratingDemoteToLeague(String league) {
    return 'Drop to $league';
  }

  @override
  String get ratingStartWeekTitle => 'Earn your first points';

  @override
  String get ratingActionSolveTicket => 'Solve a ticket';

  @override
  String get ratingActionPlay => 'Play';

  @override
  String ratingShareRankText(
    int rank,
    String league,
    String appName,
    String url,
  ) {
    return 'I\'m #$rank in the $league league on $appName! Try to beat me: $url';
  }

  @override
  String ratingShareLeagueText(String league, String appName, String url) {
    return 'Competing in the $league league on $appName! Join me: $url';
  }

  @override
  String ratingLeagueStepOfTotal(int tier, int total) {
    return 'My league · $tier of $total';
  }

  @override
  String ratingLeagueHeroHoldTop(int rank, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Stay in the top $count',
      one: 'Keep the lead',
    );
    return 'You’re #$rank. $_temp0 to move up.';
  }

  @override
  String ratingLeagueHeroAimTop(int rank, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Finish in the top $count',
      one: 'Finish first',
    );
    return 'You’re #$rank. $_temp0 to move up.';
  }

  @override
  String ratingLeagueHeroDemote(int rank, int count) {
    return 'You’re #$rank. Finish in the top $count to stay in this league.';
  }

  @override
  String ratingLeagueHeroMaxSafe(int rank) {
    return 'You’re #$rank in the highest league.';
  }

  @override
  String get ratingLeagueRankUnavailable =>
      'Your group rank isn’t available yet.';

  @override
  String get ratingLeagueHereBadge => 'You’re here';

  @override
  String ratingLeagueGarageReward(String paint) {
    return 'Car colour: $paint';
  }

  @override
  String get ratingLeagueRewardUnlocked => 'Unlocked';

  @override
  String get mobilePromoApply => 'Apply promo code';

  @override
  String get mobilePromoApplied => 'Promo code applied';

  @override
  String get mobilePromoRejected => 'Could not apply this code to the plan';

  @override
  String get mobilePromoFormat => 'Use 3–36 Latin letters, numbers, - or _';

  @override
  String get mobileLocalCard => 'Russian card';

  @override
  String get mobileForeignCard => 'Foreign card';

  @override
  String get mobileSwitchCard => 'Change card';

  @override
  String get mobileSwitchNote =>
      'If you haven’t been charged, choose a different card. Don’t pay the previous invoice.';

  @override
  String get mobileTitle => 'Get Premium';

  @override
  String get mobileMonth => '1 month';

  @override
  String get mobileHalfYear => '6 months';

  @override
  String mobileSubscribe(String rate) {
    return 'Subscribe for $rate';
  }

  @override
  String get mobileRenewal => 'You can turn off auto-renewal in your profile';

  @override
  String get mobileProcessing => 'Waiting for payment confirmation';

  @override
  String get mobileShortWait => 'Plans will reappear in a few seconds';

  @override
  String get mobileRejected =>
      'Lava declined the request. Check the receipt email or use another address.';

  @override
  String get mobileLinkUnavailable => 'Lava did not return a payment link';

  @override
  String get mobileActivating => 'Payment confirmed. Activating Premium';

  @override
  String get mobileStatusDelayed =>
      'Status unavailable. Please don’t pay again.';

  @override
  String get mobileAlreadyPaid => 'If you’ve been charged, don’t pay again.';

  @override
  String get mobileOpenError => 'Couldn’t open the payment form';

  @override
  String get mobileUnavailable =>
      'Couldn’t load details. Check your connection.';

  @override
  String get mobilePriceChanged => 'The price changed. Review your plan.';

  @override
  String get mobileFailed => 'Payment failed. Please try again.';

  @override
  String get mobileContinue => 'Continue payment';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingPlanSaveFailed => 'Could not save your study plan.';

  @override
  String get onboardingContinue => 'Next';

  @override
  String get onboardingContinueFree => 'Continue without Premium';

  @override
  String onboardingStepSemantics(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String onboardingHeroTitle(String office) {
    return 'Pass your $office theory test\non the first try';
  }

  @override
  String onboardingHeroSubtitle(int questions) {
    return '$questions official 2027 questions with explanations. No ads.';
  }

  @override
  String get onboardingSmartTitle => 'See weak spots\nat a glance';

  @override
  String onboardingSmartSubtitle(int topics) {
    return '$topics topics, mistake practice, 3D city, and 6 games.';
  }

  @override
  String get onboardingProgressExample => 'Sample progress';

  @override
  String get onboardingTopicCrossroads => 'Intersections';

  @override
  String get onboardingTopicRegulator => 'Traffic officer';

  @override
  String get onboardingTopicParking => 'Stopping & parking';

  @override
  String get onboardingTopicSigns => 'Road signs';

  @override
  String onboardingTopicScore(int done, int total) {
    return '$done of $total';
  }

  @override
  String get onboardingSetupTitle => 'Category & pace';

  @override
  String get onboardingSetupPaceOnlyTitle => 'Daily pace';

  @override
  String get onboardingCategorySection => 'Category';

  @override
  String get onboardingCategoryAbTitle => 'A, B';

  @override
  String get onboardingCategoryAbSubtitle => 'Cars & motorbikes';

  @override
  String get onboardingCategoryCdTitle => 'C, D';

  @override
  String get onboardingCategoryCdSubtitle => 'Trucks & buses';

  @override
  String get onboardingPaceSection => 'Time per day';

  @override
  String onboardingPaceMinutes(int minutes) {
    return '$minutes min / day';
  }

  @override
  String get onboardingPaceCalmSub => '~4 weeks';

  @override
  String get onboardingPaceOptimalSub => '~18 days';

  @override
  String get onboardingPaceIntensiveSub => '~10 days';

  @override
  String onboardingPlanReadyTitle(String date) {
    return 'Estimated plan\nthrough $date';
  }

  @override
  String onboardingPlanReadySubtitle(String category, int minutes) {
    return 'Category $category · $minutes min/day';
  }

  @override
  String onboardingPlanReadyPaceOnlySubtitle(int minutes) {
    return '$minutes min/day';
  }

  @override
  String onboardingPlanItemTickets(int tickets, int questions) {
    return '$tickets tickets & $questions questions (2027)';
  }

  @override
  String onboardingPlanItemExam(String office, int extra) {
    return 'Exam simulation ($office): +$extra questions per mistake';
  }

  @override
  String get onboardingPlanItemOffline =>
      'Practice tickets work offline, with no ads';

  @override
  String get onboardingForecastToday => 'Today';

  @override
  String get debugSection => 'Debug';

  @override
  String get debugRestartOnboarding => 'Preview onboarding';
}
