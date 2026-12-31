import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';

const _key = String.fromEnvironment('FB_API_KEY'),
    _app = String.fromEnvironment('FB_APP_ID'),
    _sender = String.fromEnvironment('FB_SENDER_ID'),
    _project = String.fromEnvironment('FB_PROJECT_ID'),
    _defaultCfUrl = String.fromEnvironment('CF_WORKER_URL');
const demo = _key == '';

String chatBackend = 'firebase'; // 'firebase' or 'cloudflare' via Remote Config
String cfWorkerUrl = _defaultCfUrl;
bool get useCloudflareChat =>
    !demo && chatBackend == 'cloudflare' && cfWorkerUrl.isNotEmpty;

late SharedPreferences prefs;
final pins = ValueNotifier<List<String>>([]);
final recentTrains = ValueNotifier<List<String>>([]);
final recentStations = ValueNotifier<List<String>>([]);
final blockedUsers = ValueNotifier<Set<String>>({});
bool acceptedGuidelines = false;

Future<void> initStore() async {
  prefs = await SharedPreferences.getInstance();
  pins.value = prefs.getStringList('pins') ?? ['12301'];
  recentTrains.value =
      prefs.getStringList('recent_trains') ?? ['12301', '12951', '12419'];
  recentStations.value =
      prefs.getStringList('recent_stations') ??
      ['Ghaziabad', 'New Delhi', 'Hapur'];
  blockedUsers.value = (prefs.getStringList('blocked_users') ?? []).toSet();
  acceptedGuidelines = prefs.getBool('accepted_guidelines') ?? false;

  final savedDark = prefs.getBool('is_dark');
  if (savedDark != null) {
    themeMode.value = savedDark ? ThemeMode.dark : ThemeMode.light;
  }

  _loadLocalReminders();

  if (!demo) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: _key,
        appId: _app,
        messagingSenderId: _sender,
        projectId: _project,
      ),
    );
    try {
      final rc = FirebaseRemoteConfig.instance;
      await rc.setDefaults({
        'chat_backend': 'firebase',
        'cf_worker_url': _defaultCfUrl,
      });
      await rc.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 5),
          minimumFetchInterval: const Duration(minutes: 15),
        ),
      );
      await rc.fetchAndActivate();
      chatBackend = rc.getString('chat_backend');
      final rcUrl = rc.getString('cf_worker_url').trim();
      if (rcUrl.isNotEmpty) cfWorkerUrl = rcUrl;
    } catch (_) {
      // Fallback safely to default firebase backend if Remote Config fails
    }
  }
}

void blockUser(String author) {
  final clean = author.trim();
  if (clean.isEmpty) return;
  final next = {...blockedUsers.value, clean};
  blockedUsers.value = next;
  prefs.setStringList('blocked_users', next.toList());
}

void unblockUser(String author) {
  final next = {...blockedUsers.value}..remove(author);
  blockedUsers.value = next;
  prefs.setStringList('blocked_users', next.toList());
}

void acceptGuidelines() {
  acceptedGuidelines = true;
  prefs.setBool('accepted_guidelines', true);
}

void saveTheme(bool isDark) {
  themeMode.value = isDark ? ThemeMode.dark : ThemeMode.light;
  prefs.setBool('is_dark', isDark);
}

void togglePin(String n) {
  final clean = n.trim();
  if (clean.isEmpty) return;
  pins.value = pins.value.contains(clean)
      ? pins.value.where((e) => e != clean).toList()
      : [clean, ...pins.value];
  prefs.setStringList('pins', pins.value);
}

void addRecentTrain(String n) {
  final clean = n.trim();
  if (clean.isEmpty) return;
  final next = [
    clean,
    ...recentTrains.value.where((e) => e != clean),
  ].take(8).toList();
  recentTrains.value = next;
  prefs.setStringList('recent_trains', next);
}

void addRecentStation(String s) {
  final clean = s.trim();
  if (clean.isEmpty) return;
  final next = [
    clean,
    ...recentStations.value.where(
      (e) => e.toLowerCase() != clean.toLowerCase(),
    ),
  ].take(8).toList();
  recentStations.value = next;
  prefs.setStringList('recent_stations', next);
}

