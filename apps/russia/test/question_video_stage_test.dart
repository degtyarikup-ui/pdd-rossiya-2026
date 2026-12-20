import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'helpers/video_library.dart';
import 'package:pdd_app/data/sources/question_video_hints.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/ai_tutor_button.dart';
import 'package:pdd_app/presentation/widgets/question_floating_actions.dart';
import 'package:pdd_app/presentation/widgets/question_action_icon.dart';
import 'package:pdd_app/presentation/widgets/question_next_bottom_bar.dart';
import 'package:pdd_app/presentation/widgets/question_video_hint_button.dart';
import 'package:pdd_app/presentation/widgets/question_video_stage.dart';
import 'package:pdd_app/presentation/widgets/question_video_scene.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

// The real video_player controller sees the same initialization and completion
// events as a native decoder. Only the platform texture is replaced.
class TestDecoder extends VideoPlayerPlatform {
  final events = <StreamController<VideoEvent>>[];
  final sources = <String>[];
  final plays = <int>[];
  final positions = <Duration>[];
  final pauses = <int>[];
  bool automatic = true;

  @override
  Future<void> init() async {}
  @override
  Future<int> create(DataSource source) async {
    final id = events.length;
    sources.add(source.uri!);
    events.add(StreamController<VideoEvent>());
    if (automatic) ready();
    return id;
  }

  void ready() => events.last.add(
    VideoEvent(
      eventType: VideoEventType.initialized,
      duration: const Duration(seconds: 15),
      size: const Size(1440, 1080),
    ),
  );
  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => events[playerId].stream;
  @override
  Future<void> dispose(int playerId) async => events[playerId].close();
  @override
  Future<void> play(int playerId) async => plays.add(playerId);
  @override
  Future<void> pause(int playerId) async => pauses.add(playerId);
  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Future<void> setVolume(int playerId, double volume) async {}
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<void> seekTo(int playerId, Duration position) async =>
      positions.add(position);
  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;
  @override
  Widget buildView(int playerId) => const SizedBox.expand();
}

