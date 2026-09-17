import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:pm_app/main.dart';
import 'package:pm_app/providers/app_provider.dart';

void main() {
  testWidgets('App loads home screen', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppProvider(),
        child: const PmApp(),
      ),
    );
    expect(find.text('Property Manager'), findsOneWidget);
  });
}
