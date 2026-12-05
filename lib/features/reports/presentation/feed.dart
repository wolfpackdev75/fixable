import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../app/services.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/report.dart';
import 'components.dart';
import 'map_view.dart';

class Feed extends ConsumerWidget {
  const Feed({super.key, required this.builder});
  final Widget Function(List<Report>) builder;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(feedProvider)
      .when(
        data: builder,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          'Reports could not be loaded.\n$e',
          action: TextButton(
            onPressed: () => ref.invalidate(feedProvider),
            child: const Text('Retry'),
          ),
        ),
      );
}

class Overview extends StatelessWidget {
  const Overview({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/neighborhood.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                  excludeFromSemantics: true,
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xffedf4dd),
                        const Color(0xffedf4dd).withValues(alpha: .94),
                        const Color(0xffedf4dd).withValues(alpha: 0),
                      ],
                      stops: const [0, .25, .78],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 26,
                  vertical: 32,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Community\noverview',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: const Color(0xff183f29),
                        height: 1.02,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: () => context.push('/new'),
                      icon: const Icon(Icons.add),
                      label: Text(l.reportIssue),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Feed(
          builder: (reports) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Metrics(
                items: [
                  (
                    Icons.assignment_outlined,
                    'Reports filed',
                    '${reports.length}',
                  ),
                  (
                    Icons.handyman_outlined,
                    'In progress',
                    '${reports.where((r) => r.status == 'In progress' && r.disposition == 'Active').length}',
                  ),
                  (
                    Icons.task_alt,
                    'Completed',
                    '${reports.where((r) => r.progress == 100).length}',
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Heading(
                l.recentReports,
                action: TextButton.icon(
                  onPressed: () => context.go('/map'),
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('View map'),
                ),
              ),
              const SizedBox(height: 12),
              if (reports.isEmpty)
                const EmptyState(
                  'No reports yet. Report an issue in your neighborhood.',
                ),
              for (final r in reports.take(8))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ReportTile(r),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class Metrics extends StatelessWidget {
  const Metrics({super.key, required this.items});
  final List<(IconData, String, String)> items;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final width = c.maxWidth < 450
          ? (c.maxWidth - 8) / 2
          : (c.maxWidth - 16) / 3;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (icon, label, value) in items)
            SizedBox(
              width: width,
              child: Panel(
                padding: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      icon,
                      size: 21,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      value,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Text(label),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

class CommunityMap extends StatefulWidget {
  const CommunityMap({super.key});
  @override
  State<CommunityMap> createState() => _CommunityMapState();
}

class _CommunityMapState extends State<CommunityMap> {
  String? category;
  String query = '';
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Heading(
        'Community map',
        subtitle: 'Find reported issues and add your support.',
      ),
      const SizedBox(height: 18),
      TextField(
        decoration: const InputDecoration(
          labelText: 'Search by title, area or report ID',
          prefixIcon: Icon(Icons.search),
        ),
        onChanged: (s) => setState(() => query = s.trim().toLowerCase()),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        children: [
          for (final c in ['All', ...categories])
            ChoiceChip(
              label: Text(c),
              selected: c == (category ?? 'All'),
              onSelected: (_) =>
                  setState(() => category = c == 'All' ? null : c),
            ),
        ],
      ),
      const SizedBox(height: 14),
      Feed(
        builder: (all) {
          final visible = all
              .where(
                (r) =>
                    (category == null || r.draft.category == category) &&
                    '${r.id} ${r.draft.title} ${r.draft.place.address}'
                        .toLowerCase()
                        .contains(query),
              )
              .toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IssueMap(
                reports: visible,
                locate: true,
                height: 360,
                onReport: (r) => context.push('/reports/${r.id}'),
              ),
              const SizedBox(height: 18),
              Text(
                '${visible.length} community reports',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (visible.isEmpty)
                const EmptyState('No reports match your search.'),
              for (final r in visible)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ReportTile(r),
                ),
            ],
          );
        },
      ),
    ],
  );
}

class MyReports extends ConsumerWidget {
  const MyReports({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider).value;
    if (account == null)
      return EmptyState(
        'Sign in to follow your reports.',
        action: TextButton(
          onPressed: () => context.push('/account'),
          child: const Text('Sign in'),
        ),
      );
    final pending = ref.watch(pendingProvider(account.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Heading(
          'My reports',
          action: FilledButton.icon(
            onPressed: () => context.push('/new'),
            icon: const Icon(Icons.add),
            label: const Text('Report an issue'),
          ),
        ),
        const SizedBox(height: 18),
        ...?pending.value?.map(
          (j) => Card(
            child: ListTile(
              leading: const Icon(Icons.cloud_upload_outlined),
              title: Text(j['draft']['title']),
              subtitle: Text(
                j['error'] == ''
                    ? 'Waiting to sync'
                    : 'Saved on this device. Sync will retry.',
              ),
              trailing: IconButton(
                tooltip: 'Retry sync',
                onPressed: ref.read(outboxProvider).flush,
                icon: const Icon(Icons.refresh),
              ),
            ),
          ),
        ),
        Feed(
          builder: (all) {
            final own = all.where((r) => r.owner == account.id);
            return Column(
              children: [
                if (own.isEmpty)
                  const EmptyState('Your submitted reports will appear here.'),
                for (final r in own)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ReportTile(r),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class Confirmation extends ConsumerWidget {
  const Confirmation(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final received =
        ref.watch(feedProvider).value?.any((r) => r.id == id) ?? false;
    return Panel(
      child: Column(
        children: [
          Icon(
            received ? Icons.check_circle_outline : Icons.cloud_upload_outlined,
            size: 54,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Heading(received ? 'Report submitted' : 'Report saved for sync'),
          const SizedBox(height: 8),
          const Text('Your report ID'),
          SelectableText(id, textAlign: TextAlign.center),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () => context.go(received ? '/reports/$id' : '/mine'),
            child: Text(received ? 'Track report' : 'My reports'),
          ),
        ],
      ),
    );
  }
}

class StaffDashboard extends ConsumerStatefulWidget {
  const StaffDashboard({super.key});
  @override
  ConsumerState<StaffDashboard> createState() => _StaffDashboardState();
}

class _StaffDashboardState extends ConsumerState<StaffDashboard> {
  String? status, category, severity;
  String area = '';
  DateTimeRange? dates;
  Widget filter(
    String label,
    List<String> options,
    String? value,
    ValueChanged<String?> change,
  ) => SizedBox(
    width: 165,
    child: DropdownButtonFormField<String>(
      initialValue: value ?? 'All',
      decoration: InputDecoration(labelText: label),
      items: [
        for (final o in ['All', ...options])
          DropdownMenuItem(value: o, child: Text(o)),
      ],
      onChanged: (s) => setState(() => change(s == 'All' ? null : s)),
    ),
  );
  @override
  Widget build(BuildContext context) {
    if (ref.watch(accountProvider).value?.admin != true)
      return const EmptyState('Staff access required.');
    return Feed(
      builder: (all) {
        final done = all.where((r) => r.progress == 100);
        final now = DateTime.now();
        DateTime completed(Report r) => r.history
            .lastWhere((h) => h.value < 100, orElse: () => r.history.first)
            .time;
        DateTime finish(Report r) => r.history
            .firstWhere((h) => h.value == 100 && !h.time.isBefore(completed(r)))
            .time;
        final days = done.isEmpty
            ? '—'
            : '${(done.map((r) => finish(r).difference(r.created).inMinutes / 1440).reduce((a, b) => a + b) / done.length).toStringAsFixed(1)} d';
        final visible = all.where(
          (r) =>
              (status == null || r.status == status) &&
              (category == null || r.draft.category == category) &&
              (severity == null || severity == r.draft.severity) &&
              r.draft.place.address.toLowerCase().contains(area) &&
              (dates == null ||
                  (!r.created.isBefore(dates!.start) &&
                      r.created.isBefore(
                        DateTime(
                          dates!.end.year,
                          dates!.end.month,
                          dates!.end.day + 1,
                        ),
                      ))),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Heading('Staff dashboard'),
            const SizedBox(height: 18),
            Metrics(
              items: [
                (Icons.assignment_outlined, 'Total reports', '${all.length}'),
                (Icons.schedule, 'Avg. resolution', days),
                (
                  Icons.task_alt,
                  'Completed this month',
                  '${done.where((r) => finish(r).toLocal().year == now.year && finish(r).toLocal().month == now.month).length}',
                ),
              ],
            ),
            const SizedBox(height: 16),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      filter('Status', statuses, status, (s) => status = s),
                      filter(
                        'Category',
                        categories,
                        category,
                        (s) => category = s,
                      ),
                      filter(
                        'Severity',
                        severities,
                        severity,
                        (s) => severity = s,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (s) =>
                        setState(() => area = s.trim().toLowerCase()),
                    decoration: const InputDecoration(
                      labelText: 'Filter by area',
                    ),
                  ),
                  Wrap(
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.date_range),
                        label: Text(
                          dates == null
                              ? 'Filter by date'
                              : '${DateFormat.yMd().format(dates!.start)} – ${DateFormat.yMd().format(dates!.end)}',
                        ),
                        onPressed: () async {
                          final d = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(2000),
                            lastDate: now,
                            initialDateRange: dates,
                          );
                          if (d != null && mounted) setState(() => dates = d);
                        },
                      ),
                      if (dates != null)
                        IconButton(
                          tooltip: 'Clear dates',
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => dates = null),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (visible.isEmpty)
              const EmptyState('No reports match these filters.'),
            for (final r in visible)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ReportTile(r),
              ),
          ],
        );
      },
    );
  }
}
