import 'package:pdd_app/presentation/widgets/question_keyboard_shortcuts.dart';
import 'package:pdd_app/presentation/widgets/question_content_layout.dart';
import 'package:pdd_app/core/layout/app_content_frame.dart';
import 'package:pdd_app/data/services/achievement_award_service.dart';
import 'package:pdd_app/presentation/widgets/achievement_award_screen.dart';
import 'package:pdd_app/data/services/analytics/analytics_service.dart';
import 'package:pdd_app/data/services/usage_reporter.dart';

import 'dart:async';
import 'dart:ui' as ui;

import 'package:pdd_app/data/models/marathon_progress.dart';

import 'package:flutter/material.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/core/constants/question_swipe_motion.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/core/utils/question_number_strip_scroll.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/presentation/widgets/report_question_dialog.dart';
import 'package:pdd_app/presentation/widgets/completion_review_prompt.dart';
import 'package:pdd_app/data/models/ticket_category.dart';
import 'package:pdd_app/data/services/sound_effects_service.dart';
import 'package:pdd_app/data/services/tts_service.dart';
import 'package:pdd_app/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_app/presentation/widgets/question_image.dart';
import 'package:pdd_app/presentation/widgets/question_number_chip.dart';
import 'package:pdd_app/presentation/widgets/question_next_bottom_bar.dart';
import 'package:pdd_app/presentation/widgets/question_voice_toggle.dart';
import 'package:pdd_app/presentation/widgets/ai_explanation_sheet.dart';
import 'package:pdd_app/presentation/widgets/pdd_comment_text.dart';
import 'package:pdd_app/presentation/screens/training/training_result_screen.dart';

class TrainingScreen extends ConsumerStatefulWidget {
  final List<Map<String, dynamic>> questions;
  final String title;
  final bool isExam;
  final UsageFeature? usageFeature;
  final TicketCategory? marathonCategory;
  final MarathonProgress? marathonProgress;

  /// С какого вопроса открыть. Используется при возврате к незаконченной
  /// тренировке с главного экрана.
  final int startIndex;

  const TrainingScreen({
    super.key,
    required this.questions,
    required this.title,
    this.isExam = false,
    this.usageFeature,
    this.startIndex = 0,
    this.marathonCategory,
    this.marathonProgress,
  }) : assert(marathonProgress == null || marathonCategory != null);

  @override
  ConsumerState<TrainingScreen> createState() => _TrainingScreenState();
}

class _TrainingScreenState extends ConsumerState<TrainingScreen> {
  late List<int?> _savedChoices;
  int _currentIndex = 0;
  bool get _isAnswerSubmitted => _savedChoices[_currentIndex] != null;
  bool _isFavorite = false;
  bool _favoriteSaving = false;
  int _favoriteReadGeneration = 0;
  final List<int> _correctIndices = [];
  final List<int> _wrongIndices = [];
  bool _showHint = false;
  bool _finishing = false;
  bool _leaving = false;
  Future<void> _marathonWrite = Future.value();
  bool _marathonSaveFailed = false;
  bool get _isMarathon => widget.marathonCategory != null;
  TicketCategory get _category =>
      widget.marathonCategory ?? ref.read(appSettingsProvider).ticketCategory;
  int get _unlockedCount {
    if (!_isMarathon) return widget.questions.length;
    final first = _savedChoices.indexOf(null);
    return first < 0 ? widget.questions.length : first + 1;
  }

  String? _lastSpokenQuestionId;
  String? _lastSpokenLanguage;
  int _voiceScheduleGen = 0;
  late final PageController _pageController;
  late final TtsService _ttsService;
  final ScrollController _questionStripController = ScrollController();

  late final _awardService = ref.read(achievementAwardServiceProvider);

  @override
  void initState() {
    super.initState();
    if (widget.questions.isNotEmpty) unawaited(_awardService.startActivity());
    _ttsService = ref.read(ttsServiceProvider);
    if (widget.usageFeature != null) UsageReporter.track(widget.usageFeature!);
    _savedChoices =
        widget.marathonProgress?.restoreChoices(widget.questions) ??
        List<int?>.filled(widget.questions.length, null);
    _currentIndex =
        widget.marathonProgress?.resumeIndex(widget.questions) ??
        (widget.questions.isEmpty
            ? 0
            : widget.startIndex.clamp(0, widget.questions.length - 1));
    for (var i = 0; i < _savedChoices.length; i++) {
      final choice = _savedChoices[i];
      if (choice == null) continue;
      final correct =
          (widget.questions[i]['answers'] as List)[choice]['correct'] == true;
      (correct ? _correctIndices : _wrongIndices).add(i);
    }
    _pageController = PageController(initialPage: _currentIndex);
    _checkFavorite();
    _rememberPosition();
    scheduleScrollQuestionStripToCurrent(
      controller: _questionStripController,
      currentIndex: _currentIndex,
    );
  }

