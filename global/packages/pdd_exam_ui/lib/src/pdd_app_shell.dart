import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:pdd_core/pdd_core.dart';
import 'package:pdd_design/pdd_design.dart';

import 'home_screen.dart';
import 'study_home.dart';

/// Drop-in root application shell shared by every country app.
class PddAppShell extends StatefulWidget {
  final CountryConfig config;
  final Future<QuestionBank> Function()? bankLoader;

  final String? Function(String)? read;
  final void Function(String, String)? write;
  const PddAppShell({
    this.read,
    this.write,
    super.key,
    required this.config,
    this.bankLoader,
  });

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
    final savedTheme = widget.read?.call('theme');
    if (savedTheme != null) {
      _themeMode = savedTheme == 'dark' ? ThemeMode.dark : ThemeMode.light;
    }
    final saved = widget.read?.call('language');
    if (widget.config.languages.any((l) => l.code == saved)) {
      _languageCode = saved!;
    }
    final code = widget.read?.call('class');
    if (widget.config.licenseClasses.contains(code)) _licenseClass = code;
    _bankFuture = widget.bankLoader != null
        ? widget.bankLoader!()
        : QuestionBank.loadFromAsset(widget.config.bankAssetPath);
  }

  void _setLanguage(String code) {
    if (_languageCode == code) return;
    widget.write?.call('language', code);
    setState(() => _languageCode = code);
  }

  void _toggleTheme() {
    final dark =
        _themeMode == ThemeMode.dark ||
        (_themeMode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);
    setState(() {
      _themeMode = dark ? ThemeMode.light : ThemeMode.dark;
      widget.write?.call('theme', _themeMode.name);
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
      home: strings.study != null
          ? StudyHome(
              config: widget.config,
              lang: _languageCode,
              future: _bankFuture,
              license: _licenseClass ?? widget.config.licenseClasses.first,
              onLanguage: _setLanguage,
              onClass: (value) {
                widget.write?.call('class', value);
                setState(() => _licenseClass = value);
              },
              toggleTheme: _toggleTheme,
              read: widget.read,
              write: widget.write,
            )
          : PddHomeScreen(
              config: widget.config,
              languageCode: _languageCode,
              bankFuture: _bankFuture,
              licenseClass:
                  _licenseClass ?? widget.config.licenseClasses.firstOrNull,
              onClassChanged: (code) => setState(() => _licenseClass = code),
              onLanguageChanged: _setLanguage,
              onToggleTheme: _toggleTheme,
            ),
    );
  }
}
