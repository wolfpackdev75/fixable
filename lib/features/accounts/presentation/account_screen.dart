import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/services.dart';
import '../../reports/presentation/components.dart';
import '../data/firebase_accounts.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});
  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final email = TextEditingController(), password = TextEditingController();
  bool register = false, busy = false;
  String? error;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> act(Future<void> Function() fn, {bool close = true}) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await fn();
      if (mounted && close) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/');
        }
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.read(accountsProvider),
        demo = ref.watch(demoProvider),
        account = ref.watch(accountProvider).value;
    const webApp = String.fromEnvironment('GREENFIX_WEB_URL');
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Heading(
                account?.name ??
                    (demo
                        ? 'Try GreenFix'
                        : register
                        ? 'Create an account'
                        : 'Welcome back'),
              ),
              const SizedBox(height: 16),
              if (demo) ...[
                const Text(
                  'Demo workspace. Reports and profiles are stored on this device.',
                ),
                const SizedBox(height: 14),
                if (webApp.isNotEmpty)
                  TextButton(
                    onPressed: () => launchUrl(Uri.parse(webApp)),
                    child: const Text('Open connected web app'),
                  ),
              ],
              if (account != null) ...[
                Text(account.admin ? 'Municipal staff' : 'Resident'),
                const SizedBox(height: 12),
                if (!demo && pushSupported)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.notifications_outlined),
                    label: const Text('Enable repair notifications'),
                    onPressed: busy
                        ? null
                        : () => act(() async {
                            final enabled = await repository
                                .enableNotifications();
                            if (context.mounted)
                              message(
                                context,
                                enabled
                                    ? 'Repair notifications enabled.'
                                    : 'Notifications unavailable. Follow updates in My reports.',
                              );
                          }, close: false),
                  ),
                OutlinedButton(
                  onPressed: busy ? null : () => act(repository.signOut),
                  child: const Text('Sign out'),
                ),
              ] else if (demo) ...[
                FilledButton(
                  onPressed: busy
                      ? null
                      : () => act(() => repository.demoSignIn(staff: false)),
                  child: const Text('Continue as resident'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () => act(() => repository.demoSignIn(staff: true)),
                  child: const Text('Continue as staff'),
                ),
              ] else ...[
                AutofillGroup(
                  child: Column(
                    children: [
                      TextField(
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          labelText: 'Email address',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: password,
                        obscureText: true,
                        autofillHints: [
                          register
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Password',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () => act(
                          () => repository.email(
                            email.text.trim(),
                            password.text,
                            register: register,
                          ),
                        ),
                  child: Text(register ? 'Create account' : 'Sign in'),
                ),
                if (kIsWeb || nativeGoogle)
                  OutlinedButton(
                    onPressed: busy ? null : () => act(repository.google),
                    child: const Text('Continue with Google'),
                  ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() => register = !register),
                  child: Text(
                    register
                        ? 'Already registered? Sign in'
                        : 'Create a resident account',
                  ),
                ),
              ],
              if (account == null)
                TextButton(
                  onPressed: busy
                      ? null
                      : () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/');
                          }
                        },
                  child: const Text('Browse as guest'),
                ),
              if (busy) const LinearProgressIndicator(),
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
