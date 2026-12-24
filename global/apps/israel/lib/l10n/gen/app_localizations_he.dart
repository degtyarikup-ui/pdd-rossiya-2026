// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hebrew (`he`).
class AppLocalizationsHe extends AppLocalizations {
  AppLocalizationsHe([String locale = 'he']) : super(locale);

  @override
  String get premiumOfferChanged =>
      'ההצעה השתנתה. יש לבדוק את המחיר ולאשר שוב.';

  @override
  String premiumExistingOrder(String plan, String price) {
    return 'הזמנה קיימת: $plan · $price';
  }

  @override
  String get exam => 'מבחן לדוגמה';

  @override
  String get topics => 'נושאים';

  @override
  String get tickets => 'שאלונים';

  @override
  String get passedQuestions => 'שאלות שהושלמו';

  @override
  String get passedTickets => 'שאלונים שהושלמו';

  @override
  String get examReadiness => 'מוכנות למבחן';

  @override
  String get training => 'תרגול';

  @override
  String get pdd => 'תיאוריה';

  @override
  String get signs => 'תמרורים';

  @override
  String get video => 'רצף שאלות';

  @override
  String get rules => 'מדריך';

  @override
  String get signsAndMarkup => 'תמרורים וסימונים';

  @override
  String get settings => 'הגדרות';

  @override
  String get showHint => 'הצגת רמז';

  @override
  String get comment => 'הסבר';

  @override
  String get pddPoints => 'תיאוריה';

  @override
  String get myAnswers => 'התשובות שלי';

  @override
  String get favorites => 'מועדפים';

  @override
  String get questionAddedToFavorites => 'השאלה נוספה למועדפים';

  @override
  String get correctAnswer => 'תשובה נכונה';

  @override
  String get yourAnswer => 'התשובה שלך';

  @override
  String get ticket => 'שאלון';

  @override
  String get question => 'שאלה';

  @override
  String get goalText =>
      'כאן אפשר לעקוב אחר ההתקדמות. המטרה היא להשלים את כל השאלונים!';

  @override
  String get goalTextTopics =>
      'כאן אפשר לעקוב אחר ההתקדמות. המטרה היא להשלים את כל הנושאים!';

  @override
  String get confirmAnswer => 'אישור תשובה';

  @override
  String get nextQuestion => 'השאלה הבאה';

  @override
  String get resetStats => 'איפוס הסטטיסטיקה';

  @override
  String get resetStatsConfirm => 'לאפס את כל הנתונים הסטטיסטיים?';

  @override
  String get yes => 'כן';

  @override
  String get no => 'לא';

  @override
  String get cancel => 'ביטול';

  @override
  String get back => 'חזרה';

  @override
  String get category => 'דרגה';

  @override
  String get categoryAB => 'B';

  @override
  String get categoryCD => 'C';

  @override
  String get sound => 'צליל';

  @override
  String get examPassed => 'עברת את המבחן!';

  @override
  String get examFailed => 'לא עברת את המבחן';

  @override
  String get continueSession => 'המשך';

  @override
  String continueSessionSubtitle(String title, int index, int total) {
    return '$title · שאלה $index מתוך $total';
  }

  @override
  String get continueSessionDismiss => 'הסרה';

  @override
  String get reportQuestionTooltip => 'דיווח על טעות';

  @override
  String get reportQuestionBody =>
      'מה הבעיה בשאלה? אפשר לתאר במילים שלך שגיאת כתיב, תשובה שגויה או תמונה לא מתאימה.';

  @override
  String get reportQuestionHint => 'לדוגמה, יש שגיאת כתיב בתשובה השנייה';

  @override
  String get reportSend => 'שליחה';

  @override
  String get reportSent => 'תודה! ההודעה נשלחה';

  @override
  String get reportFailed =>
      'השליחה נכשלה. כדאי לבדוק את החיבור לאינטרנט ולנסות שוב.';

  @override
  String get correctAnswers => 'תשובות נכונות';

  @override
  String get wrongAnswers => 'תשובות שגויות';

