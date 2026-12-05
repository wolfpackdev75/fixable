import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenfix/features/reports/presentation/components.dart';
import 'package:greenfix/main.dart' as app;
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'resident signs in, submits a photo report and tracks its progress',
    (tester) async {
      final jpeg =
          'data:image/jpeg;base64,${base64Encode(img.encodeJpg(img.Image(width: 8, height: 8)))}';
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            photoLoaderProvider.overrideWithValue((_, _) async => [jpeg]),
          ],
          child: await app.bootstrap(),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tapText(String text) async {
        final f = find.text(text).last;
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      final unique =
          'Broken streetlight ${DateTime.now().millisecondsSinceEpoch}';
      await tapText('Report an issue');
      for (final (label, value) in [
        ('Title', unique),
        ('Description', 'The lamp flickers at the crossing.'),
        ('Street address or landmark', '42 Park Road'),
      ]) {
        final f = find.widgetWithText(TextField, label);
        await tester.ensureVisible(f);
        await tester.enterText(f, value);
      }
      await tapText('Add photos');
      await tapText('Submit report');
      if (find.text('Continue as resident').evaluate().isNotEmpty)
        await tapText('Continue as resident');
      await tester.pumpAndSettle();
      expect(find.text('Report submitted'), findsOneWidget);
      await tapText('Track report');
      expect(find.text(unique), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('Repair timeline'), findsOneWidget);
    },
  );
}
