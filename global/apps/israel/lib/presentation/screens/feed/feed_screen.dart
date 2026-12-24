import 'package:pdd_israel/core/layout/app_content_frame.dart';
import 'package:pdd_israel/data/services/usage_reporter.dart';
import 'package:pdd_israel/data/services/achievement_award_service.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/data/models/feed_item.dart';
import 'package:pdd_israel/data/repositories/providers.dart';
import 'package:pdd_israel/data/services/premium_service.dart';
import 'package:pdd_israel/data/services/tts_service.dart';
import 'package:pdd_israel/presentation/screens/feed/widgets/feed_card.dart';
import 'package:pdd_israel/presentation/screens/feed/widgets/feed_streak_dialog.dart';
import 'package:pdd_israel/presentation/widgets/ai_explanation_sheet.dart';
import 'package:pdd_israel/presentation/widgets/ai_tutor_button.dart';
import 'package:pdd_israel/presentation/widgets/app_loading_indicator.dart';
import 'package:pdd_israel/presentation/widgets/premium_paywall_sheet.dart';
import 'package:pdd_israel/presentation/widgets/question_voice_toggle.dart';
import 'package:pdd_israel/presentation/widgets/question_next_bottom_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdd_israel/l10n/l10n.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const String _prefKeySwipeHintCount = 'feed_swipe_hint_count';

  late PageController _pageController;
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;

  int _currentIndex = 0;
  bool _isAiSheetOpen = false;
  bool _isVoiceSheetOpen = false;
  bool _isAppActive = true;
  late final TtsService _ttsService;
  int _swipeHintCount = 0;
  int _correctStreak = 0;
  final List<FeedItem> _items = [];
  final Map<String, int> _answeredChoices = {};
  final Set<int> _viewedIndices = {0};
  bool _isLoadingMore = false;
  bool _isRefreshing = false;

  final ValueNotifier<double> _timerProgressNotifier = ValueNotifier<double>(
    1.0,
  );
  final ValueNotifier<bool> _isCurrentAnsweredNotifier = ValueNotifier<bool>(
    false,
  );
  final ValueNotifier<bool> _isCurrentCorrectNotifier = ValueNotifier<bool>(
    false,
  );

  @override
  void initState() {
    super.initState();
    UsageReporter.track(UsageFeature.feed);
    _ttsService = ref.read(ttsServiceProvider);
    WidgetsBinding.instance.addObserver(this);
    _pageController = PageController();

    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);

    _bounceAnimation = Tween<double>(begin: 0.0, end: -7.0).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
    );

    _loadPreferences();
    _initFeed();
  }

  Future<void> _initFeed() async {
    try {
      final settings = ref.read(appSettingsProvider);
      final category = settings.ticketCategory;
      final lang = settings.effectiveLanguageCode;
      final repo = ref.read(feedRepositoryProvider);
      final initial = await repo.generateFeedItems(
        category: category,
        count: 60,
        lang: lang,
      );
      if (mounted && initial.isNotEmpty) {
        await ref.read(achievementAwardServiceProvider).startActivity();
      }
      if (mounted) {
        setState(() {
          _items.clear();
          _items.addAll(initial);
        });
      }
    } catch (e, stack) {
      debugPrint('FEED_DEBUG: Feed initialization failed: $e\n$stack');
    }
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final swipeCount = prefs.getInt(_prefKeySwipeHintCount) ?? 0;
      if (mounted) {
        setState(() {
          _swipeHintCount = swipeCount;
        });
      }
    } catch (_) {}
  }

  Future<void> _incrementSwipeHintCount() async {
    if (_swipeHintCount < 3) {
      _swipeHintCount++;
      if (mounted) setState(() {});
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_prefKeySwipeHintCount, _swipeHintCount);
      } catch (_) {}
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    setState(() => _isAppActive = state == AppLifecycleState.resumed);
  }

  @override
  void deactivate() {
    _ttsService.stop();
    super.deactivate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ttsService.stop();
    _pageController.dispose();
    _bounceController.dispose();
    _timerProgressNotifier.dispose();
    _isCurrentAnsweredNotifier.dispose();
    _isCurrentCorrectNotifier.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    HapticFeedbackHelper.select();
    _ttsService.stop().ignore();

    if (index > _currentIndex && !_viewedIndices.contains(index)) {
      if (!PremiumService.instance.canAccessFeed) {
        _pageController.jumpToPage(_currentIndex);
        PremiumPaywallSheet.show(context, source: 'feed_limit');
        return;
      }
      _viewedIndices.add(index);
    }

    if (_isCurrentAnsweredNotifier.value && !_isCurrentCorrectNotifier.value) {
      _incrementSwipeHintCount();
    }

    setState(() => _currentIndex = index);

    if (index < _items.length) {
      final item = _items[index];
      if (_answeredChoices.containsKey(item.id)) {
        final chosen = _answeredChoices[item.id]!;
        _isCurrentAnsweredNotifier.value = true;
        _isCurrentCorrectNotifier.value = (chosen == item.correctAnswerIndex);
        _timerProgressNotifier.value = 1.0;
      } else {
        _isCurrentAnsweredNotifier.value = false;
        _isCurrentCorrectNotifier.value = false;
        _timerProgressNotifier.value = 1.0;
      }
    }

    if (index >= _items.length - 4 && !_isLoadingMore) {
      _loadMoreItems();
    }
  }

  Future<void> _loadMoreItems() async {
    _isLoadingMore = true;
    try {
      final settings = ref.read(appSettingsProvider);
      final category = settings.ticketCategory;
      final lang = settings.effectiveLanguageCode;
      final repo = ref.read(feedRepositoryProvider);
      final currentIds = _items
          .map((i) => i.rawQuestionId ?? i.id)
          .where((id) => id.isNotEmpty)
          .toSet();
      final newItems = await repo.generateFeedItems(
        category: category,
        count: 40,
        excludeQuestionIds: currentIds,
        lang: lang,
      );
      if (mounted && newItems.isNotEmpty) {
        setState(() {
          _items.addAll(newItems);
        });
      }
    } catch (_) {
    } finally {
      _isLoadingMore = false;
    }
  }

  Future<void> _refreshFeed() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    HapticFeedbackHelper.success();

    try {
      final settings = ref.read(appSettingsProvider);
      final category = settings.ticketCategory;
      final lang = settings.effectiveLanguageCode;
      final repo = ref.read(feedRepositoryProvider);
      final newItems = await repo.generateFeedItems(
        category: category,
        count: 50,
        lang: lang,
      );

      if (mounted) {
        setState(() {
          _items.clear();
          _answeredChoices.clear();
          _items.addAll(newItems);
          _currentIndex = 0;
        });

        _isCurrentAnsweredNotifier.value = false;
        _isCurrentCorrectNotifier.value = false;
        _timerProgressNotifier.value = 1.0;

        if (_pageController.hasClients) {
          _pageController.jumpToPage(0);
        }
      }
    } catch (e) {
      debugPrint('FeedScreen: refresh error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  void _autoNext() {
    if (_isCurrentAnsweredNotifier.value && !_isCurrentCorrectNotifier.value) {
      _incrementSwipeHintCount();
    }
    if (!PremiumService.instance.canAccessFeed) {
      PremiumPaywallSheet.show(context, source: 'feed_limit');
      return;
    }
    if (_currentIndex < _items.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.fastOutSlowIn,
      );
    }
  }

  void _previousPage() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.fastOutSlowIn,
      );
    } else if (_currentIndex == 0) {
      _refreshFeed();
    }
  }

  void _checkStreakMilestone(int streak) {
    final milestone = FeedStreakMilestone.forCount(streak);
    if (milestone != null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          FeedStreakDialog.show(context, milestone);
        }
      });
    }
  }

  Future<void> _openAiChatForCurrentItem(FeedItem currentItem) async {
    if (_isAiSheetOpen) return;
    final index = _currentIndex;
    setState(() => _isAiSheetOpen = true);
    try {
      await AiExplanationSheet.show(
        context: context,
        isCurrent: () =>
            mounted &&
            _currentIndex == index &&
            index < _items.length &&
            _items[index].id == currentItem.id,
        questionId: currentItem.rawQuestionId ?? currentItem.id,
        questionText: currentItem.questionText,
        answers: currentItem.answers,
        correctAnswerIndex: currentItem.correctAnswerIndex,
        officialExplanation: currentItem.explanation,
      );
    } finally {
      if (mounted) setState(() => _isAiSheetOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(
      appSettingsProvider.select((s) => s.effectiveLanguageCode),
      (previous, next) {
        if (previous != null && previous != next) {
          _refreshFeed();
        }
      },
    );

    final colors = AppColors.of(context);
    final feedAsync = ref.watch(feedItemsProvider);

    if (_items.isEmpty) {
      return feedAsync.when(
        loading: () => Scaffold(
          backgroundColor: colors.homeScreenBackground,
          body: const Center(child: AppLoadingIndicator()),
        ),
        error: (err, stack) => Scaffold(
          backgroundColor: colors.homeScreenBackground,
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  appL10n.feedLoadFailed,
                  style: TextStyle(color: colors.secondaryText, fontSize: 16),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () {
                    _initFeed();
                    final _ = ref.refresh(feedItemsProvider);
                  },
                  child: Text(appL10n.studyRetry),
                ),
              ],
            ),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return AppContentFrame(
              maxWidth: AppContentFrame.compactWidth,
              child: Scaffold(
                backgroundColor: colors.homeScreenBackground,
                body: Center(
                  child: Text(
                    appL10n.feedEmpty,
                    style: TextStyle(color: colors.secondaryText),
                  ),
                ),
              ),
            );
          }
          if (_items.isEmpty) {
            _items.addAll(items);
          }
          return _buildFeedContent(context, _items, colors);
        },
      );
    }

    return _buildFeedContent(context, _items, colors);
  }

  Widget _buildVoiceControl() => QuestionVoiceToggle(
    compact: true,
    onSheetVisibilityChanged: (visible) {
      if (mounted) setState(() => _isVoiceSheetOpen = visible);
    },
  );

  // A card may publish its initial timer while PageView is laying out a new
  // child. Its sibling footer can only repaint after that frame has finished.
  void _updateFooter(int index, VoidCallback update) {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _currentIndex == index) update();
      });
    } else {
      update();
    }
  }

  Widget _buildFeedContent(
    BuildContext context,
    List<FeedItem> displayItems,
    AppThemeColors colors,
  ) {
    final settings = ref.watch(appSettingsProvider);
    final voiceEnabled =
        settings.voiceEnabled && ref.watch(practiceAccessProvider);
    final isPaused =
        _isAiSheetOpen || _isVoiceSheetOpen || !_isAppActive || _isRefreshing;
    final currentItem = _currentIndex < displayItems.length
        ? displayItems[_currentIndex]
        : displayItems.first;

    return AppContentFrame(
      maxWidth: AppContentFrame.compactWidth,
      child: Scaffold(
        backgroundColor: colors.homeScreenBackground,
        body: Column(
          children: [
            Expanded(
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (_currentIndex == 0 && !_isRefreshing) {
                    if (notification is OverscrollNotification &&
                        notification.overscroll < -15) {
                      _refreshFeed();
                      return true;
                    }
                  }
                  return false;
                },
                child: PageView.builder(
                  controller: _pageController,
                  scrollDirection: Axis.vertical,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  onPageChanged: _onPageChanged,
                  itemCount: displayItems.length,
                  itemBuilder: (context, index) {
                    final item = displayItems[index];
                    return FeedCard(
                      key: ValueKey(
                        '${item.id}_${index}_${settings.effectiveLanguageCode}',
                      ),
                      item: item,
                      voiceControl: _buildVoiceControl(),
                      isCurrent: index == _currentIndex,
                      voiceEnabled: voiceEnabled,
                      voiceSpeed: settings.voiceSpeed,
                      isPaused: isPaused,
                      initialSelectedAnswerIndex: _answeredChoices[item.id],
                      onAnswerRecorded: (selectedIdx) {
                        _answeredChoices[item.id] = selectedIdx;
                        if (selectedIdx == item.correctAnswerIndex) {
                          _correctStreak++;
                          _checkStreakMilestone(_correctStreak);
                        } else {
                          _correctStreak = 0;
                        }
                      },
                      onAutoNext: _autoNext,
                      onPrevious: _previousPage,
                      onTimerTick: (progress, _) => _updateFooter(index, () {
                        _timerProgressNotifier.value = progress;
                      }),
                      onAnswerStateChanged: (isAnswered, isCorrect) =>
                          _updateFooter(index, () {
                            _isCurrentAnsweredNotifier.value = isAnswered;
                            _isCurrentCorrectNotifier.value = isCorrect;
                          }),
                    );
                  },
                ),
              ),
            ),

            // Keep the controls outside the scrollable answers, even in RTL.
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.screenPadding,
                vertical: AppDimensions.spacingS,
              ),
              child: Row(
                children: [
                  Expanded(child: _buildCaption(currentItem, colors)),
                  const SizedBox(width: AppDimensions.spacingS),
                  if (currentItem.rawQuestionId case final id?) ...[
                    Consumer(
                      builder: (context, ref, _) {
                        final favorite = ref.watch(
                          favoriteQuestionProvider(id),
                        );
                        return QuestionFavoriteButton(
                          size: 44,
                          isFavorite: favorite.value ?? false,
                          onPressed: () async {
                            HapticFeedbackHelper.tap();
                            final category = ref
                                .read(appSettingsProvider)
                                .ticketCategory;
                            final ds = ref.read(progressDataSourceProvider);
                            await ds.toggleFavorite(id, category);
                            ref.read(appDataRefreshProvider.notifier).state++;
                          },
                        );
                      },
                    ),
                    const SizedBox(width: AppDimensions.spacingS),
                  ],
                  AiTutorButton(
                    size: 44,
                    onPressed: () => _openAiChatForCurrentItem(currentItem),
                  ),
                ],
              ),
            ),
            _buildBottomTimingBar(colors),
          ],
        ),
      ),
    );
  }

  Widget _buildCaption(FeedItem item, AppThemeColors colors) {
    return ValueListenableBuilder<bool>(
      valueListenable: _isCurrentAnsweredNotifier,
      builder: (context, isAnswered, _) => ValueListenableBuilder<bool>(
        valueListenable: _isCurrentCorrectNotifier,
        builder: (context, isCorrect, _) {
          if (_swipeHintCount >= 3 || !isAnswered || isCorrect) {
            return Row(
              children: [
                if (item.isAiSmart) ...[
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 16,
                    color: colors.accent,
                  ),
                  const SizedBox(width: 4),
                ],
                if (item.badgeText case final badge?)
                  Flexible(
                    child: Text(
                      badge,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                        color: colors.secondaryText,
                      ),
                    ),
                  ),
              ],
            );
          }
          return Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: colors.white,
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () {
                HapticFeedbackHelper.tap();
                _incrementSwipeHintCount();
                _autoNext();
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: Text(appL10n.feedSwipeHint, maxLines: 2)),
                  const SizedBox(width: 6),
                  AnimatedBuilder(
                    animation: _bounceAnimation,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(
                        0,
                        MediaQuery.disableAnimationsOf(context)
                            ? 0
                            : _bounceAnimation.value * .55,
                      ),
                      child: child,
                    ),
                    child: const Icon(Icons.arrow_upward_rounded, size: 18),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBottomTimingBar(AppThemeColors colors) {
    return IgnorePointer(
      child: ValueListenableBuilder<bool>(
        valueListenable: _isCurrentAnsweredNotifier,
        builder: (context, isAnswered, _) {
          return ValueListenableBuilder<bool>(
            valueListenable: _isCurrentCorrectNotifier,
            builder: (context, isCorrect, _) {
              return ValueListenableBuilder<double>(
                valueListenable: _timerProgressNotifier,
                builder: (context, progress, _) {
                  Color barColor;
                  if (isAnswered) {
                    barColor = isCorrect ? colors.green : colors.red;
                  } else if (progress > 0.3) {
                    barColor = colors.accent;
                  } else if (progress > 0.15) {
                    barColor = colors.gold;
                  } else {
                    barColor = colors.red;
                  }

                  return SizedBox(
                    height: 3.5,
                    child: LinearProgressIndicator(
                      value: (isAnswered) ? 1.0 : progress,
                      backgroundColor: colors.cardBackground.withValues(
                        alpha: 0.5,
                      ),
                      valueColor: AlwaysStoppedAnimation<Color>(barColor),
                      minHeight: 3.5,
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
