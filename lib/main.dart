import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'data.dart';
import 'room.dart';
import 'services/train_api.dart';
import 'tabs.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initStore();
  runApp(
    ValueListenableBuilder<ThemeMode>(
      valueListenable: themeMode,
      builder: (_, m, __) => MaterialApp(
        title: 'Rail Circle',
        debugShowCheckedModeBanner: false,
        themeMode: m,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: const Splash(),
      ),
    ),
  );
}

class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const Shell()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.train, color: amber, size: 72),
          SizedBox(height: 16),
          Text(
            'Rail Circle',
            style: TextStyle(
              color: amber,
              fontSize: 38,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Live Train & Station Community',
            style: TextStyle(color: muted, fontSize: 14),
          ),
        ],
      ),
    ),
  );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.train, color: amber),
            SizedBox(width: 8),
            Text('Rail Circle', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isDark ? 'Light mode' : 'Dark mode',
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => saveTheme(!isDark),
          ),
        ],
      ),
      body: [
        Home(onProfile: () => setState(() => i = 1)),
        const Profile(),
        const Leaderboard(),
        const Services(),
      ][i],
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (v) => setState(() => i = v),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events),
            label: 'Leaderboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'Other Services',
          ),
        ],
      ),
    );
  }
}

class Home extends StatefulWidget {
  final VoidCallback onProfile;
  const Home({super.key, required this.onProfile});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final from = TextEditingController();
  final to = TextEditingController();
  final trainSearch = TextEditingController();
  final stationSearch = TextEditingController();

  @override
  void dispose() {
    from.dispose();
    to.dispose();
    trainSearch.dispose();
    stationSearch.dispose();
    super.dispose();
  }

  Widget head(IconData icon, String title) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Row(
      children: [
        Icon(icon, color: amber, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: demo ? null : FirebaseAuth.instance.authStateChanges(),
    builder: (context, _) => ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundImage: userPhoto == null
                  ? null
                  : NetworkImage(userPhoto!),
              child: userPhoto == null
                  ? Text(userName.characters.first.toUpperCase())
                  : null,
            ),
            title: Text(
              userName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              user == null
                  ? 'Tap to login / view profile'
                  : 'Verified Passenger',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: widget.onProfile,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.route, color: amber, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Route Planner',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    if (isRailApiDemo)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: amber.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Demo',
                          style: TextStyle(
                            fontSize: 11,
                            color: amber,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: from,
                  decoration: const InputDecoration(
                    hintText: 'From (e.g. NDLS, New Delhi, HWH)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: to,
                  decoration: const InputDecoration(
                    hintText: 'To (e.g. GZB, Ghaziabad, NDLS)',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  icon: const Icon(Icons.search),
                  label: const Text('Search Trains'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          Results(from: from.text.trim(), to: to.text.trim()),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        head(Icons.train, 'Train Room'),
        TextField(
          controller: trainSearch,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: 'Train number daalein (e.g. 12301)',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              icon: const Icon(Icons.arrow_forward, color: amber),
              onPressed: () => openTrain(context, trainSearch.text),
            ),
          ),
          onSubmitted: (n) => openTrain(context, n),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<List<String>>(
          valueListenable: pins,
          builder: (_, pinnedList, __) => ValueListenableBuilder<List<String>>(
            valueListenable: recentTrains,
            builder: (_, recentList, __) {
              final combined = {...pinnedList, ...recentList}.toList();
              if (combined.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Koi recent train nahi hai',
                    style: TextStyle(color: muted),
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 4, bottom: 4),
                    child: Text(
                      'Recent & Pinned Trains',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ),
                  for (final n in combined) TrainTile(n),
                ],
              );
            },
          ),
        ),
        head(Icons.location_on, 'Station Room'),
        TextField(
          controller: stationSearch,
          decoration: InputDecoration(
            hintText: 'Station naam ya code (e.g. Ghaziabad, GZB)',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              icon: const Icon(Icons.arrow_forward, color: amber),
              onPressed: () => openStation(context, stationSearch.text),
            ),
          ),
          onSubmitted: (s) => openStation(context, s),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<List<String>>(
          valueListenable: recentStations,
          builder: (_, stationsList, __) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 4, bottom: 4),
                child: Text(
                  'Recent Stations',
                  style: TextStyle(fontSize: 12, color: muted),
                ),
              ),
              for (final s in stationsList)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.location_city, color: amber),
                    title: Text(s),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openStation(context, s),
                  ),
                ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 16, bottom: 8),
          child: Text(
            'Disclaimer: Rail Circle ek independent passenger community app hai. Iska Indian Railways, IRCTC, CRIS, ya NTES se koi official sambandh nahi hai.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: muted),
          ),
        ),
      ],
    ),
  );
}

