import 'dart:math' as math;

const categories = [
  'Pothole',
  'Road damage',
  'Sidewalk',
  'Wall',
  'Streetlight',
  'Drainage',
  'Other',
];
const severities = ['Low', 'Medium', 'High'];
const statuses = ['Submitted', 'Under review', 'In progress', 'Completed'];
const dispositions = ['Active', 'Duplicate', 'Rejected'];
typedef Json = Map<String, dynamic>;
String statusFor(int value) {
  RangeError.checkValueInInterval(value, 0, 100, 'progress');
  return statuses[value == 0
      ? 0
      : value < 25
      ? 1
      : value < 100
      ? 2
      : 3];
}

class Place {
  const Place(this.address, [this.lat, this.lng]);
  final String address;
  final double? lat, lng;
  bool get pinned => lat != null && lng != null;
  Json toJson() => {'address': address, 'lat': lat, 'lng': lng};
  factory Place.fromJson(Json j) =>
      Place(j['address'], j['lat']?.toDouble(), j['lng']?.toDouble());
  double distanceTo(Place other) {
    if (!pinned || !other.pinned) return double.infinity;
    const rad = math.pi / 180;
    final a =
        math.pow(math.sin((other.lat! - lat!) * rad / 2), 2) +
        math.cos(lat! * rad) *
            math.cos(other.lat! * rad) *
            math.pow(math.sin((other.lng! - lng!) * rad / 2), 2);
    return 12742000 * math.asin(math.sqrt(a.clamp(0, 1)));
  }
}

class Update {
  const Update(this.value, this.note, this.time, this.by);
  final int value;
  final String note, by;
  final DateTime time;
  Json toJson() => {
    'value': value,
    'note': note,
    'timestamp': time.toUtc().toIso8601String(),
    'updatedBy': by,
  };
  factory Update.fromJson(Json j) => Update(
    j['value'],
    j['note'],
    DateTime.parse(j['timestamp']),
    j['updatedBy'],
  );
}

class Draft {
  const Draft({
    required this.title,
    required this.description,
    required this.category,
    required this.severity,
    required this.place,
    required this.photos,
  });
  final String title, description, category, severity;
  final Place place;

  /// JPEG data URIs until upload, then HTTPS download URLs.
  final List<String> photos;
  String? validate() {
    if (title.trim().isEmpty || title.length > 100)
      return 'Enter a title of 1-100 characters.';
    if (description.trim().isEmpty || description.length > 2000)
      return 'Describe the issue in 1-2000 characters.';
    if (!categories.contains(category) || !severities.contains(severity))
      return 'Select a category and severity.';
    if (place.address.trim().isEmpty && !place.pinned)
      return 'Enter an address or choose a map pin.';
    if (place.address.length > 250 ||
        (place.lat == null) != (place.lng == null) ||
        (place.pinned &&
            (!(place.lat!.abs() <= 90) || !(place.lng!.abs() <= 180))))
      return 'Check the location.';
    if (photos.isEmpty || photos.length > 5)
      return 'Attach 1-5 photos of the issue.';
    return null;
  }

  Json toJson() => {
    'title': title.trim(),
    'description': description.trim(),
    'category': category,
    'severity': severity,
    'location': place.toJson(),
    'photoUrls': photos,
  };
  factory Draft.fromJson(Json j) => Draft(
    title: j['title'],
    description: j['description'],
    category: j['category'],
    severity: j['severity'],
    place: Place.fromJson(Map.from(j['location'])),
    photos: List<String>.from(j['photoUrls']),
  );
}

class Report {
  const Report({
    required this.id,
    required this.draft,
    required this.owner,
    required this.created,
    required this.updated,
    required this.history,
    this.votes = 0,
    this.team = '',
    this.disposition = 'Active',
    this.reason = '',
    this.after = const [],
  });
  final String id, owner, team, disposition, reason;
  final Draft draft;
  final DateTime created, updated;
  final List<Update> history;
  final List<String> after;
  final int votes;
  int get progress => history.last.value;
  String get status => statusFor(progress);
  bool similarTo(String category, Place place) =>
      draft.category == category &&
      progress < 100 &&
      disposition == 'Active' &&
      draft.place.distanceTo(place) <= 50;
  Json toJson() => {
    ...draft.toJson(),
    'reporterId': owner,
    'createdAt': created.toUtc().toIso8601String(),
    'updatedAt': updated.toUtc().toIso8601String(),
    'progress': progress,
    'status': status,
    'progressHistory': history.map((h) => h.toJson()).toList(),
    'upvotes': votes,
    'assignedTo': team,
    'disposition': disposition,
    'reason': reason,
    'afterPhotos': after,
  };
  factory Report.fromJson(String id, Json j) => Report(
    id: id,
    draft: Draft.fromJson(j),
    owner: j['reporterId'],
    created: DateTime.parse(j['createdAt']),
    updated: DateTime.parse(j['updatedAt']),
    history: [
      for (final h in j['progressHistory']) Update.fromJson(Map.from(h)),
    ],
    votes: j['upvotes'],
    team: j['assignedTo'],
    disposition: j['disposition'] ?? 'Active',
    reason: j['reason'] ?? '',
    after: List<String>.from(j['afterPhotos'] ?? []),
  );
}

class StaffChange {
  const StaffChange(
    this.progress,
    this.note,
    this.team,
    this.disposition,
    this.reason,
    this.photos,
  );
  final int progress;
  final String note, team, disposition, reason;
  final List<String> photos;
  void validate() {
    statusFor(progress);
    if (note.trim().isEmpty ||
        note.length > 1000 ||
        team.length > 100 ||
        reason.length > 500 ||
        !dispositions.contains(disposition) ||
        (disposition != 'Active' && reason.trim().isEmpty) ||
        photos.length > 5) {
      throw const FormatException(
        'Add an update note and a reason for duplicate or rejected reports.',
      );
    }
  }
}

abstract interface class Reports {
  Stream<List<Report>> watch();
  Future<void> submit(String id, String owner, Draft draft);
  Future<void> edit(Report report, String actor, Draft draft);
  Future<void> vote(String id, String actor);
  Future<void> update(Report report, String actor, StaffChange change);
}
