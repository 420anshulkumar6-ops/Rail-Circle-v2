import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data.dart';
import 'services/train_api.dart';
import 'theme.dart';

// 1. SEAT SWAP (PNR is strictly private and NEVER shown to other users)
class SeatSwapScreen extends StatefulWidget {
  const SeatSwapScreen({super.key});
  @override
  State<SeatSwapScreen> createState() => _SeatSwapScreenState();
}

class _SeatSwapScreenState extends State<SeatSwapScreen> {
  final _pnrCtrl = TextEditingController();
  final _coachBerthCtrl = TextEditingController();
  final _wantedCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  PnrInfo? _verifiedPnr;
  bool _loading = false;

  @override
  void dispose() {
    _pnrCtrl.dispose();
    _coachBerthCtrl.dispose();
    _wantedCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifyPnr() async {
    final pnr = _pnrCtrl.text.trim();
    if (pnr.length != 10 || int.tryParse(pnr) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('10-digit valid PNR number daalein')),
      );
      return;
    }
    setState(() => _loading = true);
    final info = await TrainApiService.getPnrStatus(pnr);
    if (!mounted) return;
    setState(() {
      _verifiedPnr = info;
      _loading = false;
    });
  }

  void _submitOffer() {
    if (_verifiedPnr == null ||
        _coachBerthCtrl.text.trim().isEmpty ||
        _wantedCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pehle PNR verify karein aur seat details bharein'),
        ),
      );
      return;
    }
    offerSeatSwap(
      SeatSwapOffer(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        trainNumber: _verifiedPnr!.trainNumber,
        date: _verifiedPnr!.dateOfJourney,
        currentCoachBerth: _coachBerthCtrl.text.trim(),
        wantedPreference: _wantedCtrl.text.trim(),
        note: _noteCtrl.text.trim(),
        creatorName: userName,
      ),
    );
    _pnrCtrl.clear();
    _coachBerthCtrl.clear();
    _wantedCtrl.clear();
    _noteCtrl.clear();
    setState(() => _verifiedPnr = null);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Seat Swap offer post ho gaya! (PNR hidden rakha gaya hai)',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Seat Swap'),
        bottom: const TabBar(
          indicatorColor: amber,
          labelColor: amber,
          tabs: [
            Tab(text: 'Accept Seat Swap'),
            Tab(text: 'Offer Seat Swap'),
          ],
        ),
      ),
      body: TabBarView(
        children: [
          ValueListenableBuilder<List<SeatSwapOffer>>(
            valueListenable: seatSwaps,
            builder: (_, list, __) => ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: list.length + 1,
              itemBuilder: (_, idx) {
                if (idx == 0) {
                  return const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Note: Sirf valid confirmed ticket holders ke liye — seat adjustment TTE ki sahmati se hi karein.',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  );
                }
                final s = list[idx - 1];
                final accepted = s.acceptedBy != null;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Train ${s.trainNumber} • ${s.date}',
                              style: const TextStyle(
                                color: amber,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              s.creatorName,
                              style: const TextStyle(
                                fontSize: 12,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Current Seat: ${s.currentCoachBerth}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text('Chahiye: ${s.wantedPreference}'),
                        if (s.note.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              s.note,
                              style: const TextStyle(
                                fontSize: 12,
                                color: muted,
                              ),
                            ),
                          ),
                        const SizedBox(height: 10),
                        accepted
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: greenAccent.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Accepted by ${s.acceptedBy}',
                                  style: const TextStyle(
                                    color: greenAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            : FilledButton(
                                onPressed: () {
                                  acceptSeatSwap(s.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Seat Swap accepted! Train room me milkar confirm karein.',
                                      ),
                                    ),
                                  );
                                },
                                child: const Text('Accept Seat Swap'),
                              ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.privacy_tip, color: amber),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Aapka PNR sirf train verify karne ke liye hai — kisi doosre user ko kabhi nahi dikhega.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _pnrCtrl,
                keyboardType: TextInputType.number,
                maxLength: 10,
                decoration: const InputDecoration(
                  hintText: '10-digit PNR Number',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.tonal(
                onPressed: _loading ? null : _verifyPnr,
                child: Text(_loading ? 'Verifying...' : 'Verify PNR (Private)'),
              ),
              if (_verifiedPnr != null) ...[
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.verified, color: greenAccent),
                    title: Text(
                      '${_verifiedPnr!.trainNumber} • ${_verifiedPnr!.trainName}',
                    ),
                    subtitle: Text(
                      'Date: ${_verifiedPnr!.dateOfJourney} • ${_verifiedPnr!.travelClass}',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _coachBerthCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Aapki Seat (e.g. B2 / 44 Side Upper)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _wantedCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Kaunsi Seat Chahiye (e.g. Lower Berth)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Note (Optional, e.g. Senior citizen)',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _submitOffer,
                  child: const Text('Offer Seat Swap'),
                ),
              ],
            ],
          ),
        ],
      ),
    ),
  );
}

