import 'dart:convert';

import 'package:pdd_app/data/models/daily_answers.dart';
import 'package:pdd_app/data/models/ticket_category.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A fixed view of local progress. Capturing it before awaiting also fixes
/// the destination of a delayed write. The device's UI settings and keys
/// which already include their own owner are deliberately outside this view.
class ProfilePreferences {
  ProfilePreferences._(
    this.raw,
    this.prefix, {
    this.dailySlot = '',
    List<Future<bool>>? writes,
  }) : _writes = writes;

  final String dailySlot;

  final SharedPreferences raw;
  final String prefix;
  final List<Future<bool>>? _writes;
  static const _index = 'progress_profiles_v1';
  static const _outbox = 'progress_sync_outbox_v1:';
  // A guest returning after sign-out must also get fresh in-memory game state.
  static int _guestGeneration = 0;
  static int get generation => owner.isEmpty ? _guestGeneration : 0;
  static String get owner => AuthService.instance.currentUser?.id ?? '';

  static Map<String, dynamic> _read(SharedPreferences raw) {
    final value = raw.get(_index);
    if (value == null) return {};
    // Never fall back to the original shared data on a damaged index.
    try {
      final result = jsonDecode(value as String) as Map<String, dynamic>;
      if (result['guest'] is String) return result;
    } catch (_) {}
    return {'guest': 'isolated', 'unassigned': true};
  }

  static String _guestPrefix(String token) =>
      token.isEmpty ? '' : 'profile:guest:$token:';

  static ProfilePreferences forOwner(
    SharedPreferences raw,
    String id, {
    List<Future<bool>>? writes,
  }) {
    final state = _read(raw);
    final guest = state['guest'] as String? ?? '';
    final prefix = id.isEmpty
        ? _guestPrefix(guest)
        : state['legacyOwner'] == id
        ? ''
        : 'profile:user:${Uri.encodeComponent(id)}:';
    return ProfilePreferences._(
      raw,
      prefix,
      dailySlot: state['daily'] as String? ?? guest,
      writes: writes,
    );
  }

  static Future<ProfilePreferences> current() async {
    final id = owner;
    return forOwner(await SharedPreferences.getInstance(), id);
  }

  // Account keys always use encoded IDs. A literal colon separates the
  // guest namespace even when loading a malformed previous guest token.
  static String guestDayKey(TicketCategory category, String slot) =>
      'daily_answers_v1:${category.name}:${slot.isEmpty ? '' : 'guest:$slot'}';

  /// Before AuthService restores or removes a cached profile, identify the
  /// old unprefixed store. Conflicting accounts require a unique exact sync
  /// match. An unresolved store remains intact and is never treated as guest.
  static Future<void> initialize(
    SharedPreferences raw, {
    required bool Function(String id, ProfilePreferences legacy) matches,
  }) async {
    if (raw.containsKey(_index)) return;
    final ids = <String>{};
    void remember(Object? id) {
      if (id is String && id.isNotEmpty && id != 'guest') ids.add(id);
    }

    try {
      final cached = jsonDecode(raw.getString('auth_user_profile') ?? '{}');
      if (cached is Map) remember(cached['id']);
    } catch (_) {}
    remember(raw.get('progress_cloud_owner_id'));
    remember(raw.get('premium_owner_id'));
    final keys = raw.getKeys();
    for (final key in keys) {
      for (final prefix in [
        _outbox,
        'daily_answers_v1:ab:',
        'daily_answers_v1:cd:',
      ]) {
        if (!key.startsWith(prefix)) continue;
        final suffix = key.substring(prefix.length);
        if (suffix.startsWith('guest:')) continue;
        try {
          remember(Uri.decodeComponent(suffix));
        } catch (_) {}
      }
    }

    // Older builds already reserved daily history, possibly with a copy
    // interrupted before completion. Preserve its owner and active slot.
    final oldDays = <String, dynamic>{};
    try {
      final old = jsonDecode(raw.getString('daily_answers_guest_v1') ?? '{}');
      if (old is Map<String, dynamic>) oldDays.addAll(old);
    } catch (_) {}
    final reserved = oldDays['pending'];
    if (reserved is Map) {
      for (final id in reserved.values) {
        remember(id);
      }
    }
    String? previousOwner;
    if (ids.length == 1) {
      previousOwner = ids.single;
    } else if (ids.length > 1 && keys.any(_legacyProgressKey)) {
      final legacy = ProfilePreferences._(raw, '');
      final verified = ids.where((id) => matches(id, legacy)).take(2).toList();
      if (verified.length == 1) previousOwner = verified.single;
    }
    await _save(raw, {
      'guest': ids.isEmpty ? '' : newAnswerWriter(),
      'daily': oldDays['active'] is String ? oldDays['active'] : '',
      if (reserved is Map && reserved.isNotEmpty) 'dailyPending': reserved,
      'legacyOwner': ?previousOwner,
      if (ids.isNotEmpty && previousOwner == null) 'unassigned': true,
    });
  }

  static Future<void> _save(
    SharedPreferences raw,
    Map<String, dynamic> state,
  ) async {
    if (!await raw.setString(_index, jsonEncode(state))) {
      throw StateError('Profile assignment not saved');
    }
  }

