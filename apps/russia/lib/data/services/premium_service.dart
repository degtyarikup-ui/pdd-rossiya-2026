import 'package:pdd_app/data/services/payment_mode.dart';
import 'package:pdd_app/data/services/install_reporter.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:pdd_app/data/services/network_retry.dart';
import 'package:pdd_app/data/services/notifier_api.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pdd_app/core/config/backend_config.dart';
import 'package:pdd_app/core/config/country_config.dart';
import 'package:pdd_app/data/models/user_profile.dart';
import 'package:pdd_app/data/services/analytics/analytics_service.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/error_reporter.dart';
import 'package:pdd_app/data/services/pending_payment.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PremiumTier {
  weekly,
  monthly,
  threeMonths,
  sixMonths;

  // Weekly is retained for old links, pending payments and store restores.
  static const offered = [monthly, threeMonths, sixMonths];
  static PremiumTier? parse(Object? value) =>
      values.where((tier) => tier.name == value).firstOrNull;
}

/// SBP prices are quoted by the server in whole rubles. Native stores supply
/// their own localized prices and eligibility.
class PremiumCatalog {
  const PremiumCatalog._(
    this.weeklyRub,
    this.quarterRub,
    this._trials,
    this._nativeQuarter, [
    this._additional = const {},
  ]);

  static const legacy = PremiumCatalog._(99, 290, {}, {});
  final int weeklyRub;
  final int quarterRub;
  final Map<String, dynamic> _trials;
  final Map<String, dynamic> _nativeQuarter;

  final Map<PremiumTier, int> _additional;
  bool supports(PremiumTier tier) =>
      tier == PremiumTier.weekly ||
      tier == PremiumTier.threeMonths ||
      _additional.containsKey(tier);
  int amount(PremiumTier tier) => switch (tier) {
    PremiumTier.weekly => weeklyRub,
    PremiumTier.threeMonths => quarterRub,
    _ => _additional[tier] ?? (throw StateError('Missing price for $tier')),
  };
  bool trialEnabled(String store) => _trials[store] == true;
  String nativeQuarterMode(String store) => switch (_nativeQuarter[store]) {
    'standard' => 'standard',
    'promotion' => 'promotion',
    _ => 'legacy',
  };

  static PremiumCatalog? parse(Object? json) {
    if (json is! Map || json['version'] != 1) return null;
    final tariffs = json['tariffs'];
    if (tariffs is! Map) return null;
    final week = tariffs['weekly'], quarter = tariffs['threeMonths'];
    if (week is! Map ||
        week['days'] != 7 ||
        quarter is! Map ||
        quarter['days'] != 90) {
      return null;
    }
    final weekRub = week['priceRub'], quarterRub = quarter['priceRub'];
    if (weekRub is! int ||
        weekRub <= 0 ||
        quarterRub is! int ||
        quarterRub <= 0) {
      return null;
    }
    final additional = <PremiumTier, int>{};
    for (final entry in const {
      PremiumTier.monthly: 30,
      PremiumTier.sixMonths: 180,
    }.entries) {
      if (!tariffs.containsKey(entry.key.name)) continue;
      final plan = tariffs[entry.key.name];
      if (plan is! Map || plan['days'] != entry.value) return null;
      final price = plan['priceRub'];
      if (price is! int || price <= 0) return null;
      additional[entry.key] = price;
    }
    final trials = json['storeTrials'];
    final nativeQuarter = json['nativeQuarter'];
    return PremiumCatalog._(
      weekRub,
      quarterRub,
      trials is Map<String, dynamic> ? trials : const {},
      nativeQuarter is Map<String, dynamic> ? nativeQuarter : const {},
      additional,
    );
  }
}

enum PurchaseVerificationFailure {
  unavailable,
  rejected,
  inactive,
  legacyOwnerRequired,
  accountMismatch,
}

class PremiumService extends ChangeNotifier {
  static final PremiumService instance = PremiumService._internal();
  PremiumService._internal();

  static const String _prefKeyIsPremium = 'premium_is_active';
  static const String _prefKeyOwner = 'premium_owner_id';
  static const String _prefKeyExpiresAt = 'premium_expires_at';
  static const String _prefKeyDailyCards = 'premium_daily_cards_count';
  static const String _prefKeyDailyDate = 'premium_daily_cards_date';

  String? _currentUserId;
  int _accountChange = 0;
  bool get _ownsSession =>
      _currentUserId != null &&
      AuthService.instance.currentUser?.id == _currentUserId &&
      AuthService.instance.hasServerSession;

  /// Лимит бесплатных карточек в ленте в день: 5 для гостей, 10 для зарегистрированных
  int get dailyFreeLimit => _currentUserId != null ? 10 : 5;

  /// Free feed cards do not grant AI access.
  int get aiFreeLimit => 0;

  bool _isPremium = false;
  DateTime? _expiresAt;
  String? _purchaseStore;
  String? get purchaseStore => _ownsSession ? _purchaseStore : null;
  // Store management is independent of the source with the longest grant.
  // null means the server has not supplied the complete list yet.
  Map<String, String?>? _storeTerms;
  bool _storesConfirmed = false;
  bool get storesConfirmed => _ownsSession && _storesConfirmed;
  Set<String> get subscriptionStores {
    if (!_ownsSession) return {};
    final now = DateTime.now();
    return {
      for (final store in const ['appstore', 'googleplay'])
        if (_storeTerms?.containsKey(store) == true &&
            (_storeTerms![store] == null ||
                DateTime.tryParse(_storeTerms![store]!)?.isAfter(now) == true))
          store,
      if ((_purchaseStore == 'appstore' || _purchaseStore == 'googleplay') &&
          _isPremium &&
          (_expiresAt?.isAfter(now) ?? true))
        _purchaseStore!,
    };
  }

