import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/accounts/domain/account.dart';
import '../features/reports/domain/report.dart';
import '../features/reports/data/outbox.dart';

final accountsProvider = Provider<Accounts>(
  (_) => throw StateError('Accounts missing'),
);
final reportsProvider = Provider<Reports>(
  (_) => throw StateError('Reports missing'),
);
final outboxProvider = Provider<Outbox>(
  (_) => throw StateError('Outbox missing'),
);
final demoProvider = Provider<bool>((_) => true);
final accountProvider = StreamProvider<Account?>(
  (ref) => ref.watch(accountsProvider).watch(),
);
final feedProvider = StreamProvider<List<Report>>(
  (ref) => ref.watch(reportsProvider).watch(),
);
final pendingProvider = StreamProvider.family<List<Json>, String>(
  (ref, uid) => ref.watch(outboxProvider).watch(uid),
);