  /// Claim learning records and both daily banks with one durable write.
  /// SharedPreferences changes its cache synchronously, even on failed disk
  /// writes. Re-confirm the reservation before every copy, including retries.
  static Future<void> claim(
    SharedPreferences raw,
    String id, {
    required bool pendingActivity,
    required Future<void> Function(
      ProfilePreferences target,
      List<ProfilePreferences> guests,
      List<String> dailySlots,
    )
    merge,
  }) async {
    if (id.isEmpty || id != owner) return;
    final state = _read(raw);
    final pending = Map<String, dynamic>.from(state['pending'] as Map? ?? {});
    final days = Map<String, dynamic>.from(state['dailyPending'] as Map? ?? {});
    final token = state['guest'] as String? ?? '';
    final daily = state['daily'] as String? ?? token;
    final source = _guestPrefix(token);
    if (pendingActivity ||
        raw.getKeys().any(
          (k) => source.isEmpty ? _legacyProgressKey(k) : k.startsWith(source),
        )) {
      pending[token] = id;
    }
    if (TicketCategory.values.any(
      (c) => raw.containsKey(guestDayKey(c, daily)),
    )) {
      days[daily] = id;
    }
    if (pending[token] == id || days[daily] == id) {
      _guestGeneration++;
      state['guest'] = newAnswerWriter();
      state.remove('daily');
    }
    final slots = pending.keys.where((k) => pending[k] == id).toList();
    final dailySlots = days.keys.where((k) => days[k] == id).toList();
    if (slots.isEmpty && dailySlots.isEmpty) return;
    state['pending'] = pending;
    state['dailyPending'] = days;
    await _save(raw, state);

    final writes = <Future<bool>>[];
    final guests = [
      for (final slot in slots) ProfilePreferences._(raw, _guestPrefix(slot)),
    ];
    await merge(forOwner(raw, id, writes: writes), guests, dailySlots);
    if ((await Future.wait(writes)).contains(false)) {
      throw StateError('Profile transfer not saved');
    }

    // A second sign-in may have reserved subsequent guest activity.
    final updated = _read(raw);
    void finish(String key, List<String> consumed) {
      final remaining = updated[key] as Map?;
      if (remaining == null) return;
      remaining.removeWhere(
        (slot, user) => user == id && consumed.contains(slot),
      );
      if (remaining.isEmpty) updated.remove(key);
    }

    finish('pending', slots);
    finish('dailyPending', dailySlots);
    await _save(raw, updated);
    // Preserve the original unprefixed store as a migration backup.
    await Future.wait([
      for (final guest in guests)
        if (guest.prefix.isNotEmpty)
          ...raw
              .getKeys()
              .where((k) => k.startsWith(guest.prefix))
              .map(raw.remove),
      for (final slot in dailySlots)
        for (final category in TicketCategory.values)
          raw.remove(guestDayKey(category, slot)),
    ]);
  }

  static bool _legacyProgressKey(String key) =>
      key.startsWith('question_progress') ||
      key.startsWith('ticket_progress') ||
      key.startsWith('favorite') ||
      key.startsWith('exam_results') ||
      key.startsWith('streak_') ||
      key.startsWith('achievement_') ||
      key.startsWith('marathon_v1_') ||
      key == 'unfinished_session' ||
      key == 'progress_reset_at' ||
      key.endsWith('_progress') ||
      key == 'game_best_score' ||
      key == 'game_garage_cars' ||
      key == 'game_garage_unlocks' ||
      key == 'game_garage_correct' ||
      key == 'game_vehicle' ||
      key == 'roadSignsBest' ||
      key == 'violatorBest' ||
      key == 'violator_best' ||
      key == 'godot_city_question_history_v1';

  String key(String name) {
    if (name == 'app_settings' ||
        name.startsWith('daily_answers_') ||
        name.startsWith('game_best_rank:') ||
        name.startsWith('game_garage_mileage_v1:') ||
        name == 'godot_city_sound' ||
        name == 'godot_city_voice' ||
        name == 'godot_city_perf') {
      return name;
    }
    return '$prefix$name';
  }

  Future<bool> _track(Future<bool> write) {
    // Some existing progress setters update prefs without awaiting the write.
    // Observe failures immediately, before later steps in the copy can await.
    final writes = _writes;
    if (writes == null) return write;
    final checked = write.catchError((Object _) => false);
    writes.add(checked);
    return checked;
  }

  Object? get(String k) => raw.get(key(k));
  bool containsKey(String k) => raw.containsKey(key(k));
  String? getString(String k) => raw.getString(key(k));
  List<String>? getStringList(String k) => raw.getStringList(key(k));
  int? getInt(String k) => raw.getInt(key(k));
  bool? getBool(String k) => raw.getBool(key(k));
  Future<bool> setString(String k, String v) =>
      _track(raw.setString(key(k), v));
  Future<bool> setStringList(String k, List<String> v) =>
      _track(raw.setStringList(key(k), v));
  Future<bool> setBool(String k, bool v) => _track(raw.setBool(key(k), v));
  Future<bool> setInt(String k, int v) => _track(raw.setInt(key(k), v));
  Future<bool> remove(String k) => _track(raw.remove(key(k)));
}
