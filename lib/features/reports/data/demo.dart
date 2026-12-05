import 'dart:convert';
import 'package:hive_ce_flutter/hive_flutter.dart';
import '../domain/report.dart';

class DemoReports implements Reports {
  DemoReports(this.box);
  final Box<String> box;
  Future<void> seed() async {
    if (box.containsKey('_seed')) return;
    final now = DateTime.now().toUtc();
    final examples = [
      (
        'GF-1048',
        'Uneven sidewalk on Palmerston',
        'Sidewalk',
        'Medium',
        'Palmerston Ave & College St',
        43.6559,
        -79.4101,
        45,
        'Paving crew has removed the damaged slabs.',
      ),
      (
        'GF-1047',
        'Streetlight out near the park',
        'Streetlight',
        'High',
        'Trinity Bellwoods Park',
        43.6478,
        -79.4145,
        10,
        'Lighting team assigned for inspection.',
      ),
      (
        'GF-1046',
        'Blocked drain on Shaw Street',
        'Drainage',
        'Medium',
        'Shaw St & Dundas St W',
        43.6495,
        -79.4186,
        100,
        'Drain cleared and flow checked.',
      ),
      (
        'GF-1045',
        'Pothole at the crossing',
        'Pothole',
        'High',
        'College St & Bathurst St',
        43.6567,
        -79.4071,
        0,
        'Report received.',
      ),
    ];
    for (final (i, e) in examples.indexed) {
      final date = now.subtract(Duration(days: i + 2));
      final r = Report(
        id: e.$1,
        owner: 'demo-resident',
        created: date,
        updated: date.add(const Duration(hours: 4)),
        draft: Draft(
          title: e.$2,
          description: 'A resident reported this issue at ${e.$5}.',
          category: e.$3,
          severity: e.$4,
          place: Place(e.$5, e.$6, e.$7),
          photos: const [],
        ),
        history: [
          Update(0, 'Report received.', date, 'Resident'),
          if (e.$8 != 0)
            Update(
              e.$8,
              e.$9,
              date.add(const Duration(hours: 4)),
              'City works',
            ),
        ],
        votes: 3 + i,
      );
      await box.put(r.id, jsonEncode(r.toJson()));
    }
    await box.put('_seed', '1');
  }

  List<Report> _all() => [
    for (final k in box.keys.whereType<String>().where(
      (k) => !k.startsWith('_'),
    ))
      Report.fromJson(k, jsonDecode(box.get(k)!)),
  ]..sort((a, b) => b.created.compareTo(a.created));
  @override
  Stream<List<Report>> watch() async* {
    yield _all();
    yield* box.watch().map((_) => _all());
  }

  @override
  Future<void> submit(String id, String owner, Draft draft) async {
    if (box.containsKey(id)) return;
    final now = DateTime.now();
    final report = Report(
      id: id,
      draft: draft,
      owner: owner,
      created: now,
      updated: now,
      history: [Update(0, 'Report submitted.', now, 'Resident')],
    );
    await box.put(id, jsonEncode(report.toJson()));
  }

  Json _get(String id) => jsonDecode(box.get(id)!);
  @override
  Future<void> edit(Report report, String actor, Draft draft) async {
    final j = _get(report.id);
    if (j['reporterId'] != actor ||
        j['progress'] != 0 ||
        j['disposition'] != 'Active')
      throw StateError('This report is no longer pending.');
    await box.put(
      report.id,
      jsonEncode({
        ...j,
        ...draft.toJson(),
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      }),
    );
  }

  @override
  Future<void> vote(String id, String actor) async {
    final key = '_vote/$actor/$id';
    if (box.containsKey(key)) return;
    final j = _get(id);
    j['upvotes']++;
    await box.putAll({id: jsonEncode(j), key: '1'});
  }

  @override
  Future<void> update(Report report, String actor, StaffChange change) async {
    if (actor != 'demo-staff') throw StateError('Staff access required.');
    change.validate();
    final j = _get(report.id);
    if (j['updatedAt'] != report.updated.toUtc().toIso8601String())
      throw StateError('Report changed. Reopen the update form.');
    final now = DateTime.now();
    j.addAll({
      'updatedAt': now.toUtc().toIso8601String(),
      'assignedTo': change.team,
      'disposition': change.disposition,
      'reason': change.reason,
      'afterPhotos': [...j['afterPhotos'], ...change.photos],
      'progress': change.progress,
      'status': statusFor(change.progress),
    });
    (j['progressHistory'] as List).add(
      Update(change.progress, change.note, now, 'City works').toJson(),
    );
    await box.put(report.id, jsonEncode(j));
  }
}