// 2. TRAIN HELP (AI Auto Msg)
class TrainHelpScreen extends StatefulWidget {
  const TrainHelpScreen({super.key});
  @override
  State<TrainHelpScreen> createState() => _TrainHelpScreenState();
}

class _TrainHelpScreenState extends State<TrainHelpScreen> {
  final _ctrl = TextEditingController();
  final List<(bool isUser, String text)> _chat = [
    (
      false,
      'Namaste! Main Rail Circle AI Help hoon. Train delay, PNR, ticket cancellation, luggage ya emergency ke baare me poochhein.',
    ),
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _replyFor(String q) {
    final l = q.toLowerCase();
    if (l.contains('pnr') || l.contains('wl') || l.contains('rac')) {
      return 'PNR Status ke liye "Other Services > PNR Status" me jayein. Chart banne ke baad agar e-ticket WL rahe toh automatic cancel aur refund ho jaata hai.';
    }
    if (l.contains('refund') || l.contains('cancel') || l.contains('tdr')) {
      return 'Train 3+ ghante late hone par aap IRCTC app me TDR file karke full refund le sakte hain (yadi aapne travel nahi kiya ho).';
    }
    if (l.contains('emergency') ||
        l.contains('police') ||
        l.contains('women') ||
        l.contains('139')) {
      return 'Kisi bhi emergency ya medical help ke liye turant 139 (Railway Helpline) ya 112 par call karein. Women Safety screen me nearest RPF number bhi hai.';
    }
    if (l.contains('food') || l.contains('khana') || l.contains('water')) {
      return 'IRCTC eCatering (Food on Track) ya RailOne app se seat par khana order kar sakte hain. Train ke Community tab me bhi paani/food ki updates dekhein.';
    }
    if (l.contains('luggage') || l.contains('lost') || l.contains('chori')) {
      return 'Samaan khone par "Lost and Found" section me post karein aur turant 139 / RPF booth par report darj karayein.';
    }
    return 'Aapka sawal note kar liya gaya hai! Live train updates ke liye Train Room kholein, ya official madad ke liye 139 dial karein.';
  }

  void _send([String? quick]) {
    final text = (quick ?? _ctrl.text).trim();
    if (text.isEmpty) return;
    if (quick == null) _ctrl.clear();
    setState(() {
      _chat.add((true, text));
      _chat.add((false, _replyFor(text)));
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Train Help (AI Auto Msg)')),
    body: Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              for (final q in const [
                'PNR / WL rule?',
                'Train 3h late refund?',
                'Emergency 139',
                'Samaan kho gaya',
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(label: Text(q), onPressed: () => _send(q)),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _chat.length,
            itemBuilder: (_, idx) {
              final (isUser, msg) = _chat[idx];
              return Align(
                alignment: isUser
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.all(12),
                  constraints: const BoxConstraints(maxWidth: 300),
                  decoration: BoxDecoration(
                    color: isUser ? amber : Theme.of(context).cardTheme.color,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    msg,
                    style: TextStyle(color: isUser ? ink : null),
                  ),
                ),
              );
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              controller: _ctrl,
              decoration: InputDecoration(
                hintText: 'Apna sawal poochhein...',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.send, color: amber),
                  onPressed: _send,
                ),
              ),
              onSubmitted: (_) => _send(),
            ),
          ),
        ),
      ],
    ),
  );
}

