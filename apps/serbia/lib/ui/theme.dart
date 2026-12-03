import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdd_ui/pdd_ui.dart' show AppColors, AppThemeColors;

ThemeData serbiaTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors = dark ? AppThemeColors.dark : AppThemeColors.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: colors.accent,
    brightness: brightness,
    primary: dark ? const Color(0xFF72ABFF) : const Color(0xFF0062D5),
    onPrimary: dark ? const Color(0xFF07224B) : Colors.white,
    surface: colors.cardBackground,
    onSurface: colors.primaryText,
    onSurfaceVariant: dark ? const Color(0xFFACB2C2) : const Color(0xFF5D6577),
    outlineVariant: colors.divider,
    error: dark ? const Color(0xFFFFA091) : const Color(0xFFC5311B),
  );
  final theme = ThemeData(
    useMaterial3: true,
    fontFamily: 'Onest',
    brightness: brightness,
    scaffoldBackgroundColor: colors.homeScreenBackground,
    colorScheme: scheme,
    extensions: [colors],
  );
  return theme.copyWith(
    appBarTheme: AppBarTheme(
      centerTitle: true,
      backgroundColor: colors.homeScreenBackground,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      titleTextStyle: TextStyle(
        color: colors.primaryText,
        fontSize: 18,
        fontFamily: 'Onest',
        fontWeight: FontWeight.w700,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.cardBackground,
      indicatorColor: colors.lightAccent,
      surfaceTintColor: Colors.transparent,
      height: 68,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(
          fontFamily: 'Onest',
          fontSize: 11,
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(72, 52),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: colors.cardBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: colors.divider),
      ),
    ),
  );
}

extension SerbiaUiContext on BuildContext {
  ColorScheme get scheme => Theme.of(this).colorScheme;
  AppThemeColors get colors => AppColors.of(this);
}

class PageList extends StatelessWidget {
  const PageList({
    super.key,
    required this.children,
    this.maxWidth = 900,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 24),
  });

  final List<Widget> children;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: ListView(
          padding: padding,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: children,
        ),
      ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.color,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.outline,
  });

  final Widget child;
  final Color? color;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? outline;

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(radius);
    return Material(
      color: color ?? context.colors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: corners,
        side: outline == null ? BorderSide.none : BorderSide(color: outline!),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: corners,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: context.scheme.onSurface,
              fontSize: 29,
              height: 1.13,
              letterSpacing: -0.85,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.detail,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: context.scheme.primary, size: 36),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          if (detail != null) ...[
            const SizedBox(height: 5),
            Text(
              detail!,
              style: TextStyle(color: context.scheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.value,
    this.symbolColor,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final String? value;
  final Color? symbolColor;

  @override
  Widget build(BuildContext context) {
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.all(13),
      radius: 16,
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: context.colors.lightAccent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: symbolColor ?? context.scheme.primary,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 13,
                      color: context.scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          if (value != null)
            Text(
              value!,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: context.scheme.primary,
              ),
            ),
          if (onTap != null)
            Icon(
              Icons.chevron_right_rounded,
              color: context.scheme.onSurfaceVariant,
            ),
        ],
      ),
    );
  }
}
