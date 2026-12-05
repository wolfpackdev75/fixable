import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../app/services.dart';
import '../domain/report.dart';
import 'components.dart';
import 'feed.dart';
import 'map_view.dart';
import 'report_form.dart';

class ReportPage extends ConsumerWidget {
  const ReportPage(this.id, {super.key, this.edit = false, this.staff = false});
  final String id;
  final bool edit, staff;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actor = ref.watch(accountProvider).value;
    return Feed(
      builder: (all) {
        final r = all.where((r) => r.id == id).firstOrNull;
        if (r == null) return const EmptyState('Report could not be found.');
        final editable =
            actor?.id == r.owner &&
            r.progress == 0 &&
            r.disposition == 'Active';
        if (edit)
          return editable
              ? ReportForm(original: r)
              : const EmptyState(
                  'Only the reporter can edit a pending report.',
                );
        if (staff)
          return actor?.admin == true
              ? StaffEditor(r)
              : const EmptyState('Staff access required.');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Heading(
              r.draft.title,
              subtitle: r.draft.place.address,
              action: actor?.admin == true
                  ? FilledButton(
                      onPressed: () => context.push('/reports/$id/update'),
                      child: const Text('Update repair'),
                    )
                  : editable
                  ? OutlinedButton(
                      onPressed: () => context.push('/reports/$id/edit'),
                      child: const Text('Edit report'),
                    )
                  : null,
            ),
            const SizedBox(height: 14),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusTag(r.status),
                      if (r.disposition != 'Active') StatusTag(r.disposition),
                      Text(
                        '${r.draft.category} · ${r.draft.severity} severity',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text('Repair progress'),
                  ProgressMeter(r.progress, large: true),
                  if (r.progress == 100)
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: Duration(
                        milliseconds: MediaQuery.disableAnimationsOf(context)
                            ? 0
                            : 700,
                      ),
                      builder: (context, v, _) => Transform.scale(
                        scale: v,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.eco, color: forest),
                            SizedBox(width: 6),
                            Text('Repair completed'),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Text(r.draft.description),
                  if (r.team.isNotEmpty) Text('Assigned to ${r.team}'),
                  if (r.reason.isNotEmpty) Text('Reason: ${r.reason}'),
                  const SizedBox(height: 8),
                  SelectableText(
                    'Report ID: ${r.id}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      icon: const Icon(Icons.thumb_up_outlined),
                      label: Text('I see this too · ${r.votes}'),
                      onPressed: () async {
                        if (actor == null) {
                          await context.push('/account');
                          return;
                        }
                        try {
                          await ref.read(reportsProvider).vote(id, actor.id);
                          if (context.mounted)
                            message(context, 'Your support is recorded.');
                        } catch (e) {
                          if (context.mounted) message(context, e);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Repair timeline',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  for (final h in r.history.reversed)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.check_circle_outline,
                        color: forest,
                      ),
                      title: Text('${h.value}% · ${statusFor(h.value)}'),
                      subtitle: Text(
                        '${h.note}\n${DateFormat.yMMMd().add_jm().format(h.time.toLocal())} · ${h.by == r.owner
                            ? 'Resident'
                            : h.by == 'Resident'
                            ? 'Resident'
                            : 'Repair team'}',
                      ),
                    ),
                ],
              ),
            ),
            if (r.draft.photos.isNotEmpty || r.after.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (r.draft.photos.isNotEmpty) ...[
                        Text(
                          'Reported photos',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Photos(r.draft.photos),
                      ],
                      if (r.after.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Repair photos',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Photos(r.after),
                      ],
                    ],
                  ),
                ),
              ),
            if (r.draft.place.pinned)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: IssueMap(pin: r.draft.place),
              ),
          ],
        );
      },
    );
  }
}

class StaffEditor extends ConsumerStatefulWidget {
  const StaffEditor(this.report, {super.key});
  final Report report;
  @override
  ConsumerState<StaffEditor> createState() => _StaffEditorState();
}

class _StaffEditorState extends ConsumerState<StaffEditor> {
  late final Report original;
  late int progress;
  late String disposition;
  List<String> photos = [];
  final note = TextEditingController(),
      team = TextEditingController(),
      reason = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    original = widget.report;
    progress = original.progress;
    disposition = original.disposition;
    team.text = original.team;
    reason.text = original.reason;
  }

  @override
  void dispose() {
    note.dispose();
    team.dispose();
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Heading('Update repair', subtitle: original.draft.title),
      const SizedBox(height: 16),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${statusFor(progress)} · $progress%',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Slider(
              value: progress.toDouble(),
              min: 0,
              max: 100,
              divisions: 100,
              label: '$progress%',
              onChanged: (v) => setState(() => progress = v.round()),
            ),
            TextField(
              controller: note,
              minLines: 2,
              maxLines: 4,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Official update'),
            ),
            TextField(
              controller: team,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Assigned team or worker',
              ),
            ),
            DropdownButtonFormField<String>(
              initialValue: disposition,
              items: [
                for (final d in dispositions)
                  DropdownMenuItem(value: d, child: Text(d)),
              ],
              decoration: const InputDecoration(labelText: 'Disposition'),
              onChanged: (d) => setState(() => disposition = d!),
            ),
            if (disposition != 'Active')
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TextField(
                  controller: reason,
                  maxLength: 500,
                  decoration: const InputDecoration(labelText: 'Reason'),
                ),
              ),
            const SizedBox(height: 16),
            const Text('After photos (optional)'),
            PhotoField(
              photos: photos,
              onChanged: (p) => setState(() => photos = p),
            ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      setState(() => busy = true);
                      try {
                        final change = StaffChange(
                          progress,
                          note.text.trim(),
                          team.text.trim(),
                          disposition,
                          disposition == 'Active' ? '' : reason.text.trim(),
                          photos,
                        );
                        change.validate();
                        await ref
                            .read(reportsProvider)
                            .update(
                              original,
                              ref.read(accountProvider).requireValue!.id,
                              change,
                            );
                        if (context.mounted)
                          context.go('/reports/${original.id}');
                      } catch (e) {
                        if (mounted) setState(() => error = e.toString());
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
              child: Text(busy ? 'Saving…' : 'Publish update'),
            ),
          ],
        ),
      ),
    ],
  );
}
