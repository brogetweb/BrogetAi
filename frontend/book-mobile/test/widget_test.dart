import 'package:broget_book/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Splash shows the brand, then moves on', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ProviderScope(child: BrogetBookApp()));
    expect(find.textContaining('Broget'), findsWidgets);
    expect(find.textContaining('Travel easy'), findsOneWidget);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 2600));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.textContaining('Travel easy'), findsNothing);
  });
}
