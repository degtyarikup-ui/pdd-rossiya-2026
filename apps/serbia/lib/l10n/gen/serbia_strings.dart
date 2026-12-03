import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'serbia_strings_sr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of SerbiaStrings
/// returned by `SerbiaStrings.of(context)`.
///
/// Applications need to include `SerbiaStrings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/serbia_strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: SerbiaStrings.localizationsDelegates,
///   supportedLocales: SerbiaStrings.supportedLocales,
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
/// be consistent with the languages listed in the SerbiaStrings.supportedLocales
/// property.
abstract class SerbiaStrings {
  SerbiaStrings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static SerbiaStrings of(BuildContext context) {
    return Localizations.of<SerbiaStrings>(context, SerbiaStrings)!;
  }

  static const LocalizationsDelegate<SerbiaStrings> delegate =
      _SerbiaStringsDelegate();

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
  static const List<Locale> supportedLocales = <Locale>[Locale('sr')];

  /// No description provided for @appTitle.
  ///
  /// In sr, this message translates to:
  /// **'Auto testovi Srbija'**
  String get appTitle;

  /// No description provided for @study.
  ///
  /// In sr, this message translates to:
  /// **'Učenje'**
  String get study;

  /// No description provided for @reference.
  ///
  /// In sr, this message translates to:
  /// **'Priručnik'**
  String get reference;

  /// No description provided for @progress.
  ///
  /// In sr, this message translates to:
  /// **'Napredak'**
  String get progress;

  /// No description provided for @category.
  ///
  /// In sr, this message translates to:
  /// **'Srbija'**
  String get category;

  /// No description provided for @practiceExam.
  ///
  /// In sr, this message translates to:
  /// **'Probni ispit'**
  String get practiceExam;

  /// No description provided for @examIntro.
  ///
  /// In sr, this message translates to:
  /// **'Proveri znanje na testu sa vremenskim ograničenjem.'**
  String get examIntro;

  /// No description provided for @minutes.
  ///
  /// In sr, this message translates to:
  /// **'{count} min'**
  String minutes(int count);

  /// No description provided for @questionCount.
  ///
  /// In sr, this message translates to:
  /// **'{count, plural, one{{count} pitanje} few{{count} pitanja} other{{count} pitanja}}'**
  String questionCount(int count);

  /// No description provided for @topics.
  ///
  /// In sr, this message translates to:
  /// **'Oblasti'**
  String get topics;

  /// No description provided for @tests.
  ///
  /// In sr, this message translates to:
  /// **'Testovi'**
  String get tests;

  /// No description provided for @mistakes.
  ///
  /// In sr, this message translates to:
  /// **'Greške'**
  String get mistakes;

  /// No description provided for @favorites.
  ///
  /// In sr, this message translates to:
  /// **'Omiljeno'**
  String get favorites;

  /// No description provided for @marathon.
  ///
  /// In sr, this message translates to:
  /// **'Maraton'**
  String get marathon;

  /// No description provided for @marathonDetail.
  ///
  /// In sr, this message translates to:
  /// **'Vežbaj pitanja koja još nisi tačno rešio.'**
  String get marathonDetail;

  /// No description provided for @resume.
  ///
  /// In sr, this message translates to:
  /// **'Nastavi'**
  String get resume;

  /// No description provided for @resumeSession.
  ///
  /// In sr, this message translates to:
  /// **'Nastavi učenje'**
  String get resumeSession;

  /// No description provided for @questionOfTotal.
  ///
  /// In sr, this message translates to:
  /// **'Pitanje {index} od {total}'**
  String questionOfTotal(int index, int total);

  /// No description provided for @solved.
  ///
  /// In sr, this message translates to:
  /// **'Rešeno'**
  String get solved;

  /// No description provided for @correct.
  ///
  /// In sr, this message translates to:
  /// **'Tačno'**
  String get correct;

  /// No description provided for @incorrect.
  ///
  /// In sr, this message translates to:
  /// **'Netačno'**
  String get incorrect;

  /// No description provided for @wrong.
  ///
  /// In sr, this message translates to:
  /// **'Netačno'**
  String get wrong;

  /// No description provided for @remaining.
  ///
  /// In sr, this message translates to:
  /// **'Preostalo'**
  String get remaining;

  /// No description provided for @answered.
  ///
  /// In sr, this message translates to:
  /// **'Odgovoreno'**
  String get answered;

  /// No description provided for @streak.
  ///
  /// In sr, this message translates to:
  /// **'Niz dana'**
  String get streak;

  /// No description provided for @longestStreak.
  ///
  /// In sr, this message translates to:
  /// **'Najduži niz'**
  String get longestStreak;

