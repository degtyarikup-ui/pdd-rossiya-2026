import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../auth.dart';
import '../billing.dart';
import '../catalog.dart';
import '../exam.dart';
import '../progress.dart';
import '../progress_sync.dart';

class SerbiaController extends ChangeNotifier {
  SerbiaController({
    required this.catalog,
    required this.store,
    required this.progress,
    DateTime Function()? now,
    SerbiaBilling? billing,
    SerbiaAuth? auth,
  }) : now = now ?? DateTime.now,
       auth = auth ?? SerbiaAuth(),
       billing = billing ?? SerbiaBilling.unavailable() {
    sync = SerbiaProgressSync(store, this.auth, refresh)
      ..addListener(_syncChanged);
    this.auth.addListener(notifyListeners);
    this.billing.addListener(notifyListeners);
  }

  late final SerbiaProgressSync sync;
  final SerbiaBilling billing;
  final SerbiaAuth auth;

  final SerbiaCatalog catalog;
  final SerbiaProgressStore store;
  final DateTime Function() now;
  SerbiaProgress progress;
  bool _disposed = false;
  bool _switching = false;
  void _syncChanged() {
    if (_switching == sync.switching) return;
    _switching = sync.switching;
    notifyListeners();
  }

  bool _quizOpen = false;
  int _refreshVersion = 0;

  ({int answered, int correct, bool passed}) ticketStudyStats(
    SerbiaTicket ticket,
  ) {
    final answers = progress.questions;
    final total = ticket.questions.length;
    final tracked = ticket.questions
        .where((q) => answers.containsKey(q.id))
        .toList();
    final correct = tracked.where((q) => answers[q.id]!.isCorrect).toList();
    if (tracked.length < total) {
      final migrated = progress.ticketProgress[ticket.number];
      if (migrated == null || migrated.totalAnswered <= tracked.length) {
        return (
          answered: tracked.length,
          correct: correct.length,
          passed: false,
        );
      }
      final oldAnswered = migrated.totalAnswered.clamp(0, total);
      final oldCorrect = migrated.correctAnswers.clamp(0, oldAnswered);
      return (
        answered: oldAnswered,
        correct: oldCorrect,
        passed:
            oldAnswered == total &&
            oldCorrect * 100 >= total * SerbiaExam.passPercent,
      );
    }
    final available = tracked.fold(0, (sum, question) => sum + question.points);
    final earned = correct.fold(0, (sum, question) => sum + question.points);
    return (
      answered: tracked.length,
      correct: correct.length,
      passed: earned * 100 >= available * SerbiaExam.passPercent,
    );
  }

  Future<void> openQuiz(Future<void> Function() open) async {
    if (_quizOpen) return;
    _quizOpen = true;
    try {
      await open();
    } finally {
      _quizOpen = false;
    }
  }

  Future<void> refresh() async {
    final version = ++_refreshVersion;
    final updated = await store.load();
    if (_disposed || _refreshVersion != version) return;
    progress = updated;
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    await store.toggleFavorite(id);
    await refresh();
  }

  Future<void> updateSettings(SerbiaSettings settings) async {
    await store.saveSettings(settings);
    await refresh();
  }

  void feedback({bool? correct}) {
    final settings = progress.settings;
    if (settings.hapticsEnabled) {
      if (correct == false) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    }
    if (correct != null && settings.soundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    sync.dispose();
    auth.removeListener(notifyListeners);
    auth.dispose();
    billing.removeListener(notifyListeners);
    billing.dispose();
    super.dispose();
  }
}
