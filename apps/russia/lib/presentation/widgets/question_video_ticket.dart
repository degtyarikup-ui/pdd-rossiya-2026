import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';
import 'package:pdd_app/data/models/ticket_category.dart';
import 'package:pdd_app/data/services/auth_service.dart';
import 'package:pdd_app/data/services/premium_service.dart';
import 'package:pdd_app/data/services/question_video_library.dart';
import 'package:pdd_app/data/services/question_video_cache.dart';
import 'package:pdd_app/data/sources/question_video_hints.dart';
import 'package:pdd_app/presentation/widgets/question_video_hint_button.dart';
import 'package:pdd_app/presentation/widgets/question_video_stage.dart';

final videoLibraryProvider = Provider<OpenVideoLibrary>(
  (_) => openVideoLibrary,
);

class QuestionVideoTicket extends ConsumerStatefulWidget {
  const QuestionVideoTicket({
    super.key,
    required this.category,
    required this.enabled,
    required this.count,
    required this.index,
    required this.idAt,
    required this.premium,
    required this.builder,
    this.onOpen,
    this.onReturn,
    this.onClosed,
    this.onExit,
  });

  final TicketCategory category;
  final int count, index;
  final String Function(int) idAt;
  final bool premium;
  final bool enabled;
  final Widget Function(BuildContext, QuestionVideoAction? video) builder;
  final Future<void> Function()? onOpen;
  final void Function({required bool completed})? onReturn;
  final VoidCallback? onClosed;
  final ValueChanged<Object?>? onExit;

  static bool hasVideo(BuildContext context, String id) =>
      context.dependOnInheritedWidgetOfExactType<_Lessons>()?.ids.contains(
        id,
      ) ??
      false;

  @override
  ConsumerState<QuestionVideoTicket> createState() => _TicketState();
}

class _Lessons extends InheritedWidget {
  const _Lessons(this.ids, {required super.child});
  final Set<String> ids;
  @override
  bool updateShouldNotify(_Lessons oldWidget) => !setEquals(ids, oldWidget.ids);
}

class _TicketState extends ConsumerState<QuestionVideoTicket>
    with WidgetsBindingObserver {
  final _auth = AuthService.instance;
  final _published = <String, QuestionVideoHint>{};
  final _checked = <String>{};
  List<String> _ids = const [];
  String? _owner;
  int _revision = -1;
  int _generation = 0;
  QuestionVideoLibrary? _library;
  bool _denied = false;
  Future<void>? _discovery;
  Timer? _retry;
  int _failures = 0;
  bool _foreground = true;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _retry?.cancel();
    if (_foreground) _lookupMissing();
  }

  void _lookupMissing() {
    if (!mounted ||
        !_foreground ||
        _library == null ||
        _denied ||
        _discovery != null ||
        !_ids.any((id) => !_checked.contains(id))) {
      return;
    }
    _retry?.cancel();
    _discovery = _discover(_generation);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _auth.addListener(_changed);
    _update(reset: true);
  }

  void _changed() {
    if (!mounted) return;
    setState(() => _update(reset: false));
  }

  @override
  void didUpdateWidget(QuestionVideoTicket oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update(
      reset:
          widget.enabled != oldWidget.enabled ||
          widget.premium != oldWidget.premium ||
          widget.category != oldWidget.category,
    );
  }

  bool _canLoad() =>
      mounted &&
      !_denied &&
      widget.premium &&
      _owner != null &&
      _auth.hasServerSession &&
      _revision == _auth.accountRevision &&
      _owner == _auth.currentUser?.id &&
      PremiumService.instance.isPremium;

  void _clear({bool purge = false}) {
    _generation++;
    _retry?.cancel();
    _failures = 0;
    _library?.dispose();
    _library = null;
    if (purge && _owner != null) {
      unawaited(QuestionVideoCache.clearAccount(_owner!));
    }
    _published.clear();
    _checked.clear();
    _discovery = null;
  }

  void _refused() {
    if (!mounted || _denied) return;
    setState(() {
      _denied = true;
      _clear(purge: true);
    });
    unawaited(PremiumService.instance.syncWithServer());
  }

  void _update({required bool reset}) {
    final owner = _auth.hasServerSession && widget.premium
        ? _auth.currentUser?.id
        : null;
    reset = reset || owner != _owner || _auth.accountRevision != _revision;
    if (reset) {
      _clear(purge: owner != _owner);
      _denied = false;
      _revision = _auth.accountRevision;
      _owner = owner;
      if (!kIsWeb && widget.enabled && widget.category == TicketCategory.ab) {
        _library = ref.read(videoLibraryProvider)(
          category: widget.category.name,
          premium: widget.premium,
          owner: owner,
          authorized: _canLoad,
          denied: _refused,
        );
      }
    }
    if (_library == null) return;
    final next = lessonWindow(widget.count, widget.index, widget.idAt);
    if (!reset && listEquals(_ids, next)) return;
    _ids = next;
    _prioritize();
    _lookupMissing();
  }

  void _prioritize() {
    _library?.cache?.select(
      _ids.map((id) => _published[id]).whereType<QuestionVideoHint>(),
    );
  }

  Future<void> _discover(int generation) async {
    try {
      while (mounted && _generation == generation) {
        final missing = _ids.where((id) => !_checked.contains(id)).toList();
        if (missing.isEmpty) break;
        final clips = await _library!.lookup(missing);
        if (!mounted || generation != _generation) return;
        _failures = 0;
        _checked.addAll(missing);
        if (clips.isNotEmpty) {
          setState(() {
            for (final clip in clips) {
              if (missing.contains(clip.id) &&
                  (!widget.premium || clip.digest != null)) {
                _published[clip.id] = clip;
              }
            }
          });
          _prioritize();
        }
      }
    } on Object {
      // An empty successful response is final. An unavailable catalogue is
      // retried for the current window only, never after a session change.
      if (!mounted || generation != _generation || _denied) return;
      const delays = [5, 15, 30, 60, 120];
      final seconds = delays[_failures.clamp(0, delays.length - 1)];
      _failures++;
      if (_foreground) {
        _retry = Timer(Duration(seconds: seconds), _lookupMissing);
      }
    } finally {
      if (generation == _generation) _discovery = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _auth.removeListener(_changed);
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.idAt(widget.index);
    return _Lessons(
      _published.keys.toSet(),
      child: QuestionVideoStage(
        clip: _published[current],
        premium: widget.premium,
        cache: _library?.cache,
        discovery: _discovery,
        builder: widget.builder,
        onOpen: widget.onOpen,
        onClosed: widget.onClosed,
        onExit: widget.onExit,
        onReturn: widget.onReturn,
      ),
    );
  }
}