  @override
  String shareCardCorrectWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'נכונות',
      one: 'נכונה',
    );
    return '$_temp0';
  }

  @override
  String shareCardWrongWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'טעויות',
      one: 'טעות',
    );
    return '$_temp0';
  }

  @override
  String get timeLeft => 'זמן שנותר';

  @override
  String get minutes => 'דקות';

  @override
  String get search => 'חיפוש';

  @override
  String get noImage => 'אין תמונה';

  @override
  String get mistakes => 'טעויות';

  @override
  String progressRemaining(int count) {
    return 'נותרו $count שאלות עד למבחן';
  }

  @override
  String get progressDone => 'הושלמו';

  @override
  String get progressCorrect => 'נכון';

  @override
  String get progressWrong => 'טעויות';

  @override
  String get progressTickets => 'שאלונים';

  @override
  String progressStreakDays(int count) {
    return '$count ימים';
  }

  @override
  String get progressAllDone => 'כל התשובות נכונות';

  @override
  String examQuestionsBadge(int count) {
    return '$count שאלות';
  }

  @override
  String examMinutesBadge(int count) {
    return '$count דקות';
  }

  @override
  String get streakStartHint => 'התחילו לתרגל היום כדי לצבור רצף';

  @override
  String streakDaysWord(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ימים ברצף',
      one: 'יום ברצף',
    );
    return '$_temp0';
  }

  @override
  String get studentSchoolTitle => 'בית הספר שלי לנהיגה';

  @override
  String get studentSchoolJoinTitle => 'הצטרפות לקבוצה';

  @override
  String get studentSchoolTeacher => 'מורה לנהיגה';

  @override
  String get studentSchoolName => 'השם שלך בקבוצה';

  @override
  String get studentSchoolCode => 'קוד הקבוצה';

  @override
  String get studentSchoolFind => 'חיפוש קבוצה';

  @override
  String get studentSchoolCodeHint => 'הקוד מההזמנה';

  @override
  String get studentSchoolJoin => 'הצטרפות לקבוצה';

  @override
  String get studentSchoolTransfer => 'מעבר לקבוצה זו';

  @override
  String studentSchoolTransferNote(String group) {
    return 'המעבר יגרום לעזיבת הקבוצה ״$group״.';
  }

  @override
  String get studentSchoolConsent =>
      'אני מאשר/ת לבית הספר לצפות בהיסטוריית הלימוד שלי, כולל תשובות ומבחני תרגול מלפני ההצטרפות.';

  @override
  String get studentSchoolJoined => 'הצטרפת לקבוצה';

  @override
  String get studentSchoolStudy => 'המשך הלימוד';

  @override
  String get studentSchoolLeave => 'עזיבת הקבוצה';

  @override
  String studentSchoolLeaveTitle(String group) {
    return 'לעזוב את הקבוצה ״$group״?';
  }

  @override
  String get studentSchoolLeaveNote =>
      'לבית הספר לא תהיה עוד גישה להיסטוריית הלימוד שלך.';

  @override
  String get studentSchoolAnother => 'הזנת קוד אחר';

  @override
  String get studentSchoolUnavailable =>
      'תוקף ההזמנה פג. כדאי לבדוק את הקוד או לבקש מהמורה קישור חדש.';

  @override
  String get studentSchoolConflict =>
      'החברות בקבוצה השתנתה. יש לבדוק את הקבוצה ולאשר שוב.';

  @override
  String get studentSchoolLimit =>
      'יותר מדי ניסיונות. אפשר לנסות שוב בעוד חמש דקות.';

  @override
  String get studentSchoolAccount => 'חשבון תיאוריה ישראל';

  @override
  String get studentSchoolNameRequired => 'יש להזין שם לרשימת התלמידים.';

  @override
  String get schoolPortalLogin => 'פורטל בית הספר לנהיגה';

  @override
  String get schoolPortalBrand => 'תיאוריה ישראל';

  @override
  String get schoolPortalEnter => 'כניסה לפורטל בית הספר';

  @override
  String get schoolPortalSwitch => 'החלפת חשבון';

  @override
  String get continueButton => 'המשך';

  @override
  String get personalRecord => 'שיא אישי';

  @override
  String get streakTitle => 'רצף לימוד';

  @override
  String get streakToday => 'התרגול להיום הושלם';

  @override
  String get streakTodayPending => 'עדיין לא למדת היום';

  @override
  String get streakNewRecord => 'שיא חדש';

  @override
  String streakNextGoal(int count, int goal) {
    return 'עוד $count ימים עד $goal';
  }

  @override
  String get streakGoalReached => 'היעד הושג';

  @override
  String streakCalendarMonthActiveDays(int count) {
    return '$count ימי לימוד';
  }

  @override
  String get streakCalendarPrevMonth => 'החודש הקודם';

  @override
  String get streakCalendarNextMonth => 'החודש הבא';

  @override
  String get streakCalendarToday => 'היום';

  @override
  String get streakCalendarStudied => 'יום לימוד';

  @override
  String get weekdayMon => 'ב׳';

  @override
  String get weekdayTue => 'ג׳';

  @override
  String get weekdayWed => 'ד׳';

  @override
  String get weekdayThu => 'ה׳';

  @override
  String get weekdayFri => 'ו׳';

  @override
  String get weekdaySat => 'ש׳';

  @override
  String get weekdaySun => 'א׳';

  @override
  String get linkOpenFailed => 'לא ניתן לפתוח את הקישור';

  @override
  String get telegramOpenFailed => 'לא ניתן לפתוח את Telegram';

  @override
  String get techSupport => 'תמיכה';

  @override
  String get termsOfUse => 'תנאי שימוש';

  @override
  String get privacyPolicy => 'מדיניות פרטיות';

  @override
  String get preparation => 'הכנה';

  @override
  String get soundsAndNotificationsSection => 'צלילים והתראות';

  @override
  String get soundEffects => 'אפקטים קוליים';

  @override
  String get voicePremium => 'הקראה בפרימיום';

  @override
  String get voicePremiumRequired => 'ההקראה זמינה למנויי פרימיום';

  @override
  String get voiceSpeed => 'מהירות ההקראה';

  @override
  String get voiceSpeedHint => 'לחיצה ארוכה לשינוי המהירות';

  @override
  String voiceSpeedValue(String speed) {
    return 'מהירות ×$speed';
  }

  @override
  String get voicePlaybackUnavailable => 'ההקראה נכשלה. אפשר לנסות שוב.';

  @override
  String get ticketCategorySetting => 'דרגת רישיון';

  @override
  String get dataSection => 'נתונים';

  @override
  String get resetStatsDetail =>
      'ההתקדמות בשאלות, תוצאות המבחנים והשאלות המועדפות יימחקו.';

  @override
  String get reset => 'איפוס';

  @override
  String get statsReset => 'הנתונים הסטטיסטיים אופסו';

  @override
  String get searchByQuestionOrTopic => 'חיפוש לפי שאלה או נושא';

  @override
  String get emptyHere => 'עדיין אין כאן שאלות';

  @override
  String get favoritesEmptyHint =>
      'אפשר לסמן שאלות קשות בכוכב כדי לחזור אליהן בקלות כאן.';

  @override
  String get favoritesSearchEmpty =>
      'לא נמצאו תוצאות. כדאי לנסות חלק מנוסח השאלה או משם הנושא.';

  @override
  String get practiceAllFavorites => 'תרגול כל המועדפים';

  @override
  String get noTopic => 'ללא נושא';

  @override
  String get favoriteQuestion => 'שאלה מועדפת';

  @override
  String ticketNumber(Object number) {
    return 'שאלון $number';
  }

  @override
  String get mistakesTitle => 'תרגול טעויות';

  @override
  String get noMistakesYet => 'עוד אין טעויות';

  @override
  String get mistakesEmptyHint =>
      'כאן אפשר לחזור על תשובות שגויות ולתרגל נושאים שדורשים חיזוק.';

  @override
  String get repeatAllMistakes => 'חזרה על כל הטעויות';

  @override
  String get mistakeReview => 'ניתוח הטעות';

  @override
  String get mistakeLabel => 'טעות';

  @override
  String get mistakesSmartSectionTitle => 'מבחנים על טעויות נפוצות';

  @override
  String get frequentMistakesTestTitle => 'מבחן משולב על טעויות נפוצות';

  @override
  String frequentMistakesTestSubtitle(int count) {
    return '$count שאלות בנושאים שדורשים חיזוק ובמצבים דומים';
  }

  @override
  String get frequentMistakesDrillTitle => 'השאלות הקשות ביותר לאורך זמן';

  @override
  String frequentMistakesDrillSubtitle(int count) {
    return '$count השאלות שבהן טעית הכי הרבה';
  }

  @override
  String get weakTopicsTitle => 'נושאים לחיזוק';

  @override
  String get weakTopicsSubtitle => 'מבחנים משולבים על כללים מאתגרים';

  @override
  String weakTopicMistakeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count טעויות',
      one: 'טעות אחת',
    );
    return '$_temp0';
  }

  @override
  String weakTopicTestMeta(int testCount, int totalCount) {
    return 'מבחן: $testCount מתוך $totalCount';
  }

  @override
  String weakTopicFullTestMeta(int count) {
    return 'מבחן של $count שאלות';
  }

  @override
  String showAllWeakTopics(int count) {
    return 'כל הנושאים ($count)';
  }

  @override
  String get hideExtraWeakTopics => 'הצגת פחות';

  @override
  String get currentMistakesTitle => 'טעויות לתרגול';

  @override
  String get activeMistakesClearedTitle => 'כל הטעויות תוקנו';

  @override
  String get activeMistakesClearedHint =>
      'אפשר לחזק את הנושאים הקשים בעזרת המבחנים שלמעלה.';

  @override
  String mistakeRepeatCount(int count) {
    return 'מספר הטעויות: $count';
  }

  @override
  String get nothingFoundTryAnother => 'לא נמצאו תוצאות. כדאי לנסות מילה אחרת.';

  @override
  String get pddSearchEmpty =>
      'לא נמצאו תוצאות. כדאי לנסות מספר סעיף או מילת מפתח.';

  @override
  String get noQuestions => 'אין שאלות';

  @override
  String get hint => 'רמז';

  @override
  String questionOfTotal(int current, int total) {
    return 'שאלה $current מתוך $total';
  }

  @override
  String get finishButton => 'סיום';

  @override
  String get hideHint => 'הסתרת רמז';

  @override
  String get myMistakes => 'הטעויות שלי';

  @override
  String get noQuestionsToReview => 'אין שאלות לחזרה';

  @override
  String get zoomIn => 'הגדלה';

  @override
  String get trainingRepeatMistakes => 'חזרה על הטעויות';

  @override
  String get done => 'סיום';

  @override
  String get close => 'סגירה';

  @override
  String get next => 'הבא';

  @override
  String get notAnsweredThisQuestion => 'לא ענית על שאלה זו';

  @override
  String get description => 'תיאור';

  @override
  String get folkNameLabel => 'שם נפוץ';

  @override
  String get examAdditionalTitle => 'שאלות נוספות';

  @override
  String examAdditionalQuestionOfTotal(int current, int total) {
    return 'שאלה נוספת $current מתוך $total';
  }

  @override
  String get examResultTimeout => 'הזמן נגמר';

  @override
  String valueOfTotal(int value, int total) {
    return '$value מתוך $total';
  }

  @override
  String get examAdditionalBlock => 'מקבץ נוסף';

  @override
  String get examTimeSpent => 'זמן שחלף';

  @override
  String get examMainBlockErrors => 'טעויות';

  @override
  String get backToTraining => 'חזרה לתרגול';

  @override
  String get share => 'שיתוף';

  @override
  String get copiedToClipboard => 'הועתק ללוח';

  @override
  String examShareText(
    String result,
    int correct,
    int total,
    String title,
    String url,
  ) {
    return '$result\nתשובות נכונות: $correct מתוך $total\n\n$title\n$url';
  }

  @override
  String get notifStreakTitle1 => 'שומרים על הרצף';

  @override
  String get notifStreakBody1 => 'כמה דקות של תרגול היום יקרבו אותך למבחן';

  @override
  String get notifStreakTitle2 => 'כמעט שם';

  @override
  String get notifStreakBody2 => 'כל תרגול מקרב אותך למבחן';

  @override
  String get notifStreakTitle3 => 'עוד שאלה אחת';

  @override
  String get notifStreakBody3 => 'אפשר להתחיל עכשיו בכמה שאלות קצרות';

  @override
  String get notifStreakTitle4 => 'היום עומד להסתיים';

  @override
  String get notifStreakBody4 => 'עדיין יש זמן לתרגל היום';

  @override
  String get notifStreakTitle5 => 'שומרים על השיא';

  @override
  String get notifStreakBody5 => 'תרגול קצר יעזור לך לשמור על הרצף';

  @override
  String get notifStreakTitle6 => 'ממשיכים להתכונן';

  @override
  String get notifStreakBody6 => 'זה הזמן לחזור על השאלות של היום';

  @override
  String get notifChannelName => 'תזכורות לרצף הלימוד';

  @override
  String get notifChannelDesc => 'כדי לשמור על רצף התרגול';

  @override
  String get dataLoadError =>
      'טעינת הנתונים נכשלה. כדאי לבדוק את החיבור ולנסות שוב.';

  @override
  String get themeSetting => 'מראה';

  @override
  String get themeSystem => 'לפי המכשיר';

  @override
  String get themeLight => 'בהיר';

  @override
  String get themeDark => 'כהה';

  @override
  String get themeChoose => 'בחירת מראה';

  @override
  String get notificationsSetting => 'תזכורת לרצף';

  @override
  String get notificationsHint => 'כל יום בשעה 20:00 אם טרם למדת';

  @override
  String get studyVoiceOn => 'כיבוי הקראה';

  @override
  String get studyVoiceOff => 'הפעלת הקראה';

  @override
  String get studyVoiceUnavailable => 'יש להתקין קול לשפה זו בהגדרות המכשיר';

  @override
  String get feedSignIn => 'כניסה';

  @override
  String get studyRatingUnavailable => 'הדירוג אינו זמין';

  @override
  String studyRatingStaleAt(String time) {
    return 'אין חיבור. מוצג הדירוג נכון לשעה $time.';
  }

  @override
  String get studyRatingYou => 'אני';

  @override
  String get pddSettingsItem => 'שאלות ותשובות, תמרורים וסימונים';

  @override
  String get appLoading => 'בטעינה…';

  @override
  String get appLoadingFailed => 'לא ניתן לפתוח את האפליקציה';

  @override
  String get authSuccess => 'הכניסה הצליחה';

  @override
  String get authFailed => 'הכניסה נכשלה. אפשר לנסות שוב.';

  @override
  String get authErrorCancelled => 'הכניסה לא הושלמה. יש לבחור שוב את החשבון.';

  @override
  String get authErrorApple =>
      'הכניסה דרך Apple נכשלה. יש לבדוק את חשבון Apple בהגדרות.';

  @override
  String get authErrorProvider => 'הכניסה נכשלה. אפשר לנסות שוב.';

  @override
  String get authErrorGoogleServices =>
      'הכניסה דרך Google אינה זמינה. יש לבדוק את שירותי Google Play.';

  @override
  String get authErrorNetwork => 'אין חיבור. כדאי לנסות רשת אחרת.';

  @override
  String get authErrorTimeout => 'תם הזמן לכניסה. אפשר לנסות שוב.';

  @override
  String get authErrorAppKey =>
      'גרסת האפליקציה ישנה. יש לעדכן אותה בחנות ולהיכנס שוב.';

  @override
  String get authErrorCredential =>
      'לא ניתן לאמת את הכניסה. יש לבחור שוב את החשבון.';

  @override
  String get authErrorServer =>
      'הכניסה אינה זמינה כרגע. אפשר לנסות שוב בעוד כמה דקות.';

  @override
  String get authErrorResponse => 'לא ניתן להשלים את הכניסה. אפשר לנסות שוב.';

  @override
  String get authRetry => 'ניסיון נוסף';

  @override
  String get payRestoreSuccess => 'הרכישות שוחזרו.';

  @override
  String get payRestoreNone =>
      'לא נמצאו רכישות. יש להיכנס לחשבון החנות ששימש לתשלום.';

  @override
  String payErrorStoreUnavailable(String store) {
    return 'החנות $store אינה זמינה. אפשר לנסות שוב מאוחר יותר.';
  }

  @override
  String payErrorStoreRefused(String store) {
    return 'התשלום נכשל. יש לבדוק את אמצעי התשלום בחנות $store.';
  }

  @override
  String get payErrorSwitchedToSbp =>
      'התשלום דרך Google Play נכשל. עברנו לתשלום דרך SBP. יש ללחוץ שוב על הכפתור.';

  @override
  String get purchaseStorePending =>
      'החנות ממתינה להשלמת רכישה קודמת. אפשר להשלים אותה ב־Google Play או להמתין לאישור התשלום.';

  @override
  String get purchaseAccountMismatch =>
      'הרכישה מקושרת לחשבון תיאוריה אחר. כדי לשחזר אותה יש להיכנס לחשבון ששימש לרכישה.';

  @override
  String get payErrorGeneric =>
      'הרכישה לא הושלמה. אם בוצע חיוב, יש לבחור בשחזור.';

  @override
  String get payErrorUnexpected => 'משהו השתבש. אפשר לנסות שוב.';

  @override
  String get authSessionTemporary =>
      'הכניסה הצליחה, אך לא נשמרה במכשיר. בהפעלה הבאה יהיה צורך להיכנס שוב.';

  @override
  String get authTitle => 'כניסה לחשבון';

  @override
  String get authDescription =>
      'שמירת המנוי והנתונים הסטטיסטיים גם אחרי החלפת מכשיר או התקנה מחדש';

  @override
  String get authAppleSafariHint =>
      'לכניסה עם Face ID ללא הקלדה, יש לפתוח את האתר ב־Safari דרך תפריט הדפדפן. הדפדפן המובנה עשוי לבקש את כתובת הדוא״ל והסיסמה של Apple.';

  @override
  String get authApple => 'המשך עם Apple ID';

  @override
  String get reviewAccount => 'כניסה לבדיקת האפליקציה';

  @override
  String get reviewCode => 'קוד גישה';

  @override
  String get authGoogle => 'המשך עם Google';

  @override
  String get authTelegram => 'המשך עם Telegram';

  @override
  String get authTelegramWaitingTitle => 'אישור ב־Telegram';

  @override
  String authTelegramWaitingDesc(String botName) {
    return 'פותחים את Telegram… לכניסה יש ללחוץ על ״התחלה״ בבוט ‎@$botName‎.';
  }

  @override
  String get authTelegramOpenAgain => 'פתיחה חוזרת של Telegram';

  @override
  String get authDevQuickLogin => 'כניסת בדיקה מהירה';

  @override
  String get authDevSelectAccount => 'בחירת חשבון בדיקה';

  @override
  String get authDevTester1 => 'בודק 1 (קוד DEVTEST1)';

  @override
  String get authDevTester2 => 'בודק 2 (קוד DEVTEST2)';

  @override
  String get authDevTester1Name => 'בודק 1';

  @override
  String get authDevTester2Name => 'בודק 2';

  @override
  String get accountDeleted => 'החשבון והנתונים נמחקו';

  @override
  String get accountDeleteFailed =>
      'מחיקת החשבון נכשלה. כדאי לבדוק את החיבור ולנסות שוב.';

  @override
  String get studyCorrectShort => 'נכון';

  @override
  String get purchaseVerificationPending =>
      'התשלום התקבל, אך הגישה טרם אושרה. אין לשלם שוב. יש להתחבר לאינטרנט ולבחור בשחזור.';

  @override
  String get notifAdminChannelName => 'הודעות מהאפליקציה';

  @override
  String get noticeImageBanner => 'הודעת מידע';

  @override
  String get noticeAcknowledge => 'הבנתי';

  @override
  String get noticeOpen => 'פתיחה';

  @override
  String get pushMessagesSetting => 'חדשות האפליקציה';

  @override
  String get pushMessagesHint => 'התראות על עדכונים ואירועים חשובים';

  @override
  String get webQuarter => '6 חודשים';

  @override
  String get webPaymentSoon => 'התשלום יהיה זמין בקרוב';

  @override
  String get webPaymentInfo => 'התשלום באתר עדיין אינו זמין.';

  @override
  String get webWeek => 'חודש אחד';

  @override
  String get webPayButton => 'תשלום דרך SBP';

  @override
  String get webPayInfo =>
      'תשלום חד־פעמי ללא חידוש אוטומטי. הגישה לפרימיום תיפתח גם באפליקציה בטלפון בכניסה לאותו חשבון.';

  @override
  String get sbpPayInfoApp =>
      'תשלום חד־פעמי ללא חידוש אוטומטי. פרימיום יופעל מיד לאחר התשלום בכל המכשירים המחוברים לחשבון הזה.';

  @override
  String get webPayTariffs => 'מסלולים';

  @override
  String get webPayEmailTitle => 'תשלום דרך SBP';

  @override
  String get webPayEmailBody =>
      'בקרוב יתאפשר תשלום דרך SBP. אפשר להשאיר כתובת דוא״ל כדי לקבל עדכון כשהשירות יופעל. גם הקבלה תישלח לכתובת זו.';

  @override
  String get webPayEmailHint => 'דוא״ל';

  @override
  String get webPayEmailInvalid => 'יש לבדוק את כתובת הדוא״ל';

  @override
  String get webPayNotify => 'עדכנו אותי';

  @override
  String get webPayFailed =>
      'לא ניתן לפתוח את דף התשלום. כדאי לבדוק את החיבור ולנסות שוב.';

  @override
  String get webPayNoConnection => 'אין חיבור. כדאי לנסות רשת אחרת.';

  @override
  String get webPayCheckUnreachable =>
      'אין חיבור ולכן לא ניתן לבדוק את התשלום. אם שילמת, פרימיום יופעל אוטומטית.';

  @override
  String get webPayNeedsAccount =>
      'לתשלום יש להיכנס דרך Google או Apple. אין אפשרות לשלם בחשבון בדיקה.';

  @override
  String get webPayLiveBody =>
      'יש להזין דוא״ל לקבלת קבלה. התשלום דרך SBP יתבצע באמצעות קוד QR או באפליקציית הבנק. פרימיום יופעל מיד לאחר התשלום.';

  @override
  String get webPayProceed => 'מעבר לתשלום';

  @override
  String get webPayPending =>
      'התשלום בטיפול. פרימיום יופעל אוטומטית תוך כמה דקות. אין צורך לשלם שוב.';

  @override
  String get webPayCanceled => 'התשלום לא הושלם. לא בוצע חיוב.';

  @override
  String webPaySaved(String email) {
    return 'תודה! נשלח הודעה לכתובת $email כשהתשלומים יהיו זמינים.';
  }

  @override
  String get appUpdateTitle => 'עדכון חדש זמין';

  @override
  String get appUpdateBody =>
      'הגרסה החדשה כוללת שיפורים ותיקונים. כדי ליהנות מהם יש לעדכן את האפליקציה.';

  @override
  String appUpdateVersion(String version) {
    return 'גרסה $version';
  }

  @override
  String get appUpdateAction => 'עדכון';

  @override
  String get appUpdateLater => 'מאוחר יותר';

  @override
  String get appUpdateReadyTitle => 'העדכון מוכן';

  @override
  String get appUpdateReadyBody =>
      'הגרסה החדשה כבר ירדה למכשיר. כדי להתקין אותה יש להפעיל מחדש את האפליקציה.';

  @override
  String get appUpdateRestart => 'הפעלה מחדש';

  @override
  String get appUpdateOpenFailed =>
      'לא ניתן לפתוח את העדכון. אפשר לנסות שוב מאוחר יותר.';

  @override
  String get profile => 'פרופיל';

  @override
  String get signInCardTitle => 'כניסה לחשבון';

  @override
  String get signInCardSubtitle => 'שמירת ההתקדמות ומנוי הפרימיום';

  @override
  String get achievementAwardTitle => 'הישג חדש';

  @override
  String achievementAwardPosition(int position, int total) {
    return '$position מתוך $total';
  }

  @override
  String get achievements => 'הישגים';

  @override
  String achievementsEarnedCount(int count, int total) {
    return '$count מתוך $total';
  }

  @override
  String achievementLevelFormat(int level, int total) {
    return 'שלב $level מתוך $total';
  }

  @override
  String achievementSemanticsLabel(String title, int level, int total) {
    return '$title, שלב $level מתוך $total';
  }

  @override
  String achievementProgressFormat(int current, int target) {
    return '$current מתוך $target';
  }

  @override
  String get achievementTitleStreak => 'רצף לימוד';

  @override
  String get achievementTitleCoverage => 'ידע נרחב';

  @override
  String get achievementTitleTickets => 'פתרון שאלונים';

  @override
  String get achievementTitleAttempts => 'התמדה';

  @override
  String get achievementTitleExams => 'מבחני תיאוריה';

  @override
  String get achievementTitleFlawless => 'ללא טעויות';

  @override
  String get achievementTitleMistakes => 'תיקון טעויות';

  @override
  String get achievementDescStreak => 'רצף ימי התרגול הארוך ביותר';

  @override
  String get achievementDescCoverage => 'מספר השאלות השונות שפתרת מהמאגר';

  @override
  String get achievementDescTickets => 'שאלונים שהושלמו';

  @override
  String get achievementDescAttempts => 'סך כל התשובות, כולל ניסיונות חוזרים';

  @override
  String get achievementDescExams => 'מבחני תרגול שעברת';

  @override
  String get achievementDescFlawless => 'מבחנים שעברת ללא טעויות';

  @override
  String get achievementDescMistakes => 'שאלות שבהן טעית ואחר כך ענית נכון';

  @override
  String get achievementTitleRank => 'דירוג';

  @override
  String get achievementDescRank => 'המקום הטוב ביותר בדירוג השבועי';

  @override
  String achievementRankTop(int count) {
    return 'בין $count הראשונים';
  }

  @override
  String get achievementRankFirst => 'מקום ראשון';

  @override
  String get achievementMetalBronze => 'ארד';

  @override
  String get achievementMetalSilver => 'כסף';

  @override
  String get achievementMetalGold => 'זהב';

  @override
  String get achievementMetalPlatinum => 'פלטינה';

  @override
  String get paywallPriceUnavailable => 'טעינת המחיר נכשלה';

  @override
  String get paywallLoadingPrice => 'טוענים את המחיר…';

  @override
  String get paywallReloadPrice => 'טעינת המחיר מחדש';

  @override
  String get paywallLava => 'תשלום דרך Lava.top';

  @override
  String get paywallLink => 'פתיחת קישור';

  @override
  String get paywallPlatega => 'תשלום דרך Platega';

  @override
  String get paywallSubscribe => 'רכישת מנוי';

  @override
  String get paywallStoreGoogle => 'Google Play';

  @override
  String get paywallMethodSbp => 'SBP';

  @override
  String get paywallStoreApple => 'הגדרות החשבון ב־Apple';

  @override
  String get paywallTitle => 'להתכונן\nבלי הגבלה';

  @override
  String get paywallPlanHalfYear => '6 חודשים';

  @override
  String get paywallPlanMonth => 'חודש אחד';

  @override
  String get paywallEveryHalfYear => 'כל 6 חודשים';

  @override
  String get paywallEveryMonth => 'בכל חודש';

  @override
  String get paywallBadgeBest => 'הכי משתלם';

  @override
  String paywallRenewal(String store) {
    return 'המנוי מתחדש אוטומטית. ניתן לבטל דרך $store.';
  }

  @override
  String get paywallTerms => 'תנאים';

  @override
  String get paywallPrivacy => 'פרטיות';

  @override
  String get paywallRestore => 'שחזור';

  @override
  String studySecondsLeft(int seconds) {
    return '$seconds שנ׳';
  }

  @override
  String get studyRetry => 'ניסיון נוסף';

  @override
  String get achievementTitleMarathon => 'מרתון';

  @override
  String get achievementDescMarathon =>
      'יש לענות על 50, 150, 400 ו־800 שאלות במרתון אחד.';

  @override
  String get achievementTitlePerfect => 'מצטיין בתיאוריה';

  @override
  String get achievementDescPerfect =>
      'שאלונים שנפתרו ללא טעויות. כדי להגיע לשלב הגבוה ביותר יש לפתור כך את כולם.';

  @override
  String get achievementTitleExamReady => 'מוכנות למבחן';

  @override
  String get achievementDescExamReady =>
      'יש לעבור 3, 5, 10 ו־20 מבחני תרגול ברצף ללא כישלון.';

  @override
  String get achievementTitleSignsExpert => 'מומחה לתמרורים';

  @override
  String get achievementDescSignsExpert =>
      'יש לפתוח 20, 60, 150 ו־300 תמרורים שונים במדריך.';

  @override
  String get achievementTitleEarlyBird => 'משכימי קום';

  @override
  String get achievementDescEarlyBird => 'ימים שבהם תרגלת בין 05:00 ל־09:00.';

  @override
  String get achievementTitleNightDriver => 'לימודי לילה';

  @override
  String get achievementDescNightDriver => 'ימים שבהם תרגלת בין 22:00 ל־04:00.';

  @override
  String get achievementTitleComeback => 'חזרה ללימודים';

  @override
  String get achievementDescComeback => 'חזרה לתרגול לאחר הפסקה של שבוע לפחות.';

  @override
  String studyWeeklyScore(int score) {
    return 'ניקוד שבועי $score';
  }

  @override
  String get avatarOwnPhoto => 'התמונה שלי';

  @override
  String get avatarCone => 'קונוס תנועה';

  @override
  String get paymentRegionUnavailable => 'התשלום אינו זמין באזור שלך';

  @override
  String get languageSetting => 'שפה';

  @override
  String get languageSystem => 'לפי שפת המכשיר';

  @override
  String get interfaceSection => 'ממשק';

  @override
  String get premiumAccessTitle => 'גישת פרימיום';

  @override
  String premiumBannerValidUntil(String date) {
    return 'בתוקף\nעד $date';
  }

  @override
  String get premiumBannerActive => 'פעיל';

  @override
  String get profileProviderGoogle => 'חשבון Google';

  @override
  String get profileSignedOut => 'יצאת מהחשבון';

  @override
  String get profileDeleteConfirmTitle => 'למחוק את החשבון?';

  @override
  String get profileDeleteConfirmBody =>
      'הפרופיל והקישור שלו למינוי הפרימיום יימחקו לצמיתות. כדי להפסיק את החיובים יש לבטל את המינוי בנפרד בחנות שבה רכשתם אותו, Google Play או App Store.';

  @override
  String get profileDeleteConfirmAction => 'מחיקה';

  @override
  String get profileSignOutAction => 'יציאה מהחשבון';

  @override
  String get profileDeleteAccountAction => 'מחיקת החשבון והנתונים';

  @override
  String get subscriptionNoExpiry => 'ללא תאריך תפוגה';

  @override
  String get subscriptionManageAppStore => 'ניהול ב־App Store';

  @override
  String get subscriptionManageGooglePlay => 'ניהול ב־Google Play';

  @override
  String get restorePurchases => 'שחזור רכישות';

  @override
  String get feedLoadFailed => 'טעינת השאלות נכשלה';

  @override
  String get feedEmpty => 'אין שאלות להצגה';

  @override
  String get feedSwipeHint => 'החלקה למעלה';

  @override
  String feedLimitRemaining(int remaining, int limit) {
    return '$remaining מתוך $limit';
  }

  @override
  String streakBadge(int count) {
    return '$count ברצף';
  }

  @override
  String get streakTitle5 => 'התחלה מצוינת!';

  @override
  String get streakSubtitle5 => 'המנוע התחמם, ממשיכים!';

  @override
  String get streakTitle10 => 'איזה קצב, בלי טעויות!';

  @override
  String get streakSubtitle10 => 'יש לך תחושה מצוינת לכביש!';

  @override
  String get streakTitle20 => 'במלוא המהירות!';

  @override
  String get streakSubtitle20 => 'מבחן אחרי מבחן, כל הכבוד!';

  @override
  String get streakTitle50 => 'אגדה בבית הספר לנהיגה!';

  @override
  String get streakSubtitle50 => 'שום דבר לא עוצר אותך עכשיו!';

  @override
  String get streakTitle100 => 'רמה מעולם אחר!';

  @override
  String get streakSubtitle100 => 'המבחן כבר נראה קל!';

  @override
  String get premiumCelebrationPurchasedTitle => 'פרימיום נפתח!';

  @override
  String get premiumCelebrationGrantedTitle => 'יש לך פרימיום!';

  @override
  String get premiumCelebrationPurchasedBody =>
      'תודה על התמיכה! כל התכונות זמינות עכשיו.';

  @override
  String get premiumCelebrationGrantedBody => 'כל התכונות פתוחות, בהצלחה!';

  @override
  String premiumCelebrationUntil(String date) {
    return 'גישה עד $date';
  }

  @override
  String get premiumCelebrationLifetime => 'גישה לכל החיים';

  @override
  String get premiumCelebrationAction => 'מעולה!';

  @override
  String get aiSheetTitle => 'מורה נהיגה עם בינה מלאכותית';

  @override
  String get aiLoadError =>
      'לא התקבלה תשובה. כדאי לבדוק את החיבור לאינטרנט ולנסות שוב.';

  @override
  String get aiLoadFailed => 'טעינת התשובה נכשלה';

  @override
  String get aiThinking => 'מנתחים את המצב בכביש…';

  @override
  String get aiTyping => 'התשובה נכתבת…';

  @override
  String get aiInputHint => 'שאלה למורה החכם…';

  @override
  String aiLimitExhausted(int limit) {
    return 'מכסת השאלות נוצלה במלואה ($limit)';
  }

  @override
  String get aiGoPremium => 'פרימיום מגדיל את מכסת השאלות היומית למורה החכם';

  @override
  String get supportChatTitle => 'תמיכה';

  @override
  String get supportChatSubtitle => 'תמיכה בתיאוריה ישראל';

  @override
  String get supportChatTelegramNotice =>
      'בשליחת ההודעה אתם מאשרים להעביר את הטקסט והתמונות לקבוצת התמיכה הפרטית שלנו ב־Telegram כדי שנוכל להשיב.';

  @override
  String get supportChatTelegramSend => 'שליחה לתמיכה דרך Telegram';

  @override
  String get supportChatPlaceholder => 'כתיבת הודעה…';

  @override
  String get supportChatEmptyTitle => 'צ׳אט תמיכה';

  @override
  String get supportChatEmptySubtitle =>
      'יש לך שאלה על מבחנים, חוקים או האפליקציה? אנחנו כאן כדי לעזור.';

  @override
  String get supportChatRetry => 'ניסיון נוסף';

  @override
  String get supportManagerName => 'סרגיי מצוות התמיכה';

  @override
  String get supportChatCamera => 'צילום תמונה';

  @override
  String get supportChatGallery => 'בחירה מהגלריה';

  @override
  String get supportChatPhoto => 'תמונה';

  @override
  String get supportChatImageLoadFailed => 'לא ניתן לטעון את התמונה';

  @override
  String get supportChatClosed =>
      'הפנייה נסגרה. לשאלות נוספות אפשר פשוט לכתוב כאן.';

  @override
  String get supportChatImageTooLarge => 'התמונה גדולה מדי (עד 10 מ״ב)';

  @override
  String get supportChatEmailTooltip => 'שליחת דוא״ל';

  @override
  String get supportChatTelegramTooltip => 'הודעה ב־Telegram';

  @override
  String supportChatEmailCopied(String email) {
    return 'כתובת הדוא״ל הועתקה: $email';
  }

  @override
  String supportChatEmailOpenFailed(String email) {
    return 'לא ניתן לפתוח את הדוא״ל או להעתיק את הכתובת. אפשר לכתוב לנו ל־$email';
  }

  @override
  String appVersion(String version) {
    return 'גרסה $version';
  }

  @override
  String get studyRatingReload => 'טעינה מחדש';

  @override
  String aiCorrectAnswer(String answer) {
    return 'התשובה הנכונה: **$answer**';
  }

  @override
  String get aiOfficialComment => 'הסבר רשמי';

  @override
  String get aiNoOfficialComment => 'אין הסבר רשמי לשאלה זו.';

  @override
  String get aiSuggestRule => 'איזה כלל חל על השאלה הזו?';

  @override
  String get aiSuggestWhy => 'למה זו התשובה הנכונה?';

  @override
  String get aiSuggestExceptions => 'האם יש חריגים לכלל הזה?';

  @override
  String get aiSignInRequired => 'כדי לשאול את המורה החכם יש להיכנס לחשבון';

  @override
  String get aiQuotaWait =>
      'מכסת השאלות היומית למורה החכם נוצלה. אפשר לנסות שוב לאחר חידוש המכסה.';

  @override
  String get purchaseLegacyOwnerRequired =>
      'צוות התמיכה צריך לאמת רכישה ישנה ב־App Store. אין לשלם שוב. יש לפנות לתמיכה עם הקבלה של Apple.';

  @override
  String get profileAppleRevokeInstructions =>
      'נתוני החשבון נמחקו. אם נכנסת בעבר דרך Apple, יש לפתוח גם את הגדרות חשבון Apple, לבחור ב״התחברות באמצעות Apple״, לבחור באפליקציה זו ולהפסיק את השימוש ב־Apple ID עבורה.';

  @override
  String get profileAppleOpenSettings => 'הגדרות חשבון Apple';

  @override
  String get aiTemporaryWait =>
      'המורה החכם אינו זמין כרגע. אפשר לנסות שוב מאוחר יותר.';

  @override
  String webPayCreationReview(String order) {
    return 'התשלום דורש בדיקה. אין לשלם שוב. יש לפתוח את התמיכה בהגדרות ולמסור את מספר ההזמנה $order.';
  }

  @override
  String webPayCreationPending(String order) {
    return 'בקשת התשלום עדיין בטיפול. אין לשלם שוב. מספר ההזמנה הוא $order. אם דף התשלום לא נפתח, יש לפנות לתמיכה בהגדרות.';
  }

  @override
  String get profileAppleRevokePending =>
      'נתוני החשבון נמחקו. הבקשה לביטול הגישה של Apple נשמרה ותושלם אוטומטית כשהשירות יחזור לפעול.';

  @override
  String get notificationPromptTitle => 'לקבל תזכורות ללימוד?';

  @override
  String get notificationPromptBody =>
      'נזכיר לך לתרגל כדי לשמור על הרצף ונעדכן אותך בתכונות חדשות. אפשר לכבות את ההתראות בהגדרות.';

  @override
  String get notificationPromptEnable => 'הפעלה';

  @override
  String get notificationPromptLater => 'מאוחר יותר';

  @override
  String get premiumBannerSubtitle =>
      'שאלות ללא הגבלה, הקראה ועזרה מהמורה החכם';

  @override
  String get premiumPlansTitle => 'בחירת מסלול פרימיום';

  @override
  String get examQuestionUnit => 'שאלות';

  @override
  String get examMinuteUnit => 'דקות';

  @override
  String get premiumBenefitAiTitle => 'מורה חכם';

  @override
  String get premiumBenefitAiDetail => 'יותר שאלות ביום';

  @override
  String get premiumBenefitVoiceTitle => 'הקראה איכותית';

  @override
  String get premiumBenefitVoiceDetail => 'בקול המכשיר';

  @override
  String get premiumBenefitFeedTitle => 'ללא הגבלה';

  @override
  String get premiumBenefitFeedDetail => 'שאלות לתרגול';

  @override
  String get rateUs => 'דירוג האפליקציה';

  @override
  String get rateUsOpenFailed => 'לא ניתן לפתוח את החנות. אפשר לנסות שוב.';

  @override
  String get marathon => 'מרתון';

  @override
  String get marathonResumeTitle => 'להמשיך את המרתון?';

  @override
  String marathonProgress(int answered, int total) {
    return '$answered מתוך $total';
  }

  @override
  String get marathonRestart => 'התחלה מחדש';

  @override
  String get marathonCompleted => 'המרתון הושלם';

  @override
  String get marathonViewResults => 'תוצאות';

  @override
  String get marathonOpenFailed => 'לא ניתן לפתוח את המרתון. אפשר לנסות שוב.';

  @override
  String get marathonSaveFailed =>
      'לא ניתן לשמור את המרתון. יש לנסות שוב לפני היציאה.';

  @override
  String get inboxTitle => 'התראות';

  @override
  String get inboxEmpty => 'כאן יוצגו חדשות האפליקציה והודעות על המנוי שלך';

  @override
  String inboxUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count התראות שלא נקראו',
      one: 'התראה אחת שלא נקראה',
    );
    return '$_temp0';
  }

  @override
  String get inboxPremiumStartedTitle => 'פרימיום הופעל';

  @override
  String inboxPremiumStartedBody(String date) {
    return 'פרימיום פעיל עד $date. תודה שבחרת ללמוד איתנו!';
  }

  @override
  String get inboxPremiumStartedForever =>
      'פרימיום פעיל ללא הגבלת זמן. תודה שבחרת ללמוד איתנו!';

  @override
  String get inboxPremiumEndedTitle => 'תקופת הפרימיום הסתיימה';

  @override
  String inboxPremiumEndedBody(String date) {
    return 'תוקף הפרימיום פג בתאריך $date. חידוש המנוי יחזיר את הגישה ללא הגבלה.';
  }

  @override
  String get inboxRenew => 'חידוש';

  @override
  String inboxUpdateTitle(String version) {
    return 'גרסה $version זמינה';
  }

  @override
  String get inboxUpdateBody =>
      'כדאי לעדכן את האפליקציה כדי לקבל תכונות חדשות ותיקונים.';

  @override
  String get inboxUpdateAction => 'עדכון';

  @override
  String get inboxOpen => 'פתיחה';

  @override
  String get inboxPictureTitle => 'הודעה חדשה';

  @override
  String get trainingKeyboardHint =>
      'ספרות לבחירת תשובה · Enter להמשך · חצים למעבר בין שאלות · Esc לחזרה';

  @override
  String get examKeyboardHint =>
      'ספרות לבחירת תשובה · חצים למעבר בין שאלות · Esc לחזרה';

  @override
  String inboxHomeAlert(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'יש לך $count התראות חדשות',
      one: 'יש לך התראה חדשה',
    );
    return '$_temp0';
  }

  @override
  String get progressSyncDeferred =>
      'ההתקדמות שמורה במכשיר זה. הסנכרון יתחדש כשהשרת יהיה זמין.';

  @override
  String get checkoutStepReturn => 'חזרה לאפליקציה';

  @override
  String get checkoutAccount => 'פרימיום יתווסף לחשבון הזה';

  @override
  String get checkoutChangeAccount => 'חזרה לכניסה';

  @override
  String get checkoutExistingPremium =>
      'כבר יש לך פרימיום. הרכישה תאריך את תקופת הגישה הנוכחית. החידוש האוטומטי ב־App Store או ב־Google Play לא יבוטל.';

  @override
  String get checkoutChoosePlan => 'בחירת תקופת הגישה';

  @override
  String get checkoutReceiptEmailLabel => 'דוא״ל לקבלת הקבלה';

  @override
  String get checkoutPaymentTerms =>
      'תשלום חד־פעמי ללא חידוש אוטומטי. בחירה ב״תשלום דרך SBP״ מהווה הסכמה לתנאי השירות. התשלום יתבצע בדף מאובטח של Platega. הסכום הכולל, לרבות עמלות, יוצג לפני האישור בבנק.';

  @override
  String get checkoutUnavailable =>
      'לא ניתן לאמת את זמינות SBP. יש לבדוק את החיבור ולרענן את מצב התשלום.';

  @override
  String get checkoutRetryAvailability => 'בדיקת זמינות SBP';

  @override
  String get checkoutCheck => 'בדיקת התשלום';

  @override
  String get checkoutContinue => 'המשך התשלום הזה';

  @override
  String get checkoutChooseAgain => 'בחירת מסלול מחדש';

  @override
  String get checkoutCanceled =>
      'התשלום לא הושלם או שהכסף הוחזר. אם מופיע חיוב, יש לפנות לתמיכה עם מספר ההזמנה לפני תשלום חוזר.';

  @override
  String get checkoutCheckFailed =>
      'לא ניתן לבדוק את התשלום. יש לבדוק את החיבור ולוודא שנכנסת לחשבון שבו התחיל התשלום. אין לשלם שוב עד לבירור התוצאה.';

  @override
  String get checkoutCreateRetry =>
      'לא התקבלה תשובה לבקשת התשלום. המסלול וכתובת הדוא״ל נשמרו. יש לשלוח שוב את אותה בקשה כדי לשחזר את התשלום. אם הבעיה נמשכת, יש לפנות לתמיכה.';

  @override
  String get checkoutRetryCreate => 'שליחת אותה בקשה שוב';

  @override
  String get checkoutSupport => 'תמיכה בתשלומים';

  @override
  String checkoutOrder(String order) {
    return 'הזמנה: $order';
  }

  @override
  String get checkoutDurationWeek => 'גישה ל־7 ימים';

  @override
  String get checkoutDurationQuarter => 'גישה ל־90 ימים';

  @override
  String get checkoutTabAccount => 'כניסה';

  @override
  String get checkoutTabPayment => 'תשלום';

  @override
  String get checkoutTabDone => 'סיום';

  @override
  String get checkoutSignInTitle => 'כניסה לחשבון שלך';

  @override
  String get checkoutSignInSubtitle =>
      'יש לבחור את החשבון שבו משתמשים באפליקציה.';

  @override
  String get checkoutWaitingTitle => 'בודקים את התשלום';

  @override
  String get checkoutIssueTitle => 'בדיקת מצב התשלום';

  @override
  String get checkoutWaitingSubtitle => 'התוצאה תופיע כאן לאחר אימות התשלום.';

  @override
  String get checkoutAccountPaid => 'פרימיום פעיל בחשבון זה';

  @override
  String checkoutStageLabel(int step, String title) {
    return 'שלב $step מתוך 3: $title';
  }

  @override
  String get checkoutStageCompleted => 'הושלם';

  @override
  String get referralSettingsTitle => 'הזמנת חבר';

  @override
  String get referralPlansTitle => 'הזנת קוד הטבה';

  @override
  String referralEqualReward(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days ימי פרימיום',
      one: 'יום פרימיום אחד',
    );
    return 'לאחר השימוש בקוד שניכם תקבלו $_temp0.';
  }

  @override
  String referralRules(int inviter, int friend) {
    return 'כשחבר ישתמש בקוד שלך, יתווספו לחשבונך $inviter ימי פרימיום ולחשבון החבר $friend.';
  }

  @override
  String get referralYourCode => 'הקוד שלך';

  @override
  String get referralCopyCode => 'העתקת הקוד';

  @override
  String get referralShareButton => 'שיתוף ההזמנה';

  @override
  String get referralInviteCopied => 'ההזמנה הועתקה';

  @override
  String referralStatsInvited(int count) {
    return 'חברים שהשתמשו בקוד שלך: $count';
  }

  @override
  String referralStatsDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days ימים',
      one: 'יום אחד',
    );
    return 'צברת $_temp0';
  }

  @override
  String get referralActivateButton => 'מימוש הקוד';

  @override
  String get referralActivating => 'מממשים את הקוד…';

  @override
  String referralSuccessDays(int days, String code) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days ימים',
      one: 'יום אחד',
    );
    return 'קיבלת $_temp0 באמצעות קוד ההטבה $code';
  }

  @override
  String get referralSignInRequired => 'יש להיכנס לחשבון ולנסות שוב.';

  @override
  String get referralSignInButton => 'יש להיכנס לחשבון לקבלת הקוד שלך';

  @override
  String get referralErrorSelf => 'זה הקוד שלך. יש להזין קוד של חבר.';

  @override
  String get referralErrorAlreadyUsed => 'כבר השתמשת בקוד הזמנה.';

  @override
  String get referralErrorNotFound =>
      'הקוד לא נמצא. כדאי לבדוק אותו ולנסות שוב.';

  @override
  String get referralErrorInvalid =>
      'יש להזין קוד באותיות לטיניות או להדביק קישור להזמנה.';

  @override
  String get referralErrorRateLimited =>
      'יותר מדי ניסיונות. אפשר לנסות שוב מאוחר יותר.';

  @override
  String get referralClaimPending =>
      'ההטבה עדיין בטיפול. יש לנסות שוב מאוחר יותר עם אותו קוד.';

  @override
  String get referralClaimError => 'בדיקת הקוד נכשלה. אפשר לנסות שוב.';

  @override
  String referralShareText(String code, String link, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days ימי פרימיום',
      one: 'יום פרימיום אחד',
    );
    return 'תיאוריה ישראל: הקוד $code מעניק $_temp0. אפשר להזין אותו בהגדרות האפליקציה או לפתוח את הקישור $link';
  }

  @override
  String get referralCodeCopied => 'הקוד הועתק';

  @override
  String get referralCopyError => 'ההעתקה נכשלה';

  @override
  String get referralLoadError => 'טעינת הקוד שלך נכשלה';

  @override
  String get referralRetryButton => 'ניסיון נוסף';

  @override
  String get promoTitle => 'הזנת קוד הטבה';

  @override
  String get promoFieldTitle => 'קוד הטבה';

  @override
  String get promoReferralTerms =>
      'אפשר לממש את הקוד תוך 7 ימים מההרשמה. כל חשבון יכול לממש קוד של חבר אחד בלבד.';

  @override
  String get promoReferralIneligible =>
      'אפשר להשתמש בקוד של חבר רק ב־7 הימים הראשונים לאחר ההרשמה.';

  @override
  String get promoUnavailable => 'קוד ההטבה אינו זמין כעת.';

  @override
  String get promoExpired => 'תוקף קוד ההטבה פג.';

  @override
  String get promoNotStarted => 'המבצע עדיין לא התחיל.';

  @override
  String get promoExhausted => 'קוד ההטבה הגיע למכסת המימושים.';

  @override
  String get promoAlreadyApplied => 'הקוד כבר הופעל. לא נוספו ימים.';

  @override
  String get appName => 'תיאוריה ישראל';

  @override
  String get supportAttachmentSticker => '[מדבקה]';

  @override
  String get supportAttachmentVoice => '[הודעה קולית]';

  @override
  String get supportAttachmentDocument => '[מסמך]';

  @override
  String get supportAttachmentOther => '[קובץ מצורף]';

  @override
  String get homeWidgetName => 'רצף לימוד';

  @override
  String get homeWidgetCurrent => 'ימים ברצף';

  @override
  String get homeWidgetBest => 'שיא אישי';

  @override
  String get homeWidgetDone => 'סיימת להיום';

  @override
  String get homeWidgetContinue => 'לשמור על הרצף היום';

  @override
  String get homeWidgetStart => 'להתחיל רצף חדש';

  @override
  String get addToFavorites => 'הוספה למועדפים';

  @override
  String get removeFromFavorites => 'הסרה מהמועדפים';

  @override
  String get ratingLeagueCadet => 'תלמיד נהיגה';

  @override
  String get ratingLeagueDriver => 'נהג';

  @override
  String get ratingLeagueConfident => 'נהג מיומן';

  @override
  String get ratingLeaguePro => 'מקצוען';

  @override
  String get ratingLeagueInstructor => 'מורה נהיגה';

  @override
  String get ratingLeagueLegend => 'אגדת כביש';

  @override
  String get ratingTitle => 'דירוג';

  @override
  String get ratingTabLeague => 'ליגה';

  @override
  String get ratingTabSchool => 'הקבוצה שלי';

  @override
  String get ratingCohortJoinHint =>
      'כדי להצטרף לדירוג השבועי יש להשלים שאלון.';

  @override
  String get ratingSchoolEmpty =>
      'בקבוצת הלימוד שלך עדיין לא נצברו נקודות השבוע';

  @override
  String get ratingGuestTitle => 'תחרות בליגות התיאוריה';

  @override
  String get ratingGuestHint =>
      'כניסה לחשבון מאפשרת לצבור נקודות על לימוד ולעלות בליגות';

  @override
  String get ratingSignInAction => 'כניסה והתחלה';

  @override
  String get ratingResultSeasonBadgeTop3 => 'תג שלושת הראשונים בהיכל התהילה';

  @override
  String get ratingResultSeasonBadgeTop5 => 'תג חמשת הראשונים בהיכל התהילה';

  @override
  String get ratingResultWeekTitle => 'תוצאות השבוע';

  @override
  String get ratingResultSeasonTitle => 'תוצאות העונה';

  @override
  String ratingResultPromoted(String league) {
    return 'עלית לליגת ״$league״!';
  }

  @override
  String ratingResultStayed(String league) {
    return 'נשארת בליגת ״$league״';
  }

  @override
  String ratingResultDemoted(String league) {
    return 'עברת לליגת ״$league״';
  }

  @override
  String ratingResultSoftReset(String league) {
    return 'חודש חדש! העונה מתחילה בליגת ״$league״';
  }

  @override
  String ratingResultPlace(int rank, int total) {
    return 'מקום $rank מתוך $total';
  }

  @override
  String get ratingResultMedalGold => 'מדליית זהב שבועית';

  @override
  String get ratingResultMedalSilver => 'מדליית כסף שבועית';

  @override
  String get ratingResultMedalBronze => 'מדליית ארד שבועית';

  @override
  String get ratingResultContinue => 'כל הכבוד!';

  @override
  String ratingHomeLeaguePlace(String league, int rank) {
    return '$league · מקום $rank';
  }

  @override
  String get ratingReminderTitle => 'סיום השבוע מתקרב!';

  @override
  String get ratingReminderBodyPromote =>
      'נותרו פחות מ־4 שעות. עוד קצת ואפשר לעלות ליגה!';

  @override
  String ratingReminderBodyDemote(String league) {
    return 'נותרו פחות מ־4 שעות. זה הזמן לשמור על המקום שלך בליגת ״$league״!';
  }

  @override
  String get settingsRatingReminders => 'תזכורת לדירוג השבועי';

  @override
  String get settingsRatingRemindersHint => 'ביום ראשון בערב, ליד גבול הליגה';

  @override
  String ratingPointsToast(int points) {
    return 'נוספו $points נקודות לדירוג';
  }

  @override
  String ratingEndsInDaysHours(int days, int hours) {
    return '$days ימ׳ ו־$hours שע׳';
  }

  @override
  String ratingEndsInHours(int hours) {
    return '$hours שע׳';
  }

  @override
  String get ratingMetricPlace => 'מקום';

  @override
  String get ratingMetricTimeLeft => 'זמן לסיום';

  @override
  String get ratingWeeklyPointsHeader => 'נקודות השבוע';

  @override
  String ratingEndsInDays(int days) {
    return '$days ימ׳';
  }

  @override
  String get lavaSubscribe => 'מנוי בחידוש אוטומטי דרך Lava.top';

  @override
  String get lavaOn => 'החידוש האוטומטי פעיל';

  @override
  String get lavaOff => 'החידוש האוטומטי כבוי';

  @override
  String get lavaStop => 'כיבוי החידוש האוטומטי';

  @override
  String get lavaConfirm => 'לכבות את החידוש האוטומטי?';

  @override
  String get lavaUnknown =>
      'אפשר לנסות שוב או לכבות את החידוש האוטומטי ב״רכישות שלי״ באתר Lava.top.';

  @override
  String get lavaKeep => 'להשאיר את החידוש האוטומטי פעיל';

  @override
  String get lavaConfirmAction => 'כיבוי החידוש האוטומטי';

  @override
  String lavaRetain(String date) {
    return 'לא יהיו חיובים נוספים. פרימיום יישאר פעיל עד $date.';
  }

  @override
  String lavaNext(String date) {
    return 'החיוב הבא בתאריך $date';
  }

  @override
  String lavaMonthly(String price) {
    return '$price לחודש';
  }

  @override
  String lavaPeriod(String price, int days) {
    return '$price כל $days ימים';
  }

  @override
  String get lavaChecking => 'טוענים את פרטי המנוי…';

  @override
  String get lavaStopping => 'מכבים את החידוש האוטומטי…';

  @override
  String get lavaUnconfirmed => 'הביטול לא אושר';

  @override
  String get lavaRetry => 'ניסיון נוסף';

  @override
  String get lavaErrorTitle => 'מצב המנוי אינו זמין';

  @override
  String get lavaManage => 'ניהול המנוי';

  @override
  String get subscriptionSupportAction => 'תמיכה';

  @override
  String get subscriptionStatusActive => 'פעיל';

  @override
  String subscriptionUntilDate(String date) {
    return 'עד $date';
  }

  @override
  String get subscriptionNoRenewalTitle => 'ללא חידוש אוטומטי';

  @override
  String get subscriptionNoRenewalNote => 'אין חיובים נוספים';

  @override
  String get subscriptionStoreHintApple =>
      'אפשר לנהל או לבטל את המנוי בהגדרות החשבון ב־Apple';

  @override
  String get subscriptionStoreHintGoogle =>
      'אפשר לנהל או לבטל את המנוי ב־Google Play';

  @override
  String get ratingLeaguesAction => 'ליגות';

  @override
  String get ratingLeaguesResetNote => 'תוצאות השבוע ביום ראשון';

  @override
  String ratingPromoteToLeague(String league) {
    return 'עלייה לליגת $league';
  }

  @override
  String ratingDemoteToLeague(String league) {
    return 'ירידה לליגת $league';
  }

  @override
  String get ratingStartWeekTitle => 'צבירת נקודות ראשונות';

  @override
  String get ratingActionSolveTicket => 'פתרון שאלון';

  @override
  String ratingShareRankText(
    int rank,
    String league,
    String appName,
    String url,
  ) {
    return 'אני במקום $rank בליגת $league באפליקציית $appName! אפשר לנסות לעקוף אותי כאן: $url';
  }

  @override
  String ratingShareLeagueText(String league, String appName, String url) {
    return 'אני מתחרה בליגת $league באפליקציית $appName! הצטרפו אליי: $url';
  }

  @override
  String ratingLeagueStepOfTotal(int tier, int total) {
    return 'הליגה שלי · $tier מתוך $total';
  }

  @override
  String ratingLeagueHeroHoldTop(int rank, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'להישאר בין $count הראשונים',
      one: 'לשמור על ההובלה',
    );
    return 'המקום שלך הוא $rank. כדי לעלות ליגה יש $_temp0.';
  }

  @override
  String ratingLeagueHeroAimTop(int rank, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'לסיים בין $count הראשונים',
      one: 'לסיים במקום הראשון',
    );
    return 'המקום שלך הוא $rank. כדי לעלות ליגה יש $_temp0.';
  }

  @override
  String ratingLeagueHeroDemote(int rank, int count) {
    return 'המקום שלך הוא $rank. כדי להישאר בליגה יש לסיים בין $count הראשונים.';
  }

  @override
  String ratingLeagueHeroMaxSafe(int rank) {
    return 'הגעת למקום $rank בליגה הגבוהה ביותר.';
  }

  @override
  String get ratingLeagueRankUnavailable =>
      'המיקום שלך בקבוצה עדיין אינו זמין.';

  @override
  String get ratingLeagueHereBadge => 'כאן המקום שלך';

  @override
  String get mobilePromoApply => 'מימוש קוד הטבה';

  @override
  String get mobilePromoApplied => 'קוד ההטבה הופעל';

  @override
  String get mobilePromoRejected => 'לא ניתן לממש את הקוד במסלול הזה';

  @override
  String get mobilePromoFormat =>
      'יש להזין 3 עד 36 תווים באותיות לטיניות, ספרות, מקף או קו תחתון';

  @override
  String get mobileLocalCard => 'כרטיס בנקאי';

  @override
  String get mobileForeignCard => 'כרטיס זר';

  @override
  String get mobileSwitchCard => 'החלפת כרטיס';

  @override
  String get mobileSwitchNote =>
      'אם לא בוצע חיוב, יש לבחור כרטיס אחר. אין לשלם את דרישת התשלום הקודמת.';

  @override
  String get mobileTitle => 'הצטרפות לפרימיום';

  @override
  String get mobileMonth => 'חודש אחד';

  @override
  String get mobileHalfYear => '6 חודשים';

  @override
  String mobileSubscribe(String rate) {
    return 'רכישת מנוי ב־$rate';
  }

  @override
  String get mobileRenewal => 'אפשר לכבות את החידוש האוטומטי בפרופיל';

  @override
  String get mobileProcessing => 'ממתינים לאישור התשלום';

  @override
  String get mobileShortWait => 'המסלולים יוצגו שוב בעוד כמה שניות';

  @override
  String get mobileRejected =>
      'Lava דחתה את הבקשה. יש לבדוק את כתובת הדוא״ל לקבלה או להזין כתובת אחרת.';

  @override
  String get mobileLinkUnavailable => 'לא התקבל קישור לתשלום מ־Lava';

  @override
  String get mobileActivating => 'התשלום אושר. מפעילים את פרימיום';

  @override
  String get mobileStatusDelayed => 'המצב אינו זמין. אין לשלם שוב.';

  @override
  String get mobileAlreadyPaid => 'אם בוצע חיוב, אין לשלם שוב.';

  @override
  String get mobileOpenError => 'לא ניתן לפתוח את טופס התשלום';

  @override
  String get mobileUnavailable => 'טעינת הפרטים נכשלה. יש לבדוק את החיבור.';

  @override
  String get mobilePriceChanged => 'המחיר השתנה. יש לבדוק את המסלול.';

  @override
  String get mobileFailed => 'התשלום נכשל. אפשר לנסות שוב.';

  @override
  String get mobileContinue => 'המשך התשלום';

  @override
  String get onboardingSkip => 'דילוג';

  @override
  String get onboardingPlanSaveFailed => 'שמירת תוכנית הלימוד נכשלה';

  @override
  String get onboardingContinue => 'המשך';

  @override
  String get onboardingContinueFree => 'המשך ללא פרימיום';

  @override
  String onboardingStepSemantics(int step, int total) {
    return 'שלב $step מתוך $total';
  }

  @override
  String get onboardingHeroTitle => 'מבחן התיאוריה בישראל';

  @override
  String get onboardingHeroSubtitle => 'תרגול שאלות ממאגר משרד התחבורה';

  @override
  String get onboardingSmartTitle => 'מה כדאי לשפר?';

  @override
  String onboardingSmartSubtitle(int topics) {
    return 'מעקב אחר ההתקדמות בכל $topics הנושאים וחזרה על שאלות שטעית בהן';
  }

  @override
  String get onboardingProgressExample => 'דוגמה להתקדמות';

  @override
  String get studyTopicTrafficLaws => 'חוקי התנועה';

  @override
  String get studyTopicSafety => 'בטיחות';

  @override
  String get studyTopicVehicle => 'הכרת הרכב';

  @override
  String get studyTopicSigns => 'תמרורים';

  @override
  String onboardingTopicScore(int done, int total) {
    return '$done מתוך $total';
  }

  @override
  String get onboardingSetupTitle => 'תוכנית הלימוד שלך';

  @override
  String get onboardingSetupPaceOnlyTitle => 'קצב לימוד';

  @override
  String get onboardingCategorySection => 'דרגת רישיון';

  @override
  String get licenseCar => 'רכב פרטי';

  @override
  String get licenseMotorcycle => 'אופנוע';

  @override
  String get licenseTruck => 'משא קל';

  @override
  String get licenseHeavyTruck => 'משא כבד';

  @override
  String get licenseBus => 'אוטובוס';

  @override
  String get licenseTractor => 'טרקטור';

  @override
  String onboardingMistakeLimit(int count) {
    return 'עד $count';
  }

  @override
  String get onboardingMistakeUnit => 'טעויות';

  @override
  String get onboardingSeePlan => 'להצגת התוכנית';

  @override
  String get onboardingConfirmPlan => 'שמירת התוכנית';

  @override
  String get onboardingPaceSection => 'כמה זמן ביום?';

  @override
  String onboardingPaceMinutes(int minutes) {
    return '$minutes דקות ביום';
  }

  @override
  String get onboardingPaceCalmSub => 'כ־4 שבועות';

  @override
  String get onboardingPaceOptimalSub => 'כ־18 ימים';

  @override
  String get onboardingPaceIntensiveSub => 'כ־10 ימים';

  @override
  String onboardingPlanReadyTitle(String date) {
    return 'תוכנית לימוד עד $date';
  }

  @override
  String onboardingPlanReadySubtitle(String category, int minutes) {
    return 'דרגה $category · $minutes דקות ביום';
  }

  @override
  String onboardingPlanReadyPaceOnlySubtitle(int minutes) {
    return '$minutes דקות ביום';
  }

  @override
  String onboardingPlanItemTickets(int tickets, int questions) {
    return '$tickets שאלונים · $questions שאלות';
  }

  @override
  String onboardingPlanItemExam(int count, int minutes, int limit) {
    return '$count שאלות ב־$minutes דקות, עד $limit טעויות';
  }

  @override
  String get onboardingPlanItemOffline =>
      'השאלונים זמינים גם ללא אינטרנט וללא פרסומות';

  @override
  String get onboardingForecastToday => 'היום';

  @override
  String get debugSection => 'ניפוי שגיאות';

  @override
  String get debugRestartOnboarding => 'תצוגה מקדימה של מסכי הפתיחה';

  @override
  String get independentNotice =>
      'יישומון עצמאי שאינו מייצג את ממשלת ישראל. השאלות אורגנו לצורכי תרגול. המאגר משנים 2019–2021 עשוי להיות שונה מהמבחן העדכני.';

  @override
  String get ministrySource => 'משרד התחבורה · CC BY · מקור';

  @override
  String get contactSupportDirectly =>
      'הצ׳אט אינו זמין כרגע. אפשר לפנות אלינו בדוא״ל או בטלגרם.';

  @override
  String feedQuestionBadge(int ticket, int number) {
    return 'שאלון $ticket · שאלה $number';
  }

  @override
  String feedQuestionNumber(int number) {
    return 'שאלה $number';
  }

  @override
  String get studyStatistics => 'סטטיסטיקה';

  @override
  String statisticsCorrectOf(int count, int total) {
    return '$count תשובות נכונות מתוך $total';
  }

  @override
  String get statisticsByDay => 'תשובות לפי יום';

  @override
  String statisticsPeriod(int days) {
    return '$days ימים';
  }

  @override
  String statisticsPeriodTotal(int days) {
    return 'ב־$days הימים האחרונים';
  }

  @override
  String get statisticsToday => 'היום';

  @override
  String get statisticsYesterday => 'אתמול';

  @override
  String get statisticsPassed => 'עברו בהצלחה';

  @override
  String statisticsTicket(int number) {
    return 'שאלון $number';
  }

  @override
  String get statisticsAnswers => 'תשובות';

  @override
  String statisticsAllTopics(int count) {
    return 'כל הנושאים ($count)';
  }

  @override
  String get statisticsWrong => 'תשובה שגויה';

  @override
  String get statisticsUnanswered => 'ללא תשובה';

  @override
  String get profileNickname => 'כינוי';

  @override
  String get profileNicknameError =>
      'יש להזין כינוי באורך 1–30 תווים ללא הסימנים < או >';

  @override
  String get profilePhotoPick => 'בחירת תמונה';

  @override
  String get profilePhotoProvider => 'תמונת החשבון';

  @override
  String get profilePhotoError =>
      'לא ניתן לפתוח את התמונה. יש לבחור תמונה אחרת.';

  @override
  String get profileVisibility =>
      'משתמשים אחרים יוכלו לראות את הכינוי והתמונה שלך בטבלת הדירוג.';

  @override
  String get profileSave => 'שמירה';

  @override
  String get profileSaveError => 'לא ניתן לשמור את הפרופיל. כדאי לנסות שוב.';

  @override
  String get premiumBadgeShort => 'PRO';
}
