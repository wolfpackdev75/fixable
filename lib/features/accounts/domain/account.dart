class Account {
  const Account(this.id, this.name, {this.admin = false});
  final String id;
  final String name;
  final bool admin;
}

abstract interface class Accounts {
  Stream<Account?> watch();
  Future<void> email(String email, String password, {required bool register});
  Future<void> google();
  Future<void> signOut();
  Future<void> demoSignIn({required bool staff});
  Future<bool> enableNotifications();
}