  /// No description provided for @days.
  ///
  /// In sr, this message translates to:
  /// **'{count, plural, one{{count} dan} few{{count} dana} other{{count} dana}}'**
  String days(int count);

  /// No description provided for @questionsDone.
  ///
  /// In sr, this message translates to:
  /// **'{done} / {total}'**
  String questionsDone(int done, int total);

  /// No description provided for @realExamFormat.
  ///
  /// In sr, this message translates to:
  /// **'45 minuta • najmanje 85% poena za prolaz'**
  String get realExamFormat;

  /// No description provided for @startExam.
  ///
  /// In sr, this message translates to:
  /// **'Započni ispit'**
  String get startExam;

  /// No description provided for @startPractice.
  ///
  /// In sr, this message translates to:
  /// **'Započni vežbu'**
  String get startPractice;

  /// No description provided for @startNew.
  ///
  /// In sr, this message translates to:
  /// **'Započni novo'**
  String get startNew;

  /// No description provided for @replaceSessionTitle.
  ///
  /// In sr, this message translates to:
  /// **'Započeti novu sesiju?'**
  String get replaceSessionTitle;

  /// No description provided for @replaceSessionBody.
  ///
  /// In sr, this message translates to:
  /// **'Nezavršena sesija će biti zamenjena. Sačuvani napredak ostaje.'**
  String get replaceSessionBody;

  /// No description provided for @cancel.
  ///
  /// In sr, this message translates to:
  /// **'Otkaži'**
  String get cancel;

  /// No description provided for @testNumber.
  ///
  /// In sr, this message translates to:
  /// **'Test {number}'**
  String testNumber(int number);

  /// No description provided for @search.
  ///
  /// In sr, this message translates to:
  /// **'Pretraži'**
  String get search;

  /// No description provided for @noSearchResults.
  ///
  /// In sr, this message translates to:
  /// **'Nema rezultata.'**
  String get noSearchResults;

  /// No description provided for @emptyMistakes.
  ///
  /// In sr, this message translates to:
  /// **'Za sada nema grešaka.'**
  String get emptyMistakes;

  /// No description provided for @emptyMistakesDetail.
  ///
  /// In sr, this message translates to:
  /// **'Pitanja sa netačnim odgovorima pojaviće se ovde.'**
  String get emptyMistakesDetail;

  /// No description provided for @emptyFavorites.
  ///
  /// In sr, this message translates to:
  /// **'Nema sačuvanih pitanja.'**
  String get emptyFavorites;

  /// No description provided for @emptyFavoritesDetail.
  ///
  /// In sr, this message translates to:
  /// **'Dodirni zvezdicu na pitanju da ga sačuvaš.'**
  String get emptyFavoritesDetail;

  /// No description provided for @allPracticed.
  ///
  /// In sr, this message translates to:
  /// **'Sva pitanja su rešena.'**
  String get allPracticed;

  /// No description provided for @review.
  ///
  /// In sr, this message translates to:
  /// **'Pregled odgovora'**
  String get review;

  /// No description provided for @practiceResult.
  ///
  /// In sr, this message translates to:
  /// **'Rezultat vežbe'**
  String get practiceResult;

  /// No description provided for @examResult.
  ///
  /// In sr, this message translates to:
  /// **'Rezultat ispita'**
  String get examResult;

  /// No description provided for @examPassed.
  ///
  /// In sr, this message translates to:
  /// **'Ispit položen'**
  String get examPassed;

  /// No description provided for @examFailed.
  ///
  /// In sr, this message translates to:
  /// **'Ispit nije položen'**
  String get examFailed;

  /// No description provided for @noExamHistory.
  ///
  /// In sr, this message translates to:
  /// **'Još nema završenih ispita.'**
  String get noExamHistory;

  /// No description provided for @examHistory.
  ///
  /// In sr, this message translates to:
  /// **'Istorija ispita'**
  String get examHistory;

  /// No description provided for @passedExams.
  ///
  /// In sr, this message translates to:
  /// **'Položeni ispiti'**
  String get passedExams;

  /// No description provided for @score.
  ///
  /// In sr, this message translates to:
  /// **'Poeni'**
  String get score;

  /// No description provided for @scoreValue.
  ///
  /// In sr, this message translates to:
  /// **'{earned} / {total}'**
  String scoreValue(int earned, int total);

  /// No description provided for @answerNotProvided.
  ///
  /// In sr, this message translates to:
  /// **'Bez odgovora'**
  String get answerNotProvided;

  /// No description provided for @unanswered.
  ///
  /// In sr, this message translates to:
  /// **'Bez odgovora'**
  String get unanswered;

