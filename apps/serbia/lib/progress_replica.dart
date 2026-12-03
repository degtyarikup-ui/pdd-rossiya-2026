part of 'progress.dart';

// Each field carries its last change. Counters have independent components per
// installation so replaying a response cannot count an answer twice.
typedef _Cells = Map<String, Object?>;

class _Replica {
  _Replica(this.epoch, this.fields);
  factory _Replica.read(Object? raw) {
    final doc = _object(raw);
    return _Replica(_count(doc['epoch']), Map.of(_object(doc['fields'])));
  }
  final int epoch;
  final _Cells fields;
  Map<String, Object?> json() => {'epoch': epoch, 'fields': fields};

  int nextStamp(DateTime now) {
    var stamp = max(now.microsecondsSinceEpoch, epoch + 1);
    for (final entry in fields.values) {
      stamp = max(stamp, _count(_list(entry).first) + 1);
    }
    return stamp;
  }

  _Replica merge(_Replica other) {
    if (epoch != other.epoch) return epoch > other.epoch ? this : other;
    final result = Map.of(fields);
    for (final entry in other.fields.entries) {
      final left = _list(result[entry.key]);
      final right = _list(entry.value);
      if (right.length != 2) {
        throw const FormatException('Invalid progress field');
      }
      if (left.isEmpty) {
        result[entry.key] = right;
        continue;
      }
      final l = _count(left.first), r = _count(right.first);
      final takeRight =
          r > l ||
          (r == l &&
              jsonEncode(right.last).compareTo(jsonEncode(left.last)) > 0);
      final winner = takeRight ? right : left;
      Object? value = winner.last;
      if (entry.key.startsWith('score/') ||
          entry.key.startsWith('combo/') ||
          entry.key == 'longest') {
        value = max(_count(left.last), _count(right.last));
      } else if (entry.key.startsWith('attempt/')) {
        final a = _list(left.last), b = _list(right.last);
        value = [for (var i = 0; i < 3; i++) max(_count(a[i]), _count(b[i]))];
      } else if (entry.key.startsWith('history/')) {
        final a = _list(left.last), b = _list(right.last);
        final latest = _count(a[2]) == _count(b[2])
            ? _list(value)
            : (_count(a[2]) > _count(b[2]) ? a : b);
        value = [latest[0], a[1] == true || b[1] == true, latest[2]];
      }
      result[entry.key] = [max(l, r), value];
    }
    return _Replica(epoch, result);
  }

  // The legacy model holds totals and only the most recent 30 active days.
  // Build deltas from it, retaining all components and older activity here.
  _Replica update(
    SerbiaProgress before,
    SerbiaProgress after,
    String writer,
    int stamp,
  ) {
    final fields = Map.of(this.fields);
    void put(String key, Object? value, [int? time]) =>
        fields[key] = [time ?? stamp, value];
    for (final entry in after.questions.entries) {
      final old = before.questions[entry.key], q = entry.value;
      if (identical(old, q)) continue;
      final key = 'attempt/${entry.key}/$writer';
      final component = _list(_list(fields[key]).lastOrNull);
      final counts = [
        q.attemptsCount - (old?.attemptsCount ?? 0),
        q.correctAttempts - (old?.correctAttempts ?? 0),
        q.wrongAttempts - (old?.wrongAttempts ?? 0),
      ];
      put(key, [
        for (var i = 0; i < 3; i++)
          (component.isEmpty ? 0 : _count(component[i])) + counts[i],
      ]);
      final answer = q._toJson()
        ..remove('attemptsCount')
        ..remove('wrongAttempts')
        ..remove('correctAttempts');
      put(
        'q/${entry.key}',
        answer,
        stamp == 1 ? q.answeredAt?.microsecondsSinceEpoch : null,
      );
    }
    for (final entry in after.ticketProgress.entries) {
      if (!identical(before.ticketProgress[entry.key], entry.value)) {
        put('ticket/${entry.key}', entry.value._toJson());
      }
    }
    for (final id in after.favorites.difference(before.favorites)) {
      put('fav/$id', true);
    }
    for (final id in before.favorites.difference(after.favorites)) {
      put('fav/$id', false);
    }
    String examKey(SerbiaExamResult e) =>
        e.sessionId ?? '${e.completedAt.toIso8601String()}/${e.ticketNumber}';
    final exams = before.exams.map(examKey).toSet();
    for (final exam in after.exams) {
      if (!exams.contains(examKey(exam))) {
        put('exam/${examKey(exam)}', exam._toJson());
      }
    }
    for (final e in after.games.entries) {
      final old = before.games[e.key];
      if (e.value.bestScore != old?.bestScore) {
        put('score/${e.key}', e.value.bestScore);
      }
      if (e.value.bestCombo != old?.bestCombo) {
        put('combo/${e.key}', e.value.bestCombo);
      }
    }
    if (before.session != after.session) {
      put(
        'session',
        after.session?._toJson(),
        stamp == 1 ? after.session?.savedAt?.microsecondsSinceEpoch : null,
      );
    }
    if (before.feedState != after.feedState) {
      final feed = Map.of(_object(_decode(after.feedState)));
      final history = _object(feed.remove('history'));
      final old = _object(_object(_decode(before.feedState))['history']);
      for (final e in history.entries) {
        if (_list(e.value).length == 3 &&
            jsonEncode(old[e.key]) != jsonEncode(e.value)) {
          put('history/${e.key}', e.value);
        }
      }
      // Old clients could store an opaque string. Preserve it as-is.
      put('feed', feed.isEmpty ? after.feedState : feed);
    }
    final settings = before.settings._toJson();
    for (final e in after.settings._toJson().entries) {
      if (e.key != 'remindersEnabled' && settings[e.key] != e.value) {
        put('setting/${e.key}', e.value);
      }
    }
    if (!identical(before.streak, after.streak)) {
      final st = after.streak;
      void day(DateTime date) {
        final key = 'day/${date.toIso8601String().substring(0, 10)}';
        if (!fields.containsKey(key)) put(key, true);
      }

      for (final date in st.activeDays) {
        day(date);
      }
      // Older versions also kept a continuous run predating the day list.
      if (before.streak.lastActiveDate == null && st.lastActiveDate != null) {
        var date = st.lastActiveDate!;
        for (var i = 0; i < min(st._current, 36500); i++) {
          day(date);
          date = _previousDay(date);
        }
      }
      if (before.streak.longest != st.longest) put('longest', st.longest);
    }
    return _Replica(epoch, fields);
  }

