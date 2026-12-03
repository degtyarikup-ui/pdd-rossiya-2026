// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'serbia_strings.dart';

// ignore_for_file: type=lint

/// The translations for Serbian (`sr`).
class SerbiaStringsSr extends SerbiaStrings {
  SerbiaStringsSr([String locale = 'sr']) : super(locale);

  @override
  String get appTitle => 'Auto testovi Srbija';

  @override
  String get study => 'Učenje';

  @override
  String get reference => 'Priručnik';

  @override
  String get progress => 'Napredak';

  @override
  String get category => 'Srbija';

  @override
  String get practiceExam => 'Probni ispit';

  @override
  String get examIntro => 'Proveri znanje na testu sa vremenskim ograničenjem.';

  @override
  String minutes(int count) {
    return '$count min';
  }

  @override
  String questionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pitanja',
      few: '$count pitanja',
      one: '$count pitanje',
    );
    return '$_temp0';
  }

  @override
  String get topics => 'Oblasti';

  @override
  String get tests => 'Testovi';

  @override
  String get mistakes => 'Greške';

  @override
  String get favorites => 'Omiljeno';

  @override
  String get marathon => 'Maraton';

  @override
  String get marathonDetail => 'Vežbaj pitanja koja još nisi tačno rešio.';

  @override
  String get resume => 'Nastavi';

  @override
  String get resumeSession => 'Nastavi učenje';

  @override
  String questionOfTotal(int index, int total) {
    return 'Pitanje $index od $total';
  }

  @override
  String get solved => 'Rešeno';

  @override
  String get correct => 'Tačno';

  @override
  String get incorrect => 'Netačno';

  @override
  String get wrong => 'Netačno';

  @override
  String get remaining => 'Preostalo';

  @override
  String get answered => 'Odgovoreno';

  @override
  String get streak => 'Niz dana';

  @override
  String get longestStreak => 'Najduži niz';

  @override
  String days(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dana',
      few: '$count dana',
      one: '$count dan',
    );
    return '$_temp0';
  }

  @override
  String questionsDone(int done, int total) {
    return '$done / $total';
  }

  @override
  String get realExamFormat => '45 minuta • najmanje 85% poena za prolaz';

  @override
  String get startExam => 'Započni ispit';

  @override
  String get startPractice => 'Započni vežbu';

  @override
  String get startNew => 'Započni novo';

  @override
  String get replaceSessionTitle => 'Započeti novu sesiju?';

  @override
  String get replaceSessionBody =>
      'Nezavršena sesija će biti zamenjena. Sačuvani napredak ostaje.';

  @override
  String get cancel => 'Otkaži';

  @override
  String testNumber(int number) {
    return 'Test $number';
  }

  @override
  String get search => 'Pretraži';

  @override
  String get noSearchResults => 'Nema rezultata.';

  @override
  String get emptyMistakes => 'Za sada nema grešaka.';

  @override
  String get emptyMistakesDetail =>
      'Pitanja sa netačnim odgovorima pojaviće se ovde.';

  @override
  String get emptyFavorites => 'Nema sačuvanih pitanja.';

  @override
  String get emptyFavoritesDetail =>
      'Dodirni zvezdicu na pitanju da ga sačuvaš.';

  @override
  String get allPracticed => 'Sva pitanja su rešena.';

  @override
  String get review => 'Pregled odgovora';

  @override
  String get practiceResult => 'Rezultat vežbe';

  @override
  String get examResult => 'Rezultat ispita';

  @override
  String get examPassed => 'Ispit položen';

  @override
  String get examFailed => 'Ispit nije položen';

  @override
  String get noExamHistory => 'Još nema završenih ispita.';

  @override
  String get examHistory => 'Istorija ispita';

  @override
  String get passedExams => 'Položeni ispiti';

  @override
  String get score => 'Poeni';

  @override
  String scoreValue(int earned, int total) {
    return '$earned / $total';
  }

  @override
  String get answerNotProvided => 'Bez odgovora';

  @override
  String get unanswered => 'Bez odgovora';

  @override
  String get correctAnswer => 'Tačan odgovor';

  @override
  String get yourAnswer => 'Tvoj odgovor';

  @override
  String get explanation => 'Objašnjenje';

  @override
  String points(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count poena',
      few: '$count poena',
      one: '$count poen',
    );
    return '$_temp0';
  }

  @override
  String get chooseSeveral => 'Označi sve tačne odgovore.';

  @override
  String get inputNumber => 'Upiši broj';

  @override
  String get confirm => 'Potvrdi odgovor';

  @override
  String get previous => 'Prethodno';

  @override
  String get next => 'Dalje';

  @override
  String get skip => 'Preskoči';

  @override
  String get finish => 'Završi';

  @override
  String get finishExam => 'Završi ispit';

  @override
  String get finishExamQuestion => 'Završiti ispit?';

  @override
  String finishExamIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Preostalo je $count pitanja bez odgovora.',
      few: 'Preostala su $count pitanja bez odgovora.',
      one: 'Preostalo je $count pitanje bez odgovora.',
    );
    return '$_temp0';
  }

  @override
  String get timeExpired => 'Vreme je isteklo.';

  @override
  String get imageZoom => 'Uvećaj sliku';

  @override
  String get imageUnavailable => 'Slika nije dostupna.';

  @override
  String get close => 'Zatvori';

  @override
  String get saveQuestion => 'Sačuvaj pitanje';

  @override
  String get removeFavorite => 'Ukloni iz omiljenog';

  @override
  String get readQuestion => 'Pročitaj pitanje';

  @override
  String get voiceUnavailable => 'Srpski glas nije dostupan na ovom uređaju.';

  @override
  String get loading => 'Učitavanje';

  @override
  String get loadError => 'Podaci nisu učitani.';

  @override
  String get retry => 'Pokušaj ponovo';

  @override
  String get sessionUnavailable => 'Ovu sesiju više nije moguće nastaviti.';

  @override
  String get signs => 'Saobraćajni znakovi';

  @override
  String get signsDetail => 'Znakovi prema grupama';

  @override
  String get markings => 'Oznake na putu';

  @override
  String get markingsDetail => 'Linije, strelice i prelazi';

  @override
  String get law => 'Propisi';

  @override
  String get lawDetail => 'Zakon o bezbednosti saobraćaja';

  @override
  String get sources => 'Izvori';

  @override
  String get sourceQuestions =>
      'Ispitna pitanja Ministarstva unutrašnjih poslova';

  @override
  String get sourceLaw => 'Zakon o bezbednosti saobraćaja na putevima';

  @override
  String get sourceExamRules => 'Pravilnik o polaganju vozačkog ispita';

  @override
  String get sourceSignRules => 'Pravilnik o saobraćajnoj signalizaciji';

  @override
  String get sourcePrivacy => 'Politika privatnosti';

  @override
  String get sourceTerms => 'Uslovi korišćenja Google Play-a';

  @override
  String get sourceError => 'Veza nije otvorena.';

  @override
  String get independentApp =>
      'Nezavisna aplikacija za pripremu vozačkog ispita, bez veze sa MUP-om Republike Srbije.';

  @override
  String get settings => 'Podešavanja';

  @override
  String get appearance => 'Izgled';

  @override
  String get systemTheme => 'Kao na uređaju';

  @override
  String get lightTheme => 'Svetla tema';

  @override
  String get darkTheme => 'Tamna tema';

  @override
  String get practice => 'Vežbanje';

  @override
  String get confirmInPractice => 'Potvrđivanje odgovora';

  @override
  String get confirmInPracticeDetail =>
      'Potvrdi izbor pre prikaza rezultata vežbe.';

  @override
  String get readAloud => 'Čitanje pitanja';

  @override
  String get readAloudDetail => 'Koristi srpski glas sa uređaja.';

  @override
  String get haptics => 'Vibracije';

  @override
  String get sound => 'Zvuk pri odgovoru';

  @override
  String get reminders => 'Podsetnik za učenje';

  @override
  String get remindersDetail => 'Svaki dan u 20:00.';

  @override
  String get reminderUnavailable => 'Dozvola za obaveštenja nije odobrena.';

  @override
  String get reset => 'Obriši napredak';

  @override
  String get resetTitle => 'Obrisati napredak?';

  @override
  String get resetDetail =>
      'Biće obrisani odgovori, omiljena pitanja, ispiti, niz dana, rezultati igara i napredak u toku pitanja. Ako si prijavljen, napredak se briše i na ostalim uređajima povezanim sa nalogom.';

  @override
  String get delete => 'Obriši';

  @override
  String get statistics => 'Statistika';

  @override
  String get thisWeek => 'Poslednjih 7 dana';

  @override
  String get back => 'Nazad';

  @override
  String get saveError => 'Napredak nije sačuvan. Pokušaj ponovo.';

  @override
  String get previousQuestion => 'Prethodno pitanje';

  @override
  String get nextQuestion => 'Sledeće pitanje';

  @override
  String get games => 'Igre';

  @override
  String get gameCards => 'Karte sa znakovima';

  @override
  String get gameRoadSigns => 'Kviz: znakovi';

  @override
  String get gameAllGroups => 'Sve grupe znakova';

  @override
  String get gameBest => 'Rekord';

  @override
  String get gameLives => 'Životi';

  @override
  String get gameTime => 'Vreme';

  @override
  String get gameCombo => 'Niz tačnih odgovora';

  @override
  String get gameSwipeHint => 'Prevuci levo za „Ne“, desno za „Da“.';

  @override
  String get gameYes => 'Da';

  @override
  String get gameNo => 'Ne';

  @override
  String gameCardPrompt(String title) {
    return 'Da li je ovo znak „$title“?';
  }

  @override
  String gameQuizPrompt(String title) {
    return 'Pronađi znak „$title“.';
  }

  @override
  String gameOption(int index) {
    return 'Znak $index';
  }

  @override
  String get gameQuestionQuiz => 'Brzi kviz';

  @override
  String get gamePause => 'Pauziraj';

  @override
  String get gamePaused => 'Igra je pauzirana';

  @override
  String get gameResult => 'Rezultat igre';

  @override
  String get gameReplay => 'Igraj ponovo';

  @override
  String get gameOutOfLives => 'Nema više života.';

  @override
  String get gameNewBest => 'Novi rekord';

  @override
  String get gameNoSigns => 'Nema dovoljno znakova u ovoj grupi za igru.';

  @override
  String get gameReviewMistakes => 'Pregledaj greške';

  @override
  String get feedTab => 'Pitanja';

  @override
  String get feedEmpty => 'Nema pitanja za prikaz.';

  @override
  String get feedSwipeHint => 'Prevuci nagore';

  @override
  String get feedShuffle => 'Promeni redosled';

  @override
  String feedSecondsLeft(int count) {
    return '$count s';
  }

  @override
  String get feedPause => 'Pauziraj tajmer';

  @override
  String get feedResume => 'Nastavi tajmer';

  @override
  String get feedStopReading => 'Zaustavi čitanje';

  @override
  String get profile => 'Profil';

  @override
  String get achievements => 'Dostignuća';

  @override
  String get categoryB => 'B';

  @override
  String get rateApp => 'Oceni aplikaciju';

  @override
  String get dismissSession => 'Ukloni sesiju';

  @override
  String continueSubtitle(String title, int position, int total) {
    return '$title · $position/$total';
  }

  @override
  String progressRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Preostalo je $count pitanja za vežbanje',
      few: 'Preostala su $count pitanja za vežbanje',
      one: 'Preostalo je $count pitanje za vežbanje',
    );
    return '$_temp0';
  }

  @override
  String get streakStartHint => 'Odgovori na pitanje i započni niz.';

  @override
  String get streakToday => 'Danas si već vežbao.';

  @override
  String get streakTodayPending => 'Vežbaj danas da nastaviš niz.';

  @override
  String streakDaysWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'dana',
      one: 'dan',
    );
    return '$_temp0';
  }

  @override
  String get awardCoverage => 'Poznavalac pitanja';

  @override
  String get awardCoverageMetric => 'Različita obrađena pitanja';

  @override
  String get awardStreak => 'Bez pauze';

  @override
  String get awardStreakMetric => 'Najduži niz dana vežbanja';

  @override
  String get awardAttempts => 'Uporni vozač';

  @override
  String get awardAttemptsMetric =>
      'Ukupan broj odgovora u vežbama i na ispitima';

  @override
  String get awardExams => 'Spreman za ispit';

  @override
  String get awardExamsMetric => 'Položeni probni ispiti';

  @override
  String awardLevel(int level, int total) {
    return 'Nivo $level od $total';
  }

  @override
  String awardTarget(int target) {
    return 'Cilj $target';
  }

  @override
  String feedTicketQuestion(int ticket, int question) {
    return 'Test $ticket · Pitanje $question';
  }

  @override
  String get premiumTitle => 'Premium';

  @override
  String get premiumPlans => 'Izaberi pretplatu';

  @override
  String get premiumActive => 'Premium je aktivan';

  @override
  String premiumUntil(String date) {
    return 'Pristup važi do $date.';
  }

  @override
  String get premiumFeedBenefit => 'Neograničeno listanje pitanja';

  @override
  String get premiumVoiceBenefit =>
      'Slušaj pitanja i odgovore u odeljku Pitanja';

  @override
  String get premiumWeek => 'Nedelju dana';

  @override
  String get premiumQuarter => 'Tri meseca';

  @override
  String get premiumBest => 'Najpovoljnije';

  @override
  String get premiumWeeklyPeriod => 'svake nedelje';

  @override
  String get premiumQuarterlyPeriod => 'svaka tri meseca';

  @override
  String get premiumTrial => '3 dana besplatno';

  @override
  String get premiumStartTrial => 'Započni besplatni probni period';

  @override
  String get premiumBuy => 'Pretplati se';

  @override
  String premiumRenew(String price, String period) {
    return 'Google Play naplaćuje $price $period dok ne otkažeš pretplatu.';
  }

  @override
  String premiumTrialRenew(String price, String period) {
    return 'Prva 3 dana su besplatna. Zatim Google Play naplaćuje $price $period dok ne otkažeš pretplatu.';
  }

  @override
  String get premiumRestore => 'Vrati kupovine';

  @override
  String get premiumManage => 'Upravljaj pretplatom u Google Play-u';

  @override
  String get premiumStoreUnavailable =>
      'Cene trenutno nisu dostupne. Proveri vezu sa Google Play-om i pokušaj ponovo.';

  @override
  String get premiumPending => 'Čeka se potvrda kupovine u Google Play-u.';

  @override
  String get premiumEmpty =>
      'Na ovom Google Play nalogu nema aktivne pretplate.';

  @override
  String get premiumError =>
      'Kupovina nije potvrđena. Pokušaj ponovo ili vrati kupovine.';

  @override
  String get premiumCancel => 'Kupovina je otkazana.';

  @override
  String get premiumFeedLimit =>
      'Iskoristio si današnjih 5 besplatnih kartica.';

  @override
  String get premiumFeedTomorrow =>
      'Nove kartice stižu sutra. Uz Premium možeš da nastaviš odmah.';

  @override
  String get premiumOffer => 'Pogledaj Premium';

  @override
  String get premiumLinkError => 'Link trenutno nije dostupan.';

  @override
  String get premiumVoiceControl => 'Čitanje naglas uz Premium';

  @override
  String get premiumData =>
      'Za proveru pretplate aplikacija šalje našem serveru oznaku proizvoda i token kupovine. Plaćanje obrađuje Google Play.';

  @override
  String get authContinueGoogle => 'Nastavi preko Google-a';

  @override
  String get authRegisterHint =>
      'Prijavi se da sačuvaš napredak i nastaviš učenje na drugom telefonu. Postojeći napredak sa ovog uređaja biće dodat tvom nalogu.';

  @override
  String get authAccount => 'Moj nalog';

  @override
  String get authManage => 'Podešavanja naloga';

  @override
  String get authSignOut => 'Odjavi se';

  @override
  String get authDelete => 'Obriši nalog';

  @override
  String get authDeleteConfirm => 'Obrisati nalog za Auto testovi Srbija?';

  @override
  String get authDeleteDetail =>
      'Nalog i njegov sačuvani napredak biće trajno obrisani. Pretplatom možeš zasebno upravljati u Google Play-u.';

  @override
  String get authLocalProgress =>
      'Napredak u učenju vezan je za ovaj Google nalog.';

  @override
  String get syncWorking => 'Sinhronizacija napretka…';

  @override
  String get syncPending => 'Promene čekaju sinhronizaciju';

  @override
  String get syncComplete => 'Napredak je sinhronizovan';

  @override
  String get syncRetry => 'Sinhronizuj sada';

  @override
  String get authFailed =>
      'Prijavljivanje nije uspelo. Proveri vezu i pokušaj ponovo.';

  @override
  String get authUnavailable =>
      'Google prijava trenutno nije dostupna. Možeš da nastaviš sa učenjem bez naloga.';

  @override
  String get authActionFailed =>
      'Promena nije potvrđena. Proveri vezu i pokušaj ponovo.';

  @override
  String get authDeleted => 'Nalog je obrisan.';
}
