import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import '../data/photos.dart';
import '../domain/report.dart';

const forest = Color(0xff2e7d32);
final photoLoaderProvider = Provider<PhotoLoader>((_) => pickPhotos);
IconData categoryIcon(String category) => switch (category) {
  'Pothole' => Icons.warning_amber_rounded,
  'Road damage' => Icons.add_road_rounded,
  'Sidewalk' => Icons.directions_walk_outlined,
  'Wall' => Icons.foundation_outlined,
  'Streetlight' => Icons.lightbulb_outline_rounded,
  'Drainage' => Icons.water_drop_outlined,
  _ => Icons.place_outlined,
};

class ProgressMeter extends StatelessWidget {
  const ProgressMeter(this.value, {super.key, this.large = false});
  final int value;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = Color.lerp(
      dark ? Colors.lightGreen.shade300 : const Color(0xff538747),
      dark ? Colors.greenAccent.shade200 : const Color(0xff176240),
      value / 100,
    )!;
    return Semantics(
      label: 'Repair progress',
      value: '$value%',
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value / 100),
          duration: Duration(milliseconds: reduced ? 0 : 550),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: v,
                  minHeight: large ? 12 : 6,
                  borderRadius: BorderRadius.circular(8),
                  color: color,
                  backgroundColor: dark
                      ? Colors.white12
                      : const Color(0xffe1e9df),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${(v * 100).round()}%',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: large ? 24 : 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StatusTag extends StatelessWidget {
  const StatusTag(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (bg, fg) = switch (label) {
      'Completed' => (const Color(0xffdfefde), const Color(0xff245731)),
      'In progress' => (const Color(0xffe1edf6), const Color(0xff285478)),
      'Under review' => (const Color(0xffffebcc), const Color(0xff704907)),
      _ => (const Color(0xffe9eae6), const Color(0xff454c45)),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? fg : bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        child: Text(
          label,
          style: TextStyle(
            color: dark ? Colors.white : fg,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = 20});
  final Widget child;
  final double padding;
  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Padding(padding: EdgeInsets.all(padding), child: child),
  );
}

class Heading extends StatelessWidget {
  const Heading(this.title, {super.key, this.subtitle, this.action});
  final String title;
  final String? subtitle;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    runSpacing: 14,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(subtitle!),
            ),
        ],
      ),
      if (action != null) action!,
    ],
  );
}

class ReportTile extends StatelessWidget {
  const ReportTile(this.r, {super.key});
  final Report r;
  @override
  Widget build(BuildContext context) => Panel(
    padding: 0,
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => context.push('/reports/${r.id}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
              child: Icon(
                categoryIcon(r.draft.category),
                color: Theme.of(context).colorScheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        r.draft.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      StatusTag(
                        r.disposition == 'Active' ? r.status : r.disposition,
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    r.draft.place.address.isEmpty
                        ? 'Pinned location'
                        : r.draft.place.address,
                  ),
                  const SizedBox(height: 12),
                  ProgressMeter(r.progress),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.text, {super.key, this.action});
  final String text;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Panel(
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.eco_outlined, size: 34),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center),
          if (action != null) action!,
        ],
      ),
    ),
  );
}

class Photos extends StatelessWidget {
  const Photos(this.values, {super.key, this.remove});
  final List<String> values;
  final void Function(int)? remove;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final (i, p) in values.indexed)
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 120,
                height: 96,
                child: p.startsWith(jpegPrefix)
                    ? Image.memory(
                        base64Decode(p.substring(jpegPrefix.length)),
                        fit: BoxFit.cover,
                        semanticLabel: 'Issue photo ${i + 1}',
                      )
                    : Image.network(
                        p,
                        fit: BoxFit.cover,
                        semanticLabel: 'Issue photo ${i + 1}',
                        errorBuilder: (_, _, _) => const Center(
                          child: Icon(Icons.broken_image_outlined),
                        ),
                      ),
              ),
            ),
            if (remove != null)
              Positioned(
                right: 0,
                top: 0,
                child: IconButton.filledTonal(
                  tooltip: 'Remove photo ${i + 1}',
                  onPressed: () => remove!(i),
                  icon: const Icon(Icons.close, size: 17),
                ),
              ),
          ],
        ),
    ],
  );
}

class PhotoField extends ConsumerStatefulWidget {
  const PhotoField({required this.photos, required this.onChanged, super.key});
  final List<String> photos;
  final ValueChanged<List<String>> onChanged;
  @override
  ConsumerState<PhotoField> createState() => _PhotoFieldState();
}

class _PhotoFieldState extends ConsumerState<PhotoField> {
  bool busy = false;
  Future<void> pick(ImageSource source) async {
    setState(() => busy = true);
    try {
      final files = await ref.read(photoLoaderProvider)(
        source,
        5 - widget.photos.length,
      );
      if (mounted) widget.onChanged([...widget.photos, ...files]);
    } catch (e) {
      if (mounted) message(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Photos(
        widget.photos,
        remove: busy
            ? null
            : (i) => widget.onChanged([...widget.photos]..removeAt(i)),
      ),
      if (widget.photos.length < 5)
        Wrap(
          spacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: busy ? null : () => pick(ImageSource.gallery),
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(busy ? 'Preparing photos…' : 'Add photos'),
            ),
            if (!kIsWeb &&
                [
                  TargetPlatform.android,
                  TargetPlatform.iOS,
                ].contains(defaultTargetPlatform))
              TextButton.icon(
                onPressed: busy ? null : () => pick(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Camera'),
              ),
          ],
        ),
    ],
  );
}

void message(BuildContext context, Object text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text.toString())));
