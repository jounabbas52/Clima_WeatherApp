import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clima_weather_app/account.dart';
import 'package:clima_weather_app/main.dart';
import 'widget_test.dart' show FakeWeather;

void main() {
  testWidgets(
    'Signup, bookmark, logout, reject bad credentials and restore preferences',
    (t) async {
      String stored = '{}';
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(local, (
        call,
      ) async {
        switch (call.method) {
          case 'save':
            stored = call.arguments;
            return null;
          case 'login':
            return call.arguments['password'] == 'example123'
                ? stored
                : 'invalid';
          case 'signup':
            return '{}';
          default:
            return null;
        }
      });
      Future<void> tap(String text) async {
        await t.ensureVisible(find.text(text));
        await t.pumpAndSettle();
        await t.tap(find.text(text));
        await t.pumpAndSettle();
      }

      Future<void> fill(String secret) async {
        await t.enterText(find.byType(TextField).first, 'demo@example.org');
        await t.enterText(find.byType(TextField).at(1), secret);
      }

      await t.pumpWidget(MyApp(service: FakeWeather()));
      await t.pumpAndSettle();
      await tap('Log in or sign up');
      await tap('New here? Sign up');
      await fill('example123');
      await t.enterText(find.byType(TextField).last, 'example123');
      await tap('Sign up');
      await t.tap(find.byTooltip('Save city'));
      await t.pumpAndSettle();
      await tap('°C');
      await tap('Log out · demo@example.org');
      await tap('Log in or sign up');
      await fill('wrongpass');
      await tap('Log in');
      expect(find.text('Incorrect email or password.'), findsOneWidget);
      await fill('example123');
      await tap('Log in');
      expect(find.byTooltip('Remove city'), findsOneWidget);
      expect(find.text('°F'), findsOneWidget);
    },
  );
}