FirebaseFirestore get db => FirebaseFirestore.instance;
User? get user => demo ? null : FirebaseAuth.instance.currentUser;
String get userName => user?.displayName ?? 'Guest';
String? get userPhoto => user?.photoURL;
Future<void> login() =>
    FirebaseAuth.instance.signInWithProvider(GoogleAuthProvider());
Future<void> logout() => FirebaseAuth.instance.signOut();

Future<void> deleteAccount() async {
  await prefs.clear();
  pins.value = [];
  recentTrains.value = [];
  recentStations.value = [];
  blockedUsers.value = {};
  acceptedGuidelines = false;
  mstPasses.value = [];
  journeyReminders.value = [];
  if (!demo && user != null) {
    final uid = user!.uid;
    await db.collection('deletion_requests').add({
      'uid': uid,
      'time': FieldValue.serverTimestamp(),
    });
    await user!.delete();
  }
}

class Msg {
  final String id;
  final String text;
  final String author;
  final String timeLabel;
  int likes;
  int dislikes;
  final bool pinned;

  Msg(
    this.id,
    this.text, {
    this.author = 'Passenger',
    this.timeLabel = 'Just now',
    this.likes = 0,
    this.dislikes = 0,
    this.pinned = false,
  });
}

final _local = <String, List<Msg>>{};
final _tick = ValueNotifier(0);

List<Msg> _seedMessages(String room) {
  if (room.startsWith('stn_')) {
    return [
      Msg(
        's1',
        'Platform 1 par bheed zyada hai',
        author: 'Rohit',
        timeLabel: '10m ago',
        likes: 14,
        dislikes: 1,
        pinned: true,
      ),
      Msg(
        's2',
        'Main gate parking me jagah khaali hai',
        author: 'Neha',
        timeLabel: '7m ago',
        likes: 8,
        dislikes: 0,
      ),
      Msg(
        's3',
        '12301 Rajdhani 14 min late aa rahi hai',
        author: 'Amit',
        timeLabel: '3m ago',
        likes: 11,
        dislikes: 1,
      ),
    ];
  }
  return [
    Msg(
      '1',
      '14 min delay, departed Ghaziabad',
      author: 'Rahul',
      timeLabel: '12m ago',
      likes: 18,
      dislikes: 1,
      pinned: true,
    ),
    Msg(
      '2',
      'Coach 1 me kaafi bheed',
      author: 'Priya',
      timeLabel: '9m ago',
      likes: 12,
      dislikes: 0,
      pinned: true,
    ),
    Msg(
      '3',
      'Coach 2 me paani khatam',
      author: 'Vikas',
      timeLabel: '6m ago',
      likes: 9,
      dislikes: 1,
      pinned: true,
    ),
    Msg(
      '4',
      'Platform 2 se nikli',
      author: 'Suresh',
      timeLabel: '4m ago',
      likes: 16,
      dislikes: 2,
    ),
    Msg(
      '5',
      'Dheere dheere nikal rahi hai',
      author: 'Anjali',
      timeLabel: '2m ago',
      likes: 4,
      dislikes: 0,
    ),
  ];
}

Stream<List<Msg>> messages(String room) {
  if (demo) {
    final list = _local.putIfAbsent(room, () => _seedMessages(room));
    return Stream.multi((c) {
      void f() => c.add([...list]);
      f();
      _tick.addListener(f);
      c.onCancel = () => _tick.removeListener(f);
    });
  }
  if (useCloudflareChat) {
    return Stream.multi((c) {
      Future<void> poll() async {
        try {
          final res = await http.get(
            Uri.parse(
              '$cfWorkerUrl/messages?room=${Uri.encodeComponent(room)}',
            ),
          );
          if (res.statusCode == 200 && !c.isClosed) {
            final data = jsonDecode(res.body) as List<dynamic>;
            c.add([
              for (final item in data)
                Msg(
                  item['id'].toString(),
                  item['text'] as String,
                  author: (item['author'] as String?) ?? 'Passenger',
                  timeLabel: (item['timeLabel'] as String?) ?? 'Now',
                  likes: (item['likes'] as int?) ?? 0,
                  dislikes: (item['dislikes'] as int?) ?? 0,
                ),
            ]);
          }
        } catch (_) {}
      }

      poll();
      final timer = Timer.periodic(const Duration(seconds: 4), (_) => poll());
      void onTick() => poll();
      _tick.addListener(onTick);
      c.onCancel = () {
        timer.cancel();
        _tick.removeListener(onTick);
      };
    });
  }
  return db
      .collection('rooms/$room/messages')
      .orderBy('time', descending: true)
      .limit(100)
      .snapshots()
      .map(
        (s) => [
          for (final d in s.docs)
            Msg(
              d.id,
              d['text'] as String,
              author: (d.data()['author'] as String?) ?? 'Passenger',
              timeLabel: _formatTs(d.data()['time']),
              likes: (d.data()['likes'] as int?) ?? 0,
              dislikes: (d.data()['dislikes'] as int?) ?? 0,
            ),
        ].reversed.toList(),
      );
}