  bool _updateStores(Map<String, dynamic> data, {bool cached = false}) {
    final user = data['user'];
    final entries =
        data['storeSubscriptions'] ??
        (user is Map ? user['entitlements'] : null);
    final old = _storeTerms;
    final confirmed = _storesConfirmed;
    _storesConfirmed = false;
    if (entries is Map) {
      final terms = <String, String?>{};
      var valid = true;
      for (final store in const ['appstore', 'googleplay']) {
        if (!entries.containsKey(store)) continue;
        final row = entries[store];
        if (row is! Map || !row.containsKey('expiresAt')) {
          valid = false;
          continue;
        }
        final expiry = row['expiresAt'];
        if (expiry == null ||
            expiry is String && DateTime.tryParse(expiry) != null) {
          terms[store] = expiry as String?;
        } else {
          valid = false;
        }
      }
      if (valid) {
        _storeTerms = terms;
        _storesConfirmed = !cached;
      }
    } else if (data['isPremium'] == false) {
      _storeTerms = null;
    } else if (data['premiumSource'] case 'appstore' || 'googleplay') {
      // Older servers can return just the winning source on a purchase.
      _storeTerms = {
        ...?old,
        data['premiumSource'] as String: data['premiumExpiresAt'] as String?,
      };
    }
    return !mapEquals(old, _storeTerms) || confirmed != _storesConfirmed;
  }

  int _dailyCardsCount = 0;
  String? _dailyCardsDate;
  @visibleForTesting
  static DateTime Function() currentTime = DateTime.now;
  int _aiMessagesCount = 0;
  int? _serverAiRemaining;
  int? _serverAiLimit;
  DateTime? _serverAiResetsAt;
  bool _quotaWasPremium = false;
  bool get _aiQuotaFresh =>
      _serverAiRemaining != null &&
      _quotaWasPremium == isPremium &&
      (_serverAiResetsAt == null ||
          DateTime.now().isBefore(_serverAiResetsAt!));
  bool get hasServerAiQuota => _aiQuotaFresh;
  int get aiDailyLimit =>
      !isPremium ? aiFreeLimit : (_aiQuotaFresh ? _serverAiLimit : null) ?? 200;
  void applyAiQuota(Map<String, dynamic> data) {
    if (!isPremium || data['remaining'] is! num) return;
    _quotaWasPremium = isPremium;
    _serverAiRemaining = math.max(0, (data['remaining'] as num).toInt());
    if (data['limit'] is num) _serverAiLimit = (data['limit'] as num).toInt();
    if (data['resetsAt'] is String) {
      _serverAiResetsAt = DateTime.tryParse(data['resetsAt'] as String);
    }
    notifyListeners();
  }

  bool _isInitialized = false;
  int _entitlementRevision = 0;
  // Separate ordinary reads from a verified purchase/grant. A later failed
  // read cannot invalidate the last successful one, nor can a background
  // response arriving out of order write an older access state to disk.
  int _nextRead = 0, _acceptedRead = 0, _cacheWrite = 0;
  PurchaseVerificationFailure? _purchaseVerificationFailure;
  PurchaseVerificationFailure? get purchaseVerificationFailure =>
      _purchaseVerificationFailure;

  final _premiumGrantedStreamController =
      StreamController<DateTime?>.broadcast();
  Stream<DateTime?> get onPremiumGrantedStream =>
      _premiumGrantedStreamController.stream;

  DateTime? _pendingGrantNotificationExpiresAt;
  bool _pendingGrant = false;
  DateTime? get pendingGrantNotificationExpiresAt =>
      _ownsSession ? _pendingGrantNotificationExpiresAt : null;

  /// A grant the user has not seen yet (also for lifetime Premium, which has
  /// no expiry date).
  bool get hasPendingGrant => _ownsSession && _pendingGrant;

  /// The admin's text for the last grant notice («за победу в конкурсе»).
  String? _grantMessage;
  String? get grantMessage => _ownsSession ? _grantMessage : null;

  void consumePendingGrantNotification() {
    _pendingGrantNotificationExpiresAt = null;
    _pendingGrant = false;
  }

  bool get isPremium {
    if (!_ownsSession) return false;
    if (_isPremium) {
      if (_expiresAt != null && DateTime.now().isAfter(_expiresAt!)) {
        _isPremium = false;
        _expiresAt = null;
        _saveState();
      }
    }
    return _isPremium;
  }

  DateTime? get expiresAt => _ownsSession ? _expiresAt : null;
  int get dailyCardsCount =>
      _dailyCardsDate == _getTodayString() ? _dailyCardsCount : 0;
  int get remainingFreeCards =>
      isPremium ? 999999 : math.max(0, dailyFreeLimit - dailyCardsCount);
  bool get canAccessFeed => isPremium || remainingFreeCards > 0;

  int get aiMessagesCount => _aiMessagesCount;
  int get remainingAiMessages => !isPremium
      ? aiFreeLimit
      : _aiQuotaFresh
      ? _serverAiRemaining!
      : aiDailyLimit;
  bool get canSendAiMessage => remainingAiMessages > 0;

