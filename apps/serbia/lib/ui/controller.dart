import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../catalog.dart';
import '../progress.dart';

class SerbiaController extends ChangeNotifier {
  SerbiaController({
    required this.catalog,
    required this.store,
    required this.progress,
  });

  final SerbiaCatalog catalog;
  final SerbiaProgressStore store;
  SerbiaProgress progress;
  bool _disposed = false;
  bool _quizOpen = false;
  int _refreshVersion = 0;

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
    super.dispose();
  }
}