  /// Запоминает, на каком вопросе человек сейчас — чтобы главный экран мог
  /// предложить «Продолжить». Экзамен не запоминаем: там своя логика с
  /// таймером, и вернуться в середину экзамена нельзя.
  void _rememberPosition() {
    if (_isMarathon) {
      _saveMarathon();
      return;
    }
    if (widget.isExam || _isAllAnswered) return;
    final ids = widget.questions
        .map((q) => q['id'] as String? ?? '')
        .where((id) => id.isNotEmpty)
        .toList();
    if (ids.isEmpty) return;
    // Запуск новой тренировки затирает прошлую сессию сам собой — отдельная
    // кнопка «сбросить старую» не нужна.
    unawaited(
      ref
          .read(progressDataSourceProvider)
          .saveUnfinishedSession(
            title: widget.title,
            usageFeature: widget.usageFeature?.name,
            questionIds: ids,
            index: _currentIndex,
            category: ref.read(appSettingsProvider).ticketCategory,
          ),
    );
  }

  void _saveMarathon() {
    if (!_isMarathon || widget.questions.isEmpty) return;
    final source = ref.read(progressDataSourceProvider);
    final snapshot = MarathonProgress(
      questionOrder: [
        for (final question in widget.questions) question['id'] as String,
      ],
      answers: {
        for (var i = 0; i < _savedChoices.length; i++)
          if (_savedChoices[i] != null)
            widget.questions[i]['id'] as String: _savedChoices[i]!,
      },
      currentQuestionId: widget.questions[_currentIndex]['id'] as String,
    );
    _marathonWrite = _marathonWrite.then((_) async {
      try {
        await source.saveMarathon(widget.marathonCategory!, snapshot);
        _marathonSaveFailed = false;
      } catch (_) {
        _marathonSaveFailed = true;
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(appL10n.marathonSaveFailed)));
        }
      }
    });
  }

  void _onQuestionPageChanged(int i) {
    if (i < 0 || i >= _unlockedCount) return;
    _invalidateVoicePlayback();
    setState(() {
      _currentIndex = i;
      _showHint = false;
      _isFavorite = false;
    });
    _checkFavorite();
    _rememberPosition();
    scheduleScrollQuestionStripToCurrent(
      controller: _questionStripController,
      currentIndex: _currentIndex,
    );
  }

  Future<void> _checkFavorite() async {
    final generation = ++_favoriteReadGeneration;
    if (_currentIndex >= widget.questions.length) return;

    final index = _currentIndex;
    final question = widget.questions[index];
    final questionId = question['id'] as String? ?? '';
    if (questionId.isEmpty) {
      if (mounted && _currentIndex == index) {
        setState(() => _isFavorite = false);
      }
      return;
    }
    final dataSource = ref.read(progressDataSourceProvider);
    final TicketCategory category = _category;
    final favorite = await dataSource.isFavorite(questionId, category);

    if (mounted &&
        generation == _favoriteReadGeneration &&
        _currentIndex == index &&
        _category == category) {
      setState(() => _isFavorite = favorite);
    }
  }

  void _submitAnswer(int index) {
    if (_leaving || _finishing || _isAnswerSubmitted) return;
    final question = widget.questions[_currentIndex];
    final answers = question['answers'] as List;
    final isCorrect = answers[index]['correct'] as bool;
    final dataSource = ref.read(progressDataSourceProvider);
    final TicketCategory category = _category;

    setState(() {
      _savedChoices[_currentIndex] = index;
    });

    dataSource.saveAnswer(
      questionId: question['id'] as String,
      isCorrect: isCorrect,
      selectedAnswerIndex: index,
      category: category,
    );
    ref.read(appDataRefreshProvider.notifier).state++;
    _saveMarathon();

    if (isCorrect) {
      setState(() => _correctIndices.add(_currentIndex));
      HapticFeedbackHelper.success();
      SoundEffectsService.instance.playCorrect();
      _clearSessionIfComplete();
      return;
    }

    setState(() => _wrongIndices.add(_currentIndex));
    HapticFeedbackHelper.error();
    SoundEffectsService.instance.playIncorrect();
    _clearSessionIfComplete();
  }

  /// Когда отвечены все вопросы, тренировка больше не «незаконченная» —
  /// убираем карточку «Продолжить» с главной, чтобы она не звала обратно
  /// в уже пройденный набор.
  void _clearSessionIfComplete() {
    if (_isMarathon) return;
    if (widget.isExam) return;
    if (_savedChoices.any((c) => c == null)) return;
    unawaited(ref.read(progressDataSourceProvider).clearUnfinishedSession());
  }

  bool get _isAllAnswered => !_savedChoices.contains(null);

  /// Ищет следующий неотвеченный вопрос по кругу начиная от fromIndex
  int? _findNextUnansweredIndex([int? fromIndex]) {
    if (_isAllAnswered) return null;
    final start = fromIndex ?? _currentIndex;
    for (int i = 1; i <= widget.questions.length; i++) {
      final next = (start + i) % widget.questions.length;
      if (_savedChoices[next] == null) {
        return next;
      }
    }
    return null;
  }

  void _advanceQuestion() {
    final next = _findNextUnansweredIndex(_currentIndex);
    if (next != null) {
      _goToQuestion(next);
    } else if (_isAllAnswered) {
      _finishSession();
    }
  }

  void _goToQuestion(int index) {
    if (_leaving || _finishing) return;
    if (index < 0 || index >= _unlockedCount) return;
    if (index == _currentIndex) return;
    HapticFeedbackHelper.tap();
    _invalidateVoicePlayback();
    _pageController.animateToPage(
      index,
      duration: QuestionSwipeMotion.duration,
      curve: QuestionSwipeMotion.curve,
    );
  }

  /// Завершение набора: показываем итог.
  ///
  /// Экран результата — только для набора из нескольких вопросов. Разбор
  /// одной ошибки из «Работы над ошибками» — это один вопрос, и подводить
  /// по нему итог было бы издевательством.
  void _finishSession() async {
    if (_leaving || _finishing || !_isAllAnswered) return;
    _finishing = true;
    if (_isMarathon) {
      _saveMarathon();
      await _marathonWrite;
      if (!mounted) return;
      if (_marathonSaveFailed) {
        _finishing = false;
        return;
      }
    }
    _voiceScheduleGen++;
    // Озвучку останавливаем, но НЕ ждём: это обращение к плагину, и если он
    // не ответит, человек останется на последнем вопросе с нажатой кнопкой.
    // Прекращение речи — вспомогательное действие, переход от него зависеть
    // не должен.
    unawaited(_ttsService.stop());

    if (widget.questions.length < 2) {
      await showCompletionAchievementAwards(context, _awardService);
      if (!mounted) return;
      Navigator.of(context).pop();
      return;
    }

    final wrongQuestions = [for (final i in _wrongIndices) widget.questions[i]];
    AnalyticsService.instance.trackTrainingCompleted(
      mode: widget.usageFeature?.key ?? 'training',
      total: widget.questions.length,
      correct: _correctIndices.length,
      wrong: wrongQuestions.length,
      category: _category.name,
    );

    // pushReplacement: возвращаться из итога обратно в пройденные вопросы
    // незачем — «назад» должно вести к списку билетов или тем.
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => CompletionAchievementAwards(
          service: _awardService,
          resultBuilder: (_) => CompletionReviewPrompt(
            child: TrainingResultScreen(
              title: widget.title,
              total: widget.questions.length,
              correct: _correctIndices.length,
              wrongQuestions: wrongQuestions,
            ),
          ),
        ),
      ),
    );
  }

  void _nextQuestion() {
    HapticFeedbackHelper.tap();
    _advanceQuestion();
  }

  Future<void> _toggleFavorite() async {
    if (_favoriteSaving || _currentIndex >= widget.questions.length) return;
    final question = widget.questions[_currentIndex];
    final questionId = question['id'] as String? ?? '';
    if (questionId.isEmpty) return;

    HapticFeedbackHelper.select();
    final dataSource = ref.read(progressDataSourceProvider);
    final category = _category;
    setState(() => _favoriteSaving = true);
    ++_favoriteReadGeneration;
    try {
      await dataSource.toggleFavorite(questionId, category);
      if (!mounted) return;
      ref.read(appDataRefreshProvider.notifier).state++;
      // The user can navigate while the write is pending: refresh the page
      // that is visible now, including a return to the original question.
      await _checkFavorite();
    } finally {
      if (mounted) setState(() => _favoriteSaving = false);
    }
  }

  /// Открывает форму жалобы на вопрос. Данные вопроса подставляются сами.
  Future<void> _reportQuestion(Map<String, dynamic> question) async {
    HapticFeedbackHelper.tap();
    final topics = question['topic'];
    await showReportQuestionDialog(
      context: context,
      questionId: (question['variantId'] ?? question['id']) as String? ?? '',
      questionText: question['question'] as String?,
      ticketNumber: question['ticketNumber'] as int?,
      category: _category.name,
      topic: topics is List && topics.isNotEmpty ? '${topics.first}' : null,
      mode: widget.title,
    );
  }

  void _toggleHint() {
    HapticFeedbackHelper.tap();
    setState(() => _showHint = !_showHint);
  }

  void _invalidateVoicePlayback() {
    _voiceScheduleGen++;
    unawaited(_ttsService.stop());
  }

  void _stopVoiceAndPop([Object? result]) async {
    if (_leaving || _finishing) return;
    _leaving = true;
    _voiceScheduleGen++;
    if (_isMarathon) {
      _saveMarathon();
      await _marathonWrite;
      if (_marathonSaveFailed) {
        _leaving = false;
        return;
      }
    }
    // Navigation must finish even if the native audio plugin stops replying.
    unawaited(_ttsService.stop());
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  void _syncVoicePlayback({
    required String questionId,
    required String questionText,
    required List answers,
    required bool enabled,
  }) {
    if (!enabled) {
      _lastSpokenQuestionId = null;
      _invalidateVoicePlayback();
      return;
    }

    final language = ref.read(appSettingsProvider).effectiveLanguageCode;
    if (_lastSpokenQuestionId == questionId &&
        _lastSpokenLanguage == language) {
      return;
    }

    _lastSpokenQuestionId = questionId;
    _lastSpokenLanguage = language;
    final gen = ++_voiceScheduleGen;
    final capturedIndex = _currentIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || gen != _voiceScheduleGen) return;
      if (_currentIndex != capturedIndex) return;
      if (_isAnswerSubmitted) return;
      final q = widget.questions[_currentIndex];
      if ((q['id'] as String) != questionId) return;
      final settings = ref.read(appSettingsProvider);
      if (!settings.voiceEnabled ||
          settings.effectiveLanguageCode != language ||
          !ref.read(isPremiumProvider)) {
        return;
      }

      final answerTexts = answers
          .map((answer) => (answer as Map)['text'] as String)
          .toList();
      _ttsService.speakQuestion(
        rawQuestionId: questionId,
        question: questionText,
        answers: answerTexts,
      );
    });
  }

  @override
  void dispose() {
    _voiceScheduleGen++;
    unawaited(_ttsService.stop());
    _questionStripController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.questions.isEmpty) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (bool didPop, Object? result) {
          if (didPop) return;
          _stopVoiceAndPop(result);
        },
        child: AppContentFrame(
          maxWidth: AppContentFrame.catalogueWidth,
          child: Scaffold(
            appBar: AppBar(title: Text(widget.title)),
            body: Center(child: Text(appL10n.noQuestions)),
          ),
        ),
      );
    }

    final colors = AppColors.of(context);
    final appSettings = ref.watch(appSettingsProvider);
    final question = widget.questions[_currentIndex];
    final questionId = question['id'] as String;
    final answers = question['answers'] as List;
    final questionText = question['question'] as String;
    final comment = question['comment'] as String? ?? '';
    final isAnswered = _isAnswerSubmitted;
    final hasHint = comment.isNotEmpty;
    final voiceEnabled =
        appSettings.voiceEnabled && ref.watch(isPremiumProvider);
    final voiceShouldPlay = voiceEnabled && !isAnswered;

    _syncVoicePlayback(
      questionId: questionId,
      questionText: questionText,
      answers: answers,
      enabled: voiceShouldPlay,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) return;
        _stopVoiceAndPop(result);
      },
      child: QuestionKeyboardShortcuts(
        answerCount: answers.length,
        onAnswer: _submitAnswer,
        onPrevious: () => _goToQuestion(_currentIndex - 1),
        onNext: () => _goToQuestion(_currentIndex + 1),
        onExit: _stopVoiceAndPop,
        onConfirm: () {
          if (_leaving || _finishing) return;
          if (_isAnswerSubmitted) _nextQuestion();
        },
        child: AppContentFrame(
          maxWidth: AppContentFrame.catalogueWidth,
          child: Scaffold(
            backgroundColor: colors.background,
            extendBody: true,
            body: SafeArea(
              bottom: false,
              // Clip at the screen edge, but keep the scroll viewport and
              // floating action above the measured bottom bar.
              child: ClipRect(
                child: SafeArea(
                  top: false,
                  child: Stack(
                    children: [
                      _buildQuestionPager(context),
                      if (ref.watch(isPremiumProvider))
                        Positioned(
                          right: AppDimensions.screenPadding,
                          bottom: AppDimensions.screenPadding,
                          child: _buildAiFloatingButton(context, colors),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            bottomNavigationBar: _TrainingBar(
              bottom: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const QuestionKeyboardHint(training: true),
                  _buildBottomBar(context, hasHint: hasHint),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrainingQuestionPage(BuildContext context, int pageIndex) {
    final colors = AppColors.of(context);
    final question = widget.questions[pageIndex];
    final answers = question['answers'] as List;
    final questionText = question['question'] as String;
    final comment = question['comment'] as String? ?? '';
    final pddPoints = question['pddPoints'] as List? ?? [];
    final imagePath = question['image'] as String?;
    final hasImage =
        imagePath != null && imagePath.isNotEmpty && imagePath != 'no_image';
    final saved = _savedChoices[pageIndex];
    final pageAnswered = saved != null;
    final hasHint = comment.isNotEmpty;
    final showHintBlock =
        pageIndex == _currentIndex && _showHint && !pageAnswered && hasHint;
    final showCommentAfterAnswer = pageAnswered && hasHint;

    return QuestionContentLayout(
      clipBehavior: Clip.none,
      pageIndex: pageIndex,
      image: hasImage
          ? ClipRRect(
              borderRadius: BorderRadius.circular(AppDimensions.smallRadius),
              child: QuestionImage(assetPath: imagePath),
            )
          : null,
      question: Text(
        questionText,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: colors.primaryText,
          height: 1.35,
        ),
      ),
      answers: answers.asMap().entries.map((entry) {
        final index = entry.key;
        final answer = entry.value as Map;
        return Padding(
          padding: const EdgeInsets.only(bottom: AppDimensions.spacingM),
          child: _buildAnswerOption(
            context,
            questionIndex: pageIndex,
            index: index,
            text: answer['text'] as String,
            isCorrect: answer['correct'] as bool,
            showHint: showHintBlock,
          ),
        );
      }).toList(),
      explanation: [
        if (showHintBlock) ...[
          const SizedBox(height: AppDimensions.spacingL),
          _buildCommentCard(
            context,
            title: appL10n.hint,
            icon: Icons.lightbulb_outline,
            accentColor: colors.gold,
            comment: comment,
            pddPoints: pddPoints,
          ),
        ],
        if (showCommentAfterAnswer) ...[
          const SizedBox(height: AppDimensions.spacingL),
          _buildCommentCard(
            context,
            title: appL10n.comment,
            icon: Icons.lightbulb,
            accentColor: colors.gold,
            comment: comment,
            pddPoints: pddPoints,
          ),
        ],
      ],
      bottomSpace: 120,
    );
  }

  Widget _buildQuestionPager(BuildContext context) {
    // Paint the header last, so the scrolling pages pass underneath it.
    return Column(
      verticalDirection: VerticalDirection.up,
      children: [
        Expanded(
          child: PageView.builder(
            clipBehavior: Clip.none,
            controller: _pageController,
            itemCount: _unlockedCount,
            onPageChanged: _onQuestionPageChanged,
            itemBuilder: _buildTrainingQuestionPage,
          ),
        ),
        _TrainingBar(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildAppBar(context),
              SizedBox(
                height: 36,
                width: double.infinity,
                child: ClipRect(child: _buildQuestionNumbers(context)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAppBar(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screenPadding,
        vertical: AppDimensions.spacingM,
      ),
      child: Row(
        children: [
          AppChromeIconButton(
            icon: Icons.close_rounded,
            onTap: () {
              HapticFeedbackHelper.tap();
              _stopVoiceAndPop();
            },
          ),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryText,
                  ),
                ),
                Text(
                  appL10n.questionOfTotal(
                    _currentIndex + 1,
                    widget.questions.length,
                  ),
                  style: TextStyle(fontSize: 12, color: colors.secondaryText),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppDimensions.spacingM),
          const QuestionVoiceToggle(),
        ],
      ),
    );
  }

  Widget _buildQuestionNumbers(BuildContext context) {
    final colors = AppColors.of(context);
    return ListView.builder(
      controller: _questionStripController,
      scrollDirection: Axis.horizontal,
      primary: false,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screenPadding,
      ),
      itemCount: widget.questions.length,
      itemBuilder: (context, index) {
        final isCurrent = index == _currentIndex;
        final isCorrect = _correctIndices.contains(index);
        final isWrong = _wrongIndices.contains(index);

        final backgroundColor = isCurrent
            ? colors.accent
            : isCorrect
            ? colors.green
            : isWrong
            ? colors.red
            : colors.gray;

        return QuestionNumberChip(
          number: index + 1,
          backgroundColor: backgroundColor,
          muted: !isCurrent && !isCorrect && !isWrong,
          onTap: index < _unlockedCount ? () => _goToQuestion(index) : null,
        );
      },
    );
  }

  Widget _buildAnswerOption(
    BuildContext context, {
    required int questionIndex,
    required int index,
    required String text,
    required bool isCorrect,
    required bool showHint,
  }) {
    final colors = AppColors.of(context);
    final saved = _savedChoices[questionIndex];
    final isAnswered = saved != null;
    final isHinted = showHint && isCorrect && !isAnswered;
    final isSelected = saved == index;

    Color backgroundColor;
    Color textColor;

    if (isAnswered) {
      if (isCorrect) {
        backgroundColor = colors.green;
        textColor = AppColors.white;
      } else if (isSelected) {
        backgroundColor = colors.red;
        textColor = AppColors.white;
      } else {
        backgroundColor = colors.gray;
        textColor = colors.secondaryText;
      }
    } else {
      backgroundColor = colors.cardBackground;
      textColor = colors.primaryText;
    }

    final canTap = !isAnswered && questionIndex == _currentIndex;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: canTap ? () => _submitAnswer(index) : null,
        borderRadius: BorderRadius.circular(AppDimensions.smallRadius),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.all(AppDimensions.spacingL),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(AppDimensions.smallRadius),
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.smallRadius),
            border: Border.all(
              color: isHinted ? colors.green : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isAnswered
                      ? (isCorrect || isSelected
                            ? AppColors.white.withValues(alpha: 0.28)
                            : colors.gray)
                      : isHinted
                      ? colors.green
                      : colors.gray,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: isAnswered && isCorrect
                        ? const Icon(
                            Icons.check_rounded,
                            key: ValueKey('training_answer_check'),
                            color: AppColors.white,
                            size: 16,
                          )
                        : isSelected
                        ? const Icon(
                            Icons.close_rounded,
                            key: ValueKey('training_answer_close'),
                            color: AppColors.white,
                            size: 16,
                          )
                        : Text(
                            '${index + 1}',
                            key: ValueKey('training_answer_num_${index + 1}'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isHinted
                                  ? AppColors.white
                                  : colors.secondaryText,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: textColor,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCommentCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color accentColor,
    required String comment,
    required List<dynamic> pddPoints,
  }) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingL),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.smallRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accentColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingS),
          PddCommentText(comment),
          if (pddPoints.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.spacingM),
            Text(
              appL10n.pddPoints,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.secondaryText,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingXS),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: pddPoints.map((point) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.goldLightSurface,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    point.toString(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: colors.gold,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAiFloatingButton(BuildContext context, AppThemeColors colors) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedbackHelper.tap();
          final q = widget.questions[_currentIndex];
          final rawAnswers = q['answers'] as List? ?? [];
          final answers = rawAnswers
              .map((a) => (a as Map)['text']?.toString() ?? '')
              .toList();
          final correctIdx = rawAnswers.indexWhere(
            (a) =>
                a is Map && (a['correct'] == true || a['is_correct'] == true),
          );
          final comment = q['comment']?.toString() ?? '';
          AiExplanationSheet.show(
            context: context,
            questionId: q['id']?.toString() ?? 'q_$_currentIndex',
            questionText: q['question']?.toString() ?? '',
            answers: answers,
            correctAnswerIndex: correctIdx >= 0 ? correctIdx : 0,
            officialExplanation: comment,
          );
        },
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: colors.green,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: colors.green.withValues(alpha: 0.38),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, {required bool hasHint}) {
    final colors = AppColors.of(context);
    final isAnswered = _isAnswerSubmitted;
    final isAllComplete = _isAllAnswered;
    final questionId = _currentIndex < widget.questions.length
        ? widget.questions[_currentIndex]['id'] as String? ?? ''
        : '';

    if (isAnswered) {
      return QuestionNextBottomBar(
        backgroundColor: Colors.transparent,
        actionLabel: isAllComplete
            ? appL10n.finishButton
            : appL10n.nextQuestion,
        onAction: isAllComplete
            ? () {
                HapticFeedbackHelper.tap();
                _finishSession();
              }
            : _nextQuestion,
        isFavorite: _isFavorite,
        onToggleFavorite: _favoriteSaving ? null : _toggleFavorite,
        showFavorite: questionId.isNotEmpty,
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: hasHint ? _toggleHint : null,
                    style: ButtonStyle(
                      foregroundColor: WidgetStateProperty.all(colors.gold),
                      overlayColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.pressed) ||
                            states.contains(WidgetState.hovered) ||
                            states.contains(WidgetState.focused)) {
                          return colors.goldLightSurface;
                        }
                        return Colors.transparent;
                      }),
                      shape: WidgetStateProperty.all(
                        RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    icon: Icon(
                      _showHint ? Icons.lightbulb : Icons.lightbulb_outline,
                      color: colors.gold,
                    ),
                    label: Text(
                      _showHint ? appL10n.hideHint : appL10n.showHint,
                      style: TextStyle(color: colors.gold),
                    ),
                  ),
                ),
                if (questionId.isNotEmpty)
                  IconButton(
                    onPressed: _favoriteSaving ? null : _toggleFavorite,
                    icon: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        _isFavorite ? Icons.star : Icons.star_border,
                        key: ValueKey(_isFavorite),
                        color: _isFavorite ? colors.gold : colors.secondaryText,
                      ),
                    ),
                    tooltip: _isFavorite
                        ? appL10n.removeFromFavorites
                        : appL10n.addToFavorites,
                  ),
                IconButton(
                  onPressed: () =>
                      _reportQuestion(widget.questions[_currentIndex]),
                  icon: Icon(Icons.flag_outlined, color: colors.secondaryText),
                  tooltip: appL10n.reportQuestionTooltip,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Keep controls sharp and interactive. Only the backdrop extends past them.
class _TrainingBar extends StatelessWidget {
  const _TrainingBar({required this.child, this.bottom = false});

  final Widget child;
  final bool bottom;

  @override
  Widget build(BuildContext context) {
    final background = AppColors.of(context).background;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          // The footer already includes padding above its controls.
          top: bottom ? -AppDimensions.spacingXXL : 0,
          bottom: bottom ? 0 : -28,
          child: IgnorePointer(
            child: ClipRect(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: CustomPaint(painter: _TrainingFade(background, bottom)),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Fade the blurred layer back into the sharp page, then tint it for the theme.
/// drawPaint covers the entire clip, even if its edge lies between pixels.
class _TrainingFade extends CustomPainter {
  const _TrainingFade(this.background, this.bottom);

  final Color background;
  final bool bottom;

  static const _mask = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.67, 0.78, 0.90, 0.97, 1],
    colors: [
      Colors.black,
      Color(0xDD000000),
      Color(0x44000000),
      Color(0x06000000),
      Colors.transparent,
    ],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (bottom) {
      canvas.save();
      canvas.translate(0, size.height);
      canvas.scale(1, -1);
    }
    canvas.drawPaint(
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = _mask.createShader(rect),
    );
    final tint = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: const [0.32, 0.50, 0.65, 0.78, 0.92, 1],
      colors: [
        background,
        background.withValues(alpha: 0.96),
        background.withValues(alpha: 0.77),
        background.withValues(alpha: 0.52),
        background.withValues(alpha: 0.12),
        background.withValues(alpha: 0),
      ],
    );
    canvas.drawPaint(Paint()..shader = tint.createShader(rect));
    if (bottom) canvas.restore();
  }

  @override
  bool shouldRepaint(_TrainingFade oldDelegate) =>
      oldDelegate.background != background || oldDelegate.bottom != bottom;
}
