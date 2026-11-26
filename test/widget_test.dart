import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:huid_print/main.dart';

void main() {
  testWidgets('HUID App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: HuidPrintApp(),
      ),
    );

    // Verify title presence
    expect(find.text('HUID & Tunch Print Pro'), findsOneWidget);
  });
}
