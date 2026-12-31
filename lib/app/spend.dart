import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../features/common.dart';
import '../features/about_settings.dart';
import '../features/tools.dart';
import '../features/entry.dart';
import '../features/transaction_entry_settings.dart';
import '../features/calendar_format_settings.dart';
import '../features/category_management.dart';
import '../features/data_backup.dart';
import '../features/general_settings.dart';
import '../features/number_format_settings.dart';
import '../features/profile_settings.dart';
import '../features/settings.dart';
import '../features/settings_routes.dart';
import '../features/transaction_list_settings.dart';
import '../features/activity.dart';
import '../features/budget.dart';
import '../features/insights.dart';
import 'capsule.dart';

void launch() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final font in ['Manrope', 'HankenGrotesk']) {
      yield LicenseEntryWithLineBreaks([
        font,
      ], await rootBundle.loadString('assets/fonts/$font-OFL.txt'));
    }
  });
  runApp(const ProviderScope(child: SpendApp()));
}

class SpendApp extends ConsumerStatefulWidget {
  const SpendApp({super.key});
  @override
  ConsumerState<SpendApp> createState() => _SpendAppState();
}

class _SpendAppState extends ConsumerState<SpendApp>
    with WidgetsBindingObserver {
  static const tabs = ['/home', '/budget', '/insights', '/history'];
  static final ThemeData _lightTheme = spendTheme(Brightness.light);
  static final ThemeData _darkTheme = spendTheme(Brightness.dark);
  late final Session s = ref.read(sessionProvider);
  Timer? midnight;
  void schedule() {
    midnight?.cancel();
    midnight = Timer(tomorrow(DateTime.now()).difference(DateTime.now()), () {
      if (mounted) {
        setState(() {});
        schedule();
      }
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    schedule();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    midnight?.cancel();
    router.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      s.resume();
      schedule();
    } else {
      s.background();
    }
  }

  late final router = GoRouter(
    initialLocation: '/home',
    refreshListenable: s,
    redirect: (c, state) {
      if (s.failed ||
          s.book == null ||
          state.uri.path == SettingsDestination.recoveryPath) {
        return null;
      }
      if (s.book!.accounts.isEmpty) {
        return state.uri.path == '/onboarding' ? null : '/onboarding';
      }
      return state.uri.path == '/onboarding' ? '/home' : null;
    },
    routes: [
      GoRoute(path: '/onboarding', builder: (_, _) => Onboarding(s)),
      GoRoute(
        path: SettingsDestination.recoveryPath,
        name: SettingsDestination.data.routeName,
        pageBuilder: (_, state) => _pushPage(state, DataPage(s)),
      ),
      GoRoute(
        path: '/tools',
        pageBuilder: (_, state) => _pushPage(
          state,
          ListenableBuilder(
            listenable: s,
            builder: (_, _) => s.book == null ? const SizedBox() : Tools(s),
          ),
        ),
      ),
      _settingsRoute(),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _TabShell(s: s, shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: tabs[0],
                builder: (_, _) => ListenableBuilder(
                  listenable: s,
                  builder: (_, _) => s.book == null || s.book!.accounts.isEmpty
                      ? const SizedBox()
                      : Home(s),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: tabs[1],
                builder: (_, _) => ListenableBuilder(
                  listenable: s,
                  builder: (_, _) => s.book == null || s.book!.accounts.isEmpty
                      ? const SizedBox()
                      : Budget(s),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: tabs[2],
                builder: (_, _) => ListenableBuilder(
                  listenable: s,
                  builder: (_, _) => s.book == null || s.book!.accounts.isEmpty
                      ? const SizedBox()
                      : Insights(s),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: tabs[3],
                builder: (_, state) => ListenableBuilder(
                  listenable: s,
                  builder: (_, _) => s.book == null || s.book!.accounts.isEmpty
                      ? const SizedBox()
                      : History(s, state.extra as Filter? ?? const Filter()),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  GoRoute _settingsRoute() {
    GoRoute page(
      SettingsDestination destination,
      WidgetBuilder builder, {
      List<RouteBase> routes = const [],
    }) => GoRoute(
      path: destination.segment,
      name: destination.routeName,
      pageBuilder: (_, state) => _settingsPage(state, builder),
      routes: routes,
    );

    return GoRoute(
      path: SettingsDestination.landingPath,
      pageBuilder: (_, state) => _settingsPage(state, (_) => Settings(s)),
      routes: [
        page(SettingsDestination.profile, (_) => ProfileSettings(s)),
        page(
          SettingsDestination.general,
          (_) => GeneralSettings(s),
          routes: [
            page(
              SettingsDestination.categories,
              (_) => PageBody('Categories', [CategoryManagement(s)]),
            ),
          ],
        ),
        page(SettingsDestination.appearance, (_) => AppearanceSettings(s)),
        page(
          SettingsDestination.transactionEntry,
          (_) => TransactionEntrySettings(s),
        ),
        page(
          SettingsDestination.transactionList,
          (_) => TransactionListSettings(s),
        ),
        page(
          SettingsDestination.calendarFormat,
          (_) => CalendarFormatSettings(s),
        ),
        page(
          SettingsDestination.numberFormat,
          (_) => NumberFormatSettings(s),
        ),
        page(SettingsDestination.about, (_) => const AboutSettings()),
      ],
    );
  }

  Page<void> _settingsPage(GoRouterState state, WidgetBuilder builder) =>
      _pushPage(
        state,
        ListenableBuilder(
          listenable: s,
          builder: (context, _) =>
              s.book == null ? const SizedBox() : builder(context),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final shell = ref.watch(
      sessionProvider.select(
        (v) => (
          failed: v.failed,
          hasBook: v.book != null,
          themeMode: v.book?.prefs['theme_mode'],
          compact: v.book?.prefs['compact'] == 'true',
          blocked: v.locked || v.obscured,
          noCredentials: v.noCredentials,
        ),
      ),
    );
    final mode =
        ThemeMode.values.where((m) => m.name == shell.themeMode).firstOrNull ??
        ThemeMode.system;
    if (shell.failed || !shell.hasBook) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _lightTheme,
        darkTheme: _darkTheme,
        themeMode: mode,
        home: Builder(
          builder: (context) => Scaffold(
            body: SafeArea(
              child: Center(
                child: shell.failed
                    ? Panel([
                        const Text(
                          'Your ledger could not be opened. Your existing data has been kept.',
                        ),
                        FilledButton(
                          onPressed: s.start,
                          child: const Text('Retry'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => DataPage(s)),
                          ),
                          child: const Text('Restore from backup'),
                        ),
                      ])
                    : const CircularProgressIndicator(),
              ),
            ),
          ),
        ),
      );
    }
    return MaterialApp.router(
      title: 'Mindful Spend',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      themeMode: mode,
      theme: _lightTheme,
      darkTheme: _darkTheme,
      builder: (c, child) {
        final blocked = shell.blocked;
        return Stack(
          fit: StackFit.expand,
          children: [
            Offstage(
              offstage: blocked,
              child: ExcludeFocus(
                excluding: blocked,
                child: Compact(enabled: shell.compact, child: child!),
              ),
            ),
            if (blocked)
              Scaffold(
                body: SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 20,
                        children: [
                          Icon(
                            Icons.lock_outline,
                            size: 48,
                            color: c.colors.primary,
                          ),
                          Text(
                            'Mindful Spend is locked',
                            style: c.type.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          FilledButton(
                            onPressed: () async {
                              if (!await s.unlock() &&
                                  !s.noCredentials &&
                                  c.mounted) {
                                message(
                                  c,
                                  'Unlock cancelled. Use your device PIN or biometrics.',
                                );
                              }
                            },
                            child: const Text('Unlock'),
                          ),
                          if (shell.noCredentials) ...[
                            const Text(
                              'No device PIN, pattern or password is set. Set one in Android settings and retry, or turn off app lock. Anyone using this device could then view the ledger.',
                            ),
                            OutlinedButton(
                              onPressed: () async {
                                try {
                                  await s.continueWithoutLock();
                                } catch (_) {
                                  if (c.mounted) {
                                    message(
                                      c,
                                      'Could not update the lock. Please retry.',
                                    );
                                  }
                                }
                              },
                              child: const Text(
                                'Turn off app lock and continue',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

Page<void> _pushPage(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: const Duration(milliseconds: 200),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      child: RepaintBoundary(child: child),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (MediaQuery.disableAnimationsOf(context)) return child;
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
      },
    );

class _TabShell extends StatelessWidget {
  const _TabShell({required this.s, required this.shell});
  final Session s;
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final title = Capsule.tabs[shell.currentIndex].$1;
    return Scaffold(
      backgroundColor: context.colors.surfaceContainerLow,
      extendBody: true,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.type.titleLarge?.copyWith(
              color: context.colors.onSurface,
            ),
          ),
        ),
        actions: [
          ListenableBuilder(
            listenable: s,
            builder: (_, _) => IconButton(
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              tooltip: s.hidden ? 'Show amounts' : 'Hide amounts',
              onPressed: s.toggle,
              icon: Icon(
                s.hidden
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
            ),
          ),
          IconButton(
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            tooltip: 'Local tools',
            onPressed: () => context.push('/tools'),
            icon: CircleAvatar(
              radius: 17,
              backgroundColor: softSage.withValues(alpha: .3),
              child: Icon(Icons.person_outline, color: context.colors.primary),
            ),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: SheetFrame(child: RepaintBoundary(child: shell)),
      ),
      bottomNavigationBar: keyboardOpen
          ? null
          : Capsule(
              index: shell.currentIndex,
              select: (v) => shell.goBranch(v),
              add: () => sheet(context, QuickAdd(s)),
            ),
    );
  }
}
