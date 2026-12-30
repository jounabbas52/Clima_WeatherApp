import 'package:flutter/material.dart';
import 'weather.dart';

(String, IconData) condition(int code, bool day) => switch (code) {
  0 =>
    day
        ? ('Clear sky', Icons.wb_sunny_rounded)
        : ('Clear night', Icons.nightlight_round),
  1 || 2 => ('Partly cloudy', day ? Icons.wb_cloudy_rounded : Icons.cloud),
  3 => ('Overcast', Icons.cloud),
  45 || 48 => ('Fog', Icons.foggy),
  56 || 57 || 66 || 67 => ('Freezing rain', Icons.ac_unit),
  >= 51 && <= 55 => ('Drizzle', Icons.grain),
  >= 71 && <= 77 || 85 || 86 => ('Snow', Icons.ac_unit),
  >= 95 => ('Thunderstorms', Icons.thunderstorm),
  >= 61 && <= 82 => ('Rain', Icons.water_drop),
  _ => ('Unknown', Icons.help_outline),
};

class Dashboard extends StatelessWidget {
  const Dashboard(this.data, this.fahrenheit, {super.key});
  final Forecast data;
  final bool fahrenheit;
  String temp(num n) => '${(fahrenheit ? n * 1.8 + 32 : n).round()}°';
  static const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, icon) = condition(data.code, data.daylight);
    final time = data.time.toIso8601String();
    final today = data.days.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: data.daylight
                  ? const [Color(0xff12479a), Color(0xff16758c)]
                  : const [Color(0xff171e45), Color(0xff524b96)],
            ),
          ),
          child: DefaultTextStyle(
            style: const TextStyle(color: Colors.white, fontSize: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${time.substring(0, 10)}   •   ${time.substring(11, 16)} local',
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        alignment: Alignment.centerLeft,
                        fit: BoxFit.scaleDown,
                        child: Text(
                          temp(data.temperature),
                          style: const TextStyle(
                            fontSize: 94,
                            fontWeight: FontWeight.w300,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                    Icon(
                      icon,
                      size: 78,
                      color: data.code == 0
                          ? const Color(0xffffda84)
                          : Colors.white,
                    ),
                  ],
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Feels like ${temp(data.feels)}   •   H ${temp(today.high)}   L ${temp(today.low)}',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card.filled(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Row(
              children: [
                for (final (symbol, name, value) in [
                  (Icons.water_drop_outlined, 'Humidity', '${data.humidity}%'),
                  (Icons.air, 'Wind', '${data.wind.round()} km/h'),
                  (Icons.umbrella_outlined, 'Precip.', '${today.rain}%'),
                ])
                  Expanded(
                    child: Column(
                      children: [
                        Icon(symbol, color: theme.colorScheme.primary),
                        const SizedBox(height: 8),
                        Text(
                          value,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          name,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          '7-day forecast',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Card.outlined(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, day) in data.days.indexed) ...[
                if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          i == 0 ? 'Today' : weekdays[day.date.weekday - 1],
                        ),
                      ),
                      Tooltip(
                        message: condition(day.code, true).$1,
                        child: Icon(
                          condition(day.code, true).$2,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          '${day.rain}%',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: theme.colorScheme.primary),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(temp(day.low), textAlign: TextAlign.end),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          temp(day.high),
                          textAlign: TextAlign.end,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
