// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get premiumOfferChanged =>
      'The offer has changed. Review the price and confirm again.';

  @override
  String premiumExistingOrder(String plan, String price) {
    return 'Existing order: $plan · $price';
  }

  @override
  String get exam => 'Mock exam';

  @override
  String get topics => 'Topics';

  @override
  String get tickets => 'Practice sets';

  @override
  String get passedQuestions => 'questions answered';

  @override
  String get passedTickets => 'sets completed';

  @override
  String get examReadiness => 'Readiness for the exam';

  @override
  String get training => 'Study';

  @override
  String get pdd => 'Theory';

  @override
  String get signs => 'Road Signs';

  @override
  String get video => 'Feed';

  @override
  String get rules => 'Study guide';

  @override
  String get signsAndMarkup => 'Signs and markings';

  @override
  String get settings => 'Settings';

  @override
  String get showHint => 'Show hint';

  @override
  String get comment => 'Comment';

  @override
  String get pddPoints => 'Theory';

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
  String get ticket => 'set';

  @override
  String get question => 'question';

  @override
  String get goalText =>
      'Your progress grows as you study. Try to complete every practice set.';

  @override
  String get goalTextTopics =>
      'Track your progress as you work through each topic.';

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
  String get categoryAB => 'B';

  @override
  String get categoryCD => 'C';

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
  String get progressTickets => 'sets';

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
  String get progressAllDone => 'You answered every question correctly';

  @override
  String examQuestionsBadge(int count) {
    return '$count questions';
  }

  @override
  String examMinutesBadge(int count) {
    return '$count minutes';
  }

  @override
  String get streakStartHint => 'Practise today to start your streak';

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
  String get studentSchoolAccount => 'Israel Theory account';

  @override
  String get studentSchoolNameRequired => 'Enter a name for the group roster.';

  @override
  String get schoolPortalLogin => 'Driving school portal';

  @override
  String get schoolPortalBrand => 'Israel Theory';

  @override
  String get schoolPortalEnter => 'Enter school portal';

  @override
  String get schoolPortalSwitch => 'Switch account';

  @override
  String get continueButton => 'Continue';

  @override
  String get personalRecord => 'Personal best';

  @override
  String get streakTitle => 'Study streak';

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
  String get voiceSpeedHint => 'Press and hold to change speed';

  @override
  String voiceSpeedValue(String speed) {
    return 'Speed ${speed}x';
  }

  @override
  String get voicePlaybackUnavailable =>
      'Narration could not be played. Please try again.';

  @override
  String get ticketCategorySetting => 'Licence class';

  @override
  String get dataSection => 'Data';

  @override
  String get resetStatsDetail =>
      'Progress on questions, exam results and favorite questions will be cleared.';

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
  String get practiceAllFavorites => 'Go through all favorites';

  @override
  String get noTopic => 'No topic';

  @override
  String get favoriteQuestion => 'Favorite question';

  @override
  String ticketNumber(Object number) {
    return 'Set $number';
  }

  @override
  String get mistakesTitle => 'Working on errors';

  @override
  String get noMistakesYet => 'No errors yet';

  @override
  String get mistakesEmptyHint =>
      'Review your mistakes here and practise topics you find difficult.';

  @override
  String get repeatAllMistakes => 'Repeat all errors';

  @override
  String get mistakeReview => 'Error analysis';

  @override
  String get mistakeLabel => 'Error';

  @override
  String get mistakesSmartSectionTitle => 'Tests on frequent errors';

  @override
  String get frequentMistakesTestTitle => 'Mixed practice for common mistakes';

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
  String get weakTopicsSubtitle => 'Mixed tests on challenging rules';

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
  String get nothingFoundTryAnother => 'Nothing found. Try another word.';

  @override
  String get pddSearchEmpty =>
      'Nothing found. Try the section number or keyword.';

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
  String get zoomIn => 'Enlarge';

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
  String get examResultTimeout => 'Time\'s up. Try again at a relaxed pace.';

  @override
  String valueOfTotal(int value, int total) {
    return '$value of $total';
  }

  @override
  String get examAdditionalBlock => 'Additional block';

  @override
  String get examTimeSpent => 'Time spent';

  @override
  String get examMainBlockErrors => 'Mistakes';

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
  String get notifStreakTitle1 => 'Keep your streak going';

  @override
  String get notifStreakBody1 =>
      'A few questions will keep your streak alive 🔥';

  @override
  String get notifStreakTitle2 => 'You\'re too close to give up';

  @override
  String get notifStreakBody2 => 'Every day brings you closer to the exam';

  @override
  String get notifStreakTitle3 => 'Keep the flame going 🔥';

  @override
  String get notifStreakBody3 => 'Take a moment to answer a few questions';

  @override
  String get notifStreakTitle4 => 'The day is almost over';

  @override
  String get notifStreakBody4 => 'There’s still time to practise today';

  @override
  String get notifStreakTitle5 => 'Your record is at risk';

  @override
  String get notifStreakBody5 =>
      'A short session today keeps your streak going';

  @override
  String get notifStreakTitle6 => 'The exam is closer than it seems';

  @override
  String get notifStreakBody6 => 'Practice today';

  @override
  String get notifChannelName => 'Study streak reminders';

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
      'Every day at 20:00 if you haven’t practised yet';

  @override
  String get studyVoiceOn => 'Turn off question narration';

  @override
  String get studyVoiceOff => 'Turn on question narration';

  @override
  String get studyVoiceUnavailable =>
      'No system voice is available for this language. Install a voice in your device settings.';

  @override
  String get feedSignIn => 'Sign in';

  @override
  String get studyRatingUnavailable =>
      'Couldn’t load the leaderboard. Check your connection.';

  @override
  String studyRatingStaleAt(String time) {
    return 'Offline. Showing the leaderboard from $time.';
  }

  @override
  String get studyRatingYou => 'You';

  @override
  String get pddSettingsItem => 'Questions and answers, signs and markings';

  @override
  String get appLoading => 'Loading…';

  @override
  String get appLoadingFailed => 'Could not open the app';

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
  String get payRestoreSuccess => 'Purchases restored.';

  @override
  String get payRestoreNone =>
      'No purchases found. Sign in to the store account you paid with.';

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
  String get reviewAccount => 'Review access';

  @override
  String get reviewCode => 'Access code';

  @override
  String get authGoogle => 'Continue with Google';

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
  String get studyCorrectShort => 'Correct';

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
  String get webQuarter => '6 months';

  @override
  String get webPaymentSoon => 'Payment coming soon';

  @override
  String get webPaymentInfo => 'Web checkout is currently unavailable.';

  @override
  String get webWeek => '1 month';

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
      'To pay, log in via Google or Apple: test login does not accept payment.';

  @override
  String get webPayLiveBody =>
      'Enter your email for the receipt. Next, payment will open through SBP - using a QR code or in the bank’s application. Premium will be activated immediately after payment.';

  @override
  String get webPayProceed => 'Proceed to payment';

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
    return '$count of $total';
  }

  @override
  String achievementLevelFormat(int level, int total) {
    return 'Lv. $level of $total';
  }

  @override
  String achievementSemanticsLabel(String title, int level, int total) {
    return '$title, level $level of $total';
  }

  @override
  String achievementProgressFormat(int current, int target) {
    return '$current of $target';
  }

  @override
  String get achievementTitleStreak => 'No missed days';

  @override
  String get achievementTitleCoverage => 'Erudite';

  @override
  String get achievementTitleTickets => 'One set at a time';

  @override
  String get achievementTitleAttempts => 'Tireless';

  @override
  String get achievementTitleExams => 'Examiner';

  @override
  String get achievementTitleFlawless => 'Without a single error';

  @override
  String get achievementTitleMistakes => 'Learning from mistakes';

  @override
  String get achievementDescStreak =>
      'Longest run of consecutive days with practice';

  @override
  String get achievementDescCoverage =>
      'Different questions you’ve answered correctly';

  @override
  String get achievementDescTickets => 'Practice sets completed';

  @override
  String get achievementDescAttempts => 'Total answers, including repeat ones';

  @override
  String get achievementDescExams => 'Mock exams passed';

  @override
  String get achievementDescFlawless => 'Exams passed without errors';

  @override
  String get achievementDescMistakes =>
      'Questions you got right after an earlier mistake';

  @override
  String get achievementTitleRank => 'Top of the leaderboard';

  @override
  String get achievementDescRank => 'Best position in the weekly ranking';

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
  String get paywallMethodSbp => 'SBP';

  @override
  String get paywallStoreApple => 'Apple ID settings';

  @override
  String get paywallTitle => 'Prepare\nwithout limits';

  @override
  String get paywallPlanHalfYear => '6 months';

  @override
  String get paywallPlanMonth => '1 month';

  @override
  String get paywallEveryHalfYear => 'every 6 months';

  @override
  String get paywallEveryMonth => 'every month';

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
  String studySecondsLeft(int seconds) {
    return '$seconds s';
  }

  @override
  String get studyRetry => 'Retry';

  @override
  String get achievementTitleMarathon => 'Marathoner';

  @override
  String get achievementDescMarathon =>
      'Answer 50, 150, 400 and 800 questions in a single marathon.';

  @override
  String get achievementTitlePerfect => 'Straight A\'s';

  @override
  String get achievementDescPerfect =>
      'Practice sets completed without mistakes. Complete them all for the top level.';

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
  String studyWeeklyScore(int score) {
    return 'Weekly points: $score';
  }

  @override
  String get avatarOwnPhoto => 'My photo';

  @override
  String get avatarCone => 'Traffic cone';

  @override
  String get paymentRegionUnavailable =>
      'Payment is not available in your region';

  @override
  String get languageSetting => 'Language';

  @override
  String get languageSystem => 'System default';

  @override
  String get interfaceSection => 'Appearance';

  @override
  String get premiumAccessTitle => 'Premium access';

  @override
  String premiumBannerValidUntil(String date) {
    return 'Valid\nuntil $date';
  }

  @override
  String get premiumBannerActive => 'ACTIVE';

  @override
  String get profileProviderGoogle => 'Google account';

  @override
  String get profileSignedOut => 'You have signed out';

  @override
  String get profileDeleteConfirmTitle => 'Delete account?';

  @override
  String get profileDeleteConfirmBody =>
      'This permanently deletes your profile and its link to Premium. To stop recurring payments, cancel your subscription separately in the store where you purchased it, Google Play or the App Store.';

  @override
  String get profileDeleteConfirmAction => 'Delete';

  @override
  String get profileSignOutAction => 'Sign out';

  @override
  String get profileDeleteAccountAction => 'Delete account and data';

  @override
  String get subscriptionNoExpiry => 'No expiry date';

  @override
  String get subscriptionManageAppStore => 'Manage in App Store';

  @override
  String get subscriptionManageGooglePlay => 'Manage in Google Play';

  @override
  String get restorePurchases => 'Restore purchases';

  @override
  String get feedLoadFailed => 'Couldn\'t load questions';

  @override
  String get feedEmpty => 'No questions to show';

  @override
  String get feedSwipeHint => 'Swipe up';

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
  String get streakSubtitle20 => 'Another practice set complete!';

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
  String get aiGoPremium => 'Premium gives you more AI questions each day';

  @override
  String get supportChatTitle => 'Support';

  @override
  String get supportChatSubtitle => 'Israel Theory support';

  @override
  String get supportChatTelegramNotice =>
      'By sending, you agree to share your text and photos with our private Telegram support group so we can reply.';

  @override
  String get supportChatTelegramSend => 'Send to support via Telegram';

  @override
  String get supportChatPlaceholder => 'Type a message...';

  @override
  String get supportChatEmptyTitle => 'Support chat';

  @override
  String get supportChatEmptySubtitle =>
      'Ask us about practice sets, traffic rules or the app. We’re here to help.';

  @override
  String get supportChatRetry => 'Retry';

  @override
  String get supportManagerName => 'Manager Sergei';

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
  String get studyRatingReload => 'Refresh';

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
  String get aiSignInRequired => 'Sign in to ask the AI';

  @override
  String get aiQuotaWait =>
      'The daily AI limit has been reached. Try again after it resets.';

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
  String get premiumBannerSubtitle =>
      'Unlimited question feed, narration and more AI help';

  @override
  String get premiumPlansTitle => 'Choose your Premium plan';

  @override
  String get examQuestionUnit => 'questions';

  @override
  String get examMinuteUnit => 'minutes';

  @override
  String get premiumBenefitAiTitle => 'AI instructor';

  @override
  String get premiumBenefitAiDetail => 'Higher daily limit';

  @override
  String get premiumBenefitVoiceTitle => 'High-quality';

  @override
  String get premiumBenefitVoiceDetail => 'Device narration';

  @override
  String get premiumBenefitFeedTitle => 'Unlimited';

  @override
  String get premiumBenefitFeedDetail => 'question feed';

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
  String inboxHomeAlert(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You have $count new notifications',
      one: 'You have a new notification',
    );
    return '$_temp0';
  }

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
  String get checkoutDurationQuarter => '90 days of access';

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
  String get referralPlansTitle => 'Enter a promo code';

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
    return 'Israel Theory: Get $_temp0 of Premium with code $code. Enter it in the app settings or open this link: $link';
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
  String get appName => 'Israel Theory';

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
  String get addToFavorites => 'Add to favorites';

  @override
  String get removeFromFavorites => 'Remove from favorites';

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
  String get ratingTitle => 'Leaderboard';

  @override
  String get ratingTabLeague => 'League';

  @override
  String get ratingTabSchool => 'My group';

  @override
  String get ratingCohortJoinHint =>
      'Complete a practice set to join this week’s leaderboard.';

  @override
  String get ratingSchoolEmpty =>
      'No points in your driving school group yet this week';

  @override
  String get ratingGuestTitle => 'Compete in Traffic Leagues';

  @override
  String get ratingGuestHint =>
      'Sign in to earn points for studying and advance through the leagues';

  @override
  String get ratingSignInAction => 'Sign in to start';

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
  String get ratingResultContinue => 'Awesome!';

  @override
  String ratingHomeLeaguePlace(String league, int rank) {
    return '$league · #$rank';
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
  String get settingsRatingReminders => 'Weekly leaderboard reminders';

  @override
  String get settingsRatingRemindersHint =>
      'Sunday evening alert if you are near promotion or demotion';

  @override
  String ratingPointsToast(int points) {
    return '+$points rating';
  }

  @override
  String ratingEndsInDaysHours(int days, int hours) {
    return '${days}d ${hours}h';
  }

  @override
  String ratingEndsInHours(int hours) {
    return '${hours}h';
  }

  @override
  String get ratingMetricPlace => 'Rank';

  @override
  String get ratingMetricTimeLeft => 'Ends in';

  @override
  String get ratingWeeklyPointsHeader => 'Weekly points';

  @override
  String ratingEndsInDays(int days) {
    return '${days}d';
  }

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
  String get ratingLeaguesAction => 'Leagues';

  @override
  String get ratingLeaguesResetNote => 'Weekly results on Sunday';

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
  String get ratingActionSolveTicket => 'Complete a practice set';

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
  String get mobilePromoApply => 'Apply promo code';

  @override
  String get mobilePromoApplied => 'Promo code applied';

  @override
  String get mobilePromoRejected => 'Could not apply this code to the plan';

  @override
  String get mobilePromoFormat => 'Use 3–36 Latin letters, numbers, - or _';

  @override
  String get mobileLocalCard => 'Bank card';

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
  String get onboardingHeroTitle => 'Driving theory in Israel';

  @override
  String get onboardingHeroSubtitle =>
      'Practise with questions from the Israeli Ministry of Transport';

  @override
  String get onboardingSmartTitle => 'Where to focus';

  @override
  String onboardingSmartSubtitle(int topics) {
    return 'Track your progress across all $topics topics and practise questions you missed';
  }

  @override
  String get onboardingProgressExample => 'Sample progress';

  @override
  String get studyTopicTrafficLaws => 'Traffic rules';

  @override
  String get studyTopicSafety => 'Safety';

  @override
  String get studyTopicVehicle => 'Know your vehicle';

  @override
  String get studyTopicSigns => 'Traffic signs';

  @override
  String onboardingTopicScore(int done, int total) {
    return '$done of $total';
  }

  @override
  String get onboardingSetupTitle => 'Your study plan';

  @override
  String get onboardingSetupPaceOnlyTitle => 'Daily pace';

  @override
  String get onboardingCategorySection => 'Licence category';

  @override
  String get licenseCar => 'Car';

  @override
  String get licenseMotorcycle => 'Motorcycle';

  @override
  String get licenseTruck => 'Truck';

  @override
  String get licenseHeavyTruck => 'Heavy truck';

  @override
  String get licenseBus => 'Bus';

  @override
  String get licenseTractor => 'Tractor';

  @override
  String onboardingMistakeLimit(int count) {
    return 'Up to $count';
  }

  @override
  String get onboardingMistakeUnit => 'mistakes';

  @override
  String get onboardingSeePlan => 'View my plan';

  @override
  String get onboardingConfirmPlan => 'Save my plan';

  @override
  String get onboardingPaceSection => 'How much time per day?';

  @override
  String onboardingPaceMinutes(int minutes) {
    return '$minutes min/day';
  }

  @override
  String get onboardingPaceCalmSub => '≈ 4 weeks';

  @override
  String get onboardingPaceOptimalSub => '≈ 18 days';

  @override
  String get onboardingPaceIntensiveSub => '≈ 10 days';

  @override
  String onboardingPlanReadyTitle(String date) {
    return 'Study plan\nthrough $date';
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
    return '$tickets practice sets · $questions questions';
  }

  @override
  String onboardingPlanItemExam(int count, int minutes, int limit) {
    return 'Exam · $count questions in $minutes minutes, up to $limit mistakes';
  }

  @override
  String get onboardingPlanItemOffline => 'Practise offline without ads';

  @override
  String get onboardingForecastToday => 'Today';

  @override
  String get debugSection => 'Debug';

  @override
  String get debugRestartOnboarding => 'Preview onboarding';

  @override
  String get independentNotice =>
      'Independent app, unaffiliated with the Israeli government. Questions regrouped for practice. The 2019–2021 material may differ from the live exam.';

  @override
  String get ministrySource => 'Israel Ministry of Transport · CC BY · Source';

  @override
  String get contactSupportDirectly =>
      'Chat is currently unavailable. Contact us by email or Telegram.';

  @override
  String feedQuestionBadge(int ticket, int number) {
    return 'Set $ticket · Question $number';
  }

  @override
  String feedQuestionNumber(int number) {
    return 'Question $number';
  }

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
    return 'Set $number';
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
      'Others can see your nickname and profile photo on the leaderboard.';

  @override
  String get profileSave => 'Save';

  @override
  String get profileSaveError =>
      'Couldn’t save your profile. Please try again.';

  @override
  String get premiumBadgeShort => 'PRO';
}
