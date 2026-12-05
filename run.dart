#!/usr/bin/env dart

import 'dart:io';

String defaultDevice() {
  if (Platform.isLinux) {
    final env = Platform.environment;
    final wsl =
        env.containsKey('WSL_DISTRO_NAME') ||
        Platform.operatingSystemVersion.toLowerCase().contains('microsoft');
    final desktop = [
      env['DISPLAY'],
      env['WAYLAND_DISPLAY'],
    ].any((display) => display != null && display.isNotEmpty);
    if (wsl || !desktop) return 'web-server';
  }
  return Platform.operatingSystem;
}

Future<void> main(List<String> args) async {
  final deviceSelected = args.any(
    (arg) =>
        arg.startsWith('-d') ||
        arg == '--device-id' ||
        arg.startsWith('--device-id='),
  );
  final options = <String>[];
  if (!deviceSelected) {
    final device = defaultDevice();
    stdout.writeln('Starting GreenFix on $device.');
    options.addAll(['-d', device]);
    if (device == 'web-server') {
      // Keep the browser origin (and its local reports) stable across runs.
      if (!args.any(
        (arg) => arg == '--web-port' || arg.startsWith('--web-port='),
      )) {
        options.addAll(['--web-port', '7357']);
      }
      stdout.writeln('Open the local URL printed by Flutter in your browser.');
    }
  }
  try {
    final flutter = await Process.start(
      Platform.isWindows ? 'flutter.bat' : 'flutter',
      ['run', ...options, ...args],
      workingDirectory: File.fromUri(Platform.script).parent.path,
      mode: ProcessStartMode.inheritStdio,
    );
    exitCode = await flutter.exitCode;
  } on ProcessException catch (error) {
    stderr.writeln(
      'Could not start Flutter. Add the Flutter SDK bin directory to PATH.\n$error',
    );
    exitCode = 1;
  }
}
