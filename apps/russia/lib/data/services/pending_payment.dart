import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Незавершённая оплата СБП в Android: человек ушёл в браузер и вернулся в
/// приложение. Номер заказа хранится, пока сервер не подтвердит оплату или
/// не отменит её. Обычная ссылка устаревает через [_maxAge]; неопределённый
/// результат хранится до подтверждённого завершения, включая перезапуски.
class PendingPayment {
  PendingPayment._();

  static const String _orderKey = 'pending_sbp_order';
  static const String _atKey = 'pending_sbp_at';
  static const String _ownerKey = 'pending_sbp_owner';
  static const String _keepKey = 'pending_sbp_keep_until_resolved';
  static const Duration _maxAge = Duration(hours: 2);

  // A single write keeps the order, owner and expiration policy together.
  static String _key(String? id) =>
      'pending_sbp_v2:${id == null ? 'guest' : 'user:${Uri.encodeComponent(id)}'}';

  static Future<void> remember(
    String order, {
    DateTime? now,
    String? ownerId,
    bool keepUntilResolved = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(ownerId),
      jsonEncode({
        'order': order,
        'at': (now ?? DateTime.now()).millisecondsSinceEpoch,
        'keep': keepUntilResolved,
      }),
    );
  }

  /// Keep an unresolved order only if it is still the current one. There
  /// must be no await between comparing the cached record and replacing it.
  static Future<bool> keepIfCurrent(
    String order, {
    required String ownerId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = _read(prefs, ownerId);
    if (saved == null || saved['order'] != order) return false;
    if (saved['keep'] == true) return true;
    return prefs.setString(_key(ownerId), jsonEncode({...saved, 'keep': true}));
  }

  static Map<String, dynamic>? _read(SharedPreferences prefs, String? ownerId) {
    final raw = prefs.getString(_key(ownerId));
    if (raw != null) {
      try {
        return jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {
        return null;
      }
    }
    // Old builds kept one order. Never present it to a different owner.
    if (prefs.getString(_ownerKey) != ownerId) return null;
    return {
      'order': prefs.getString(_orderKey),
      'at': prefs.getInt(_atKey),
      'keep': prefs.getBool(_keepKey),
    };
  }

  /// Номер заказа, если он ещё актуален; иначе запись удаляется.
  static Future<String?> current({DateTime? now, String? ownerId}) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = _read(prefs, ownerId);
    final order = saved?['order'];
    if (order is! String) return null;
    final at = saved?['at'];
    final age = (now ?? DateTime.now()).difference(
      DateTime.fromMillisecondsSinceEpoch(at is int ? at : 0),
    );
    if (age > _maxAge && saved?['keep'] != true) {
      await clear(ownerId: ownerId, order: order);
      return null;
    }
    return order;
  }

  static Future<void> clear({String? ownerId, String? order}) async {
    final prefs = await SharedPreferences.getInstance();
    if (order != null && _read(prefs, ownerId)?['order'] != order) return;
    // Remove the legacy order before its owner, so it cannot reappear as
    // someone else's order after a restart.
    await Future.wait([
      if (prefs.getString(_ownerKey) == ownerId && prefs.containsKey(_orderKey))
        for (final key in [_orderKey, _atKey, _keepKey, _ownerKey])
          prefs.remove(key),
      prefs.remove(_key(ownerId)),
    ]);
  }
}