void main() {
  final clip = lesson(true);
  test(
    'Only common scene layers are bundled. Video comes from the active catalog.',
    () {
      expect(
        Directory(
          QuestionVideoHint.directory,
        ).listSync().where((f) => f.path.endsWith('.mp4')),
        isEmpty,
      );
      for (final file in [
        QuestionVideoScene.poster.assetName,
        for (final dark in [false, true])
          QuestionVideoScene.studio(dark).assetName,
      ]) {
        expect(File(file).lengthSync(), greaterThan(1000));
      }
    },
  );
  late TestDecoder decoder;
  late VideoPlayerPlatform saved;
  setUp(() {
    saved = VideoPlayerPlatform.instance;
    VideoPlayerPlatform.instance = decoder = TestDecoder();
    updateAppLocale(const Locale('ru'));
  });
  tearDown(() => VideoPlayerPlatform.instance = saved);
  Future<void> mount(
    WidgetTester tester, {
    bool dark = false,
    bool match = true,
    bool reduce = false,
    bool premium = true,
    Future<void> Function()? onOpen,
    void Function({required bool completed})? onReturn,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(
            size: tester.view.physicalSize / tester.view.devicePixelRatio,
            disableAnimations: reduce,
          ),
          child: QuestionVideoStage(
            clip: match ? clip : null,
            cache: VideoCacheFixture(),
            premium: premium,
            onOpen: onOpen,
            onReturn: onReturn,
            builder: (context, play) => Scaffold(
              body: ListView.builder(
                itemCount: 50,
                itemBuilder: (_, i) => ListTile(title: Text('item $i')),
              ),
              floatingActionButtonLocation: QuestionFloatingActions.location,
              floatingActionButton: QuestionFloatingActions(
                videoButton: play == null
                    ? null
                    : QuestionVideoHintButton(action: play),
                onTutorPressed: () {},
                tutorLocked: !premium,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  final play = find.byType(QuestionVideoHintButton);
  final pose = find.byKey(const ValueKey('question-phone'));
  double scale(WidgetTester tester) =>
      tester.widget<Transform>(pose).transform.entry(0, 0);
  Future<void> open(WidgetTester tester) async {
    await tester.tap(play);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
  }

  testWidgets(
    'A fast press springs back without delaying or repeating the action',
    (tester) async {
      var taps = 0;
      Future<void> show({bool reduce = false}) => tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduce),
            child: Scaffold(
              floatingActionButtonLocation: QuestionFloatingActions.location,
              floatingActionButton: QuestionFloatingActions(
                videoButton: QuestionVideoHintButton(
                  action: (locked: false, onTap: () => taps++),
                ),
                onTutorPressed: () {},
              ),
              bottomNavigationBar: QuestionNextBottomBar.hint(
                expanded: false,
                onToggleHint: null,
                isFavorite: false,
                onToggleFavorite: null,
                showFavorite: true,
              ),
            ),
          ),
        ),
      );

      double buttonScale(Finder button) {
        final surface = find.descendant(
          of: button,
          matching: find.byType(Material),
        );
        return tester
            .renderObject<RenderBox>(surface)
            .getTransformTo(null)
            .entry(0, 0);
      }

      await show();
      final slot = tester.getRect(play);
      await tester.tap(play);
      expect(taps, 1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(buttonScale(play), closeTo(.93, .001));
      expect(tester.getRect(play), slot);
      await tester.pump(const Duration(milliseconds: 136));
      expect(buttonScale(play), inExclusiveRange(1, 1.015));
      await tester.pumpAndSettle();
      expect(buttonScale(play), 1);

      final touch = await tester.startGesture(tester.getCenter(play));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 42));
      expect(buttonScale(play), lessThan(1));
      await touch.cancel();
      await tester.pumpAndSettle();
      expect(buttonScale(play), 1);
      expect(taps, 1);

      final star = find.byType(QuestionFavoriteButton);
      final disabled = await tester.startGesture(tester.getCenter(star));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      expect(buttonScale(star), 1);
      await disabled.up();
      await show(reduce: true);
      await tester.tap(play);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(buttonScale(play), 1);
      expect(taps, 2);
    },
  );

  testWidgets('Toggling the hint keeps the label and controls in place', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    for (final (width, locked) in <(double, bool?)>[
      (320, true),
      (360, true),
      (390, false),
      (448, true),
      (448, null),
    ]) {
      tester.view.physicalSize = Size(width, 800);
      for (final dark in [false, true]) {
        var expanded = false;
        var saved = false;
        await tester.pumpWidget(
          MaterialApp(
            themeAnimationDuration: Duration.zero,
            theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
            home: Scaffold(
              floatingActionButtonLocation: QuestionFloatingActions.location,
              floatingActionButton: QuestionFloatingActions(
                videoButton: locked == null
                    ? null
                    : QuestionVideoHintButton(
                        action: (locked: locked, onTap: () {}),
                      ),
                onTutorPressed: () {},
                tutorLocked: locked == true,
              ),
              bottomNavigationBar: StatefulBuilder(
                builder: (_, setState) => QuestionNextBottomBar.hint(
                  expanded: expanded,
                  onToggleHint: () => setState(() => expanded = !expanded),
                  isFavorite: saved,
                  onToggleFavorite: () => setState(() => saved = !saved),
                  showFavorite: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final text = find.text(appL10n.hint);
        final button = find.byType(TextButton);
        final colors = AppColors.of(tester.element(button));
        final labelRect = tester.getRect(text);
        final starRect = tester.getRect(find.byType(QuestionFavoriteButton));
        final videoRect = locked == null ? null : tester.getRect(play);
        for (final open in [false, true, false]) {
          expect(expanded, open);
          final bulb = tester.widget<QuestionActionIcon>(
            find.descendant(
              of: button,
              matching: find.byType(QuestionActionIcon),
            ),
          );
          expect(bulb.color, open ? colors.white : colors.primaryText);
          expect(tester.getRect(text), labelRect);
          expect(tester.getRect(find.byType(QuestionFavoriteButton)), starRect);
          if (videoRect != null) expect(tester.getRect(play), videoRect);
          expect(find.text(appL10n.hideHint), findsNothing);
          expect(find.text(appL10n.showHint), findsNothing);
          expect(
            tester.getSemantics(button).label,
            open ? appL10n.hideHint : appL10n.showHint,
          );
          final style = tester.widget<TextButton>(button).style!;
          expect(
            style.backgroundColor!.resolve({}),
            open ? colors.accent : colors.gray,
          );
          expect(
            tester
                .widgetList<QuestionActionIcon>(find.byType(QuestionActionIcon))
                .map((icon) => icon.symbol),
            [
              QuestionSymbol.hint,
              QuestionSymbol.favorite,
              if (locked != null) QuestionSymbol.video,
            ],
          );
          await tester.tap(button);
          await tester.pumpAndSettle();
        }
        final star = find.byType(QuestionFavoriteButton);
        for (final selected in [false, true]) {
          final surface = tester.widget<Material>(
            find.descendant(of: star, matching: find.byType(Material)),
          );
          final icon = tester.widget<QuestionActionIcon>(
            find.descendant(
              of: star,
              matching: find.byType(QuestionActionIcon),
            ),
          );
          expect(surface.color, selected ? colors.gold : colors.gray);
          expect(icon.color, selected ? colors.white : colors.primaryText);
          expect(icon.filled, selected);
          await tester.tap(star);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 80));
          final glyph = find.descendant(
            of: star,
            matching: find.byType(QuestionActionIcon),
          );
          // Measure the pop relative to the shrinking button, not the screen.
          final background = tester.renderObject<RenderBox>(
            find.descendant(of: star, matching: find.byType(Material)),
          );
          final matrix = tester
              .renderObject<RenderBox>(glyph)
              .getTransformTo(background);
          expect(matrix.entry(0, 0), inInclusiveRange(1.14, 1.16));
          await tester.pumpAndSettle();
        }
      }
    }
  });

  testWidgets(
    'A narrow question keeps both hints and the star reachable even with large text',
    (tester) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      var taps = 0;
      for (final scale in [1.0, 1.8]) {
        for (final locked in [false, true]) {
          final video = (
            locked: locked,
            onTap: () {
              taps++;
            },
          );
          for (final answered in [false, true]) {
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightTheme,
                home: MediaQuery(
                  data: MediaQueryData(
                    size: const Size(320, 640),
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: Scaffold(
                    floatingActionButtonLocation:
                        QuestionFloatingActions.location,
                    floatingActionButton: QuestionFloatingActions(
                      videoButton: QuestionVideoHintButton(action: video),
                      onTutorPressed: () {},
                      tutorLocked: locked,
                    ),
                    bottomNavigationBar: answered
                        ? QuestionNextBottomBar(
                            actionLabel: appL10n.nextQuestion,
                            onAction: () {},
                            isFavorite: false,
                            onToggleFavorite: () {},
                          )
                        : QuestionNextBottomBar.hint(
                            expanded: false,
                            onToggleHint: () {},
                            isFavorite: false,
                            showFavorite: true,
                            onToggleFavorite: () {},
                          ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.text('PRO'), locked ? findsNWidgets(2) : findsNothing);
            expect(
              find.byType(QuestionFavoriteButton).hitTestable(),
              findsOneWidget,
            );
            expect(tester.getSize(play), const Size.square(52));
            expect(
              tester.getSize(
                find.descendant(
                  of: play,
                  matching: find.byType(QuestionActionIcon),
                ),
              ),
              Size.square(locked ? 21 : 26),
            );
            final tutor = find.byType(AiTutorButton);
            expect(tutor, findsOneWidget);
            final favourite = find.byType(QuestionFavoriteButton);
            expect(tester.getCenter(play).dx, tester.getCenter(favourite).dx);

            expect(
              tester.getRect(favourite).top - tester.getRect(tutor).bottom,
              closeTo(24, .001),
            );

            expect(tester.getSize(play), tester.getSize(tutor));
            expect(
              tester.getCenter(play).dx,
              closeTo(tester.getCenter(tutor).dx, .001),
            );
            expect(
              tester.getTopLeft(tutor).dy - tester.getBottomLeft(play).dy,
              closeTo(8, .001),
            );
            expect(tutor.hitTestable(), findsOneWidget);
            expect(
              find.descendant(
                of: find.byType(QuestionNextBottomBar),
                matching: play,
              ),
              findsNothing,
            );
            if (answered) {
              expect(find.text(appL10n.nextQuestion), findsOneWidget);
            }
            expect(find.text(appL10n.videoHint), findsNothing);
            expect(find.text(appL10n.videoHintShort), findsNothing);
            final videoSurface = tester.widget<Material>(
              find.descendant(of: play, matching: find.byType(Material)),
            );
            expect(videoSurface.color, AppColors.premiumLime);
            expect(videoSurface.shape, isA<CircleBorder>());
            expect(
              tester.getSemantics(play).label,
              locked ? appL10n.videoHintPremiumRequired : appL10n.videoHint,
            );
            expect(
              tester
                  .getRect(play)
                  .overlaps(
                    tester.getRect(find.byType(QuestionFavoriteButton)),
                  ),
              isFalse,
            );
            await tester.tap(play);
            await tester.pumpAndSettle();
          }
        }
      }
      expect(taps, 8);
    },
  );

  for (final dark in [true, false]) {
    testWidgets(
      'One tap animates the same question, then restores its state (dark $dark)',
      (tester) async {
        tester.view.physicalSize = const Size(1008, 2244);
        tester.view.devicePixelRatio = 2.25;
        await mount(tester, dark: dark);
        final state = tester.state<ScrollableState>(find.byType(Scrollable));
        state.position.jumpTo(160);
        await tester.pump();
        expect(decoder.plays, isEmpty);
        await tester.tap(play);
        await tester.pump();
        expect(decoder.plays, [0]);
        expect(decoder.sources.single, movieUri);
        expect(find.text('Разбор перекрёстка'), findsNothing);
        expect(find.byTooltip(appL10n.close), findsOneWidget);
        expect(find.byType(Dialog), findsNothing);
        expect(scale(tester), 1);
        await tester.pump(const Duration(milliseconds: 230));
        expect(scale(tester), inExclusiveRange(.38, 1));
        await tester.pump(const Duration(milliseconds: 650));
        expect(scale(tester), inExclusiveRange(.30, .36));
        expect(tester.state(find.byType(Scrollable)), same(state));
        decoder.events.single.add(
          VideoEvent(eventType: VideoEventType.completed),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pump();
        expect(scale(tester), 1);
        expect(tester.state(find.byType(Scrollable)), same(state));
        expect(state.position.pixels, 160);
        await tester.pumpWidget(const SizedBox.shrink());
        tester.view.reset();
      },
    );
  }

  for (final earlyClose in [true, false]) {
    testWidgets(
      'Transition waits for narration before playback, early close=$earlyClose',
      (tester) async {
        final stopped = Completer<void>();
        final returned = <bool>[];
        await mount(
          tester,
          onOpen: () => stopped.future,
          onReturn: ({required bool completed}) => returned.add(completed),
        );
        await open(tester);
        expect(scale(tester), lessThan(1));
        expect(decoder.plays, isEmpty);
        if (earlyClose) await tester.binding.handlePopRoute();
        stopped.complete();
        await tester.pump();
        if (!earlyClose) {
          expect(decoder.plays, [0]);
          decoder.events.first.add(
            VideoEvent(eventType: VideoEventType.completed),
          );
        }
        await tester.pump();
        await tester.pumpAndSettle();
        expect(decoder.plays, earlyClose ? <int>[] : [0]);
        expect(returned, earlyClose ? <bool>[] : [true]);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  testWidgets(
    'Failed narration handoff permits one retry and no premature audio',
    (tester) async {
      var attempts = 0;
      final returned = <bool>[];
      await mount(
        tester,
        onOpen: () async {
          if (++attempts == 1) throw StateError('Narration');
        },
        onReturn: ({required bool completed}) => returned.add(completed),
      );
      await open(tester);
      expect(decoder.plays, isEmpty);
      expect(returned, isEmpty);
      await tester.tap(find.text(appL10n.authRetry));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(decoder.plays, [1]);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(returned, [false]);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Returning from background requires explicit play', (
    tester,
  ) async {
    await mount(tester);
    await open(tester);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.paused,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump();
    }
    expect(decoder.plays, [0]);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    expect(decoder.plays, [0, 0]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Rotation keeps one decoder and a landscape question in a landscape handset',
    (tester) async {
      addTearDown(tester.view.reset);
      tester.view.physicalSize = const Size(1008, 2244);
      tester.view.devicePixelRatio = 2.25;
      await mount(tester);
      await open(tester);
      final state = tester.state(find.byType(Scrollable));
      tester.view.physicalSize = const Size(2244, 1008);
      await tester.pump();
      expect(decoder.plays, [0]);
      expect(decoder.sources, hasLength(1));
      expect(tester.state(find.byType(Scrollable)), same(state));
      expect(find.byType(QuestionVideoHintButton), findsOneWidget);
      final glass = tester.widget<Transform>(
        find.byKey(const ValueKey('question-glass')),
      );
      expect(glass.transform.entry(0, 0), 1);
      expect(scale(tester), inExclusiveRange(.22, .28));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(scale(tester), 1);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Changing theme during playback keeps the decoder and sound', (
    tester,
  ) async {
    await mount(tester);
    await open(tester);
    final scenes = find.byType(QuestionVideoScene);
    final first = tester.widget<QuestionVideoScene>(scenes.first);
    expect(first.dark, isFalse);
    await mount(tester, dark: true);
    await tester.pump(const Duration(milliseconds: 350));
    final after = tester.widget<QuestionVideoScene>(scenes.first);
    expect(after.dark, isTrue);
    expect(after.player, same(first.player));
    expect(decoder.sources, [movieUri]);
    expect(decoder.plays, [0]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Free access never opens a decoder, revocation closes the active lesson',
    (tester) async {
      await mount(tester, premium: false);
      expect(find.text('PRO'), findsNWidgets(2));
      expect(find.byTooltip(appL10n.videoHintPremiumRequired), findsOneWidget);
      expect(decoder.sources, isEmpty);
      await mount(tester);
      await open(tester);
      expect(decoder.plays, [0]);
      await mount(tester, premium: false);
      await tester.pumpAndSettle();
      expect(decoder.events.single.hasListener, isFalse);
      // video_player awaits stream cancellation outside the fake clock.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(decoder.events.single.isClosed, isTrue);
      expect(find.byType(Slider), findsNothing);
      expect(find.text('PRO'), findsNWidgets(2));
      expect(scale(tester), 1);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('A cold decoder cannot start after back or a question change', (
    tester,
  ) async {
    decoder.automatic = false;
    await mount(tester);
    await tester.tap(play);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));
    expect(scale(tester), lessThan(.95));
    await tester.binding.handlePopRoute();
    await tester.pump();
    decoder.ready();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(scale(tester), 1);
    await mount(tester, match: false);
    expect(play, findsNothing);
    expect(decoder.plays, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Pause, scrub one lesson, resume and swipe to return to the same question',
    (tester) async {
      await mount(tester);
      await open(tester);
      await tester.tapAt(const Offset(400, 320));
      await tester.pump();
      expect(decoder.pauses.last, 0);
      expect(find.byIcon(Icons.swap_horiz_rounded), findsNothing);
      expect(
        tester.getCenter(find.byIcon(Icons.close_rounded)).dx,
        greaterThan(400),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.byType(Slider));
      await tester.pump();
      expect(decoder.positions, hasLength(1));
      expect(decoder.positions.last.inSeconds, inInclusiveRange(7, 8));
      expect(decoder.plays, [0]);
      await tester.tap(find.byIcon(Icons.play_arrow_rounded).hitTestable());
      await tester.pump();
      expect(decoder.plays, [0, 0]);
      expect(decoder.sources, hasLength(1));
      await tester.drag(find.byType(Slider), const Offset(80, 0));
      await tester.pump();
      expect(decoder.plays, [0, 0, 0]);
      expect(decoder.positions.last.inMilliseconds, greaterThan(7500));
      await tester.dragFrom(const Offset(440, 210), const Offset(0, 190));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      expect(scale(tester), 1);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Playback failure allows retry and close with reduced motion', (
    tester,
  ) async {
    decoder.automatic = false;
    await mount(tester, reduce: true);
    await open(tester);
    decoder.events.single.addError(
      PlatformException(code: 'decode', message: 'failed'),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text(appL10n.videoHintError), findsOneWidget);
    decoder.automatic = true;
    await tester.tap(find.text(appL10n.authRetry));
    await tester.pump();
    await tester.pump();
    expect(decoder.plays, [1]);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(scale(tester), 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