  /// No description provided for @correctAnswer.
  ///
  /// In sr, this message translates to:
  /// **'Tačan odgovor'**
  String get correctAnswer;

  /// No description provided for @yourAnswer.
  ///
  /// In sr, this message translates to:
  /// **'Tvoj odgovor'**
  String get yourAnswer;

  /// No description provided for @explanation.
  ///
  /// In sr, this message translates to:
  /// **'Objašnjenje'**
  String get explanation;

  /// No description provided for @points.
  ///
  /// In sr, this message translates to:
  /// **'{count, plural, one{{count} poen} few{{count} poena} other{{count} poena}}'**
  String points(int count);

  /// No description provided for @chooseSeveral.
  ///
  /// In sr, this message translates to:
  /// **'Označi sve tačne odgovore.'**
  String get chooseSeveral;

  /// No description provided for @inputNumber.
  ///
  /// In sr, this message translates to:
  /// **'Upiši broj'**
  String get inputNumber;

  /// No description provided for @confirm.
  ///
  /// In sr, this message translates to:
  /// **'Potvrdi odgovor'**
  String get confirm;

  /// No description provided for @previous.
  ///
  /// In sr, this message translates to:
  /// **'Prethodno'**
  String get previous;

  /// No description provided for @next.
  ///
  /// In sr, this message translates to:
  /// **'Dalje'**
  String get next;

  /// No description provided for @skip.
  ///
  /// In sr, this message translates to:
  /// **'Preskoči'**
  String get skip;

  /// No description provided for @finish.
  ///
  /// In sr, this message translates to:
  /// **'Završi'**
  String get finish;

  /// No description provided for @finishExam.
  ///
  /// In sr, this message translates to:
  /// **'Završi ispit'**
  String get finishExam;

  /// No description provided for @finishExamQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Završiti ispit?'**
  String get finishExamQuestion;

  /// No description provided for @finishExamIncomplete.
  ///
  /// In sr, this message translates to:
  /// **'{count, plural, one{Preostalo je {count} pitanje bez odgovora.} few{Preostala su {count} pitanja bez odgovora.} other{Preostalo je {count} pitanja bez odgovora.}}'**
  String finishExamIncomplete(int count);

  /// No description provided for @timeExpired.
  ///
  /// In sr, this message translates to:
  /// **'Vreme je isteklo.'**
  String get timeExpired;

  /// No description provided for @imageZoom.
  ///
  /// In sr, this message translates to:
  /// **'Uvećaj sliku'**
  String get imageZoom;

  /// No description provided for @imageUnavailable.
  ///
  /// In sr, this message translates to:
  /// **'Slika nije dostupna.'**
  String get imageUnavailable;

  /// No description provided for @close.
  ///
  /// In sr, this message translates to:
  /// **'Zatvori'**
  String get close;

  /// No description provided for @saveQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Sačuvaj pitanje'**
  String get saveQuestion;

  /// No description provided for @removeFavorite.
  ///
  /// In sr, this message translates to:
  /// **'Ukloni iz omiljenog'**
  String get removeFavorite;

  /// No description provided for @readQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Pročitaj pitanje'**
  String get readQuestion;

  /// No description provided for @voiceUnavailable.
  ///
  /// In sr, this message translates to:
  /// **'Srpski glas nije dostupan na ovom uređaju.'**
  String get voiceUnavailable;

  /// No description provided for @loading.
  ///
  /// In sr, this message translates to:
  /// **'Učitavanje'**
  String get loading;

  /// No description provided for @loadError.
  ///
  /// In sr, this message translates to:
  /// **'Podaci nisu učitani.'**
  String get loadError;

  /// No description provided for @retry.
  ///
  /// In sr, this message translates to:
  /// **'Pokušaj ponovo'**
  String get retry;

  /// No description provided for @sessionUnavailable.
  ///
  /// In sr, this message translates to:
  /// **'Ovu sesiju više nije moguće nastaviti.'**
  String get sessionUnavailable;

  /// No description provided for @signs.
  ///
  /// In sr, this message translates to:
  /// **'Saobraćajni znakovi'**
  String get signs;

  /// No description provided for @signsDetail.
  ///
  /// In sr, this message translates to:
  /// **'Znakovi prema grupama'**
  String get signsDetail;

  /// No description provided for @markings.
  ///
  /// In sr, this message translates to:
  /// **'Oznake na putu'**
  String get markings;

  /// No description provided for @markingsDetail.
  ///
  /// In sr, this message translates to:
  /// **'Linije, strelice i prelazi'**
  String get markingsDetail;

  /// No description provided for @law.
  ///
  /// In sr, this message translates to:
  /// **'Propisi'**
  String get law;

