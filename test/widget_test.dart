import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_split/main.dart';

void main() {
  testWidgets('WelcomeSplashScreen renders app title and Enter App button',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: SplitSplitApp(),
      ),
    );

    expect(find.text('SplitSplit'), findsOneWidget);
    expect(find.text('Enter App'), findsOneWidget);
  });
}
