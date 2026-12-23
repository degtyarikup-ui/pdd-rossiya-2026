import 'dart:async';
import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/data/models/app_settings.dart';
import 'package:pdd_israel/data/services/auth_service.dart';
import 'package:pdd_israel/data/services/premium_service.dart';

enum NarrationStatus { idle, loading, playing, voiceUnavailable, unavailable }

/// Read the selected translation with the device's installed voice.
class TtsService {
  TtsService._()
    : _hasPremium = (() => PremiumService.instance.hasPracticeAccess),
      _premiumExpiresAt = (() => PremiumService.instance.expiresAt),
      _premiumChanges = PremiumService.instance {
    _premiumChanges.addListener(_onPremiumChanged);
    _accountRevision = AuthService.instance.accountRevision;
    AuthService.instance.addListener(_onAuthChanged);
    _observeAuth = true;
  }

  static final TtsService instance = TtsService._();

  final bool Function() _hasPremium;
  final DateTime? Function() _premiumExpiresAt;
  final Listenable _premiumChanges;
  final _status = ValueNotifier(NarrationStatus.idle);
  ValueListenable<NarrationStatus> get status => _status;
  AudioPlayer? _audioPlayer;
  FlutterTts? _tts;
  bool _usingSystem = false;
  String _systemText = '';
  int _systemOffset = 0;
  int _utteranceId = 0;
  Future<void> _commands = Future<void>.value();
  Timer? _expiryTimer;
  bool _enabled = false;
  bool _appActive = true;
  bool _disposed = false;
  bool _observeAuth = false;
  bool _hasSource = false;
  bool _paused = false;
  double _speed = 1;
  String _languageCode = 'ru';
  int _activeRequestId = 0;
  int _accountRevision = 0;

  bool get _allowed =>
      !_disposed &&
      _enabled &&
      _appActive &&
      const {'ru', 'en', 'he'}.contains(_languageCode) &&
      _hasPremium() &&
      !(_premiumExpiresAt()?.isBefore(DateTime.now()) ?? false);

  bool _isCurrent(int token) => token == _activeRequestId && _allowed;

  /// Audio mutations are serialized so a late stop/source load from an old
  /// question can never interrupt the next question.
  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _commands.then((_) => action());
    _commands = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  void _onAuthChanged() {
    final revision = AuthService.instance.accountRevision;
    if (_accountRevision == revision) return;
    _accountRevision = revision;
    unawaited(stop());
  }

  void _onPremiumChanged() {
    _expiryTimer?.cancel();
    if (!_allowed) {
      unawaited(stop());
      return;
    }
    final expiresAt = _premiumExpiresAt();
    if (expiresAt != null) {
      _expiryTimer = Timer(expiresAt.difference(DateTime.now()), () {
        unawaited(stop());
      });
    }
  }

  Future<void> updateLanguage(String lang) async {
    if (_languageCode == lang) return;
    _languageCode = lang;
    await stop();
  }

  /// Recordings change rate in place. Device TTS restarts at the current word
  /// because native engines apply speech rate only to the next utterance.
  Future<void> configure({required bool enabled, required double speed}) async {
    final changedSpeed = _speed != AppSettings.parseVoiceSpeed(speed);
    final changedEnabled = _enabled != enabled;
    _enabled = enabled;
    _speed = AppSettings.parseVoiceSpeed(speed);
    if (!_allowed) {
      if (changedEnabled || _hasSource) await stop();
      return;
    }
    if (changedEnabled) _onPremiumChanged();
    if (changedSpeed) {
      await _enqueue(() async {
        if (_allowed && _hasSource) {
          try {
            if (_usingSystem) {
              _utteranceId++;
              await _tts?.stop();
              if (_allowed && _hasSource && !_paused) {
                await _speakSystemTail(_activeRequestId);
              }
            } else {
              await _audioPlayer?.setPlaybackRate(_speed);
            }
          } catch (_) {}
        }
      });
    }
  }

  Future<Duration?> _play({
    required String? rawQuestionId,
    required String question,
    required List<String> answers,
  }) async {
    final token = ++_activeRequestId;
    _utteranceId++;
    _paused = false;
    _hasSource = false;
    _usingSystem = false;
    _status.value = NarrationStatus.idle;
    await _enqueue(() async {
      try {
        await _audioPlayer?.stop();
      } catch (_) {}
      try {
        await _tts?.stop();
      } catch (_) {}
    });
    if (!_isCurrent(token)) return null;
    _status.value = NarrationStatus.loading;
    _onPremiumChanged();
    return _playSystem(token, question, answers);
  }