  /// No description provided for @lawDetail.
  ///
  /// In sr, this message translates to:
  /// **'Zakon o bezbednosti saobraćaja'**
  String get lawDetail;

  /// No description provided for @sources.
  ///
  /// In sr, this message translates to:
  /// **'Izvori'**
  String get sources;

  /// No description provided for @sourceQuestions.
  ///
  /// In sr, this message translates to:
  /// **'Ispitna pitanja Ministarstva unutrašnjih poslova'**
  String get sourceQuestions;

  /// No description provided for @sourceLaw.
  ///
  /// In sr, this message translates to:
  /// **'Zakon o bezbednosti saobraćaja na putevima'**
  String get sourceLaw;

  /// No description provided for @sourceExamRules.
  ///
  /// In sr, this message translates to:
  /// **'Pravilnik o polaganju vozačkog ispita'**
  String get sourceExamRules;

  /// No description provided for @sourceSignRules.
  ///
  /// In sr, this message translates to:
  /// **'Pravilnik o saobraćajnoj signalizaciji'**
  String get sourceSignRules;

  /// No description provided for @sourcePrivacy.
  ///
  /// In sr, this message translates to:
  /// **'Politika privatnosti'**
  String get sourcePrivacy;

  /// No description provided for @sourceTerms.
  ///
  /// In sr, this message translates to:
  /// **'Uslovi korišćenja Google Play-a'**
  String get sourceTerms;

  /// No description provided for @sourceError.
  ///
  /// In sr, this message translates to:
  /// **'Veza nije otvorena.'**
  String get sourceError;

  /// No description provided for @independentApp.
  ///
  /// In sr, this message translates to:
  /// **'Nezavisna aplikacija za pripremu vozačkog ispita, bez veze sa MUP-om Republike Srbije.'**
  String get independentApp;

  /// No description provided for @settings.
  ///
  /// In sr, this message translates to:
  /// **'Podešavanja'**
  String get settings;

  /// No description provided for @appearance.
  ///
  /// In sr, this message translates to:
  /// **'Izgled'**
  String get appearance;

  /// No description provided for @systemTheme.
  ///
  /// In sr, this message translates to:
  /// **'Kao na uređaju'**
  String get systemTheme;

  /// No description provided for @lightTheme.
  ///
  /// In sr, this message translates to:
  /// **'Svetla tema'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In sr, this message translates to:
  /// **'Tamna tema'**
  String get darkTheme;

  /// No description provided for @practice.
  ///
  /// In sr, this message translates to:
  /// **'Vežbanje'**
  String get practice;

  /// No description provided for @confirmInPractice.
  ///
  /// In sr, this message translates to:
  /// **'Potvrđivanje odgovora'**
  String get confirmInPractice;

  /// No description provided for @confirmInPracticeDetail.
  ///
  /// In sr, this message translates to:
  /// **'Potvrdi izbor pre prikaza rezultata vežbe.'**
  String get confirmInPracticeDetail;

  /// No description provided for @readAloud.
  ///
  /// In sr, this message translates to:
  /// **'Čitanje pitanja'**
  String get readAloud;

  /// No description provided for @readAloudDetail.
  ///
  /// In sr, this message translates to:
  /// **'Koristi srpski glas sa uređaja.'**
  String get readAloudDetail;

  /// No description provided for @haptics.
  ///
  /// In sr, this message translates to:
  /// **'Vibracije'**
  String get haptics;

  /// No description provided for @sound.
  ///
  /// In sr, this message translates to:
  /// **'Zvuk pri odgovoru'**
  String get sound;

  /// No description provided for @reminders.
  ///
  /// In sr, this message translates to:
  /// **'Podsetnik za učenje'**
  String get reminders;

  /// No description provided for @remindersDetail.
  ///
  /// In sr, this message translates to:
  /// **'Svaki dan u 20:00.'**
  String get remindersDetail;

  /// No description provided for @reminderUnavailable.
  ///
  /// In sr, this message translates to:
  /// **'Dozvola za obaveštenja nije odobrena.'**
  String get reminderUnavailable;

  /// No description provided for @reset.
  ///
  /// In sr, this message translates to:
  /// **'Obriši napredak'**
  String get reset;

  /// No description provided for @resetTitle.
  ///
  /// In sr, this message translates to:
  /// **'Obrisati napredak?'**
  String get resetTitle;

  /// No description provided for @resetDetail.
  ///
  /// In sr, this message translates to:
  /// **'Biće obrisani odgovori, omiljena pitanja, ispiti, niz dana, rezultati igara i napredak u toku pitanja. Ako si prijavljen, napredak se briše i na ostalim uređajima povezanim sa nalogom.'**
  String get resetDetail;

