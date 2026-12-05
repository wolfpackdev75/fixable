import 'package:hive_ce_flutter/hive_flutter.dart';
import '../domain/account.dart';

class DemoAccounts implements Accounts {
  DemoAccounts(this.box);
  final Box<String> box;
  Account? _current() => switch (box.get('account')) {
    'staff' => const Account('demo-staff', 'City works', admin: true),
    'resident' => const Account('demo-resident', 'Local resident'),
    _ => null,
  };
  @override
  Stream<Account?> watch() async* {
    yield _current();
    yield* box.watch(key: 'account').map((_) => _current());
  }

  @override
  Future<void> demoSignIn({required bool staff}) =>
      box.put('account', staff ? 'staff' : 'resident');
  @override
  Future<void> signOut() => box.delete('account');
  @override
  Future<void> email(String email, String password, {required bool register}) =>
      throw UnsupportedError('Choose a demo profile.');
  @override
  Future<void> google() => throw UnsupportedError('Choose a demo profile.');
  @override
  Future<bool> enableNotifications() async => false;
}
