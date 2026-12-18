import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:pdd_core/pdd_core.dart';
import 'package:pdd_design/pdd_design.dart';

import 'home_screen.dart';

/// Drop-in root application shell shared by every country app.
class PddAppShell extends StatefulWidget {
  final CountryConfig config;
  final Future<QuestionBank> Function()? bankLoader;

  const PddAppShell({super.key, required this.config, this.bankLoader});

  @override
  State<PddAppShell> createState() => _PddAppShellState();
}

class _PddAppShellState extends State<PddAppShell> {
  late String _languageCode = widget.config.defaultLanguageCode;
  String? _licenseClass;
  ThemeMode _themeMode = ThemeMode.system;
  late Future<QuestionBank> _bankFuture;

  @override
  void initState() {
    super.initState();
    _bankFuture = widget.bankLoader != null
        ? widget.bankLoader!()
        : QuestionBank.loadFromAsset(widget.config.bankAssetPath);
  }

  void _setLanguage(String code) {
    if (_languageCode == code) return;
    setState(() => _languageCode = code);
  }

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.dark
          ? ThemeMode.light
          : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.config.languageFor(_languageCode);
    final strings = widget.config.stringsFor(_languageCode);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: strings.appTitle,
      theme: AppTheme.light(accentOverride: widget.config.accentOverride),
      darkTheme: AppTheme.dark(accentOverride: widget.config.accentOverride),
      themeMode: _themeMode,
      locale: lang.locale,
      supportedLocales: widget.config.languages.map((l) => l.locale).toList(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Directionality(
          textDirection: lang.textDirection,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: PddHomeScreen(
        config: widget.config,
        languageCode: _languageCode,
        bankFuture: _bankFuture,
        licenseClass: _licenseClass ?? widget.config.licenseClasses.firstOrNull,
        onClassChanged: (code) => setState(() => _licenseClass = code),
        onLanguageChanged: _setLanguage,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}