  /// No description provided for @delete.
  ///
  /// In sr, this message translates to:
  /// **'Obriši'**
  String get delete;

  /// No description provided for @statistics.
  ///
  /// In sr, this message translates to:
  /// **'Statistika'**
  String get statistics;

  /// No description provided for @thisWeek.
  ///
  /// In sr, this message translates to:
  /// **'Poslednjih 7 dana'**
  String get thisWeek;

  /// No description provided for @back.
  ///
  /// In sr, this message translates to:
  /// **'Nazad'**
  String get back;

  /// No description provided for @saveError.
  ///
  /// In sr, this message translates to:
  /// **'Napredak nije sačuvan. Pokušaj ponovo.'**
  String get saveError;

  /// No description provided for @previousQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Prethodno pitanje'**
  String get previousQuestion;

  /// No description provided for @nextQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Sledeće pitanje'**
  String get nextQuestion;

  /// No description provided for @games.
  ///
  /// In sr, this message translates to:
  /// **'Igre'**
  String get games;

  /// No description provided for @gameCards.
  ///
  /// In sr, this message translates to:
  /// **'Karte sa znakovima'**
  String get gameCards;

  /// No description provided for @gameRoadSigns.
  ///
  /// In sr, this message translates to:
  /// **'Kviz: znakovi'**
  String get gameRoadSigns;

  /// No description provided for @gameAllGroups.
  ///
  /// In sr, this message translates to:
  /// **'Sve grupe znakova'**
  String get gameAllGroups;

  /// No description provided for @gameBest.
  ///
  /// In sr, this message translates to:
  /// **'Rekord'**
  String get gameBest;

  /// No description provided for @gameLives.
  ///
  /// In sr, this message translates to:
  /// **'Životi'**
  String get gameLives;

  /// No description provided for @gameTime.
  ///
  /// In sr, this message translates to:
  /// **'Vreme'**
  String get gameTime;

  /// No description provided for @gameCombo.
  ///
  /// In sr, this message translates to:
  /// **'Niz tačnih odgovora'**
  String get gameCombo;

  /// No description provided for @gameSwipeHint.
  ///
  /// In sr, this message translates to:
  /// **'Prevuci levo za „Ne“, desno za „Da“.'**
  String get gameSwipeHint;

  /// No description provided for @gameYes.
  ///
  /// In sr, this message translates to:
  /// **'Da'**
  String get gameYes;

  /// No description provided for @gameNo.
  ///
  /// In sr, this message translates to:
  /// **'Ne'**
  String get gameNo;

  /// No description provided for @gameCardPrompt.
  ///
  /// In sr, this message translates to:
  /// **'Da li je ovo znak „{title}“?'**
  String gameCardPrompt(String title);

  /// No description provided for @gameQuizPrompt.
  ///
  /// In sr, this message translates to:
  /// **'Pronađi znak „{title}“.'**
  String gameQuizPrompt(String title);

  /// No description provided for @gameOption.
  ///
  /// In sr, this message translates to:
  /// **'Znak {index}'**
  String gameOption(int index);

  /// No description provided for @gameQuestionQuiz.
  ///
  /// In sr, this message translates to:
  /// **'Brzi kviz'**
  String get gameQuestionQuiz;

  /// No description provided for @gamePause.
  ///
  /// In sr, this message translates to:
  /// **'Pauziraj'**
  String get gamePause;

  /// No description provided for @gamePaused.
  ///
  /// In sr, this message translates to:
  /// **'Igra je pauzirana'**
  String get gamePaused;

  /// No description provided for @gameResult.
  ///
  /// In sr, this message translates to:
  /// **'Rezultat igre'**
  String get gameResult;

  /// No description provided for @gameReplay.
  ///
  /// In sr, this message translates to:
  /// **'Igraj ponovo'**
  String get gameReplay;

  /// No description provided for @gameOutOfLives.
  ///
  /// In sr, this message translates to:
  /// **'Nema više života.'**
  String get gameOutOfLives;

  /// No description provided for @gameNewBest.
  ///
  /// In sr, this message translates to:
  /// **'Novi rekord'**
  String get gameNewBest;

  /// No description provided for @gameNoSigns.
  ///
  /// In sr, this message translates to:
  /// **'Nema dovoljno znakova u ovoj grupi za igru.'**
  String get gameNoSigns;

  /// No description provided for @gameReviewMistakes.
  ///
  /// In sr, this message translates to:
  /// **'Pregledaj greške'**
  String get gameReviewMistakes;

  /// No description provided for @feedTab.
  ///
  /// In sr, this message translates to:
  /// **'Pitanja'**
  String get feedTab;

