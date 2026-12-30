import 'package:flutter/material.dart';
import 'weather.dart';
import 'dashboard.dart';
import 'account.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.service = const WeatherService()});
  final WeatherService service;
  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness brightness) => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff3268be),
        brightness: brightness,
      ),
    );
    return MaterialApp(
      title: 'Clima',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: Home(service),
    );
  }
}

class Home extends StatefulWidget {
  const Home(this.service, {super.key});
  final WeatherService service;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  City city = karachi;
  Forecast? forecast;
  bool fahrenheit = false, busy = false, failed = false;
  int request = 0;
  Profile? user;
  Future<void> account() async {
    if (user == null) {
      final profile = await Navigator.push<Profile>(
        context,
        MaterialPageRoute(builder: (_) => const AccountPage()),
      );
      if (!mounted || profile == null) return;
      setState(() {
        user = profile;
        fahrenheit = profile.fahrenheit;
      });
    } else {
      await local.invokeMethod<void>('logout');
      if (!mounted) return;
      setState(() {
        user = null;
        fahrenheit = false;
      });
      await refresh(karachi);
    }
  }

  Future<void> save() async {
    final profile = user;
    if (profile == null) return;
    profile.fahrenheit = fahrenheit;
    try {
      await profile.save();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Changes could not be saved.')),
        );
      }
    }
  }

  Future<void> share() async {
    final f = forecast!;
    final value = (fahrenheit ? f.temperature * 1.8 + 32 : f.temperature)
        .round();
    await local.invokeMethod<void>(
      'share',
      '${city.name}, ${city.region} • $value°${fahrenheit ? "F" : "C"} • ${condition(f.code, f.daylight).$1}\nPrecipitation chance today: ${f.days.first.rain}%\nClima · Open-Meteo.com',
    );
  }

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh([City? selected]) async {
    final id = ++request;
    setState(() {
      if (selected != null && selected != city) {
        city = selected;
        forecast = null;
      }
      busy = true;
      failed = false;
    });
    try {
      final data = await widget.service.load(city);
      if (mounted && request == id) setState(() => forecast = data);
    } catch (_) {
      if (mounted && request == id) setState(() => failed = true);
    } finally {
      if (mounted && request == id) setState(() => busy = false);
    }
  }

  Future<void> choose() async {
    final selected = await showModalBottomSheet<City>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => CitySearch(widget.service),
    );
    if (mounted && selected != null) await refresh(selected);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Clima', style: TextStyle(fontWeight: FontWeight.w800)),
      actions: [
        TextButton(
          onPressed: () {
            setState(() => fahrenheit = !fahrenheit);
            save();
          },
          child: Text(fahrenheit ? '°F' : '°C'),
        ),
        IconButton(
          tooltip: 'Search cities',
          onPressed: choose,
          icon: const Icon(Icons.search_rounded),
        ),
        IconButton(
          tooltip: 'Share forecast',
          onPressed: forecast == null ? null : share,
          icon: const Icon(Icons.share_outlined),
        ),
      ],
    ),
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextButton.icon(
                            onPressed: account,
                            icon: Icon(
                              user == null
                                  ? Icons.person_outline
                                  : Icons.logout,
                            ),
                            label: Text(
                              user == null
                                  ? 'Log in or sign up'
                                  : 'Log out · ${user!.email}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (user != null)
                          IconButton(
                            tooltip: user!.cities.contains(city)
                                ? 'Remove city'
                                : 'Save city',
                            icon: Icon(
                              user!.cities.contains(city)
                                  ? Icons.bookmark
                                  : Icons.bookmark_border,
                            ),
                            onPressed: () {
                              setState(() {
                                if (!user!.cities.remove(city)) {
                                  user!.cities.add(city);
                                }
                              });
                              save();
                            },
                          ),
                      ],
                    ),
                    if (user != null && user!.cities.isNotEmpty)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final c in user!.cities)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(c.name),
                                  tooltip: c.region,
                                  selected: c == city,
                                  onSelected: (_) => refresh(c),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      onTap: choose,
                      leading: const Icon(Icons.location_on_outlined),
                      title: Text(
                        city.name,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(city.region),
                      trailing: IconButton(
                        tooltip: 'Refresh',
                        onPressed: busy ? null : refresh,
                        icon: const Icon(Icons.refresh),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (busy) const LinearProgressIndicator(),
                    if (failed)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Text(
                                forecast == null
                                    ? 'Couldn’t load weather. Check your connection.'
                                    : 'Refresh failed. Showing the last forecast.',
                              ),
                              FilledButton.tonal(
                                onPressed: refresh,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (forecast != null) Dashboard(forecast!, fahrenheit),
                    const SizedBox(height: 20),
                    const Text(
                      'Weather data by Open-Meteo.com',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class CitySearch extends StatefulWidget {
  const CitySearch(this.service, {super.key});
  final WeatherService service;
  @override
  State<CitySearch> createState() => _CitySearchState();
}

class _CitySearchState extends State<CitySearch> {
  final input = TextEditingController();
  Future<List<City>>? results;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void submit() {
    final query = input.text.trim();
    final search = query.length < 2 ? null : widget.service.search(query);
    setState(() {
      results = search;
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      16,
      0,
      16,
      MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: input,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => submit(),
          onChanged: (_) {
            if (results != null) setState(() => results = null);
          },
          decoration: InputDecoration(
            labelText: 'City name',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              onPressed: submit,
              tooltip: 'Find city',
              icon: const Icon(Icons.search),
            ),
          ),
        ),
        Flexible(
          child: FutureBuilder<List<City>>(
            future: results,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LinearProgressIndicator();
              }
              final cities = snapshot.data ?? [];
              if (cities.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    snapshot.hasError
                        ? 'Search failed. Try again.'
                        : results == null
                        ? 'Enter at least two characters and press search.'
                        : 'No cities found. Try another spelling.',
                  ),
                );
              }
              return ListView(
                shrinkWrap: true,
                children: [
                  for (final city in cities)
                    ListTile(
                      title: Text(city.name),
                      subtitle: Text(city.region),
                      onTap: () => Navigator.pop(context, city),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}
