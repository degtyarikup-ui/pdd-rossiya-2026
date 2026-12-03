import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'auth.dart';
import 'progress.dart';

enum ProgressSyncStatus { pending, working, complete }

class SerbiaProgressSync extends ChangeNotifier {
  SerbiaProgressSync(this.store, this.auth, this.refresh) {
    store.onDirty = _changed;
    auth.onAccountDeleted = store.eraseAccount;
    auth.beforeSignOut = _flush;
    auth.addListener(_authenticationChanged);
    _authenticationChanged();
  }
  final SerbiaProgressStore store;
  final SerbiaAuth auth;
  final Future<void> Function() refresh;
  ProgressSyncStatus status = ProgressSyncStatus.pending;
  String? _selected;
  int _generation = 0;
  bool _disposed = false, _active = true, _running = false;
  bool switching = false;
  int _retrySeconds = 2;
  Timer? _timer;

  void _authenticationChanged() {
    final id = auth.user?.id;
    if (_selected != id || store.accountId != id && !switching) {
      _selected = id;
      final generation = ++_generation;
      switching = true;
      _timer?.cancel();
      status = ProgressSyncStatus.pending;
      notifyListeners();
      unawaited(_select(id, generation));
    }
  }

  Future<void> _select(String? id, int generation) async {
    try {
      await store.selectAccount(id);
      if (_disposed || generation != _generation) return;
      await refresh();
      if (_disposed || generation != _generation) return;
      switching = false;
      notifyListeners();
      _retrySeconds = 2;
      if (id != null) syncNow();
    } catch (_) {
      if (_disposed || generation != _generation) return;
      _timer = Timer(const Duration(seconds: 3), () => _select(id, generation));
    }
  }

  void _schedule(Duration delay) {
    _timer?.cancel();
    if (!_disposed && _active && _selected != null && !switching) {
      _timer = Timer(delay, syncNow);
    }
  }

  void _changed() {
    status = ProgressSyncStatus.pending;
    notifyListeners();
    _schedule(const Duration(milliseconds: 700));
  }

  Future<void> _flush(String id) async {
    for (
      var i = 0;
      i < 3 && store.hasPendingChanges && auth.user?.id == id;
      i++
    ) {
      final changed = await store.exchange(
        id,
        (input) => auth.exchangeProgress(id, input),
      );
      if (changed && !_disposed && id == _selected) await refresh();
    }
  }

  void foreground(bool active) {
    _active = active;
    if (switching) return;
    if (active || store.hasPendingChanges) {
      syncNow();
    } else {
      _timer?.cancel();
    }
  }

  void syncNow() {
    if (_disposed || switching || _selected == null || _running) return;
    _timer?.cancel();
    unawaited(_exchange(_selected!, _generation));
  }

  Future<void> _exchange(String id, int generation) async {
    _running = true;
    status = ProgressSyncStatus.working;
    notifyListeners();
    var delay = const Duration(minutes: 1);
    try {
      final changed = await store.exchange(
        id,
        (input) => auth.exchangeProgress(id, input),
      );
      if (_disposed || generation != _generation) return;
      if (changed) await refresh();
      if (_disposed || generation != _generation) return;
      _retrySeconds = 2;
      if (store.hasPendingChanges) {
        delay = const Duration(milliseconds: 150);
        status = ProgressSyncStatus.pending;
      } else {
        status = ProgressSyncStatus.complete;
      }
    } catch (_) {
      if (_disposed || generation != _generation) return;
      status = ProgressSyncStatus.pending;
      delay = Duration(seconds: _retrySeconds);
      _retrySeconds = min(60, _retrySeconds * 2);
    } finally {
      _running = false;
      if (!_disposed) {
        if (generation == _generation) {
          notifyListeners();
          _schedule(delay);
        } else {
          syncNow();
        }
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    store.onDirty = null;
    auth.onAccountDeleted = null;
    auth.beforeSignOut = null;
    auth.removeListener(_authenticationChanged);
    super.dispose();
  }
}