  /// No description provided for @feedEmpty.
  ///
  /// In sr, this message translates to:
  /// **'Nema pitanja za prikaz.'**
  String get feedEmpty;

  /// No description provided for @feedSwipeHint.
  ///
  /// In sr, this message translates to:
  /// **'Prevuci nagore'**
  String get feedSwipeHint;

  /// No description provided for @feedShuffle.
  ///
  /// In sr, this message translates to:
  /// **'Promeni redosled'**
  String get feedShuffle;

  /// No description provided for @feedSecondsLeft.
  ///
  /// In sr, this message translates to:
  /// **'{count} s'**
  String feedSecondsLeft(int count);

  /// No description provided for @feedPause.
  ///
  /// In sr, this message translates to:
  /// **'Pauziraj tajmer'**
  String get feedPause;

  /// No description provided for @feedResume.
  ///
  /// In sr, this message translates to:
  /// **'Nastavi tajmer'**
  String get feedResume;

  /// No description provided for @feedStopReading.
  ///
  /// In sr, this message translates to:
  /// **'Zaustavi čitanje'**
  String get feedStopReading;

  /// No description provided for @profile.
  ///
  /// In sr, this message translates to:
  /// **'Profil'**
  String get profile;

  /// No description provided for @achievements.
  ///
  /// In sr, this message translates to:
  /// **'Dostignuća'**
  String get achievements;

  /// No description provided for @categoryB.
  ///
  /// In sr, this message translates to:
  /// **'B'**
  String get categoryB;

  /// No description provided for @rateApp.
  ///
  /// In sr, this message translates to:
  /// **'Oceni aplikaciju'**
  String get rateApp;

  /// No description provided for @dismissSession.
  ///
  /// In sr, this message translates to:
  /// **'Ukloni sesiju'**
  String get dismissSession;

  /// No description provided for @continueSubtitle.
  ///
  /// In sr, this message translates to:
  /// **'{title} · {position}/{total}'**
  String continueSubtitle(String title, int position, int total);

  /// No description provided for @progressRemaining.
  ///
  /// In sr, this message translates to:
  /// **'{count, plural, one{Preostalo je {count} pitanje za vežbanje} few{Preostala su {count} pitanja za vežbanje} other{Preostalo je {count} pitanja za vežbanje}}'**
  String progressRemaining(int count);

  /// No description provided for @streakStartHint.
  ///
  /// In sr, this message translates to:
  /// **'Odgovori na pitanje i započni niz.'**
  String get streakStartHint;

  /// No description provided for @streakToday.
  ///
  /// In sr, this message translates to:
  /// **'Danas si već vežbao.'**
  String get streakToday;

  /// No description provided for @streakTodayPending.
  ///
  /// In sr, this message translates to:
  /// **'Vežbaj danas da nastaviš niz.'**
  String get streakTodayPending;

  /// No description provided for @streakDaysWord.
  ///
  /// In sr, this message translates to:
  /// **'{count, plural, one{dan} other{dana}}'**
  String streakDaysWord(int count);

  /// No description provided for @awardCoverage.
  ///
  /// In sr, this message translates to:
  /// **'Poznavalac pitanja'**
  String get awardCoverage;

  /// No description provided for @awardCoverageMetric.
  ///
  /// In sr, this message translates to:
  /// **'Različita obrađena pitanja'**
  String get awardCoverageMetric;

  /// No description provided for @awardStreak.
  ///
  /// In sr, this message translates to:
  /// **'Bez pauze'**
  String get awardStreak;

  /// No description provided for @awardStreakMetric.
  ///
  /// In sr, this message translates to:
  /// **'Najduži niz dana vežbanja'**
  String get awardStreakMetric;

  /// No description provided for @awardAttempts.
  ///
  /// In sr, this message translates to:
  /// **'Uporni vozač'**
  String get awardAttempts;

  /// No description provided for @awardAttemptsMetric.
  ///
  /// In sr, this message translates to:
  /// **'Ukupan broj odgovora u vežbama i na ispitima'**
  String get awardAttemptsMetric;

  /// No description provided for @awardExams.
  ///
  /// In sr, this message translates to:
  /// **'Spreman za ispit'**
  String get awardExams;

  /// No description provided for @awardExamsMetric.
  ///
  /// In sr, this message translates to:
  /// **'Položeni probni ispiti'**
  String get awardExamsMetric;

  /// No description provided for @awardLevel.
  ///
  /// In sr, this message translates to:
  /// **'Nivo {level} od {total}'**
  String awardLevel(int level, int total);

  /// No description provided for @awardTarget.
  ///
  /// In sr, this message translates to:
  /// **'Cilj {target}'**
  String awardTarget(int target);

