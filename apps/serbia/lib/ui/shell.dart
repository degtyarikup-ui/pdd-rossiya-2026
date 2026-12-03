import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../games/serbia_games.dart';
import '../l10n/gen/serbia_strings.dart';
import '../platform.dart';
import 'controller.dart';
import 'feed.dart';
import 'profile.dart';
import 'study_home.dart';
import 'theme.dart';

class SerbiaShell extends StatefulWidget {
  const SerbiaShell({super.key, required this.controller});

  final SerbiaController controller;

  @override
  State<SerbiaShell> createState() => _SerbiaShellState();
}

class _SerbiaShellState extends State<SerbiaShell> {
  static const _videoTab = 2;
  final _opened = {0};
  int _index = 0;

  void _selectTab(int index) {
    if (_index == index) return;
    unawaited(SerbiaPlatform.stopSpeaking());
    widget.controller.feedback();
    setState(() {
      _opened.add(index);
      _index = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final colors = context.colors;
    final controller = widget.controller;
    final isDark = colors.isDark;
    final labels = [
      (
        icon: Icons.menu_book_outlined,
        selected: Icons.menu_book,
        title: strings.study,
      ),
      (
        icon: Icons.sports_esports_outlined,
        selected: Icons.sports_esports_rounded,
        title: strings.games,
      ),
      (
        icon: Icons.style_outlined,
        selected: Icons.style_rounded,
        title: strings.feedTab,
      ),
      (
        icon: Icons.person_outline_rounded,
        selected: Icons.person_rounded,
        title: strings.profile,
      ),
    ];
    final children = [
      SerbiaStudyHome(controller: controller),
      SerbiaGames(controller: controller),
      SerbiaFeed(controller: controller, active: _index == _videoTab),
      SerbiaProfile(controller: controller),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: colors.cardBackground,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: colors.homeScreenBackground,
        body: SafeArea(
          top: _index != 0,
          bottom: false,
          child: IndexedStack(
            index: _index,
            children: [
              for (final (index, child) in children.indexed)
                if (_opened.contains(index))
                  TickerMode(enabled: index == _index, child: child)
                else
                  const SizedBox.shrink(),
            ],
          ),
        ),
        bottomNavigationBar: ColoredBox(
          color: colors.cardBackground,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Divider(height: 1, thickness: 1, color: colors.divider),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: NavigationBar(
                  selectedIndex: _index,
                  onDestinationSelected: _selectTab,
                  destinations: [
                    for (final item in labels)
                      NavigationDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selected),
                        label: item.title,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
