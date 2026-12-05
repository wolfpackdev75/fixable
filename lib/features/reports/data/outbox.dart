import 'dart:async';
import 'dart:convert';
import 'package:hive_ce_flutter/hive_flutter.dart';
import '../domain/report.dart';

/// Acknowledges submission after the draft and compressed photos are persisted.
/// Records are scoped to the active account and keep their ID across retries.
class Outbox {
  Outbox(this.box, this.repo);
  final Box<String> box;
  final Reports repo;
  String? _owner;
  bool _running = false;
  Timer? _timer;
  void activate(String? owner) {
    _owner = owner;
    _timer?.cancel();
    if (owner != null) {
      _timer = Timer.periodic(
        const Duration(seconds: 30),
        (_) => unawaited(flush()),
      );
      unawaited(flush());
    }
  }

  List<Json> pending(String owner) => [
    for (final text in box.values)
      if ((jsonDecode(text) as Json)['owner'] == owner) jsonDecode(text),
  ];
  Stream<List<Json>> watch(String owner) async* {
    yield pending(owner);
    yield* box.watch().map((_) => pending(owner));
  }

  Future<void> enqueue(String id, String owner, Draft draft) async {
    final error = draft.validate();
    if (error != null) throw FormatException(error);
    if (owner != _owner) throw StateError('Sign in again before submitting.');
    await box.put(
      id,
      jsonEncode({
        'id': id,
        'owner': owner,
        'draft': draft.toJson(),
        'error': '',
      }),
    );
    unawaited(flush());
  }

  Future<void> flush() async {
    if (_running || _owner == null) return;
    _running = true;
    try {
      for (final key in box.keys.toList()) {
        final text = box.get(key);
        if (text == null) continue;
        final j = jsonDecode(text) as Json;
        if (j['owner'] != _owner) continue;
        try {
          await repo.submit(
            key as String,
            j['owner'],
            Draft.fromJson(j['draft']),
          );
          await box.delete(key);
        } catch (e) {
          if (j['error'] != e.toString()) {
            j['error'] = e.toString();
            await box.put(key, jsonEncode(j));
          }
        }
      }
    } finally {
      _running = false;
    }
  }

  void dispose() {
    _timer?.cancel();
  }
}
