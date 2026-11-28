import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_lab_changelogs/app.dart';
import 'package:flutter_lab_changelogs/core/network/circuit_breaker.dart';
import 'package:flutter_lab_changelogs/features/projects/domain/change_category.dart';
import 'package:flutter_lab_changelogs/features/projects/presentation/app_controller.dart';
import 'package:flutter_lab_changelogs/features/projects/presentation/project_detail_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Explore shows degraded banner when Changelogs.md circuit is open',
      (WidgetTester tester) async {
    final breaker = CircuitBreaker(failureThreshold: 1);
    breaker.recordFailure(DataSourceType.changelogsMd, error: 'HTTP 503');
    final controller = AppController(circuitBreaker: breaker);
    await tester.runAsync(() => controller.init());

    await tester.pumpWidget(SmartChangelogsApp(controller: controller));
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.textContaining('Changelogs.md is currently degraded'),
      findsOneWidget,
    );
    controller.dispose();
  });

  testWidgets(
      'ProjectDetailScreen filters releases and opens UpgradeImpactSheet',
      (WidgetTester tester) async {
    final controller = AppController();
    await tester.runAsync(() => controller.init());

    final flutterProject = controller.projects.first;
    await tester.pumpWidget(
      MaterialApp(
        home: ProjectDetailScreen(
          project: flutterProject,
          controller: controller,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('v3.32.5'), findsOneWidget);
    expect(find.text('v3.32.0'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Breaking'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('v3.32.0'), findsOneWidget);
    expect(find.text('v3.32.5'), findsNothing);

    await tester.tap(find.text('Compare Versions'));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.textContaining('Upgrade Impact: Flutter'), findsOneWidget);
    expect(find.text('Copy Markdown'), findsOneWidget);
    controller.dispose();
  });

  testWidgets('Navigation tabs and Reduced Motion mode render cleanly',
      (WidgetTester tester) async {
    final controller = AppController();
    await tester.runAsync(() => controller.init());

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: SmartChangelogsApp(controller: controller),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Watchlist'));
    await tester.pump();
    expect(find.textContaining('Flutter (v3.32.5)'), findsOneWidget);

    await tester.tap(find.text('API Health'));
    await tester.pump();
    expect(find.text('Free API Providers & Circuit Breakers'), findsOneWidget);
    controller.dispose();
  });
}