String _formatTs(dynamic ts) {
  if (ts is Timestamp) {
    final dt = ts.toDate();
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
  return 'Now';
}

List<String> get periods {
  final n = DateTime.now();
  return [
    'w${(n.millisecondsSinceEpoch ~/ 86400000 + 3) ~/ 7}',
    'm${n.year}-${n.month}',
    'all',
  ];
}

final List<String> _recentSentNormalized = [];
DateTime _lastAt = DateTime(0);

String _normalize(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

Future<String?> send(String room, String text) async {
  final clean = text.trim();
  if (clean.length < 3) return 'Kam se kam 3 akshar likhein';
  final norm = _normalize(clean);
  if (_recentSentNormalized.contains(norm) ||
      DateTime.now().difference(_lastAt).inSeconds < 10) {
    return 'Spam/repeat msg allowed nahi hai. Thoda ruk kar naya update bhejein.';
  }
  _recentSentNormalized.add(norm);
  if (_recentSentNormalized.length > 5) _recentSentNormalized.removeAt(0);
  _lastAt = DateTime.now();

  if (demo) {
    final list = _local.putIfAbsent(room, () => _seedMessages(room));
    list.add(
      Msg(
        '${_lastAt.microsecondsSinceEpoch}',
        clean,
        author: userName,
        timeLabel: 'Just now',
      ),
    );
    _tick.value++;
    return null;
  }
  if (useCloudflareChat) {
    final res = await http.post(
      Uri.parse('$cfWorkerUrl/messages'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'room': room,
        'uid': user!.uid,
        'author': userName,
        'text': clean,
      }),
    );
    if (res.statusCode >= 400) return 'Server error (${res.statusCode})';
    _tick.value++;
    final b = db.batch();
    for (final p in periods) {
      b.set(db.doc('scores/$p/users/${user!.uid}'), {
        'name': userName,
        'count': FieldValue.increment(1),
      }, SetOptions(merge: true));
    }
    await b.commit();
    return null;
  }
  final b = db.batch();
  b.set(db.collection('rooms/$room/messages').doc(), {
    'uid': user!.uid,
    'author': userName,
    'text': clean,
    'time': FieldValue.serverTimestamp(),
    'likes': 0,
    'dislikes': 0,
  });
  for (final p in periods) {
    b.set(db.doc('scores/$p/users/${user!.uid}'), {
      'name': userName,
      'count': FieldValue.increment(1),
    }, SetOptions(merge: true));
  }
  await b.commit();
  return null;
}

Future<void> vote(String room, Msg m, bool up) async {
  if (demo) {
    up ? m.likes++ : m.dislikes++;
    _tick.value++;
    return;
  }
  if (useCloudflareChat) {
    await http.post(
      Uri.parse('$cfWorkerUrl/vote'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'room': room,
        'msgId': m.id,
        'uid': user!.uid,
        'up': up,
      }),
    );
    _tick.value++;
    return;
  }
  final ref = db.doc('rooms/$room/messages/${m.id}');
  final v = ref.collection('votes').doc(user!.uid);
  await db.runTransaction((t) async {
    if ((await t.get(v)).exists) return;
    t.set(v, {'up': up});
    t.update(ref, {up ? 'likes' : 'dislikes': FieldValue.increment(1)});
  });
}

