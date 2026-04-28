import 'package:ahira_app/main.dart';
import 'package:ahira_app/providers/app_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('app renders login flow', (WidgetTester tester) async {
    final originalErrorBuilder = ErrorWidget.builder;
    addTearDown(() => ErrorWidget.builder = originalErrorBuilder);
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppProvider()..init(),
        child: const AhiraApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('AHIRA'), findsWidgets);
    expect(find.byType(Scaffold), findsWidgets);
  });
}
