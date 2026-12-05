import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'app/router.dart';
import 'app/services.dart';
import 'features/accounts/data/demo.dart';
import 'features/accounts/data/firebase_accounts.dart';
import 'features/accounts/domain/account.dart';
import 'features/reports/data/demo.dart';
import 'features/reports/data/firebase_reports.dart';
import 'features/reports/data/outbox.dart';
import 'features/reports/domain/report.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    runApp(await bootstrap());
  } catch (e) {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SelectableText(
                  'GreenFix could not start. Check the Firebase configuration and device storage.\n\n$e',
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<Widget> bootstrap() async {
  await Hive.initFlutter();
  const cloud = bool.fromEnvironment('GREENFIX_FIREBASE');
  final demo =
      !cloud || (!kIsWeb && defaultTargetPlatform == TargetPlatform.linux);
  final Accounts accounts;
  final Reports reports;
  String namespace = 'demo';
  if (demo) {
    accounts = DemoAccounts(await Hive.openBox<String>('demo_preferences'));
    final local = DemoReports(await Hive.openBox<String>('demo_reports'));
    await local.seed();
    reports = local;
  } else {
    const project = String.fromEnvironment('FIREBASE_PROJECT_ID');
    await Firebase.initializeApp(
      options: project.isEmpty
          ? null
          : const FirebaseOptions(
              apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
              appId: String.fromEnvironment('FIREBASE_APP_ID'),
              messagingSenderId: String.fromEnvironment('FIREBASE_SENDER_ID'),
              projectId: project,
              authDomain: String.fromEnvironment('FIREBASE_AUTH_DOMAIN'),
              storageBucket: String.fromEnvironment('FIREBASE_STORAGE_BUCKET'),
              iosBundleId: String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID'),
            ),
    );
    namespace = Firebase.app().options.projectId;
    const emulator = String.fromEnvironment('FIREBASE_EMULATOR_HOST');
    if (emulator.isNotEmpty) {
      await FirebaseAuth.instance.useAuthEmulator(emulator, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(emulator, 8080);
      await FirebaseStorage.instance.useStorageEmulator(emulator, 9199);
    }
    accounts = FirebaseAccounts(
      FirebaseAuth.instance,
      FirebaseFirestore.instance,
    );
    reports = FirebaseReports(
      FirebaseFirestore.instance,
      FirebaseStorage.instance,
    );
  }
  final outbox = Outbox(
    await Hive.openBox<String>('outbox_$namespace'),
    reports,
  );
  return ProviderScope(
    overrides: [
      accountsProvider.overrideWithValue(accounts),
      reportsProvider.overrideWithValue(reports),
      demoProvider.overrideWithValue(demo),
      outboxProvider.overrideWithValue(outbox),
    ],
    child: const GreenFix(),
  );
}

class GreenFix extends ConsumerStatefulWidget {
  const GreenFix({super.key});
  @override
  ConsumerState<GreenFix> createState() => _GreenFixState();
}

class _GreenFixState extends ConsumerState<GreenFix> {
  final router = createRouter();
  final messenger = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<RemoteMessage>? opened, foreground;
  late final Outbox outbox;
  @override
  void initState() {
    super.initState();
    outbox = ref.read(outboxProvider);
    if (!ref.read(demoProvider) && pushSupported) {
      opened = FirebaseMessaging.onMessageOpenedApp.listen(openMessage);
      foreground = FirebaseMessaging.onMessage.listen(
        (m) => messenger.currentState?.showSnackBar(
          SnackBar(
            content: Text(m.notification?.body ?? 'Repair progress updated.'),
            action: SnackBarAction(
              label: 'View',
              onPressed: () => openMessage(m),
            ),
          ),
        ),
      );
      FirebaseMessaging.instance
          .getInitialMessage()
          .then((m) {
            if (mounted && m != null) openMessage(m);
          })
          .catchError((Object e) => debugPrint('Notification unavailable: $e'));
    }
  }

  void openMessage(RemoteMessage m) {
    final id = m.data['reportId'];
    if (id is String && RegExp(r'^[A-Za-z0-9-]+$').hasMatch(id))
      router.go('/reports/$id');
  }

  @override
  void dispose() {
    opened?.cancel();
    foreground?.cancel();
    outbox.dispose();
    router.dispose();
    super.dispose();
  }

  ThemeData theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: const Color(0xff2e7d32),
          brightness: brightness,
        ).copyWith(
          primary: dark ? const Color(0xffa6dfa2) : const Color(0xff2e7439),
          secondaryContainer: dark
              ? const Color(0xff24462e)
              : const Color(0xffe8f5e9),
          surface: dark ? const Color(0xff152119) : Colors.white,
          outlineVariant: dark
              ? const Color(0xff36473b)
              : const Color(0xffdae2d7),
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark
          ? const Color(0xff0f1a12)
          : const Color(0xfff8faf7),
      cardTheme: CardThemeData(color: scheme.surface),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(accountProvider, (_, next) {
      if (next.hasValue) outbox.activate(next.value?.id);
    });
    return MaterialApp.router(
      title: 'GreenFix',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messenger,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: router,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