class ReportEntry {
  final String room;
  final String msgId;
  final String text;
  final String reason;
  final String reportedBy;
  final DateTime at;
  ReportEntry(
    this.room,
    this.msgId,
    this.text,
    this.reason,
    this.reportedBy,
    this.at,
  );
}

final demoReports = ValueNotifier<List<ReportEntry>>([]);

Future<void> report(
  String room,
  Msg m, {
  String reason = 'Inappropriate / Spam',
}) async {
  if (demo) {
    demoReports.value = [
      ReportEntry(room, m.id, m.text, reason, userName, DateTime.now()),
      ...demoReports.value,
    ];
    return;
  }
  await db.collection('reports').add({
    'room': room,
    'msg': m.id,
    'text': m.text,
    'reason': reason,
    'by': user!.uid,
    'status': 'pending_admin_review',
    'time': FieldValue.serverTimestamp(),
  });
}

// ---------------- SEAT SWAP (PNR NEVER EXPOSED TO OTHER USERS) ----------------

class SeatSwapOffer {
  final String id;
  final String trainNumber;
  final String date;
  final String currentCoachBerth;
  final String wantedPreference;
  final String note;
  final String creatorName;
  String? acceptedBy;

  SeatSwapOffer({
    required this.id,
    required this.trainNumber,
    required this.date,
    required this.currentCoachBerth,
    required this.wantedPreference,
    required this.note,
    required this.creatorName,
    this.acceptedBy,
  });
}

final seatSwaps = ValueNotifier<List<SeatSwapOffer>>([
  SeatSwapOffer(
    id: 'sw1',
    trainNumber: '12301',
    date: DateTime.now()
        .add(const Duration(days: 1))
        .toIso8601String()
        .substring(0, 10),
    currentCoachBerth: 'B2 / 44 (Side Upper)',
    wantedPreference: 'Lower Berth (Any B-Coach)',
    note: 'Senior citizen ke saath travel kar rahe hain',
    creatorName: 'Ramesh',
  ),
  SeatSwapOffer(
    id: 'sw2',
    trainNumber: '12951',
    date: DateTime.now()
        .add(const Duration(days: 2))
        .toIso8601String()
        .substring(0, 10),
    currentCoachBerth: 'B4 / 19 (Upper)',
    wantedPreference: 'Side Lower / Lower',
    note: 'Ghaziabad se boarding',
    creatorName: 'Sneha',
  ),
]);

void offerSeatSwap(SeatSwapOffer offer) {
  seatSwaps.value = [offer, ...seatSwaps.value];
}

void acceptSeatSwap(String id) {
  seatSwaps.value = [
    for (final s in seatSwaps.value)
      if (s.id == id)
        SeatSwapOffer(
          id: s.id,
          trainNumber: s.trainNumber,
          date: s.date,
          currentCoachBerth: s.currentCoachBerth,
          wantedPreference: s.wantedPreference,
          note: s.note,
          creatorName: s.creatorName,
          acceptedBy: userName,
        )
      else
        s,
  ];
}

// ---------------- LOST & FOUND ----------------

class LostFoundItem {
  final String id;
  final bool isLost;
  final String title;
  final String location;
  final String contactNote;
  final String author;

  LostFoundItem({
    required this.id,
    required this.isLost,
    required this.title,
    required this.location,
    required this.contactNote,
    required this.author,
  });
}

final lostFoundItems = ValueNotifier<List<LostFoundItem>>([
  LostFoundItem(
    id: 'lf1',
    isLost: true,
    title: 'Black Laptop Bag (Dell)',
    location: '12301 Coach B3, Ghaziabad ke paas',
    contactNote: 'Milne par Rail Circle chat ya 139 par batayein',
    author: 'Karan',
  ),
  LostFoundItem(
    id: 'lf2',
    isLost: false,
    title: 'Blue Water Bottle & Charger',
    location: 'Ghaziabad Platform 1 bench par mila',
    contactNote: 'RPF booth Platform 1 par jama hai',
    author: 'Deepak',
  ),
]);