// 3. PNR STATUS (Separate API layer with Demo fallback)
class PnrStatusScreen extends StatefulWidget {
  const PnrStatusScreen({super.key});
  @override
  State<PnrStatusScreen> createState() => _PnrStatusScreenState();
}

class _PnrStatusScreenState extends State<PnrStatusScreen> {
  final _ctrl = TextEditingController();
  PnrInfo? _info;
  bool _loading = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final pnr = _ctrl.text.trim();
    if (pnr.length != 10 || int.tryParse(pnr) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('10-digit valid PNR number daalein')),
      );
      return;
    }
    setState(() => _loading = true);
    final res = await TrainApiService.getPnrStatus(pnr);
    if (!mounted) return;
    setState(() {
      _info = res;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('PNR Status')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _ctrl,
          keyboardType: TextInputType.number,
          maxLength: 10,
          decoration: const InputDecoration(
            hintText: 'Enter 10-digit PNR Number',
            counterText: '',
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          icon: const Icon(Icons.search),
          label: Text(_loading ? 'Checking...' : 'Check PNR Status'),
          onPressed: _loading ? null : _check,
        ),
        if (_info != null) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '${_info!.trainNumber} • ${_info!.trainName}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const Spacer(),
                      if (_info!.isDemo)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: amber,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Demo',
                            style: TextStyle(
                              color: ink,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'DOJ: ${_info!.dateOfJourney}  •  Class: ${_info!.travelClass}',
                  ),
                  Text('${_info!.from} → ${_info!.to}'),
                  Text(
                    'Chart: ${_info!.chartStatus}',
                    style: const TextStyle(color: amber),
                  ),
                  const Divider(height: 20),
                  for (final p in _info!.passengers)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(child: Text('${p.number}')),
                      title: Text(
                        'Current: ${p.currentStatus}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text('Booking: ${p.bookingStatus}'),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

// 4. LOST AND FOUND
class LostFoundScreen extends StatelessWidget {
  const LostFoundScreen({super.key});

  void _postDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    bool isLost = true;

    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: const Text('Post Lost / Found'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Lost')),
                    ButtonSegment(value: false, label: Text('Found')),
                  ],
                  selected: {isLost},
                  onSelectionChanged: (s) => setS(() => isLost = s.first),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(hintText: 'Samaan ka naam'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: locCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Train / Station / Coach',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Contact / RPF detail',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                addLostFound(
                  LostFoundItem(
                    id: '${DateTime.now().microsecondsSinceEpoch}',
                    isLost: isLost,
                    title: titleCtrl.text.trim(),
                    location: locCtrl.text.trim(),
                    contactNote: noteCtrl.text.trim(),
                    author: userName,
                  ),
                );
                Navigator.pop(c);
              },
              child: const Text('Post'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Lost and Found'),
      actions: [
        IconButton(
          tooltip: 'RailMadad',
          icon: const Icon(Icons.open_in_new),
          onPressed: () => launchUrl(
            Uri.parse('https://railmadad.indianrailways.gov.in'),
            mode: LaunchMode.externalApplication,
          ),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      backgroundColor: amber,
      foregroundColor: ink,
      onPressed: () => _postDialog(context),
      icon: const Icon(Icons.add),
      label: const Text('Post Item'),
    ),
    body: ValueListenableBuilder<List<LostFoundItem>>(
      valueListenable: lostFoundItems,
      builder: (_, list, __) => ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: list.length,
        itemBuilder: (_, idx) {
          final item = list[idx];
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: (item.isLost ? redAccent : greenAccent)
                    .withValues(alpha: 0.2),
                child: Icon(
                  item.isLost ? Icons.search_off : Icons.check_circle_outline,
                  color: item.isLost ? redAccent : greenAccent,
                ),
              ),
              title: Text(
                '${item.isLost ? '[LOST]' : '[FOUND]'} ${item.title}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${item.location}\n${item.contactNote} • by ${item.author}',
              ),
              isThreeLine: true,
            ),
          );
        },
      ),
    ),
  );
}

