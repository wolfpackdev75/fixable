import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../app/services.dart';
import '../domain/report.dart';
import 'components.dart';
import 'map_view.dart';

class ReportForm extends ConsumerStatefulWidget {
  const ReportForm({super.key, this.original});
  final Report? original;
  @override
  ConsumerState<ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<ReportForm> {
  final title = TextEditingController(),
      description = TextEditingController(),
      address = TextEditingController();
  late final String id;
  String category = categories.first, severity = 'Medium';
  List<String> photos = [];
  Place? pin;
  bool busy = false, locating = false, showMap = false;
  String? error;
  @override
  void initState() {
    super.initState();
    id = widget.original?.id ?? 'GF-${const Uuid().v4().toUpperCase()}';
    final d = widget.original?.draft;
    if (d != null) {
      title.text = d.title;
      description.text = d.description;
      address.text = d.place.address;
      pin = d.place;
      category = d.category;
      severity = d.severity;
      photos = [...d.photos];
    }
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    address.dispose();
    super.dispose();
  }

  Place get place => Place(address.text.trim(), pin?.lat, pin?.lng);
  Future<void> submit() async {
    final draft = Draft(
      title: title.text,
      description: description.text,
      category: category,
      severity: severity,
      place: place,
      photos: photos,
    );
    final invalid = draft.validate();
    setState(() => error = invalid);
    if (invalid != null) return;
    var account = ref.read(accountProvider).value;
    if (account == null) {
      await context.push('/account');
      if (!mounted) return;
      account = ref.read(accountProvider).value;
      if (account == null) return;
    }
    setState(() => busy = true);
    try {
      if (widget.original != null) {
        await ref
            .read(reportsProvider)
            .edit(widget.original!, account.id, draft);
        if (mounted) context.go('/reports/$id');
      } else {
        await ref.read(outboxProvider).enqueue(id, account.id, draft);
        if (mounted) context.go('/confirmation/$id');
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final matches = (ref.watch(feedProvider).value ?? []).where(
      (r) => r.id != id && r.similarTo(category, place),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Heading(
          widget.original == null ? 'Report an issue' : 'Edit pending report',
          subtitle: 'Describe the issue so the repair team can find it.',
        ),
        const SizedBox(height: 20),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Issue details',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final c in categories)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (c) => setState(() => category = c!),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: title,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              TextField(
                controller: description,
                maxLines: 3,
                maxLength: 2000,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const Text('Severity'),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  for (final s in severities)
                    ChoiceChip(
                      label: Text(s),
                      selected: s == severity,
                      onSelected: (_) => setState(() => severity = s),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Photos', style: Theme.of(context).textTheme.titleMedium),
              const Text('Attach 1–5 photos.'),
              const SizedBox(height: 8),
              PhotoField(
                photos: photos,
                onChanged: (p) => setState(() => photos = p),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Location', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextField(
                controller: address,
                maxLength: 250,
                decoration: const InputDecoration(
                  labelText: 'Street address or landmark',
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.my_location),
                    label: Text(locating ? 'Locating…' : 'Use GPS'),
                    onPressed: locating
                        ? null
                        : () async {
                            setState(() => locating = true);
                            try {
                              final p = await currentPlace();
                              if (mounted)
                                setState(() {
                                  pin = p;
                                  showMap = true;
                                });
                            } catch (e) {
                              if (context.mounted) message(context, e);
                            } finally {
                              if (mounted) setState(() => locating = false);
                            }
                          },
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => showMap = !showMap),
                    icon: const Icon(Icons.map_outlined),
                    label: Text(showMap ? 'Hide map' : 'Choose map pin'),
                  ),
                ],
              ),
              if (pin?.pinned == true)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Pin: ${pin!.lat!.toStringAsFixed(5)}, ${pin!.lng!.toStringAsFixed(5)}',
                    ),
                    IconButton(
                      tooltip: 'Clear pin',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => pin = null),
                    ),
                  ],
                ),
              if (showMap)
                IssueMap(pin: pin, onPin: (p) => setState(() => pin = p)),
              for (final r in matches)
                ListTile(
                  leading: const Icon(Icons.content_copy),
                  title: const Text('Similar report within 50 m'),
                  subtitle: Text(r.draft.title),
                  onTap: () => context.push('/reports/${r.id}'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: busy ? null : submit,
            icon: const Icon(Icons.check),
            label: Text(
              busy
                  ? 'Saving…'
                  : widget.original == null
                  ? 'Submit report'
                  : 'Save changes',
            ),
          ),
        ),
      ],
    );
  }
}
