import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../catalog.dart';
import '../feed.dart';
import '../l10n/gen/serbia_strings.dart';
import '../platform.dart';
import 'controller.dart';
import 'feed_card.dart';
import 'premium.dart';
import 'theme.dart';

class SerbiaFeed extends StatefulWidget {
  const SerbiaFeed({super.key, required this.controller, this.active = true});

  final SerbiaController controller;
  final bool active;

  @override
  State<SerbiaFeed> createState() => _SerbiaFeedState();
}

class _SerbiaFeedState extends State<SerbiaFeed>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _random = Random();
  final _numbers = <String, (int, int)>{};
  late SerbiaFeedDeck _deck;
  late AnimationController _clock;
  late PageController _pages;
  late int _resetRevision;
  bool _appActive = true;
  bool _quiet = false;
  bool _paused = false;
  bool _dialog = false;
  bool _voice = false;
  bool _turning = false;
  bool _scrolling = false;
  bool _shuffledFromEdge = false;
  int _speechGeneration = 0;
  String? _narratedId;
  Timer? _advance;
  Timer? _midnight;
  bool _premiumOpen = false;
  late bool _lastPremium;

  bool _canRead(String id) =>
      _controller.billing.isPremium || _controller.store.canViewFeedCard(id);

  void _trackCurrent() {
    if (!_hasCards ||
        !widget.active ||
        !_appActive ||
        _controller.billing.isPremium) {
      return;
    }
    unawaited(
      _controller.store.markFeedCardViewed(_deck.current.id).catchError((
        Object error,
      ) {
        if (mounted && widget.active) _showSaveError();
      }),
    );
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    if (!_appActive || !widget.active) return;
    final now = _controller.now().toLocal();
    final nextDay = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(nextDay.difference(now), () {
      if (!mounted) return;
      setState(_trackCurrent);
      _resetClock();
      _maybeReadQuestion();
      _scheduleMidnight();
    });
  }

  Future<void> _openPremium() async {
    if (_premiumOpen) return;
    setState(() => _premiumOpen = true);
    _stopReading();
    _syncClock();
    try {
      await showSerbiaPremium(context, _controller);
    } finally {
      if (mounted) {
        setState(() => _premiumOpen = false);
        _syncClock();
        _maybeReadQuestion();
      }
    }
  }

  SerbiaController get _controller => widget.controller;
  bool get _hasCards => _deck.cards.isNotEmpty;
  bool get _clockAllowed =>
      _hasCards &&
      _canRead(_deck.current.id) &&
      !_premiumOpen &&
      widget.active &&
      _appActive &&
      !_quiet &&
      !_paused &&
      !_dialog &&
      !_voice &&
      !_scrolling;

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _appActive = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _resetRevision = _controller.store.resetRevision;
    _deck = _restoreDeck();
    _pages = PageController(initialPage: _deck.index);
    _clock = AnimationController(vsync: this)
      ..addStatusListener(_onClockStatus);
    for (final ticket in _controller.catalog.tickets) {
      for (final (index, question) in ticket.questions.indexed) {
        _numbers[question.id] = (ticket.number, index + 1);
      }
    }
    if (_hasCards) _clock.duration = serbiaFeedReadingTime(_deck.current);
    WidgetsBinding.instance.addObserver(this);
    _controller.addListener(_onProgressChanged);
    _lastPremium = _controller.billing.isPremium;
    _trackCurrent();
    _scheduleMidnight();
  }

  SerbiaFeedDeck _restoreDeck() => SerbiaFeedDeck.restore(
    questions: _controller.catalog.questions,
    training: _controller.progress.questions,
    stored: _controller.progress.feedState,
    random: _random,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _quiet =
        MediaQuery.accessibleNavigationOf(context) ||
        MediaQuery.disableAnimationsOf(context);
    _syncClock();
    _maybeReadQuestion();
  }

  @override
  void didUpdateWidget(covariant SerbiaFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != oldWidget.active) {
      if (!widget.active) _stopReading();
      _trackCurrent();
      _scheduleMidnight();
      _syncClock();
      _maybeReadQuestion();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() {
      _appActive = state == AppLifecycleState.resumed;
      if (!_appActive) _stopReading();
    });
    _trackCurrent();
    _scheduleMidnight();
    _syncClock();
    _maybeReadQuestion();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_onProgressChanged);
    _midnight?.cancel();
    _advance?.cancel();
    _stopReading();
    _clock.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _onProgressChanged() {
    final premium = _controller.billing.isPremium;
    if (_lastPremium != premium) {
      _lastPremium = premium;
      if (!premium) _stopReading();
      _trackCurrent();
      _syncClock();
      _maybeReadQuestion();
    }
    final revision = _controller.store.resetRevision;
    if (revision != _resetRevision) {
      _resetRevision = revision;
      _stopReading();
      _advance?.cancel();
      _narratedId = null;
      _deck = _restoreDeck();
      _trackCurrent();
      final previous = _pages;
      _pages = PageController(initialPage: _deck.index);
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
      _resetClock();
    }
    setState(() {});
  }

  void _onClockStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _clockAllowed) _record(null);
  }

  void _syncClock() {
    if (!_clockAllowed || _deck.responseFor(_deck.current.id) != null) {
      _clock.stop();
      if (!_clockAllowed) _advance?.cancel();
      return;
    }
    if (_clock.value < 1 && !_clock.isAnimating) _clock.forward();
  }

  void _resetClock() {
    _advance?.cancel();
    _clock.reset();
    if (_hasCards) _clock.duration = serbiaFeedReadingTime(_deck.current);
    _syncClock();
  }

  void _pageChanged(int index) {
    if (_deck.index == index || index >= _deck.cards.length) return;
    _stopReading();
    _narratedId = null;
    _controller.feedback();
    setState(() => _deck.index = index);
    _trackCurrent();
    _resetClock();
    _persist();
    _maybeReadQuestion();
  }

  bool _watchScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is ScrollStartNotification) {
      _scrolling = true;
      _shuffledFromEdge = false;
      _syncClock();
    } else if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null &&
        _deck.index == 0 &&
        notification.metrics.pixels <
            notification.metrics.minScrollExtent - 25 &&
        !_shuffledFromEdge) {
      _shuffledFromEdge = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.active && _deck.index == 0) _shuffle();
      });
    } else if (notification is ScrollEndNotification) {
      _scrolling = false;
      _syncClock();
      _maybeReadQuestion();
    }
    return false;
  }

  void _record(SerbiaAnswerSelection? selection, {String? expectedId}) {
    if (!widget.active ||
        !_appActive ||
        !_hasCards ||
        !_canRead(_deck.current.id) ||
        (expectedId != null && _deck.current.id != expectedId) ||
        !_deck.record(selection, at: DateTime.now())) {
      return;
    }
    final question = _deck.current;
    final correct = _deck.responseFor(question.id)!.isCorrect(question);
    _clock.stop();
    _stopReading();
    _controller.feedback(correct: correct);
    setState(() {});
    _persist();
    if (_clockAllowed) {
      _advance = Timer(Duration(milliseconds: correct ? 650 : 700), () {
        if (mounted && _clockAllowed && _deck.current.id == question.id) {
          _move(1);
        }
      });
    }
  }

  void _persist() {
    unawaited(_save(_deck.encode(), _resetRevision));
  }

  Future<void> _save(String state, int revision) async {
    try {
      await _controller.store.saveFeed(state, resetRevision: revision);
    } catch (_) {
      if (mounted && widget.active && revision == _resetRevision) {
        _showSaveError();
      }
    }
  }

  Future<void> _move(int step) async {
    if (!_hasCards || !_pages.hasClients || _turning || !widget.active) return;
    if (step > 0 && !_canRead(_deck.current.id)) return;
    final target = _deck.index + step;
    if (target < 0 || target >= _deck.cards.length) {
      _shuffle();
      return;
    }
    _turning = true;
    try {
      if (_quiet) {
        _pages.jumpToPage(target);
      } else {
        await _pages.animateToPage(
          target,
          duration: const Duration(milliseconds: 310),
          curve: Curves.fastOutSlowIn,
        );
      }
    } finally {
      _turning = false;
    }
  }

  void _shuffle() {
    _stopReading();
    _narratedId = null;
    setState(() => _deck.reshuffle(_controller.progress.questions, _random));
    _trackCurrent();
    if (_pages.hasClients) _pages.jumpToPage(0);
    _resetClock();
    _persist();
    _maybeReadQuestion();
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    _syncClock();
  }

  void _maybeReadQuestion() {
    if (!_clockAllowed ||
        !_controller.billing.isPremium ||
        !_controller.progress.settings.voiceEnabled ||
        _narratedId == _deck.current.id ||
        _deck.responseFor(_deck.current.id) != null) {
      return;
    }
    final id = _deck.current.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          _clockAllowed &&
          _deck.current.id == id &&
          _narratedId != id) {
        unawaited(_readQuestion(manual: false));
      }
    });
  }

  Future<void> _readQuestion({bool manual = true}) async {
    if (!_controller.billing.isPremium) {
      if (manual) await _openPremium();
      return;
    }
    if (_voice) {
      setState(_stopReading);
      _syncClock();
      return;
    }
    final question = _deck.current;
    final generation = ++_speechGeneration;
    _narratedId = question.id;
    setState(() => _voice = true);
    _syncClock();
    var spoken = false;
    try {
      spoken = await SerbiaPlatform.speak(
        [
          question.question,
          ...question.answers.map((answer) => answer.text),
        ].join('. '),
      );
    } catch (_) {
      // Some installed speech engines return an unexpected platform response.
    }
    if (!mounted || generation != _speechGeneration) return;
    setState(() => _voice = false);
    _syncClock();
    if (!spoken && manual) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SerbiaStrings.of(context).voiceUnavailable)),
      );
    }
  }

  void _stopReading() {
    if (!_voice) return;
    _speechGeneration++;
    _voice = false;
    unawaited(SerbiaPlatform.stopSpeaking());
  }

  void _viewerChanged(bool open) {
    if (!mounted) return;
    setState(() {
      _dialog = open;
      if (open) _stopReading();
    });
    _syncClock();
  }

  Future<void> _favorite(String id) async {
    _controller.feedback();
    try {
      await _controller.toggleFavorite(id);
    } catch (_) {
      if (mounted) _showSaveError();
    }
  }

  void _showSaveError() => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(SerbiaStrings.of(context).saveError)));

  String? _badge(SerbiaQuestion question, SerbiaStrings strings) {
    if (_numbers[question.id] case (final ticket, final position)) {
      return strings.feedTicketQuestion(ticket, position);
    }
    return question.topics.firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    if (!_hasCards) {
      return Center(
        child: EmptyState(
          icon: Icons.view_carousel_outlined,
          title: strings.feedEmpty,
        ),
      );
    }

    final current = _deck.current;
    final response = _deck.responseFor(current.id);
    final saved = _controller.progress.favorites.contains(current.id);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(1),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(-1),
      },
      child: Focus(
        canRequestFocus: widget.active,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Stack(
              children: [
                Positioned.fill(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: _watchScroll,
                    child: PageView.builder(
                      key: ObjectKey(_pages),
                      controller: _pages,
                      scrollDirection: Axis.vertical,
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      onPageChanged: _pageChanged,
                      itemCount: _canRead(current.id)
                          ? _deck.cards.length
                          : _deck.index + 1,
                      itemBuilder: (context, index) {
                        final question = _deck.cards[index];
                        final isCurrent = index == _deck.index && widget.active;
                        if (!_canRead(question.id)) {
                          return Center(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(
                                28,
                                12,
                                28,
                                78,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.style_outlined,
                                    size: 40,
                                    color: context.colors.accent,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    strings.premiumFeedLimit,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    strings.premiumFeedTomorrow,
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 18),
                                  FilledButton(
                                    onPressed: _openPremium,
                                    child: Text(strings.premiumOffer),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        return ExcludeSemantics(
                          excluding: !isCurrent,
                          child: SerbiaFeedCard(
                            key: ValueKey(question.id),
                            question: question,
                            badge: _badge(question, strings),
                            timer: isCurrent
                                ? _clock
                                : const AlwaysStoppedAnimation(0),
                            response: _deck.responseFor(question.id),
                            controls: isCurrent
                                ? _readerControls(strings)
                                : const SizedBox.shrink(),
                            onAnswer: (selection) =>
                                _record(selection, expectedId: question.id),
                            onEdge: isCurrent ? _move : null,
                            onViewerChanged: _viewerChanged,
                            quiet: _quiet,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _canRead(current.id)
                      ? _timingBar(current, response)
                      : const SizedBox.shrink(),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 17,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _action(
                        tooltip: _deck.index == 0
                            ? strings.feedShuffle
                            : strings.previousQuestion,
                        icon: _deck.index == 0
                            ? Icons.shuffle_rounded
                            : Icons.arrow_downward_rounded,
                        onTap: () => _move(-1),
                      ),
                      if (_canRead(current.id))
                        _action(
                          tooltip: _quiet
                              ? strings.next
                              : strings.feedSwipeHint,
                          icon: Icons.arrow_upward_rounded,
                          onTap: () => _move(1),
                        ),
                      if (_canRead(current.id))
                        _action(
                          tooltip: saved
                              ? strings.removeFavorite
                              : strings.saveQuestion,
                          icon: saved
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          selected: saved,
                          onTap: () => _favorite(current.id),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _readerControls(SerbiaStrings strings) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        tooltip: !_controller.billing.isPremium
            ? strings.premiumVoiceControl
            : (_voice ? strings.feedStopReading : strings.readQuestion),
        onPressed: _readQuestion,
        icon: Icon(
          _voice ? Icons.volume_off_outlined : Icons.volume_up_outlined,
        ),
      ),
      if (!_quiet)
        IconButton(
          tooltip: _paused ? strings.feedResume : strings.feedPause,
          onPressed: _togglePause,
          icon: Icon(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
        ),
    ],
  );

  Widget _action({
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
    bool selected = false,
  }) {
    final colors = context.colors;
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      style: IconButton.styleFrom(
        backgroundColor: selected ? colors.gold : colors.cardBackground,
        foregroundColor: selected ? Colors.white : colors.primaryText,
        minimumSize: const Size.square(48),
        side: BorderSide(color: selected ? Colors.transparent : colors.divider),
      ),
      icon: Icon(icon, size: 20),
    );
  }

  Widget _timingBar(SerbiaQuestion question, SerbiaFeedResponse? response) {
    final colors = context.colors;
    if (_quiet && response == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _clock,
          builder: (_, _) {
            final progress = 1 - _clock.value;
            final color = response != null
                ? (response.isCorrect(question) ? colors.green : colors.red)
                : progress > .3
                ? colors.accent
                : progress > .15
                ? colors.gold
                : colors.red;
            return LinearProgressIndicator(
              value: response != null ? 1 : progress,
              minHeight: 3.5,
              color: color,
              backgroundColor: colors.cardBackground.withValues(alpha: .5),
            );
          },
        ),
      ),
    );
  }
}