// 5. PARKING MAP
class ParkingMapScreen extends StatefulWidget {
  const ParkingMapScreen({super.key});
  @override
  State<ParkingMapScreen> createState() => _ParkingMapScreenState();
}

class _ParkingMapScreenState extends State<ParkingMapScreen> {
  final _ctrl = TextEditingController(text: 'Ghaziabad');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = TrainApiService.getStationInfo(_ctrl.text);
    return Scaffold(
      appBar: AppBar(title: const Text('Parking Map')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _ctrl,
            decoration: InputDecoration(
              hintText: 'Station search (e.g. Ghaziabad, NDLS)',
              suffixIcon: IconButton(
                icon: const Icon(Icons.search, color: amber),
                onPressed: () => setState(() {}),
              ),
            ),
            onSubmitted: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.local_parking, color: amber, size: 28),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${info.name} (${info.code})',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(info.parkingInfo),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    icon: const Icon(Icons.map),
                    label: const Text('Open Parking in Google Maps'),
                    onPressed: () => launchUrl(
                      Uri.parse(
                        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('${info.name} railway station parking')}',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 6. CHEAP DEAL
class CheapDealScreen extends StatelessWidget {
  const CheapDealScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const deals = [
      (
        'RailYatri / IRCTC Food Thali',
        '₹99 veg thali delivery at seat (Demo)',
        'FOOD99',
      ),
      (
        'Station Retiring Room / Dormitory',
        '₹150–₹400 per bed near major junctions (Demo)',
        'STAYRAIL',
      ),
      (
        'Metro + Last Mile Cab Offer',
        '20% off station pickup cabs (Demo)',
        'CAB20',
      ),
      (
        'Powerbank & Travel Kit',
        'Budget travel accessories on station kiosks (Demo)',
        'TRIP15',
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Cheap Deal (Demo)')),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: deals.length,
        itemBuilder: (_, idx) {
          final (title, desc, code) = deals[idx];
          return Card(
            child: ListTile(
              leading: const Icon(Icons.sell, color: amber),
              title: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(desc),
              trailing: TextButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: code));
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Code $code copied!')));
                },
                child: Text(code),
              ),
            ),
          );
        },
      ),
    );
  }
}

// 7. IMPORTANT LINKS (Official redirects for ticket booking & official services)
class ImportantLinksScreen extends StatelessWidget {
  const ImportantLinksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const links = [
      (
        'IRCTC Official Ticket Booking',
        'Reserved train tickets & TDR',
        'https://www.irctc.co.in',
      ),
      (
        'NTES Live Train Enquiry',
        'Official National Train Enquiry System',
        'https://enquiry.indianrail.gov.in',
      ),
      (
        'UTS Unreserved Ticketing',
        'General & Platform tickets',
        'https://play.google.com/store/apps/details?id=com.cris.utsmobile',
      ),
      (
        'RailMadad Grievance',
        'Official complaint & help portal',
        'https://railmadad.indianrailways.gov.in',
      ),
      (
        'IRCTC eCatering',
        'Order food on train seat',
        'https://www.ecatering.irctc.co.in',
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Important Links')),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: links.length,
        itemBuilder: (_, idx) {
          final (title, sub, url) = links[idx];
          return Card(
            child: ListTile(
              leading: const Icon(Icons.open_in_new, color: amber),
              title: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(sub),
              onTap: () => launchUrl(
                Uri.parse(url),
                mode: LaunchMode.externalApplication,
              ),
            ),
          );
        },
      ),
    );
  }
}

