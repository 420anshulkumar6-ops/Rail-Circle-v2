import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'data.dart';
import 'services_screens.dart';
import 'theme.dart';

class Profile extends StatelessWidget {
  const Profile({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: demo ? null : FirebaseAuth.instance.authStateChanges(),
    builder: (context, _) => ListView(
      padding: const EdgeInsets.all(24),
      children: [
        CircleAvatar(
          radius: 48,
          backgroundImage: userPhoto == null ? null : NetworkImage(userPhoto!),
          child: userPhoto == null ? const Icon(Icons.person, size: 48) : null,
        ),
        const SizedBox(height: 12),
        Text(
          userName,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          demo
              ? 'Demo Mode (Firebase keys not configured)'
              : (user?.email ?? 'Not signed in'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: muted),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          icon: Icon(user == null ? Icons.login : Icons.logout),
          onPressed: demo ? null : () => user == null ? login() : logout(),
          label: Text(
            demo
                ? 'Demo mode'
                : user == null
                ? 'Continue with Google'
                : 'Sign out',
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.privacy_tip_outlined),
          label: const Text('Privacy Policy & Disclaimer'),
          onPressed: () => showDialog(
            context: context,
            builder: (c) => AlertDialog(
              title: const Text('Privacy Policy & Disclaimer'),
              content: const SingleChildScrollView(
                child: Text(
                  'Disclaimer:\n'
                  'Rail Circle ek independent passenger community app hai. Iska Indian Railways, IRCTC, CRIS, ya NTES se koi official sambandh nahi hai.\n\n'
                  'Privacy:\n'
                  '• Google Login se sirf aapka naam aur profile photo community chat/leaderboard me dikhta hai.\n'
                  '• Aapka PNR number kabhi kisi doosre user ko nahi dikhaya jaata.\n'
                  '• Aap kabhi bhi Delete Account button se apna local aur account data hata sakte hain.',
                ),
              ),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.pop(c),
                  child: const Text('OK'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: redAccent),
          icon: const Icon(Icons.delete_forever),
          label: const Text('Delete Account & Local Data'),
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: const Text('Delete Account?'),
                content: const Text(
                  'Kya aap apna account aur saara saved data (pins, reminders, recent history) delete karna chahte hain?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: redAccent),
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            );
            if (ok == true) {
              try {
                await deleteAccount();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Account aur data delete ho gaya'),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Delete error (dobara login karke try karein): $e',
                      ),
                    ),
                  );
                }
              }
            }
          },
        ),
        const SizedBox(height: 16),
        ValueListenableBuilder<Set<String>>(
          valueListenable: blockedUsers,
          builder: (_, blocked, __) {
            if (blocked.isEmpty) return const SizedBox.shrink();
            return Card(
              child: ExpansionTile(
                leading: const Icon(Icons.block, color: redAccent),
                title: Text('Blocked Users (${blocked.length})'),
                children: [
                  for (final u in blocked)
                    ListTile(
                      title: Text(u),
                      trailing: TextButton(
                        onPressed: () => unblockUser(u),
                        child: const Text('Unblock'),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<List<ReportEntry>>(
          valueListenable: demoReports,
          builder: (_, reports, __) {
            if (reports.isEmpty) return const SizedBox.shrink();
            return Card(
              child: ExpansionTile(
                leading: const Icon(Icons.admin_panel_settings, color: amber),
                title: Text('Reported Messages (${reports.length})'),
                subtitle: const Text('Pending admin review'),
                children: [
                  for (final r in reports)
                    ListTile(
                      title: Text(r.text),
                      subtitle: Text('Reason: ${r.reason} • Room: ${r.room}'),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    ),
  );
}

class Leaderboard extends StatefulWidget {
  const Leaderboard({super.key});
  @override
  State<Leaderboard> createState() => _LeaderboardState();
}

class _LeaderboardState extends State<Leaderboard> {
  int p = 0;

  Widget rows(List<(String, int)> l) => ListView(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    children: [
      for (var i = 0; i < l.length; i++)
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: i < 3 ? amber : null,
              child: Text(
                '${i + 1}',
                style: TextStyle(
                  color: i < 3 ? ink : null,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(
              l[i].$1,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            trailing: Text(
              '${l[i].$2} updates',
              style: const TextStyle(color: amber, fontWeight: FontWeight.bold),
            ),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final demoLists = [
      [('Rahul (Demo)', 42), ('Priya (Demo)', 35), ('Amit (Demo)', 28)],
      [('Rahul (Demo)', 128), ('Priya (Demo)', 97), ('Amit (Demo)', 85)],
      [('Priya (Demo)', 410), ('Rahul (Demo)', 392), ('Vikas (Demo)', 310)],
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Weekly')),
              ButtonSegment(value: 1, label: Text('Monthly')),
              ButtonSegment(value: 2, label: Text('All Time')),
            ],
            selected: {p},
            onSelectionChanged: (s) => setState(() => p = s.first),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 4),
          child: Text(
            'Spam/repeat msgs count nahi hote',
            style: TextStyle(fontSize: 11, color: muted),
          ),
        ),
        Expanded(
          child: demo
              ? rows(demoLists[p])
              : StreamBuilder(
                  stream: db
                      .collection('scores/${periods[p]}/users')
                      .orderBy('count', descending: true)
                      .limit(50)
                      .snapshots(),
                  builder: (_, s) => rows([
                    for (final d in s.data?.docs ?? [])
                      (d['name'] as String, d['count'] as int),
                  ]),
                ),
        ),
      ],
    );
  }
}

const services = {
  'Seat Swap': Icons.swap_horiz,
  'Train Help': Icons.smart_toy,
  'PNR Status': Icons.confirmation_number,
  'Lost and Found': Icons.luggage,
  'Parking Map': Icons.local_parking,
  'Cheap Deal': Icons.sell,
  'Important Links': Icons.link,
  'MST Reminder': Icons.event_repeat,
  'Women Safety': Icons.shield,
  'Journey Reminder': Icons.notifications,
  'Join Group Carrom': Icons.sports_esports,
  'Help for Help': Icons.volunteer_activism,
  'RailOne': Icons.train,
  'Referral Benefits': Icons.share,
  'Wifi Required': Icons.wifi,
  'Smoking Rules': Icons.smoke_free,
};

class Services extends StatelessWidget {
  const Services({super.key});

  void open(BuildContext context, String n) {
    final Widget screen = switch (n) {
      'Seat Swap' => const SeatSwapScreen(),
      'Train Help' => const TrainHelpScreen(),
      'PNR Status' => const PnrStatusScreen(),
      'Lost and Found' => const LostFoundScreen(),
      'Parking Map' => const ParkingMapScreen(),
      'Cheap Deal' => const CheapDealScreen(),
      'Important Links' => const ImportantLinksScreen(),
      'MST Reminder' => const MstReminderScreen(),
      'Women Safety' => const WomenSafetyScreen(),
      'Journey Reminder' => const JourneyReminderScreen(),
      'Join Group Carrom' => const CarromScreen(),
      'Help for Help' => const HelpForHelpScreen(),
      'RailOne' => const RailOneScreen(),
      'Referral Benefits' => const ReferralScreen(),
      'Wifi Required' => const WifiRequiredScreen(),
      'Smoking Rules' => const CigaretteRequiredScreen(),
      _ => const RailOneScreen(),
    };
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) => GridView.count(
    crossAxisCount: 2,
    childAspectRatio: 1.4,
    padding: const EdgeInsets.all(12),
    children: [
      for (final e in services.entries)
        Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => open(context, e.key),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(e.value, size: 34, color: amber),
                const SizedBox(height: 8),
                Text(
                  e.key,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}