  /// No description provided for @feedTicketQuestion.
  ///
  /// In sr, this message translates to:
  /// **'Test {ticket} · Pitanje {question}'**
  String feedTicketQuestion(int ticket, int question);

  /// No description provided for @premiumTitle.
  ///
  /// In sr, this message translates to:
  /// **'Premium'**
  String get premiumTitle;

  /// No description provided for @premiumPlans.
  ///
  /// In sr, this message translates to:
  /// **'Izaberi pretplatu'**
  String get premiumPlans;

  /// No description provided for @premiumActive.
  ///
  /// In sr, this message translates to:
  /// **'Premium je aktivan'**
  String get premiumActive;

  /// No description provided for @premiumUntil.
  ///
  /// In sr, this message translates to:
  /// **'Pristup važi do {date}.'**
  String premiumUntil(String date);

  /// No description provided for @premiumFeedBenefit.
  ///
  /// In sr, this message translates to:
  /// **'Neograničeno listanje pitanja'**
  String get premiumFeedBenefit;

  /// No description provided for @premiumVoiceBenefit.
  ///
  /// In sr, this message translates to:
  /// **'Slušaj pitanja i odgovore u odeljku Pitanja'**
  String get premiumVoiceBenefit;

  /// No description provided for @premiumWeek.
  ///
  /// In sr, this message translates to:
  /// **'Nedelju dana'**
  String get premiumWeek;

  /// No description provided for @premiumQuarter.
  ///
  /// In sr, this message translates to:
  /// **'Tri meseca'**
  String get premiumQuarter;

  /// No description provided for @premiumBest.
  ///
  /// In sr, this message translates to:
  /// **'Najpovoljnije'**
  String get premiumBest;

  /// No description provided for @premiumWeeklyPeriod.
  ///
  /// In sr, this message translates to:
  /// **'svake nedelje'**
  String get premiumWeeklyPeriod;

  /// No description provided for @premiumQuarterlyPeriod.
  ///
  /// In sr, this message translates to:
  /// **'svaka tri meseca'**
  String get premiumQuarterlyPeriod;

  /// No description provided for @premiumTrial.
  ///
  /// In sr, this message translates to:
  /// **'3 dana besplatno'**
  String get premiumTrial;

  /// No description provided for @premiumStartTrial.
  ///
  /// In sr, this message translates to:
  /// **'Započni besplatni probni period'**
  String get premiumStartTrial;

  /// No description provided for @premiumBuy.
  ///
  /// In sr, this message translates to:
  /// **'Pretplati se'**
  String get premiumBuy;

  /// No description provided for @premiumRenew.
  ///
  /// In sr, this message translates to:
  /// **'Google Play naplaćuje {price} {period} dok ne otkažeš pretplatu.'**
  String premiumRenew(String price, String period);

  /// No description provided for @premiumTrialRenew.
  ///
  /// In sr, this message translates to:
  /// **'Prva 3 dana su besplatna. Zatim Google Play naplaćuje {price} {period} dok ne otkažeš pretplatu.'**
  String premiumTrialRenew(String price, String period);

  /// No description provided for @premiumRestore.
  ///
  /// In sr, this message translates to:
  /// **'Vrati kupovine'**
  String get premiumRestore;

  /// No description provided for @premiumManage.
  ///
  /// In sr, this message translates to:
  /// **'Upravljaj pretplatom u Google Play-u'**
  String get premiumManage;

  /// No description provided for @premiumStoreUnavailable.
  ///
  /// In sr, this message translates to:
  /// **'Cene trenutno nisu dostupne. Proveri vezu sa Google Play-om i pokušaj ponovo.'**
  String get premiumStoreUnavailable;

  /// No description provided for @premiumPending.
  ///
  /// In sr, this message translates to:
  /// **'Čeka se potvrda kupovine u Google Play-u.'**
  String get premiumPending;

  /// No description provided for @premiumEmpty.
  ///
  /// In sr, this message translates to:
  /// **'Na ovom Google Play nalogu nema aktivne pretplate.'**
  String get premiumEmpty;

  /// No description provided for @premiumError.
  ///
  /// In sr, this message translates to:
  /// **'Kupovina nije potvrđena. Pokušaj ponovo ili vrati kupovine.'**
  String get premiumError;

  /// No description provided for @premiumCancel.
  ///
  /// In sr, this message translates to:
  /// **'Kupovina je otkazana.'**
  String get premiumCancel;

  /// No description provided for @premiumFeedLimit.
  ///
  /// In sr, this message translates to:
  /// **'Iskoristio si današnjih 5 besplatnih kartica.'**
  String get premiumFeedLimit;