// 8. MST REMINDER
class MstReminderScreen extends StatefulWidget {
  const MstReminderScreen({super.key});
  @override
  State<MstReminderScreen> createState() => _MstReminderScreenState();
}

class _MstReminderScreenState extends State<MstReminderScreen> {
  Future<void> _addMst() async {
    final routeCtrl = TextEditingController();
    DateTime picked = DateTime.now().add(const Duration(days: 30));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: const Text('Add MST Pass'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: routeCtrl,
                decoration: const InputDecoration(
                  hintText: 'Route (e.g. GZB - NDLS)',
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today),
                label: Text(
                  'Valid Till: ${picked.toIso8601String().substring(0, 10)}',
                ),
                onPressed: () async {
                  final d = await showDatePicker(
                    context: c,
                    initialDate: picked,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (d != null) setS(() => picked = d);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && routeCtrl.text.trim().isNotEmpty) {
      addMstPass(
        MstPass(
          routeCtrl.text.trim(),
          picked.toIso8601String().substring(0, 10),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('MST Reminder')),
    floatingActionButton: FloatingActionButton.extended(
      backgroundColor: amber,
      foregroundColor: ink,
      onPressed: _addMst,
      icon: const Icon(Icons.add),
      label: const Text('Add MST'),
    ),
    body: ValueListenableBuilder<List<MstPass>>(
      valueListenable: mstPasses,
      builder: (_, list, __) {
        if (list.isEmpty) {
          return const Center(
            child: Text('Apna Monthly Season Ticket (MST) add karein'),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: list.length,
          itemBuilder: (_, idx) {
            final m = list[idx];
            final daysLeft = DateTime.parse(m.validTill)
                .difference(DateTime.now())
                .inDays;
            return Card(
              child: ListTile(
                leading: const Icon(Icons.event_repeat, color: amber),
                title: Text(
                  m.route,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Valid till ${m.validTill} • ${daysLeft >= 0 ? '$daysLeft days left' : 'Expired!'}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: redAccent),
                  onPressed: () => removeMstPass(idx),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

// 9. WOMEN SAFETY (Nearest RPF + 139 + 112)
class WomenSafetyScreen extends StatefulWidget {
  const WomenSafetyScreen({super.key});
  @override
  State<WomenSafetyScreen> createState() => _WomenSafetyScreenState();
}

class _WomenSafetyScreenState extends State<WomenSafetyScreen> {
  final _stationCtrl = TextEditingController(text: 'Ghaziabad');

  @override
  void dispose() {
    _stationCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = TrainApiService.getStationInfo(_stationCtrl.text);
    return Scaffold(
      appBar: AppBar(title: const Text('Women Safety & RPF')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _stationCtrl,
            decoration: InputDecoration(
              hintText: 'Nearest station daalein (e.g. Ghaziabad, NDLS)',
              suffixIcon: IconButton(
                icon: const Icon(Icons.search, color: amber),
                onPressed: () => setState(() {}),
              ),
            ),
            onSubmitted: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: amber,
                child: Icon(Icons.shield, color: ink),
              ),
              title: Text('Nearest RPF (${st.name})'),
              subtitle: Text('RPF: ${st.rpfNumber}  •  GRP: ${st.grpNumber}'),
              trailing: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(70, 36)),
                onPressed: () => launchUrl(Uri.parse('tel:${st.rpfNumber}')),
                child: const Text('Call'),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: redAccent,
                child: Icon(Icons.call, color: Colors.white),
              ),
              title: const Text('139 • Railway Helpline'),
              subtitle: const Text('24x7 Security, Medical & Women Safety'),
              trailing: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(70, 36)),
                onPressed: () => launchUrl(Uri.parse('tel:139')),
                child: const Text('Call'),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: redAccent,
                child: Icon(Icons.emergency, color: Colors.white),
              ),
              title: const Text('112 • National Emergency'),
              subtitle: const Text('Police / Ambulance / Emergency'),
              trailing: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(70, 36)),
                onPressed: () => launchUrl(Uri.parse('tel:112')),
                child: const Text('Call'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.share_location),
            label: const Text('Share Emergency Alert on WhatsApp'),
            onPressed: () => launchUrl(
              Uri.parse(
                'https://wa.me/?text=${Uri.encodeComponent('EMERGENCY: Main ${st.name} station ke paas travel kar rahi hoon. Kripya madad karein.')}',
              ),
              mode: LaunchMode.externalApplication,
            ),
          ),
        ],
      ),
    );
  }
}

// 10. JOURNEY REMINDER (PNR enter karo)
class JourneyReminderScreen extends StatefulWidget {
  const JourneyReminderScreen({super.key});
  @override
  State<JourneyReminderScreen> createState() => _JourneyReminderScreenState();
}

class _JourneyReminderScreenState extends State<JourneyReminderScreen> {
  final _pnrCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _pnrCtrl.dispose();
    super.dispose();
  }

  Future<void> _addByPnr() async {
    final pnr = _pnrCtrl.text.trim();
    if (pnr.length != 10 || int.tryParse(pnr) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('10-digit valid PNR number daalein')),
      );
      return;
    }
    setState(() => _loading = true);
    final info = await TrainApiService.getPnrStatus(pnr);
    if (!mounted) return;
    addJourneyReminder(
      JourneyReminderItem(
        trainNumber: info.trainNumber,
        trainName: info.trainName,
        date: info.dateOfJourney,
        route: '${info.from} → ${info.to}',
        maskedPnr: 'XXXXXXX${pnr.substring(7)}',
      ),
    );
    _pnrCtrl.clear();
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Journey Reminder')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: _pnrCtrl,
                keyboardType: TextInputType.number,
                maxLength: 10,
                decoration: const InputDecoration(
                  hintText: 'PNR Number enter karein',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                icon: const Icon(Icons.alarm_add),
                label: Text(_loading ? 'Fetching...' : 'Add Journey Reminder'),
                onPressed: _loading ? null : _addByPnr,
              ),
            ],
          ),
        ),
        Expanded(
          child: ValueListenableBuilder<List<JourneyReminderItem>>(
            valueListenable: journeyReminders,
            builder: (_, list, __) {
              if (list.isEmpty) {
                return const Center(
                  child: Text('Koi journey reminder saved nahi hai'),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: list.length,
                itemBuilder: (_, idx) {
                  final j = list[idx];
                  return Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.notifications_active,
                        color: amber,
                      ),
                      title: Text('${j.trainNumber} • ${j.trainName}'),
                      subtitle: Text(
                        'Date: ${j.date}\n${j.route} (PNR: ${j.maskedPnr})',
                      ),
                      isThreeLine: true,
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: redAccent,
                        ),
                        onPressed: () => removeJourneyReminder(idx),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}

// 11. JOIN GROUP CARROM
class CarromScreen extends StatefulWidget {
  const CarromScreen({super.key});
  @override
  State<CarromScreen> createState() => _CarromScreenState();
}

class _CarromScreenState extends State<CarromScreen> {
  int _p1 = 0;
  int _p2 = 0;
  String _turn = 'Player 1';
  double _strikerX = 0.0;
  String _lastShot = 'Striker slide karke Shot maarein!';
  final _rng = Random();

  void _shoot() {
    final pts = [0, 10, 20, 50][_rng.nextInt(4)];
    setState(() {
      if (_turn == 'Player 1') {
        _p1 += pts;
        _lastShot = pts == 0 ? 'Player 1 missed!' : 'Player 1 pocketed +$pts!';
        _turn = 'Player 2';
      } else {
        _p2 += pts;
        _lastShot = pts == 0 ? 'Player 2 missed!' : 'Player 2 pocketed +$pts!';
        _turn = 'Player 1';
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Join Group Carrom')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Text(
                          'Player 1',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '$_p1',
                          style: const TextStyle(
                            fontSize: 28,
                            color: amber,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const Text('VS', style: TextStyle(color: muted)),
                    Column(
                      children: [
                        const Text(
                          'Player 2',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '$_p2',
                          style: const TextStyle(
                            fontSize: 28,
                            color: greenAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDFB87E),
                    border: Border.all(
                      color: const Color(0xFF5D3A1A),
                      width: 10,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Icon(
                        Icons.album,
                        size: 64,
                        color: Color(0xFF8C2D19),
                      ),
                      Align(
                        alignment: Alignment(_strikerX, 0.75),
                        child: const CircleAvatar(
                          radius: 14,
                          backgroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Slider(
                  value: _strikerX,
                  min: -0.8,
                  max: 0.8,
                  activeColor: amber,
                  onChanged: (v) => setState(() => _strikerX = v),
                ),
                Text('Turn: $_turn  •  $_lastShot'),
                const SizedBox(height: 10),
                FilledButton.icon(
                  icon: const Icon(Icons.sports_esports),
                  label: const Text('Strike!'),
                  onPressed: _shoot,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          icon: const Icon(Icons.share),
          label: const Text('Invite Co-Passengers to Carrom Room'),
          onPressed: () => Share.share(
            'Rail Circle par mere saath Group Carrom khelein! Room Code: RC-${100 + _rng.nextInt(899)}',
          ),
        ),
      ],
    ),
  );
}

// 12. HELP FOR HELP
class HelpForHelpScreen extends StatelessWidget {
  const HelpForHelpScreen({super.key});

  void _postHelp(BuildContext context) {
    final titleCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Request / Offer Help'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(hintText: 'Kya madad chahiye?'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: locCtrl,
              decoration: const InputDecoration(
                hintText: 'Train / Coach / Station',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (titleCtrl.text.trim().isEmpty) return;
              addHelpRequest(
                HelpRequest(
                  id: '${DateTime.now().microsecondsSinceEpoch}',
                  title: titleCtrl.text.trim(),
                  location: locCtrl.text.trim(),
                  author: userName,
                ),
              );
              Navigator.pop(c);
            },
            child: const Text('Post'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Help for Help')),
    floatingActionButton: FloatingActionButton.extended(
      backgroundColor: amber,
      foregroundColor: ink,
      onPressed: () => _postHelp(context),
      icon: const Icon(Icons.volunteer_activism),
      label: const Text('Ask Help'),
    ),
    body: ValueListenableBuilder<List<HelpRequest>>(
      valueListenable: helpRequests,
      builder: (_, list, __) => ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: list.length,
        itemBuilder: (_, idx) {
          final r = list[idx];
          return Card(
            child: ListTile(
              leading: Icon(
                r.resolved ? Icons.check_circle : Icons.volunteer_activism,
                color: r.resolved ? greenAccent : amber,
              ),
              title: Text(
                r.title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('${r.location} • by ${r.author}'),
              trailing: r.resolved
                  ? const Text('Helped', style: TextStyle(color: greenAccent))
                  : TextButton(
                      onPressed: () => resolveHelpRequest(r.id),
                      child: const Text('I can help'),
                    ),
            ),
          );
        },
      ),
    ),
  );
}

// 13. RAILONE KE SAARE FEATURES (Official App Redirect)
class RailOneScreen extends StatelessWidget {
  const RailOneScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const features = [
      ('Reserved Ticket Booking', 'IRCTC official ticket booking'),
      ('Unreserved & Platform Tickets', 'UTS paperless & QR tickets'),
      ('Live Train Tracking', 'Official NTES running status'),
      ('PNR & Coach Position', 'Official berth & coach layout'),
      ('Food on Train (eCatering)', 'Order meals directly to seat'),
      ('RailMadad Support', 'Official complaint & emergency help'),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('RailOne Features')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: amber.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Official permission waale kaam (jaise ticket booking) ke liye RailOne official app par redirect kiya jaata hai.',
            ),
          ),
          const SizedBox(height: 12),
          for (final (title, sub) in features)
            Card(
              child: ListTile(
                leading: const Icon(Icons.verified_user, color: amber),
                title: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(sub),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            icon: const Icon(Icons.open_in_new),
            label: const Text('Open Official RailOne App'),
            onPressed: () => launchUrl(
              Uri.parse(
                'https://play.google.com/store/search?q=RailOne&c=apps',
              ),
              mode: LaunchMode.externalApplication,
            ),
          ),
        ],
      ),
    );
  }
}

// 14. SHARE REFERRAL BENEFITS
class ReferralScreen extends StatelessWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final code =
        'RAIL-${userName.toUpperCase().replaceAll(' ', '').padRight(4, 'X').substring(0, 4)}25';
    return Scaffold(
      appBar: AppBar(title: const Text('Share Referral Benefits')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(Icons.card_giftcard, color: amber, size: 52),
                  const SizedBox(height: 10),
                  const Text(
                    'Invite Friends & Earn Leaderboard Boost!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Har referral par aapko aur aapke dost ko Top Helper badge points milte hain.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: amber),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      code,
                      style: const TextStyle(
                        fontSize: 22,
                        color: amber,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    icon: const Icon(Icons.share),
                    label: const Text('Share Referral on WhatsApp'),
                    onPressed: () => Share.share(
                      'Rail Circle app join karein live train updates aur seat swap ke liye! Mera referral code: $code\nhttps://play.google.com/store/apps/details?id=com.railcircle.rail_circle',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 15. WIFI REQUIRED
class WifiRequiredScreen extends StatelessWidget {
  const WifiRequiredScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Station Free Wi-Fi Guide')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        Card(
          child: ListTile(
            leading: Icon(Icons.wifi, color: amber),
            title: Text('RailWire Free Station Wi-Fi'),
            subtitle: Text(
              '6,000+ Indian Railway stations par 30 min free high-speed Wi-Fi uplabdh hai.',
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: CircleAvatar(child: Text('1')),
            title: Text('Wi-Fi On Karein'),
            subtitle: Text('"RailWire" network select karein.'),
          ),
        ),
        Card(
          child: ListTile(
            leading: CircleAvatar(child: Text('2')),
            title: Text('Mobile Number & OTP'),
            subtitle: Text(
              'Portal khulne par mobile number daalein aur OTP verify karein.',
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: CircleAvatar(child: Text('3')),
            title: Text('Connected!'),
            subtitle: Text(
              'Ab aap Rail Circle par live train updates dekh aur bhej sakte hain.',
            ),
          ),
        ),
      ],
    ),
  );
}

// 16. SMOKING RULES & FINE INFO
class CigaretteRequiredScreen extends StatelessWidget {
  const CigaretteRequiredScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Smoking Rules & Fine Info')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: redAccent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: redAccent.withValues(alpha: 0.4)),
          ),
          child: const Row(
            children: [
              Icon(Icons.smoke_free, color: redAccent, size: 32),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Train aur Railway Station platform par smoking karna kanoonan mana hai (Railways Act & COTPA ke tahat ₹200+ jurmana).',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Card(
          child: ListTile(
            leading: Icon(Icons.info_outline, color: amber),
            title: Text('No Smoking Inside Premises'),
            subtitle: Text(
              'Kripya station premises aur coaches ke andar smoking na karein. Smoking sirf station campus ke bahar hi allowed hai.',
            ),
          ),
        ),
      ],
    ),
  );
}