  String _getDailyCardsKey([String? userId]) {
    final uid =
        userId ??
        _currentUserId ??
        AuthService.instance.currentUser?.id ??
        'guest';
    return 'premium_daily_cards_$uid';
  }

  String _getDailyDateKey([String? userId]) {
    final uid =
        userId ??
        _currentUserId ??
        AuthService.instance.currentUser?.id ??
        'guest';
    return 'premium_daily_date_$uid';
  }

  String _getAiMessagesKey([String? userId]) {
    final uid =
        userId ??
        _currentUserId ??
        AuthService.instance.currentUser?.id ??
        'guest';
    return 'premium_ai_messages_$uid';
  }

  // Owner, expiry, store and access must survive a crash as one record.
  // A legacy entry is usable only by its original verified owner.
  String _entitlementKey(String id) =>
      'premium_entitlement_v2:${Uri.encodeComponent(id)}';

  void _readEntitlement(SharedPreferences prefs) {
    final id = _currentUserId;
    if (id == null || id.isEmpty) return;
    final cached = prefs.getString(_entitlementKey(id));
    if (cached == null) {
      if (prefs.getString(_prefKeyOwner) != id) return;
      final expMs = prefs.getInt(_prefKeyExpiresAt);
      _expiresAt = expMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(expMs);
      _purchaseStore = prefs.getString('premium_purchase_store');
      _isPremium = prefs.getBool(_prefKeyIsPremium) ?? false;
      return;
    }
    try {
      final record = jsonDecode(cached) as Map<String, dynamic>;
      if (!_hasValidPremiumState(record)) return;
      _expiresAt = DateTime.tryParse(
        record['premiumExpiresAt'] as String? ?? '',
      );
      _purchaseStore = record['premiumSource'] as String?;
      _isPremium = record['isPremium'] == true;
      _updateStores(record, cached: true);
    } catch (_) {
      // Ignore damaged entries and refresh from the server.
    }
  }

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_accountChange != 0) return;
      _currentUserId = prefs.getString(_prefKeyOwner);
      _readEntitlement(prefs);
      // Check daily reset for current user / guest
      final todayStr = _getTodayString();
      _dailyCardsDate = todayStr;
      final dateKey = _getDailyDateKey();
      final cardsKey = _getDailyCardsKey();
      final lastDate =
          prefs.getString(dateKey) ?? prefs.getString(_prefKeyDailyDate);

      if (lastDate != todayStr) {
        _dailyCardsCount = 0;
        unawaited(prefs.setString(dateKey, todayStr));
        unawaited(prefs.setInt(cardsKey, 0));
      } else {
        _dailyCardsCount =
            prefs.getInt(cardsKey) ?? prefs.getInt(_prefKeyDailyCards) ?? 0;
      }

      // Load lifetime AI messages count for current user / guest
      _aiMessagesCount = prefs.getInt(_getAiMessagesKey()) ?? 0;

      _isInitialized = true;
      notifyListeners();

      // Sync with server in background if user is authenticated
      unawaited(syncWithServer());
    } catch (e) {
      debugPrint('PremiumService: init error: $e');
    }
  }

  /// Вызывается при авторизации, выходе или смене аккаунта,
  /// чтобы загрузить индивидуальный счетчик карточек, лимит ИИ и статус Premium.
  Future<void> onAuthChanged(
    UserProfile? user, {
    bool waitForSync = true,
  }) async {
    try {
      final change = ++_accountChange;
      _isInitialized = true;
      final changedAccount = _currentUserId != user?.id;
      _currentUserId = user?.id;
      if (changedAccount) {
        _entitlementRevision++;
        _dailyCardsCount = 0;
        _dailyCardsDate = null;
        _aiMessagesCount = 0;
        _purchaseVerificationFailure = null;
        _grantMessage = null;
        consumePendingGrantNotification();
        _serverAiRemaining = null;
        _serverAiLimit = null;
        _serverAiResetsAt = null;
        _purchaseStore = null;
        _storeTerms = null;
        _storesConfirmed = false;
        _isPremium = false;
        _expiresAt = null;
        notifyListeners();
      }

      final prefs = await SharedPreferences.getInstance();
      if (change != _accountChange) return;
      if (changedAccount && _ownsSession) _readEntitlement(prefs);
      final todayStr = _getTodayString();
      _dailyCardsDate = todayStr;
      final uid = _currentUserId ?? 'guest';
      final dateKey = _getDailyDateKey(uid);
      final cardsKey = _getDailyCardsKey(uid);

      final lastDate = prefs.getString(dateKey);
      if (lastDate != todayStr) {
        _dailyCardsCount = 0;
        await Future.wait([
          prefs.setString(dateKey, todayStr),
          prefs.setInt(cardsKey, 0),
        ]);
        if (change != _accountChange) return;
      } else {
        _dailyCardsCount = prefs.getInt(cardsKey) ?? 0;
      }

      // Load AI messages count for this account / guest
      _aiMessagesCount = prefs.getInt(_getAiMessagesKey(uid)) ?? 0;

      if (user != null && _ownsSession) {
        // Синхронизируем статус подписки аккаунта с сервером
        if (waitForSync) {
          await syncWithServer();
        } else {
          // Restoring a valid local session must not wait for the network.
          unawaited(syncWithServer());
        }
      } else {
        // При выходе из аккаунта — сбрасываем премиум-состояние.
        // Гостевой режим не наследует подписку предыдущего пользователя.
        _isPremium = false;
        _expiresAt = null;
        AnalyticsService.instance.syncPremiumStatus(false);
      }
      if (change == _accountChange) notifyListeners();
    } catch (e) {
      debugPrint('PremiumService: onAuthChanged error: $e');
    }
  }

  Future<void> syncWithServer() async {
    final user = AuthService.instance.currentUser;
    if (user == null || !_ownsSession) return;
    if (!BackendConfig.hasNotifier) return;
    final revision = AuthService.instance.accountRevision;
    final entitlementRevision = _entitlementRevision;
    final read = ++_nextRead;

    try {
      String appVersion = '';
      String platform = '';
      try {
        final info = await PackageInfo.fromPlatform();
        appVersion = '${info.version}+${info.buildNumber}';
        if (kIsWeb) {
          platform = 'web';
        } else if (Platform.isIOS) {
          platform = 'ios';
        } else if (Platform.isAndroid) {
          platform = 'android';
        }
      } catch (_) {}

      final payload = {
        ...await InstallReporter.clientMetadata(),
        'id': user.id,
        'email': user.email,
        'name': user.providerName,
        'avatarUrl': user.avatarUrl,
        'knownAvatarId': user.avatarId,
        'provider': user.provider.name,
        'country': CountryConfig.current.code,
        'app': CountryConfig.current.code,
        'isPremium': isPremium,
        'premiumExpiresAt': _expiresAt?.toIso8601String(),
        'createdAt': user.createdAt.toIso8601String(),
        if (platform.isNotEmpty) 'platform': platform,
        if (appVersion.isNotEmpty) 'appVersion': appVersion,
      };

      if (!_ownsSession ||
          user.id != _currentUserId ||
          revision != AuthService.instance.accountRevision ||
          entitlementRevision != _entitlementRevision) {
        return;
      }
      final resp = await NotifierApi.post(
        '/api/user/sync',
        idempotent: true,
        headers: AuthService.instance.serverHeaders,
        body: jsonEncode(payload),
      );

      if (resp.statusCode == 200 &&
          _ownsSession &&
          user.id == _currentUserId &&
          revision == AuthService.instance.accountRevision &&
          entitlementRevision == _entitlementRevision) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        if (!_hasValidPremiumState(data)) return;
        // Status responses contain no avatar or nickname. The independent
        // profile revision still decides whether this part of sync is newer.
        if (data['profile'] != null) {
          unawaited(
            AuthService.instance.applyProfileSettings(
              data['profile'],
              revision,
            ),
          );
        }
        if (read < _acceptedRead) return;
        _acceptedRead = read;
        final serverIsPremium = data['isPremium'] == true;
        final serverExpStr = data['premiumExpiresAt'] as String?;
        final serverExpiresAt = serverExpStr != null
            ? DateTime.tryParse(serverExpStr)
            : null;
        await _handleGrantNotice(
          data,
          user.id,
          serverIsPremium,
          serverExpiresAt,
        );
        if (revision != AuthService.instance.accountRevision ||
            read != _acceptedRead ||
            entitlementRevision != _entitlementRevision) {
          return;
        }

        // Сервер — единый источник правды для состояния подписки аккаунта
        _purchaseStore = data['premiumSource'] as String?;
        _updateStores(data);
        _isPremium = serverIsPremium;
        _expiresAt = serverIsPremium ? serverExpiresAt : null;
        await _saveState();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('PremiumService: syncWithServer error: $e');
    }
  }

  // A gateway or partial response is not an authoritative loss of access.
  // Keep the last verified state unless the server sent a usable entitlement.
  static bool _hasValidPremiumState(Map<String, dynamic> data) {
    if (data['isPremium'] is! bool) return false;
    // Only an explicit null denotes lifetime access; an omitted expiry may
    // mean a truncated status response.
    if (data['isPremium'] == true && !data.containsKey('premiumExpiresAt')) {
      return false;
    }
    final expiry = data['premiumExpiresAt'];
    if (expiry != null &&
        (expiry is! String || DateTime.tryParse(expiry) == null)) {
      return false;
    }
    return data['premiumSource'] == null || data['premiumSource'] is String;
  }

  /// A new «Premium granted» notice from the admin panel: shown once, with
  /// the admin's reason as its text. Silent grants carry no new notice.
  Future<void> _handleGrantNotice(
    Map<String, dynamic> data,
    String userId,
    bool serverIsPremium,
    DateTime? serverExpiresAt,
  ) async {
    final notice = data['grantNotice'];
    if (!serverIsPremium || notice is! Map) return;
    final at = DateTime.tryParse(notice['at'] as String? ?? '');
    if (at == null) return;
    final revision = _entitlementRevision;
    final read = _acceptedRead;
    bool valid() =>
        _ownsSession &&
        _currentUserId == userId &&
        _acceptedRead == read &&
        _entitlementRevision == revision;
    final prefs = await SharedPreferences.getInstance();
    if (!valid()) return;
    final grantKey = 'premium_last_seen_grant_$userId';
    final lastSeen = DateTime.tryParse(prefs.getString(grantKey) ?? '');
    if (lastSeen != null && !at.isAfter(lastSeen)) return;
    await prefs.setString(grantKey, at.toIso8601String());
    if (!valid()) return;
    final message = (notice['message'] as String? ?? '').trim();
    _grantMessage = message.isEmpty ? null : message;
    _pendingGrantNotificationExpiresAt = serverExpiresAt;
    _pendingGrant = true;
    _premiumGrantedStreamController.add(serverExpiresAt);
  }

  /// Capture before a grant request so an older response cannot replace a
  /// subsequently confirmed purchase or another account's access.
  int get entitlementRevision => _entitlementRevision;

  Future<bool> applyVerifiedGrant(
    Map<String, dynamic> data, {
    required String accountId,
    required int accountRevision,
    required int entitlementRevision,
  }) async {
    final auth = AuthService.instance;
    if (!_ownsSession ||
        auth.currentUser?.id != accountId ||
        !auth.hasServerSession ||
        auth.accountRevision != accountRevision ||
        _entitlementRevision != entitlementRevision ||
        data['ok'] != true ||
        data['isPremium'] is! bool) {
      return false;
    }
    final rawExpiry = data['premiumExpiresAt'];
    final expiry = rawExpiry is String ? DateTime.tryParse(rawExpiry) : null;
    if (rawExpiry != null && expiry == null) return false;
    if (data['premiumSource'] != null && data['premiumSource'] is! String) {
      return false;
    }
    _isPremium =
        data['isPremium'] == true &&
        (expiry == null || expiry.isAfter(DateTime.now()));
    _expiresAt = _isPremium ? expiry : null;
    _purchaseStore = data['premiumSource'] as String?;
    _updateStores(data);
    _entitlementRevision++;
    notifyListeners();
    await _saveState();
    return auth.accountRevision == accountRevision &&
        auth.currentUser?.id == accountId;
  }

  /// Picks up administrative grants and store renewals while the app is open.
  Future<bool> checkForGrant({bool afterPayment = false}) async =>
      await _refreshAccountStatus(afterPayment: afterPayment) != null;

  Future<Map<String, dynamic>?> _refreshAccountStatus({
    required bool afterPayment,
  }) async {
    final user = AuthService.instance.currentUser;
    if (user == null || !_ownsSession) return null;
    if (!BackendConfig.hasNotifier && !AuthService.instance.isDevSession) {
      return null;
    }
    final revision = AuthService.instance.accountRevision;
    final entitlementRevision = _entitlementRevision;
    final read = ++_nextRead;
    try {
      final resp = await NotifierApi.get(
        '/api/user/status',
        headers: AuthService.instance.serverHeaders,
      );
      if (resp.statusCode != 200 ||
          !_ownsSession ||
          user.id != _currentUserId ||
          revision != AuthService.instance.accountRevision ||
          entitlementRevision != _entitlementRevision) {
        return null;
      }
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      if (!_hasValidPremiumState(data) || read < _acceptedRead) return null;
      _acceptedRead = read;
      final serverIsPremium = data['isPremium'] == true;
      final serverExpiresAt = DateTime.tryParse(
        data['premiumExpiresAt'] as String? ?? '',
      );
      await _handleGrantNotice(data, user.id, serverIsPremium, serverExpiresAt);
      if (revision != AuthService.instance.accountRevision ||
          read != _acceptedRead ||
          entitlementRevision != _entitlementRevision) {
        return null;
      }
      // Ignore background reads started before this confirmed payment.
      if (afterPayment) _entitlementRevision++;
      if (_updateStores(data) ||
          serverIsPremium != _isPremium ||
          serverExpiresAt != _expiresAt ||
          data['premiumSource'] != _purchaseStore) {
        _purchaseStore = data['premiumSource'] as String?;
        _isPremium = serverIsPremium;
        _expiresAt = serverIsPremium ? serverExpiresAt : null;
        await _saveState();
        if (revision != AuthService.instance.accountRevision ||
            user.id != _currentUserId) {
          return null;
        }
        notifyListeners();
      }
      return data;
    } catch (e) {
      debugPrint('PremiumService: checkForGrant error: $e');
      return null;
    }
  }

  String _getTodayString() {
    final now = currentTime();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> refreshDailyLimits() async {
    final today = _getTodayString();
    if (_dailyCardsDate == today) return;
    final change = _accountChange;
    final prefs = await SharedPreferences.getInstance();
    if (change != _accountChange) return;
    _dailyCardsDate = today;
    _dailyCardsCount = prefs.getString(_getDailyDateKey()) == today
        ? prefs.getInt(_getDailyCardsKey()) ?? 0
        : 0;
    await Future.wait([
      prefs.setString(_getDailyDateKey(), today),
      prefs.setInt(_getDailyCardsKey(), _dailyCardsCount),
    ]);
    notifyListeners();
  }

  Future<void> recordCardCompleted() async {
    if (isPremium) return;
    final change = _accountChange;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (change != _accountChange) return;
      final todayStr = _getTodayString();
      _dailyCardsDate = todayStr;
      final cardsKey = _getDailyCardsKey();
      final dateKey = _getDailyDateKey();
      final lastDate = prefs.getString(dateKey);

      if (lastDate != todayStr) {
        _dailyCardsCount = 1;
        await prefs.setString(dateKey, todayStr);
        if (change != _accountChange) return;
      } else {
        _dailyCardsCount++;
      }
      await prefs.setInt(cardsKey, _dailyCardsCount);
      notifyListeners();
    } catch (e) {
      debugPrint('PremiumService: recordCardCompleted error: $e');
    }
  }

  Future<void> recordAiMessageSent() async {
    if (isPremium) return;
    final change = _accountChange;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (change != _accountChange) return;
      final key = _getAiMessagesKey();
      _aiMessagesCount++;
      await prefs.setInt(key, _aiMessagesCount);
      notifyListeners();
    } catch (e) {
      debugPrint('PremiumService: recordAiMessageSent error: $e');
    }
  }

  /// Both purchases and restores use the store's verified expiry. Replaying a
  /// receipt never starts a new local 7/90-day period.
  Future<bool> recordPurchase({
    required PremiumTier tier,
    required String price,
    required String store,
    required String productId,
    required String purchaseToken,
    String? transactionId,
    bool fromOnboarding = false,
  }) async {
    _purchaseVerificationFailure = PurchaseVerificationFailure.unavailable;
    final auth = AuthService.instance;
    final user = auth.currentUser;
    if (user == null || !auth.hasServerSession || !BackendConfig.hasNotifier) {
      return false;
    }
    final revision = auth.accountRevision;
    bool ownsPurchaseSession() =>
        revision == auth.accountRevision &&
        auth.hasServerSession &&
        auth.currentUser?.id == user.id;
    try {
      final response = await NotifierApi.post(
        '/api/user/purchase',
        idempotent: true,
        attempts: NotifierApi.storeVerificationAttempts,
        stillWanted: ownsPurchaseSession,
        headers: auth.serverHeaders,
        body: jsonEncode({
          'userId': user.id,
          'tier': tier.name,
          'price': price,
          'store': store,
          'productId': productId,
          // Apple is verified through App Store Server API by transactionId.
          // Its receipt/JWS is unused by the server and can be very large.
          // Google Play still requires its opaque purchase token.
          if (store != 'appstore') 'purchaseToken': purchaseToken,
          'transactionId': ?transactionId,
          if (fromOnboarding) 'purchaseEntry': 'onboarding',
          'country': CountryConfig.current.code,
        }),
      );
      if (revision != auth.accountRevision ||
          !_ownsSession ||
          user.id != _currentUserId) {
        return false;
      }
      if (response.statusCode != 200) {
        _purchaseVerificationFailure = _verificationFailure(response);
        ErrorReporter.report(
          ErrorCategory.purchase,
          'premium.verify',
          code:
              _purchaseVerificationFailure ==
                  PurchaseVerificationFailure.accountMismatch
              ? 'purchase_belongs_to_another_account'
              : 'http_${response.statusCode}',
          provider: store,
          context: {'httpStatus': response.statusCode},
        );
        if (revision == auth.accountRevision &&
            (response.statusCode == 408 ||
                response.statusCode == 429 ||
                response.statusCode >= 500)) {
          // A gateway can time out after the account committed the receipt.
          // Reconcile access now; only a later receipt confirmation may finish
          // the store transaction, so this never permits a second charge.
          unawaited(checkForGrant(afterPayment: true));
        }
        return false;
      }
      if (revision != auth.accountRevision) {
        return false;
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final expiry = DateTime.tryParse(
        data['premiumExpiresAt'] as String? ?? '',
      );
      if (data['ok'] != true ||
          data['isPremium'] != true ||
          expiry == null ||
          !expiry.isAfter(DateTime.now())) {
        if (data['ok'] == true && data['isPremium'] == false) {
          _purchaseVerificationFailure = PurchaseVerificationFailure.inactive;
        } else {
          ErrorReporter.report(
            ErrorCategory.purchase,
            'premium.verify',
            code: 'invalid_response',
            provider: store,
          );
        }
        return false;
      }
      _isPremium = true;
      _purchaseStore = data['premiumSource'] as String? ?? store;
      _updateStores(data);
      _expiresAt = expiry;
      _entitlementRevision++;
      _purchaseVerificationFailure = null;
      await _saveState();
      if (revision != auth.accountRevision || user.id != auth.currentUser?.id) {
        return false;
      }
      notifyListeners();
      return true;
    } catch (error) {
      // A revoked or changed session cancels the fallback. Leave this receipt
      // unfinished for its owner, without reporting a spurious network outage.
      if (!ownsPurchaseSession()) return false;
      ErrorReporter.report(
        ErrorCategory.purchase,
        'premium.verify',
        error: error,
        provider: store,
      );
      // The server may finish a check after the phone stopped waiting. Re-read
      // the account so an already granted Premium appears without a retry.
      if (revision == auth.accountRevision && isRetryableNetworkError(error)) {
        unawaited(checkForGrant(afterPayment: true));
      }
      return false;
    }
  }

  static PurchaseVerificationFailure _verificationFailure(
    http.Response response,
  ) {
    final status = response.statusCode;
    if (status == 403 || status == 409) {
      try {
        final body = jsonDecode(response.body);
        if (body is Map) {
          if (status == 403 &&
              body['error'] == 'purchase belongs to another account') {
            return PurchaseVerificationFailure.accountMismatch;
          }
          if (status == 409 &&
              body['error'] == 'legacy purchase owner required') {
            return PurchaseVerificationFailure.legacyOwnerRequired;
          }
        }
      } on FormatException {
        // A proxy can return a non-JSON rejection.
      }
    }
    return [400, 403, 409, 422].contains(status)
        ? PurchaseVerificationFailure.rejected
        : PurchaseVerificationFailure.unavailable;
  }

  /// Включена ли оплата на сайте (у воркера есть ключи платёжки). Пока нет —
  /// веб-пейвол показывает заглушку «СБП скоро» и только собирает почту.
  Future<bool> webPaymentsAvailable() async {
    if (!BackendConfig.hasNotifier) return false;
    try {
      final response = await NotifierApi.get('/api/pay/status');
      if (response.statusCode != 200) return false;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['available'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<PremiumCatalog?> loadPremiumCatalog({Duration? timeout}) async {
    if (!BackendConfig.hasNotifier) return null;
    try {
      // Store policy has a shorter deadline than the default first GET.
      // Let both routes work within it. Web checkout keeps its existing budget.
      const path = '/api/pay/catalog';
      final response = timeout == null
          ? await NotifierApi.get(path)
          : await readWithFallback(
              (host) => http.get(Uri.parse('$host$path')),
              hosts: BackendConfig.notifierHosts,
              timeout: timeout,
            );
      // Older Workers return their health text for an unknown GET.
      if (response.statusCode == 404 ||
          (response.statusCode == 200 &&
              response.body.trim() == 'pdd-install-notifier: ok')) {
        return PremiumCatalog.legacy;
      }
      if (response.statusCode != 200) return null;
      return PremiumCatalog.parse(jsonDecode(response.body));
    } catch (_) {
      return null;
    }
  }

  /// Оплата на сайте: сервер записывает выбор (аккаунт, тариф, почта для
  /// чека) и, если платёжка подключена, создаёт платёж. null — ошибка;
  /// `errorCode` preserves an unresolved order for support; otherwise a null
  /// URL means payments are not connected yet. Премиум этим
  /// не выдаётся: только после подтверждения оплаты платёжным сервисом.
  Future<({String? url, String? order, String? errorCode})?> startWebPayment({
    required PremiumTier tier,
    required String email,
    required int expectedPriceRub,
    String method = 'sbp',
    bool checkout = false,
    bool fromOnboarding = false,
    String? campaignId,
  }) async {
    if (!kIsWeb && !await androidSbpAllowed()) return null;
    final auth = AuthService.instance;
    if (!auth.hasServerSession || !BackendConfig.hasNotifier) return null;
    final owner = auth.currentUser!.id;
    final revision = auth.accountRevision;
    try {
      // Diagnostics must not delay checkout if a platform plugin is unavailable.
      final metadata = await InstallReporter.clientMetadata().timeout(
        const Duration(seconds: 2),
        onTimeout: () => <String, dynamic>{},
      );
      if (revision != auth.accountRevision) return null;
      final response = await NotifierApi.post(
        '/api/user/pay-intent',
        idempotent: false,
        headers: auth.serverHeaders,
        body: jsonEncode({
          ...metadata,
          'tier': tier.name,
          'catalogVersion': 1,
          'expectedPriceRub': expectedPriceRub,
          'email': email.trim(),
          'method': method,
          if (kIsWeb && checkout) 'checkout': 'sbp',
          if (fromOnboarding) 'purchaseEntry': 'onboarding',
          if (kIsWeb && checkout && campaignId != null)
            'noticeCampaignId': campaignId,
          'app': CountryConfig.current.code,
          // Android возвращает человека в приложение, а не на сайт.
          'client': kIsWeb ? 'web' : 'android',
        }),
      );
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final order = data['order'] as String?;
      final code = data['code'];
      if (revision != auth.accountRevision) return null;
      if (response.statusCode == 409 && code == 'price_changed') {
        return (url: null, order: null, errorCode: 'price_changed');
      }
      if ([409, 503].contains(response.statusCode) &&
          [
            'pending_order',
            'payment_creation_pending',
            'payment_creation_unknown',
          ].contains(code) &&
          order != null &&
          RegExp(r'^[0-9a-f-]{36}$').hasMatch(order)) {
        await PendingPayment.remember(
          order,
          ownerId: owner,
          keepUntilResolved: true,
        );
        if (revision != auth.accountRevision) return null;
        return (url: null, order: order, errorCode: code as String);
      }
      if (response.statusCode != 200 || revision != auth.accountRevision) {
        return null;
      }
      final url = data['available'] == true ? data['url'] as String? : null;
      if (url != null && !url.startsWith('https://')) {
        ErrorReporter.report(
          ErrorCategory.purchase,
          'web_payment.start',
          code: 'invalid_response',
          provider: 'platega',
        );
        return null;
      }
      if (url != null && order != null) {
        await PendingPayment.remember(order, ownerId: owner);
      }
      return (url: url, order: order, errorCode: null);
    } catch (error) {
      ErrorReporter.report(
        ErrorCategory.purchase,
        'web_payment.start',
        error: error,
        provider: 'platega',
      );
      return null;
    }
  }

  /// Возврат с формы оплаты: сервер перепроверяет платёж у платёжного
  /// сервиса и, если он оплачен, начисляет срок. Возвращает статус заказа
  /// (`confirmed`, `pending`, `canceled`, …) или null при ошибке сети.
  Future<String?> checkWebPayment(String order) async =>
      (await checkWebPaymentDetails(order: order))?.status;

  /// Recover the current account's unfinished order even when browser storage
  /// was lost. Only the authenticated server may choose its owner and URL.
  Future<
    ({
      String status,
      String? order,
      String? url,
      PremiumTier? tier,
      int? amount,
    })?
  >
  checkWebPaymentDetails({String? order}) async {
    final auth = AuthService.instance;
    if (!auth.hasServerSession || !BackendConfig.hasNotifier) return null;
    final revision = auth.accountRevision;
    try {
      final response = await NotifierApi.post(
        '/api/user/pay-check',
        idempotent: true,
        headers: auth.serverHeaders,
        body: jsonEncode({
          'catalogVersion': 1,
          if (order == null) 'current': true else 'order': order,
        }),
      );
      if (response.statusCode != 200 || revision != auth.accountRevision) {
        return null;
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      var status = data['status'] as String?;
      if (status == null) return null;
      final checkedOrder = data['order'] as String? ?? order;
      final url = data['url'] as String?;
      final paymentLink =
          status == 'pending' && url != null && url.startsWith('https://')
          ? url
          : null;
      if (status == 'confirmed') {
        final account = await _refreshAccountStatus(afterPayment: true);
        if (revision != auth.accountRevision) return null;
        // Keep the confirmed order ID, even when it was discovered via
        // "current" and the account status request failed. Poll this same ID.
        status = _confirmedOrderStatus(account, checkedOrder);
      }
      return (
        status: status,
        order: checkedOrder,
        url: paymentLink,
        tier: PremiumTier.parse(data['tier']),
        amount: data['amount'] is int ? data['amount'] as int : null,
      );
    } catch (error) {
      ErrorReporter.report(
        ErrorCategory.purchase,
        'web_payment.check',
        error: error,
        provider: 'platega',
      );
      return null;
    }
  }

  String _confirmedOrderStatus(Map<String, dynamic>? account, String? order) {
    if (account == null) return 'pending';
    final profile = account['user'];
    final payments = profile is Map ? profile['webPayments'] : null;
    final receipt = payments is Map ? payments[order] : null;
    if (receipt is Map &&
        receipt['reversed'] != null &&
        receipt['reversed'] != false) {
      return 'chargebacked';
    }
    final rawExpiry = receipt is Map ? receipt['expiresAt'] : null;
    final until = rawExpiry is String ? DateTime.tryParse(rawExpiry) : null;
    if (until != null && !until.isAfter(DateTime.now())) return 'expired';
    // A previous subscription can still be active during renewal. When the
    // server includes the payment history, wait for this order to appear.
    if (!isPremium ||
        (profile is Map && receipt is! Map) ||
        (until != null && _expiresAt != null && _expiresAt!.isBefore(until))) {
      return 'pending';
    }
    return 'confirmed';
  }

  /// [checkPendingPayment] result: an unfinished order exists, but its status
  /// could not be read (no connection to the server).
  static const pendingPaymentUnreachable = 'unreachable';

  /// Android: оплата, которую человек начал в браузере. Проверяется при
  /// возврате в приложение; заказ закрывается, когда сервер получил
  /// окончательный статус (подтверждён, отменён, возврат).
  Future<String?> checkPendingPayment() async {
    final auth = AuthService.instance;
    final owner = auth.currentUser?.id;
    if (owner == null) return null;
    final revision = auth.accountRevision;
    bool current() =>
        auth.currentUser?.id == owner && revision == auth.accountRevision;
    final order = await PendingPayment.current(ownerId: owner);
    if (order == null || !current()) return null;
    final details = await checkWebPaymentDetails(order: order);
    if (!current()) return null;
    final status = details?.status;
    // The order stays saved and is checked again on the next return; the
    // payment provider also confirms it to the server without the app.
    if (status == null) return pendingPaymentUnreachable;
    if ([
      'confirmed',
      'expired',
      'canceled',
      'chargebacked',
      'create_failed',
      'failed',
    ].contains(status)) {
      await PendingPayment.clear(ownerId: owner, order: order);
      if (!current()) return null;
      if (status == 'confirmed') {
        AnalyticsService.instance.trackPurchaseCompleted(
          tier: details?.tier?.name ?? 'unknown',
          method: 'sbp',
          price: details?.amount?.toDouble(),
          currency: details?.amount != null ? 'RUB' : null,
        );
      }
    } else if ([
      'creating',
      'creation_unknown',
      'requires_refund',
      'mismatch',
    ].contains(status)) {
      if (!await PendingPayment.keepIfCurrent(order, ownerId: owner)) {
        return null;
      }
    }
    return current() ? status : null;
  }

  /// Called only after the server has confirmed deletion. A later signup
  /// with the same provider ID must not restore a deleted entitlement.
  Future<void> forgetDeletedAccount(SharedPreferences prefs, String id) async {
    if (id == _currentUserId) {
      _entitlementRevision++;
      _isPremium = false;
      _expiresAt = null;
      _purchaseStore = null;
      _storeTerms = null;
      _storesConfirmed = false;
      _cacheWrite++;
      _grantMessage = null;
      consumePendingGrantNotification();
    }
    await Future.wait([
      if (prefs.getString(_prefKeyOwner) == id)
        for (final key in [
          _prefKeyOwner,
          _prefKeyIsPremium,
          _prefKeyExpiresAt,
          'premium_purchase_store',
        ])
          prefs.remove(key),
      prefs.remove(_entitlementKey(id)),
      prefs.remove(_getDailyDateKey(id)),
      prefs.remove(_getDailyCardsKey(id)),
      prefs.remove(_getAiMessagesKey(id)),
      prefs.remove('premium_last_seen_grant_$id'),
    ]);
  }

  Future<void> _saveState() async {
    final id = _currentUserId;
    if (id == null || !_ownsSession) return;
    final write = ++_cacheWrite;
    final record = jsonEncode({
      'isPremium': _isPremium,
      'premiumExpiresAt': _expiresAt?.toIso8601String(),
      'premiumSource': _purchaseStore,
      if (_storeTerms != null)
        'storeSubscriptions': {
          for (final entry in _storeTerms!.entries)
            entry.key: {'expiresAt': entry.value},
        },
    });
    AnalyticsService.instance.syncPremiumStatus(_isPremium);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (write != _cacheWrite) return;
      await prefs.setString(_entitlementKey(id), record);
    } catch (e) {
      debugPrint('PremiumService: save error: $e');
    }
  }
}
