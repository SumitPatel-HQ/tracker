import 'package:flutter/material.dart';

const amber = Color(0xffffc255);
const ink = Color(0xff161d17);
const sage = Color(0xff4d6450);
const softSage = Color(0xff8fa891);
const cardRadius = 20.0;

ThemeData spendTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors = ColorScheme.fromSeed(seedColor: sage, brightness: brightness)
      .copyWith(
        primary: dark ? softSage : sage,
        onPrimary: dark ? ink : Colors.white,
        primaryContainer: softSage,
        onPrimaryContainer: ink,
        secondary: dark ? amber : const Color(0xff7e5700),
        secondaryContainer: amber,
        onSecondaryContainer: ink,
        surface: dark ? const Color(0xff141914) : const Color(0xfff4fcf0),
        surfaceContainerLowest: dark ? const Color(0xff242b24) : Colors.white,
        surfaceContainerLow: dark
            ? const Color(0xff1d241e)
            : const Color(0xffeef6eb),
        surfaceContainer: dark
            ? const Color(0xff242b24)
            : const Color(0xffe9f0e5),
        surfaceContainerHigh: dark ? const Color(0xff2e372f) : Colors.white,
        onSurface: dark ? const Color(0xffe4ebe4) : ink,
        onSurfaceVariant: dark
            ? const Color(0xffb2bdb3)
            : const Color(0xff434842),
        error: dark ? const Color(0xffffb4ab) : const Color(0xffba1a1a),
      );
  TextStyle face(
    double size,
    double line,
    FontWeight weight, {
    bool label = false,
  }) => TextStyle(
    fontFamily: label ? 'Hanken Grotesk' : 'Manrope',
    fontSize: size,
    height: line / size,
    fontWeight: weight,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
  );
  final label = face(14, 20, FontWeight.w600, label: true);
  final border = OutlineInputBorder(
    borderSide: BorderSide.none,
    borderRadius: BorderRadius.circular(16),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    fontFamily: 'Manrope',
    textTheme: TextTheme(
      displayLarge: face(48, 56, FontWeight.w800),
      displayMedium: face(36, 44, FontWeight.w700),
      headlineSmall: face(24, 32, FontWeight.w600),
      titleLarge: face(20, 28, FontWeight.w600),
      titleMedium: face(16, 24, FontWeight.w600),
      bodyLarge: face(18, 28, FontWeight.w500),
      bodyMedium: face(16, 24, FontWeight.w400),
      bodySmall: face(12, 16, FontWeight.w400, label: true),
      labelLarge: label,
      labelMedium: label,
      labelSmall: face(12, 16, FontWeight.w500, label: true),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      toolbarHeight: 56,
      titleSpacing: 16,
      actionsPadding: const EdgeInsetsDirectional.only(end: 4),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerLow,
      border: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: colors.primary, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(48, 52)),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? colors.primary : null,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? colors.onPrimary : null,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surfaceContainerHigh,
      showDragHandle: false,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _FastSlidePageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: _FastSlidePageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: _FastSlidePageTransitionsBuilder(),
      },
    ),
  );
}

class _FastSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const _FastSlidePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).animate(curved),
      child: child,
    );
  }
}

extension SpendStyle on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get type => Theme.of(this).textTheme;
  bool get narrow =>
      dependOnInheritedWidgetOfExactType<Compact>()?.enabled == true ||
      MediaQuery.sizeOf(this).width < 360 ||
      MediaQuery.textScalerOf(this).scale(10) >= 13;
  double get gutter => narrow ? 16 : 24;
  Duration get motion =>
      Duration(milliseconds: MediaQuery.disableAnimationsOf(this) ? 0 : 200);
}

class Panel extends StatelessWidget {
  const Panel(this.children, {super.key, this.tint});
  final List<Widget> children;
  final Color? tint;
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = colors.brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: EdgeInsets.all(context.narrow ? 16 : 20),
      decoration: BoxDecoration(
        color: tint ?? colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(cardRadius),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: dark ? 0.28 : 0.42),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: children,
      ),
    );
  }
}

class Figure extends StatelessWidget {
  const Figure(this.value, {super.key, this.style});
  final String value;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(
      value,
      style: (style ?? context.type.displayMedium)?.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
  );
}

class Compact extends InheritedWidget {
  const Compact({super.key, required this.enabled, required super.child});
  final bool enabled;
  @override
  bool updateShouldNotify(Compact oldWidget) => enabled != oldWidget.enabled;
}
