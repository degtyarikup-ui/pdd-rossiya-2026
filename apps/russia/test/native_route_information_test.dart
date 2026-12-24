import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/config/school_pilot.dart';
import 'package:pdd_app/data/repositories/providers.dart';
import 'package:pdd_app/data/services/onboarding_service.dart';
import 'package:pdd_app/data/services/school_group_route.dart';
import 'package:pdd_app/data/sources/progress_data_source.dart';
import 'package:pdd_app/main.dart' show PddApp;
import 'package:pdd_app/presentation/screens/onboarding/onboarding_screen.dart';
import 'package:pdd_app/presentation/screens/school_group_screen.dart';
import 'package:pdd_app/presentation/widgets/app_loading_indicator.dart';
import 'package:pdd_app/presentation/widgets/app_startup_gate.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> sendLink(WidgetTester tester, String location) async {
  final reply = Completer<Object?>();
  final codec = SystemChannels.navigation.codec;
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.navigation.name,
    codec.encodeMethodCall(
      MethodCall('pushRouteInformation', {'location': location}),
    ),
    (data) => reply.complete(codec.decodeEnvelope(data!)),
  );
  expect(await reply.future, isTrue);
  await tester.pump();
  expect(tester.takeException(), isNull);
}

void main() {
  const invitation = 'https://join.pdd-drive.app/join/ABCDE-FGHJK/';

  testWidgets('native callbacks keep the loading page and pending invite', (
    tester,
  ) async {
    final pending = StartupSchoolInvite();
    final ready = Completer<Widget>();
    await tester.pumpWidget(AppStartupGate(initialize: () => ready.future));
    final loading = find.byType(AppLoadingIndicator);
    final route = ModalRoute.of(tester.element(loading))!;
    await sendLink(tester, invitation);
    await sendLink(tester, 'ru.pdd.pddapp://oauth/return?state=test');
    await sendLink(tester, 'ru.pdd.pddapp://premium');
    expect(route.isCurrent, isTrue);
    expect(pending.take(), schoolPilotEnabled ? 'ABCDEFGHJK' : null);
    await tester.pumpWidget(const SizedBox.shrink());
    ready.complete(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('native links preserve the active page outside school routes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({'notification_prompt_shown': true});
    final progress = ProgressDataSource();
    await progress.init();
    await OnboardingService.instance.init();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [progressDataSourceProvider.overrideWithValue(progress)],
        child: PddApp(startupInvite: StartupSchoolInvite()),
      ),
    );
    final navigator = Navigator.of(
      tester.element(find.byType(OnboardingScreen)),
    );
    final page = MaterialPageRoute<void>(
      builder: (_) => const Scaffold(body: Text('Current page')),
    );
    unawaited(navigator.push(page));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    for (final link in [
      '/unknown',
      'ru.pdd.pddapp://oauth/return?state=test',
      'ru.pdd.pddapp://premium',
      'pdd-ru-pay://return',
      'https://other.example/join/ABCDE-FGHJK/',
      'https://join.pdd-drive.app/join/invalid/',
      if (!schoolPilotEnabled) invitation,
    ]) {
      await sendLink(tester, link);
      expect(page.isCurrent, isTrue);
      expect(find.text('Current page'), findsOneWidget);
    }
    if (schoolPilotEnabled) {
      await sendLink(tester, invitation);
      await tester.pump(const Duration(milliseconds: 500));
      final group = tester.widget<SchoolGroupScreen>(
        find.byType(SchoolGroupScreen),
      );
      expect(group.invite, 'ABCDEFGHJK');
      navigator.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(page.isCurrent, isTrue);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
