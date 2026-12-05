part of 'progress.dart';

const _remindersKey = 'rs_progress_device_reminders';
String _accountKey(String id) => 'rs_progress_account_v1/$id';

class _AccountProgress {
  _AccountProgress(this.replica, this.revision, this.dirty, this.initialized);
  final _Replica replica;
  final int revision;
  final bool dirty;
  final bool initialized;
  factory _AccountProgress.read(String? raw) {
    final record = raw == null ? <String, Object?>{} : _object(jsonDecode(raw));
    return _AccountProgress(
      _Replica.read(record['replica']),
      _count(record['revision']),
      record['dirty'] == true,
      record['initialized'] == true,
    );
  }
  String encode() => jsonEncode({
    'revision': revision,
    'dirty': dirty,
    'initialized': initialized,
    'replica': replica.json(),
  });
}

bool _equalJson(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is Map && b is Map) {
    return a.length == b.length &&
        a.keys.every((k) => b.containsKey(k) && _equalJson(a[k], b[k]));
  }
  if (a is List && b is List) {
    return a.length == b.length &&
        Iterable<int>.generate(a.length).every((i) => _equalJson(a[i], b[i]));
  }
  return a == b;
}

extension SerbiaAccountProgress on SerbiaProgressStore {
  Future<void> _persist(String key, String value) async {
    try {
      if (!await _preferences.setString(key, value)) {
        throw StateError('Could not save progress.');
      }
    } catch (_) {
      await _preferences.reload();
      rethrow;
    }
  }

  String _randomId() {
    final random = Random.secure();
    return base64UrlEncode(List.generate(16, (_) => random.nextInt(256)));
  }

  Future<String> _writer() async {
    const key = 'rs_progress_installation';
    if (_installationId case final cached?) return cached;
    // Secure storage is excluded from Android backup and device transfer.
    const storage = FlutterSecureStorage();
    final saved = await storage.read(key: key);
    if (saved != null) return _installationId = saved;
    final id = _randomId();
    await storage.write(key: key, value: id);
    return _installationId = id;
  }

  Future<void> _saveChange(
    SerbiaProgress previous,
    SerbiaProgress updated,
    bool reset,
  ) async {
    final current = _account!;
    final stamp = current.replica.nextStamp(_now());
    final writer = await _writer();
    final replica = reset
        ? _Replica(
            stamp,
            {},
          ).update(SerbiaProgress._fromJson({}, _now()), updated, writer, stamp)
        : current.replica.update(previous, updated, writer, stamp);
    if (previous.settings.remindersEnabled !=
            updated.settings.remindersEnabled &&
        !await _preferences.setBool(
          _remindersKey,
          updated.settings.remindersEnabled,
        )) {
      throw StateError('Could not save reminders.');
    }
    if (!reset && _equalJson(replica.fields, current.replica.fields)) return;
    final next = _AccountProgress(
      replica,
      current.revision,
      true,
      current.initialized,
    );
    await _persist(_accountKey(_owner!), next.encode());
    _account = next;
    onDirty?.call();
  }

  // Record the owner and a stable migration ID before copying guest progress.
  // Either write can be replayed after interruption without duplicating answers
  // or attributing the guest record to the next Google account on the phone.
  Future<void> _finishClaim(Map<String, Object?> guest) async {
    final id = guest['_claim'] as String;
    final writer = guest['_writer'] as String;
    final current = _AccountProgress.read(
      _preferences.getString(_accountKey(id)),
    );
    final imported = _Replica(current.replica.epoch, {}).update(
      SerbiaProgress._fromJson({}, _now()),
      SerbiaProgress._fromJson(guest, _now()),
      writer,
      1,
    );
    final merged = current.replica.merge(imported);
    if (!_equalJson(current.replica.fields, merged.fields)) {
      await _persist(
        _accountKey(id),
        _AccountProgress(
          merged,
          current.revision,
          true,
          current.initialized,
        ).encode(),
      );
    }
    await _persist(SerbiaProgressStore._storageKey, '{}');
  }