  /// No description provided for @premiumFeedTomorrow.
  ///
  /// In sr, this message translates to:
  /// **'Nove kartice stižu sutra. Uz Premium možeš da nastaviš odmah.'**
  String get premiumFeedTomorrow;

  /// No description provided for @premiumOffer.
  ///
  /// In sr, this message translates to:
  /// **'Pogledaj Premium'**
  String get premiumOffer;

  /// No description provided for @premiumLinkError.
  ///
  /// In sr, this message translates to:
  /// **'Link trenutno nije dostupan.'**
  String get premiumLinkError;

  /// No description provided for @premiumVoiceControl.
  ///
  /// In sr, this message translates to:
  /// **'Čitanje naglas uz Premium'**
  String get premiumVoiceControl;

  /// No description provided for @premiumData.
  ///
  /// In sr, this message translates to:
  /// **'Za proveru pretplate aplikacija šalje našem serveru oznaku proizvoda i token kupovine. Plaćanje obrađuje Google Play.'**
  String get premiumData;

  /// No description provided for @authContinueGoogle.
  ///
  /// In sr, this message translates to:
  /// **'Nastavi preko Google-a'**
  String get authContinueGoogle;

  /// No description provided for @authRegisterHint.
  ///
  /// In sr, this message translates to:
  /// **'Prijavi se da sačuvaš napredak i nastaviš učenje na drugom telefonu. Postojeći napredak sa ovog uređaja biće dodat tvom nalogu.'**
  String get authRegisterHint;

  /// No description provided for @authAccount.
  ///
  /// In sr, this message translates to:
  /// **'Moj nalog'**
  String get authAccount;

  /// No description provided for @authManage.
  ///
  /// In sr, this message translates to:
  /// **'Podešavanja naloga'**
  String get authManage;

  /// No description provided for @authSignOut.
  ///
  /// In sr, this message translates to:
  /// **'Odjavi se'**
  String get authSignOut;

  /// No description provided for @authDelete.
  ///
  /// In sr, this message translates to:
  /// **'Obriši nalog'**
  String get authDelete;

  /// No description provided for @authDeleteConfirm.
  ///
  /// In sr, this message translates to:
  /// **'Obrisati nalog za Auto testovi Srbija?'**
  String get authDeleteConfirm;

  /// No description provided for @authDeleteDetail.
  ///
  /// In sr, this message translates to:
  /// **'Nalog i njegov sačuvani napredak biće trajno obrisani. Pretplatom možeš zasebno upravljati u Google Play-u.'**
  String get authDeleteDetail;

  /// No description provided for @authLocalProgress.
  ///
  /// In sr, this message translates to:
  /// **'Napredak u učenju vezan je za ovaj Google nalog.'**
  String get authLocalProgress;

  /// No description provided for @syncWorking.
  ///
  /// In sr, this message translates to:
  /// **'Sinhronizacija napretka…'**
  String get syncWorking;

  /// No description provided for @syncPending.
  ///
  /// In sr, this message translates to:
  /// **'Promene čekaju sinhronizaciju'**
  String get syncPending;

  /// No description provided for @syncComplete.
  ///
  /// In sr, this message translates to:
  /// **'Napredak je sinhronizovan'**
  String get syncComplete;

  /// No description provided for @syncRetry.
  ///
  /// In sr, this message translates to:
  /// **'Sinhronizuj sada'**
  String get syncRetry;

  /// No description provided for @authFailed.
  ///
  /// In sr, this message translates to:
  /// **'Prijavljivanje nije uspelo. Proveri vezu i pokušaj ponovo.'**
  String get authFailed;

  /// No description provided for @authUnavailable.
  ///
  /// In sr, this message translates to:
  /// **'Google prijava trenutno nije dostupna. Možeš da nastaviš sa učenjem bez naloga.'**
  String get authUnavailable;

  /// No description provided for @authActionFailed.
  ///
  /// In sr, this message translates to:
  /// **'Promena nije potvrđena. Proveri vezu i pokušaj ponovo.'**
  String get authActionFailed;

  /// No description provided for @authDeleted.
  ///
  /// In sr, this message translates to:
  /// **'Nalog je obrisan.'**
  String get authDeleted;
}

class _SerbiaStringsDelegate extends LocalizationsDelegate<SerbiaStrings> {
  const _SerbiaStringsDelegate();

  @override
  Future<SerbiaStrings> load(Locale locale) {
    return SynchronousFuture<SerbiaStrings>(lookupSerbiaStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['sr'].contains(locale.languageCode);

  @override
  bool shouldReload(_SerbiaStringsDelegate old) => false;
}

SerbiaStrings lookupSerbiaStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'sr':
      return SerbiaStringsSr();
  }

  throw FlutterError(
    'SerbiaStrings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
