import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:pdd_ui/haptic_feedback.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'billing.dart';
import 'catalog.dart';
import 'play_store.dart';
import 'l10n/gen/serbia_strings.dart';
import 'progress.dart';
import 'ui/controller.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SerbiaApp());
}

class SerbiaApp extends StatefulWidget {
  const SerbiaApp({super.key, this.loadController});

  final Future<SerbiaController> Function()? loadController;

  @override
  State<SerbiaApp> createState() => _SerbiaAppState();
}

class _SerbiaAppState extends State<SerbiaApp> with WidgetsBindingObserver {
  late Future<SerbiaController> _loading;
  SerbiaController? _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loading = _load();
  }

  Future<SerbiaController> _load() async {
    final controller = await (widget.loadController ?? _loadProduction)();
    if (!mounted) {
      controller.dispose();
      return controller;
    }
    _controller = controller;
    unawaited(controller.billing.start());
    unawaited(controller.auth.restore());
    return controller;
  }

  Future<SerbiaController> _loadProduction() async {
    final catalogFuture = SerbiaCatalog.load();
    final prefs = await SharedPreferences.getInstance();
    final store = SerbiaProgressStore(prefs);
    return SerbiaController(
      catalog: await catalogFuture,
      store: store,
      progress: await store.load(),
      billing: SerbiaBilling(store: GoogleSerbiaStore(), prefs: prefs),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed ||
        state == AppLifecycleState.paused) {
      _controller?.sync.foreground(state == AppLifecycleState.resumed);
    }
    if (state == AppLifecycleState.resumed) {
      unawaited(_controller?.billing.refresh());
      unawaited(_controller?.auth.restore());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _loading,
      builder: (context, snapshot) {
        final controller = snapshot.data;
        if (controller != null) {
          return ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              HapticFeedbackHelper.setEnabled(
                controller.progress.settings.hapticsEnabled,
              );
              final themeMode =
                  switch (controller.progress.settings.themeMode) {
                    'light' => ThemeMode.light,
                    'dark' => ThemeMode.dark,
                    _ => ThemeMode.system,
                  };
              return _buildApp(
                themeMode: themeMode,
                scope: controller.store.scopeRevision,
                home: controller.sync.switching
                    ? const Scaffold(
                        body: Center(child: CircularProgressIndicator()),
                      )
                    : SerbiaShell(controller: controller),
              );
            },
          );
        }

        return _buildApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                final strings = SerbiaStrings.of(context);
                return Center(
                  child: snapshot.hasError
                      ? EmptyState(
                          icon: Icons.error_outline_rounded,
                          title: strings.loadError,
                          action: FilledButton(
                            onPressed: () => setState(() => _loading = _load()),
                            child: Text(strings.retry),
                          ),
                        )
                      : CircularProgressIndicator(
                          semanticsLabel: strings.loading,
                        ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  MaterialApp _buildApp({
    required Widget home,
    int scope = 0,
    ThemeMode themeMode = ThemeMode.system,
  }) {
    const locale = Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn');
    return MaterialApp(
      key: ValueKey(scope),
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => SerbiaStrings.of(context).appTitle,
      locale: locale,
      supportedLocales: const [locale],
      localizationsDelegates: const [
        SerbiaStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: serbiaTheme(Brightness.light),
      darkTheme: serbiaTheme(Brightness.dark),
      themeMode: themeMode,
      home: home,
    );
  }
}
