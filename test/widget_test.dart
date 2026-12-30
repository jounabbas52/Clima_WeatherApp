import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clima_weather_app/main.dart';
import 'package:clima_weather_app/weather.dart';

class FakeWeather extends WeatherService {
  bool offline = false;
  @override
  Future<List<City>> search(String query) async => [
    (name: 'London', region: 'UK', lat: 51, lon: 0),
  ];
  @override
  Future<Forecast> load(City city) async {
    if (offline) throw Exception();
    return Forecast.fromJson({
      'current': {
        'time': '2026-12-30T12:00',
        'temperature_2m': city == karachi ? 20 : 10,
        'apparent_temperature': 19,
        'wind_speed_10m': 15,
        'relative_humidity_2m': 52,
        'weather_code': 0,
        'is_day': 1,
      },
      'daily': {
        'time': List.generate(
          7,
          (i) => DateTime(2026, 12, 30 + i).toIso8601String(),
        ),
        'weather_code': List.filled(7, 3),
        'temperature_2m_min': List.filled(7, 5),
        'temperature_2m_max': List.filled(7, 25),
        'precipitation_probability_max': List.filled(7, 40),
      },
    });
  }
}

void main() {
  testWidgets('Narrow dashboard switches units and cities', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MyApp(service: FakeWeather()));
    await tester.pumpAndSettle();
    expect(find.text('20°'), findsOneWidget);
    expect(find.text('Tue'), findsOneWidget);
    await tester.tap(find.text('°C'));
    await tester.pumpAndSettle();
    expect(find.text('68°'), findsOneWidget);
    await tester.tap(find.byTooltip('Search cities'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'London');
    await tester.tap(find.byTooltip('Find city'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('UK'));
    await tester.pumpAndSettle();
    expect(find.text('50°'), findsOneWidget);
  });
  testWidgets('Retry recovers and failed refresh keeps previous forecast', (
    tester,
  ) async {
    final service = FakeWeather()..offline = true;
    await tester.pumpWidget(MyApp(service: service));
    await tester.pumpAndSettle();
    service.offline = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('20°'), findsOneWidget);
    service.offline = true;
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();
    expect(find.text('20°'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
