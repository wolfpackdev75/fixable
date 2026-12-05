import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';
import '../domain/report.dart';

class FirebaseReports implements Reports {
  FirebaseReports(this.db, this.storage);
  final FirebaseFirestore db;
  final FirebaseStorage storage;
  CollectionReference<Json> get reports => db.collection('reports');

  Report _read(DocumentSnapshot<Json> doc) {
    final j = doc.data()!;
    String time(dynamic v) =>
        (v as Timestamp?)?.toDate().toUtc().toIso8601String() ??
        DateTime.now().toUtc().toIso8601String();
    final loc = Map<String, dynamic>.from(j['location']);
    final point = loc['point'] as GeoPoint?;
    return Report.fromJson(doc.id, {
      ...j,
      'location': {
        'address': loc['address'],
        'lat': point?.latitude,
        'lng': point?.longitude,
      },
      'createdAt': time(j['createdAt']),
      'updatedAt': time(j['updatedAt']),
      'progressHistory': [
        for (final h in j['progressHistory'])
          {...h as Map, 'timestamp': time(h['timestamp'])},
      ],
    });
  }

  @override
  Stream<List<Report>> watch() => reports
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(_read).toList());

  Future<List<String>> _upload(
    String id,
    String actor,
    List<String> photos,
    String batch,
  ) async {
    final urls = <String>[];
    for (final (i, photo) in photos.indexed) {
      if (photo.startsWith('https://')) {
        urls.add(photo);
        continue;
      }
      final bytes = base64Decode(photo.split(',').last);
      final file = storage.ref('photos/$actor/$id/$batch-$i.jpg');
      await file.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      urls.add(await file.getDownloadURL());
    }
    return urls;
  }

  Future<Json> _fields(
    String id,
    String actor,
    Draft draft,
    String batch,
  ) async => {
    ...draft.toJson(),
    'photoUrls': await _upload(id, actor, draft.photos, batch),
    'location': {
      'address': draft.place.address,
      'point': draft.place.pinned
          ? GeoPoint(draft.place.lat!, draft.place.lng!)
          : null,
    },
  };
  @override
  Future<void> submit(String id, String owner, Draft draft) async {
    final ref = reports.doc(id);
    if ((await ref.get(const GetOptions(source: Source.server))).exists) return;
    final fields = await _fields(id, owner, draft, 'original');
    await db.runTransaction((tx) async {
      if ((await tx.get(ref)).exists) return;
      tx.set(ref, {
        ...fields,
        'reporterId': owner,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'progress': 0,
        'status': statusFor(0),
        'progressHistory': [
          {
            'value': 0,
            'note': 'Report submitted.',
            'timestamp': Timestamp.now(),
            'updatedBy': owner,
          },
        ],
        'upvotes': 0,
        'assignedTo': '',
        'afterPhotos': [],
        'disposition': 'Active',
        'reason': '',
      });
    });
  }

  @override
  Future<void> edit(Report report, String actor, Draft draft) async {
    final fields = await _fields(report.id, actor, draft, const Uuid().v4());
    await reports.doc(report.id).update({
      ...fields,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> vote(String id, String actor) async {
    final ref = reports.doc(id), vote = ref.collection('votes').doc(actor);
    await db.runTransaction((tx) async {
      if ((await tx.get(vote)).exists) return;
      tx.set(vote, {'createdAt': FieldValue.serverTimestamp()});
      tx.update(ref, {'upvotes': FieldValue.increment(1)});
    });
  }

  @override
  Future<void> update(Report report, String actor, StaffChange change) async {
    change.validate();
    final ref = reports.doc(report.id);
    final urls = await _upload(
      report.id,
      actor,
      change.photos,
      const Uuid().v4(),
    );
    await db.runTransaction((tx) async {
      final current = _read(await tx.get(ref));
      if (current.updated != report.updated)
        throw StateError('Another update arrived. Reopen the form to see it.');
      tx.update(ref, {
        'assignedTo': change.team,
        'disposition': change.disposition,
        'reason': change.reason,
        'updatedAt': FieldValue.serverTimestamp(),
        'progress': change.progress,
        'status': statusFor(change.progress),
        'afterPhotos': [...current.after, ...urls],
        'progressHistory': FieldValue.arrayUnion([
          {
            'value': change.progress,
            'note': change.note.trim(),
            'timestamp': Timestamp.now(),
            'updatedBy': actor,
          },
        ]),
      });
    });
  }
}
