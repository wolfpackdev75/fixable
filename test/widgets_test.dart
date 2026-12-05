import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:greenfix/app/services.dart';
import 'package:greenfix/features/reports/presentation/components.dart';
import 'package:greenfix/features/reports/presentation/report_form.dart';

void main() {
  testWidgets('progress bar animates to its new percentage', (tester) async {
    Widget meter(int n) => MaterialApp(home: Scaffold(body: ProgressMeter(n)));
    await tester.pumpWidget(meter(0));
    await tester.pumpAndSettle();
    await tester.pumpWidget(meter(65));
    await tester.pump(const Duration(milliseconds: 150));
    final partial = tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
        .value!;
    expect(partial, greaterThan(0));
    expect(partial, lessThan(.65));
    await tester.pumpAndSettle();
    expect(find.text('65%'), findsOneWidget);
  });
  testWidgets(
    'incomplete form shows a validation error and retains the draft',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [feedProvider.overrideWith((_) => Stream.value([]))],
          child: const MaterialApp(
            home: Scaffold(body: SingleChildScrollView(child: ReportForm())),
          ),
        ),
      );
      final submit = find.text('Submit report');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(find.text('Enter a title of 1-100 characters.'), findsOneWidget);
      final title = find.widgetWithText(TextField, 'Title');
      await tester.ensureVisible(title);
      await tester.enterText(title, 'Broken lamp');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(
        find.text('Describe the issue in 1-2000 characters.'),
        findsOneWidget,
      );
      expect(find.text('Broken lamp'), findsOneWidget);
    },
  );
}