void addLostFound(LostFoundItem item) {
  lostFoundItems.value = [item, ...lostFoundItems.value];
}

// ---------------- HELP FOR HELP ----------------

class HelpRequest {
  final String id;
  final String title;
  final String location;
  final String author;
  bool resolved;

  HelpRequest({
    required this.id,
    required this.title,
    required this.location,
    required this.author,
    this.resolved = false,
  });
}

final helpRequests = ValueNotifier<List<HelpRequest>>([
  HelpRequest(
    id: 'h1',
    title: 'C-Type phone charger chahiye 15 min ke liye',
    location: '12301 Coach B1 Seat 22',
    author: 'Manish',
  ),
  HelpRequest(
    id: 'h2',
    title: 'Elderly passenger ke liye wheelchair help chahiye',
    location: 'New Delhi Platform 16',
    author: 'Pooja',
  ),
]);

void addHelpRequest(HelpRequest req) {
  helpRequests.value = [req, ...helpRequests.value];
}

void resolveHelpRequest(String id) {
  helpRequests.value = [
    for (final r in helpRequests.value)
      if (r.id == id)
        HelpRequest(
          id: r.id,
          title: r.title,
          location: r.location,
          author: r.author,
          resolved: true,
        )
      else
        r,
  ];
}

// ---------------- LOCAL MST & JOURNEY REMINDERS ----------------

class MstPass {
  final String route;
  final String validTill;
  MstPass(this.route, this.validTill);

  Map<String, String> toJson() => {'route': route, 'validTill': validTill};
  factory MstPass.fromJson(Map<String, dynamic> j) =>
      MstPass(j['route'] as String, j['validTill'] as String);
}

class JourneyReminderItem {
  final String trainNumber;
  final String trainName;
  final String date;
  final String route;
  final String maskedPnr; // Only last 3 digits shown locally
  JourneyReminderItem({
    required this.trainNumber,
    required this.trainName,
    required this.date,
    required this.route,
    required this.maskedPnr,
  });

  Map<String, String> toJson() => {
    'trainNumber': trainNumber,
    'trainName': trainName,
    'date': date,
    'route': route,
    'maskedPnr': maskedPnr,
  };

  factory JourneyReminderItem.fromJson(Map<String, dynamic> j) =>
      JourneyReminderItem(
        trainNumber: j['trainNumber'] as String,
        trainName: j['trainName'] as String,
        date: j['date'] as String,
        route: j['route'] as String,
        maskedPnr: j['maskedPnr'] as String,
      );
}

final mstPasses = ValueNotifier<List<MstPass>>([]);
final journeyReminders = ValueNotifier<List<JourneyReminderItem>>([]);

void _loadLocalReminders() {
  final rawMst = prefs.getStringList('mst_passes') ?? [];
  mstPasses.value = [
    for (final s in rawMst)
      MstPass.fromJson(jsonDecode(s) as Map<String, dynamic>),
  ];
  final rawJ = prefs.getStringList('journey_reminders') ?? [];
  journeyReminders.value = [
    for (final s in rawJ)
      JourneyReminderItem.fromJson(jsonDecode(s) as Map<String, dynamic>),
  ];
}

void addMstPass(MstPass pass) {
  final next = [pass, ...mstPasses.value];
  mstPasses.value = next;
  prefs.setStringList('mst_passes', [
    for (final p in next) jsonEncode(p.toJson()),
  ]);
}

void removeMstPass(int index) {
  final next = [...mstPasses.value]..removeAt(index);
  mstPasses.value = next;
  prefs.setStringList('mst_passes', [
    for (final p in next) jsonEncode(p.toJson()),
  ]);
}

void addJourneyReminder(JourneyReminderItem item) {
  final next = [item, ...journeyReminders.value];
  journeyReminders.value = next;
  prefs.setStringList('journey_reminders', [
    for (final j in next) jsonEncode(j.toJson()),
  ]);
}

void removeJourneyReminder(int index) {
  final next = [...journeyReminders.value]..removeAt(index);
  journeyReminders.value = next;
  prefs.setStringList('journey_reminders', [
    for (final j in next) jsonEncode(j.toJson()),
  ]);
}
