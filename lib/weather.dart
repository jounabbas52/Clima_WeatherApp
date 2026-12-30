import 'dart:convert';
import 'package:http/http.dart' as http;

typedef City = ({String name, String region, num lat, num lon});
const karachi = (name: 'Karachi', region: 'Pakistan', lat: 24.86, lon: 67.01);
typedef Day = ({DateTime date, int code, num low, num high, int rain});

class Forecast {
  final DateTime time;
  final num temperature, feels, wind, humidity;
  final int code;
  final bool daylight;
  final List<Day> days;

  Forecast.fromJson(Map<String, dynamic> data)
    : this._(data['current'], data['daily']);

  Forecast._(Map current, Map daily)
    : time = DateTime.parse(current['time']),
      temperature = current['temperature_2m'],
      feels = current['apparent_temperature'],
      wind = current['wind_speed_10m'],
      humidity = current['relative_humidity_2m'],
      code = current['weather_code'],
      daylight = current['is_day'] == 1,
      days = List<Day>.generate(
        7,
        (i) => (
          date: DateTime.parse(daily['time'][i]),
          code: daily['weather_code'][i] as int,
          low: daily['temperature_2m_min'][i] as num,
          high: daily['temperature_2m_max'][i] as num,
          rain: daily['precipitation_probability_max'][i] as int,
        ),
      );
}

class WeatherService {
  const WeatherService();
  Future<Map<String, dynamic>> _get(Uri uri) async {
    final response = await http.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw Exception('Weather service unavailable');
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<List<City>> search(String query) async {
    final data = await _get(
      Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
        'name': query,
        'count': '8',
      }),
    );
    return [
      for (final item in data['results'] ?? [])
        (
          name: item['name'] as String,
          region: [
            item['admin1'],
            item['country'],
          ].whereType<String>().join(', '),
          lat: item['latitude'] as num,
          lon: item['longitude'] as num,
        ),
    ];
  }

  Future<Forecast> load(City city) async => Forecast.fromJson(
    await _get(
      Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': '${city.lat}',
        'longitude': '${city.lon}',
        'timezone': 'auto',
        'forecast_days': '7',
        'current':
            'temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day',
        'daily':
            'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
      }),
    ),
  );
}
