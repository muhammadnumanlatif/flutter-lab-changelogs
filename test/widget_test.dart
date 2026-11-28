import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_lab_changelogs/app.dart';
import 'package:flutter_lab_changelogs/core/config/api_config.dart';

void main() {
  testWidgets('SmartChangelogsApp boots and displays starter seed projects',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SmartChangelogsApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text(ApiConfig.appName), findsOneWidget);
    expect(find.text(ApiConfig.authorName), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('Dart SDK'), findsOneWidget);
  });
}