class Results extends StatelessWidget {
  final String from;
  final String to;
  const Results({super.key, required this.from, required this.to});

  @override
  Widget build(BuildContext context) {
    final list = TrainApiService.searchTrainsByRoute(from, to);
    final routeLabel = (from.isEmpty && to.isEmpty)
        ? 'All Trains'
        : '${from.isEmpty ? 'Any' : from} → ${to.isEmpty ? 'Any' : to}';
    return Scaffold(
      appBar: AppBar(
        title: Text('$routeLabel ${isRailApiDemo ? '(Demo)' : ''}'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: list.length,
        itemBuilder: (_, idx) {
          final t = list[idx];
          return Card(
            child: ListTile(
              title: Text(
                '${t.number} • ${t.name}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${t.fromCode} ${t.departure} → ${t.toCode} ${t.arrival}  •  ${t.duration}\nRuns: ${t.runsOn}  •  ${t.classes.join(', ')}',
                ),
              ),
              isThreeLine: true,
              trailing: PinButton(t.number),
              onTap: () => openTrain(context, t.number),
            ),
          );
        },
      ),
    );
  }
}

class PinButton extends StatelessWidget {
  final String n;
  const PinButton(this.n, {super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<List<String>>(
    valueListenable: pins,
    builder: (_, p, __) => IconButton(
      tooltip: p.contains(n) ? 'Unpin Train' : 'Pin Train',
      color: amber,
      icon: Icon(p.contains(n) ? Icons.push_pin : Icons.push_pin_outlined),
      onPressed: () {
        togglePin(n);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              pins.value.contains(n) ? '$n pinned!' : '$n unpinned',
            ),
            duration: const Duration(seconds: 1),
          ),
        );
      },
    ),
  );
}

class TrainTile extends StatelessWidget {
  final String n;
  const TrainTile(this.n, {super.key});
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.directions_railway, color: amber),
      title: Text('$n • ${TrainApiService.getTrainName(n)}'),
      trailing: PinButton(n),
      onTap: () => openTrain(context, n),
    ),
  );
}

Future<void> openTrain(BuildContext context, String n) async {
  n = n.trim();
  if (n.isEmpty) return;
  final now = DateTime.now();
  final d = await showDatePicker(
    context: context,
    helpText: 'Select Journey Date',
    initialDate: now,
    firstDate: now.subtract(const Duration(days: 3)),
    lastDate: now.add(const Duration(days: 120)),
  );
  if (d == null || !context.mounted) return;
  addRecentTrain(n);
  final day = d.toIso8601String().substring(0, 10);
  final name = TrainApiService.getTrainName(n);
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) =>
          Room(id: '${n}_$day', title: '$n • $name', date: day, train: n),
    ),
  );
}

void openStation(BuildContext context, String s) {
  s = s.trim().replaceAll('/', '-');
  if (s.isEmpty) return;
  addRecentStation(s);
  final info = TrainApiService.getStationInfo(s);
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => Room(
        id: 'stn_${info.code.toUpperCase()}',
        title: '${info.name} (${info.code})',
      ),
    ),
  );
}