  Future<void> selectAccount(String? id) => _enqueue(() async {
    var guest = _object(
      _decode(_preferences.get(SerbiaProgressStore._storageKey)),
    );
    if (guest['_claim'] is String) {
      await _finishClaim(guest);
      guest = {};
    }
    if (_owner == id) return;
    if (id != null) {
      if (!_preferences.containsKey(SerbiaProgressStore._storageKey)) {
        guest = _legacySnapshot();
      }
      if (guest.isNotEmpty) {
        final state = SerbiaProgress._fromJson(guest, _now());
        if (!_preferences.containsKey(_remindersKey) &&
            !await _preferences.setBool(
              _remindersKey,
              state.settings.remindersEnabled,
            )) {
          throw StateError('Could not migrate reminders.');
        }
        final claim = {
          ...state._toJson(),
          '_claim': id,
          '_writer': _randomId(),
        };
        await _persist(SerbiaProgressStore._storageKey, jsonEncode(claim));
        await _finishClaim(claim);
      }
    }
    final next = id == null
        ? null
        : _AccountProgress.read(_preferences.getString(_accountKey(id)));
    _owner = id;
    _account = next;
    _resetRevision++;
    scopeRevision++;
  });

  Future<void> eraseAccount(String id) => _enqueue(() async {
    if (!await _preferences.remove(_accountKey(id))) {
      throw StateError('Could not remove local progress.');
    }
    if (_owner == id) {
      _owner = null;
      _account = null;
      _resetRevision++;
      scopeRevision++;
    }
  });

  // Network I/O is outside the write queue. Compare the captured account and
  // generation before applying its response, preserving writes made in flight.
  Future<bool> exchange(
    String id,
    Future<Map<String, dynamic>> Function(Map<String, dynamic>) send,
  ) async {
    final generation = scopeRevision;
    final sent = await _enqueue(() async => _owner == id ? _account : null);
    if (sent == null) return false;
    // Persist the initial read before the first upload. If the upload succeeds
    // but its acknowledgement is lost, a subsequent reset still wins.
    final uploading = sent.dirty && sent.initialized;
    final response = await send({
      'revision': sent.revision,
      if (uploading) 'snapshot': sent.replica.json(),
    });
    final revision = response['revision'];
    if (revision is! int || revision < 0) {
      throw const FormatException('Invalid sync revision');
    }
    return _enqueue(() async {
      if (_owner != id || generation != scopeRevision) return false;
      final current = _account!;
      if (current.revision != sent.revision ||
          current.initialized != sent.initialized) {
        return false;
      }
      _Replica merged = current.replica;
      bool dirty;
      if (response.containsKey('snapshot')) {
        final remote = _Replica.read(response['snapshot']);
        // A first login may bring fresh guest work to an already-reset account.
        final local =
            !sent.initialized && current.replica.epoch == 0 && current.dirty
            ? _Replica(remote.epoch, current.replica.fields)
            : current.replica;
        merged = local.merge(remote);
        dirty =
            merged.epoch != remote.epoch ||
            !_equalJson(merged.fields, remote.fields);
      } else {
        if (revision != sent.revision + (uploading ? 1 : 0)) {
          throw const FormatException('Invalid sync acknowledgement');
        }
        dirty = !identical(current, sent) || (current.dirty && !uploading);
        if (sent.initialized && !dirty && !uploading) return false;
      }
      final changed =
          merged.epoch != current.replica.epoch ||
          !_equalJson(merged.fields, current.replica.fields);
      final next = _AccountProgress(merged, revision, dirty, true);
      await _persist(_accountKey(id), next.encode());
      _account = next;
      if (changed) {
        if (merged.epoch != current.replica.epoch) scopeRevision++;
        if (merged.epoch != current.replica.epoch ||
            !_equalJson(
              merged.fields['feed'],
              current.replica.fields['feed'],
            ) ||
            merged.fields.entries.any(
              (e) =>
                  e.key.startsWith('history/') &&
                  !_equalJson(e.value, current.replica.fields[e.key]),
            )) {
          _resetRevision++;
        }
      }
      return changed;
    });
  }
}