  static final _speechSymbols = RegExp(r'[^\p{L}\p{N}\s]+', unicode: true);
  static String _cleanSpeech(String text) => text
      .replaceAll(_speechSymbols, ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  Duration _systemRemaining() => Duration(
    milliseconds:
        ((_systemText.length - _systemOffset) / (15.5 * _speed) * 1000).round(),
  );

  Future<Duration?> _playSystem(
    int token,
    String question,
    List<String> answers,
  ) => _enqueue(() async {
    if (!_isCurrent(token)) return null;
    final tts = _tts ??= FlutterTts();
    try {
      final locale = CountryConfig.current.ttsLocaleFor(_languageCode);
      final available = await tts.isLanguageAvailable(locale);
      if (!_isCurrent(token)) return null;
      if (available != true && available != 1) {
        _status.value = NarrationStatus.voiceUnavailable;
        return null;
      }
      final languageResult = await tts.setLanguage(locale);
      if (!_isCurrent(token)) return null;
      if (languageResult == 0 || languageResult == false) {
        _status.value = NarrationStatus.voiceUnavailable;
        return null;
      }
      await tts.awaitSpeakCompletion(false);
      await tts.setPitch(1);
      await tts.setVolume(1);
      if (!kIsWeb && Platform.isIOS) {
        await tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
          IosTextToSpeechAudioCategoryOptions.mixWithOthers,
          IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
        ], IosTextToSpeechAudioMode.defaultMode);
      }
      if (!_isCurrent(token)) return null;
      _systemText = [
        _cleanSpeech(question),
        for (var i = 0; i < answers.length; i++)
          '${i + 1} — ${_cleanSpeech(answers[i])}',
      ].join('. ');
      _systemOffset = 0;
      _usingSystem = true;
      _hasSource = true;
      if (!_paused) await _speakSystemTail(token);
      if (!_isCurrent(token) || !_hasSource) return null;
      return _systemRemaining();
    } catch (_) {
      if (_isCurrent(token)) {
        _hasSource = false;
        _status.value = NarrationStatus.unavailable;
      }
      return null;
    }
  });

  Future<void> _speakSystemTail(int token) async {
    if (!_isCurrent(token) || !_hasSource || _paused) return;
    final tts = _tts!;
    final utteranceId = ++_utteranceId;
    final offset = _systemOffset;
    final text = _systemText.substring(offset);
    var started = false;
    bool current() =>
        _isCurrent(token) && utteranceId == _utteranceId && _usingSystem;
    tts.setStartHandler(() {
      if (current()) started = true;
    });
    tts.setCompletionHandler(() {
      if (current() && started) {
        _systemOffset = _systemText.length;
        _hasSource = false;
        _status.value = NarrationStatus.idle;
      }
    });
    tts.setProgressHandler((spoken, start, end, word) {
      if (current() && spoken == text) {
        started = true;
        _systemOffset = (offset + start).clamp(0, _systemText.length);
      }
    });
    tts.setErrorHandler((_) {
      if (current()) {
        _hasSource = false;
        _status.value = NarrationStatus.unavailable;
      }
    });
    await tts.setSpeechRate(0.45 * _speed);
    if (!current() || _paused) return;
    final result = await tts.speak(text, focus: true);
    if (!current()) {
      await tts.stop();
      return;
    }
    if (result == 0 || result == false) {
      _hasSource = false;
      _status.value = NarrationStatus.unavailable;
    } else if (_hasSource) {
      _status.value = NarrationStatus.playing;
    }
  }

  /// Returns playback duration at the selected speed; null means unavailable.
  Future<Duration?> speakOrPlayFeedItem({
    required String? rawQuestionId,
    required String question,
    required List<String> answers,
  }) =>
      _play(rawQuestionId: rawQuestionId, question: question, answers: answers);

  Future<void> speakQuestion({
    String? rawQuestionId,
    required String question,
    required List<String> answers,
  }) async {
    await _play(
      rawQuestionId: rawQuestionId,
      question: question,
      answers: answers,
    );
  }

  Future<Duration?> remainingPlaybackDuration() => _enqueue(() async {
    if (!_allowed || !_hasSource) return null;
    if (_usingSystem) return _systemRemaining();
    try {
      final duration = await _audioPlayer?.getDuration();
      final position = await _audioPlayer?.getCurrentPosition();
      if (duration == null || position == null || !_allowed || !_hasSource) {
        return null;
      }
      final remaining = (duration - position).inMicroseconds;
      return Duration(
        microseconds: (remaining.clamp(0, duration.inMicroseconds) / _speed)
            .round(),
      );
    } catch (_) {
      return null;
    }
  });

  Future<void> pause() {
    _paused = true;
    return _enqueue(() async {
      try {
        if (_hasSource) {
          if (_usingSystem) {
            _utteranceId++;
            await _tts?.stop();
          } else {
            await _audioPlayer?.pause();
          }
        }
      } catch (_) {}
    });
  }

  Future<void> resume() {
    if (!_paused) return Future<void>.value();
    _paused = false;
    return _enqueue(() async {
      if (!_allowed || !_hasSource || _paused) return;
      try {
        if (_usingSystem) {
          await _speakSystemTail(_activeRequestId);
        } else {
          await _audioPlayer?.resume();
        }
      } catch (_) {}
    });
  }

  /// App lifecycle pause is independent from a modal/card pause.
  Future<void> setAppActive(bool active) {
    if (_appActive == active) return Future<void>.value();
    _appActive = active;
    return _enqueue(() async {
      if (!_hasSource) return;
      if (!active) {
        if (_usingSystem) {
          _utteranceId++;
          try {
            await _tts?.stop();
          } catch (_) {}
        } else {
          try {
            await _audioPlayer?.pause();
          } catch (_) {}
        }
      } else if (_allowed && !_paused) {
        if (_usingSystem) {
          await _speakSystemTail(_activeRequestId);
        } else {
          try {
            await _audioPlayer?.resume();
          } catch (_) {}
        }
      }
    });
  }

  Future<void> stop() {
    final request = ++_activeRequestId;
    _utteranceId++;
    _hasSource = false;
    _status.value = NarrationStatus.idle;
    return _enqueue(() async {
      // Always stop both engines. Expose a failed handoff without throwing
      // into fire-and-forget stops used during navigation and disposal.
      var failed = false;
      try {
        await _audioPlayer?.stop();
      } catch (_) {
        failed = true;
      }
      try {
        await _tts?.stop();
      } catch (_) {
        failed = true;
      }
      if (failed && request == _activeRequestId && !_disposed) {
        _status.value = NarrationStatus.unavailable;
      }
    });
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _expiryTimer?.cancel();
    _premiumChanges.removeListener(_onPremiumChanged);
    if (_observeAuth) AuthService.instance.removeListener(_onAuthChanged);
    await stop();
    await _enqueue(() async {
      await _audioPlayer?.dispose();
    });
    _status.dispose();
  }
}