  SerbiaProgress materialize(DateTime now, bool reminders) {
    final questions = <String, Object?>{},
        tickets = <String, Object?>{},
        games = <String, Map<String, Object?>>{};
    final settings = <String, Object?>{'remindersEnabled': reminders},
        history = <String, Object?>{};
    final exams = <Object?>[], favorites = <String>[], days = <String>[];
    final totals = <String, List<int>>{};
    Object? feed, session;
    var longest = 0;
    for (final e in fields.entries) {
      final slash = e.key.indexOf('/');
      final type = slash < 0 ? e.key : e.key.substring(0, slash);
      final id = e.key.substring(slash + 1);
      final value = _list(e.value).last;
      switch (type) {
        case 'q':
          questions[id] = Map.of(_object(value));
        case 'attempt':
          final split = id.lastIndexOf('/');
          if (split < 0) continue;
          final acc = totals.putIfAbsent(
            id.substring(0, split),
            () => [0, 0, 0],
          );
          final c = _list(value);
          for (var i = 0; i < 3; i++) {
            acc[i] += _count(c[i]);
          }
        case 'ticket':
          tickets[id] = value;
        case 'fav':
          if (value == true) favorites.add(id);
        case 'exam':
          exams.add(value);
        case 'score' || 'combo':
          games.putIfAbsent(
            id,
            () => {},
          )[type == 'score' ? 'bestScore' : 'bestCombo'] = value;
        case 'session':
          session = value;
        case 'setting':
          settings[id] = value;
        case 'feed':
          feed = value;
        case 'history':
          history[id] = value;
        case 'day':
          days.add(id);
        case 'longest':
          longest = _count(value);
      }
    }
    for (final e in totals.entries) {
      final q = questions[e.key];
      if (q is Map<String, Object?>) {
        q.addAll({
          'attemptsCount': e.value[0],
          'correctAttempts': e.value[1],
          'wrongAttempts': e.value[2],
        });
      }
    }
    exams.sort(
      (a, b) => (_dateTime(_object(a)['completedAt']) ?? DateTime(0)).compareTo(
        _dateTime(_object(b)['completedAt']) ?? DateTime(0),
      ),
    );
    days.sort();
    var run = 0;
    DateTime? last, start;
    for (final key in days) {
      final date = DateTime.tryParse(key);
      if (date == null) continue;
      if (last == _previousDay(date)) {
        run++;
      } else {
        run = 1;
        start = date;
      }
      longest = max(longest, run);
      last = date;
    }
    return SerbiaProgress._fromJson({
      'questions': questions,
      'tickets': tickets,
      'favorites': favorites,
      'exams': exams,
      'games': games,
      'session': session,
      'feed': feed is Map ? jsonEncode({...feed, 'history': history}) : feed,
      'settings': settings,
      'streak': {
        'activeDays': days.skip(max(0, days.length - 30)).toList(),
        'longest': longest,
        'current': run,
        'lastActiveDate': last?.toIso8601String(),
        'startDate': start?.toIso8601String(),
      },
    }, now);
  }
}
