import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/accounts/presentation/account_screen.dart';
import '../features/reports/presentation/components.dart';
import '../features/reports/presentation/detail.dart';
import '../features/reports/presentation/feed.dart';
import '../features/reports/presentation/report_form.dart';
import '../l10n/app_localizations.dart';
import 'services.dart';

GoRouter createRouter() => GoRouter(
  routes: [
    ShellRoute(
      builder: (_, s, child) => AppShell(path: s.uri.path, child: child),
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Overview()),
        GoRoute(path: '/map', builder: (_, _) => const CommunityMap()),
        GoRoute(path: '/mine', builder: (_, _) => const MyReports()),
        GoRoute(path: '/staff', builder: (_, _) => const StaffDashboard()),
        GoRoute(path: '/account', builder: (_, _) => const AccountScreen()),
        GoRoute(path: '/new', builder: (_, _) => const ReportForm()),
        GoRoute(
          path: '/confirmation/:id',
          builder: (_, s) => Confirmation(s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/reports/:id',
          builder: (_, s) => ReportPage(s.pathParameters['id']!),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (_, s) =>
                  ReportPage(s.pathParameters['id']!, edit: true),
            ),
            GoRoute(
              path: 'update',
              builder: (_, s) =>
                  ReportPage(s.pathParameters['id']!, staff: true),
            ),
          ],
        ),
      ],
    ),
  ],
);
final themeModeProvider = NotifierProvider<ThemePreference, ThemeMode>(
  ThemePreference.new,
);

class ThemePreference extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;
  void toggle(bool dark) => state = dark ? ThemeMode.light : ThemeMode.dark;
}

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.path, required this.child});
  final String path;
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(accountProvider).value,
        demo = ref.watch(demoProvider),
        wide = MediaQuery.sizeOf(context).width >= 800;
    final l = AppLocalizations.of(context)!;
    final sections = [
      ('/', l.overview, Icons.dashboard_outlined),
      ('/map', l.communityMap, Icons.map_outlined),
      ('/mine', l.myReports, Icons.assignment_outlined),
      if (user?.admin == true)
        ('/staff', l.admin, Icons.admin_panel_settings_outlined),
    ];
    final selected = sections.indexWhere((s) => s.$1 == path);
    final content = SingleChildScrollView(
      key: PageStorageKey(path),
      padding: EdgeInsets.symmetric(
        horizontal: wide ? 36 : 16,
        vertical: wide ? 28 : 18,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        titleSpacing: wide ? 26 : 16,
        automaticallyImplyLeading: false,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (context.canPop()) BackButton(onPressed: () => context.pop()),
            const Icon(Icons.eco_rounded, color: forest, size: 32),
            const SizedBox(width: 8),
            Text(
              l.appName,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                letterSpacing: -.9,
              ),
            ),
          ],
        ),
        actions: [
          if (demo && wide) const Text('Local demo'),
          IconButton(
            tooltip: 'Switch theme',
            onPressed: () => ref
                .read(themeModeProvider.notifier)
                .toggle(Theme.of(context).brightness == Brightness.dark),
            icon: const Icon(Icons.brightness_6_outlined),
          ),
          TextButton.icon(
            onPressed: () => context.push('/account'),
            icon: const Icon(Icons.account_circle_outlined),
            label: Text(user == null ? 'Sign in' : 'Account'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 205,
                    decoration: BoxDecoration(
                      border: Border(
                        right: BorderSide(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        const SizedBox(height: 12),
                        for (final (i, s) in sections.indexed)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              selected: i == selected,
                              selectedTileColor: Theme.of(
                                context,
                              ).colorScheme.secondaryContainer,
                              leading: Icon(s.$3),
                              title: Text(s.$2),
                              onTap: () => context.go(s.$1),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(child: content),
                ],
              )
            : content,
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: selected < 0 ? 0 : selected,
              onDestinationSelected: (i) => context.go(sections[i].$1),
              destinations: [
                for (final s in sections)
                  NavigationDestination(
                    icon: Icon(s.$3),
                    label: s.$1 == '/staff'
                        ? 'Staff'
                        : s.$1 == '/map'
                        ? 'Map'
                        : s.$2,
                  ),
              ],
            ),
    );
  }
}
