import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data.dart';
import 'main.dart';
import 'services/train_api.dart';
import 'theme.dart';

class Room extends StatefulWidget {
  final String id;
  final String title;
  final String? date;
  final String? train;

  const Room({
    super.key,
    required this.id,
    required this.title,
    this.date,
    this.train,
  });

  @override
  State<Room> createState() => _RoomState();
}

class _RoomState extends State<Room> {
  final GlobalKey _captureKey = GlobalKey();
  bool _sharing = false;

  Future<void> _shareRoomScreenshot([String? extraSummary]) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final promoText =
        '🚆 ${widget.title}${widget.date != null ? ' (${widget.date})' : ''}\n'
        '${extraSummary != null ? '$extraSummary\n\n' : ''}'
        'Live train & station updates ke liye Rail Circle app download karein:\n'
        'https://play.google.com/store/apps/details?id=com.railcircle.rail_circle';

    try {
      final boundary =
          _captureKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final dir = await getTemporaryDirectory();
          final file = File(
            '${dir.path}/rail_circle_room_${DateTime.now().millisecondsSinceEpoch}.png',
          );
          await file.writeAsBytes(byteData.buffer.asUint8List());
          await Share.shareXFiles([XFile(file.path)], text: promoText);
          if (mounted) setState(() => _sharing = false);
          return;
        }
      }
    } catch (_) {
      // Fallback to WhatsApp URL share if screenshot capture is unavailable
    }

    await launchUrl(
      Uri.parse('https://wa.me/?text=${Uri.encodeComponent(promoText)}'),
      mode: LaunchMode.externalApplication,
    );
    if (mounted) setState(() => _sharing = false);
  }

  @override
  Widget build(BuildContext context) {
    final isTrain = widget.train != null;
    return RepaintBoundary(
      key: _captureKey,
      child: DefaultTabController(
        length: isTrain ? 2 : 1,
        child: Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (widget.date != null)
                  Text(
                    widget.date!,
                    style: const TextStyle(fontSize: 12, color: muted),
                  ),
              ],
            ),
            actions: [
              if (isTrain) PinButton(widget.train!),
              IconButton(
                tooltip: 'Share Room Screenshot',
                icon: _sharing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.share),
                onPressed: _shareRoomScreenshot,
              ),
            ],
            bottom: TabBar(
              indicatorColor: amber,
              labelColor: amber,
              tabs: [
                if (isTrain) const Tab(text: 'STATUS'),
                const Tab(text: 'COMMUNITY'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              if (isTrain)
                StatusTab(trainNumber: widget.train!, date: widget.date ?? ''),
              ChatTab(
                room: widget.id,
                name: '${widget.title} ${widget.date ?? ''}',
                onShareScreenshot: _shareRoomScreenshot,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StatusTab extends StatelessWidget {
  final String trainNumber;
  final String date;
  const StatusTab({super.key, required this.trainNumber, required this.date});

  @override
  Widget build(BuildContext context) => FutureBuilder<TrainLiveStatus>(
    future: TrainApiService.getTrainLiveStatus(trainNumber, date),
    builder: (context, snap) {
      if (!snap.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final status = snap.data!;
      return ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: amber.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: amber.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.my_location, color: amber, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        status.statusSummary,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (status.isDemo)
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
                  'Current: ${status.currentStation}  •  ${status.lastUpdated}',
                  style: const TextStyle(fontSize: 12, color: muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < status.stops.length; i++)
            _StopTimelineRow(
              stop: status.stops[i],
              isFirst: i == 0,
              isLast: i == status.stops.length - 1,
            ),
        ],
      );
    },
  );
}

class _StopTimelineRow extends StatelessWidget {
  final TrainStop stop;
  final bool isFirst;
  final bool isLast;

  const _StopTimelineRow({
    required this.stop,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final highlight = stop.isCurrent;
    final passed = stop.isPassed;
    final dotColor = highlight
        ? amber
        : passed
        ? greenAccent
        : muted;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 36,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: 2,
                    color: isFirst
                        ? Colors.transparent
                        : dotColor.withValues(alpha: 0.5),
                  ),
                ),
                Container(
                  width: highlight ? 26 : 14,
                  height: highlight ? 26 : 14,
                  decoration: BoxDecoration(
                    color: highlight
                        ? amber
                        : (passed ? greenAccent : Colors.transparent),
                    shape: BoxShape.circle,
                    border: Border.all(color: dotColor, width: 2),
                  ),
                  child: highlight
                      ? const Icon(Icons.train, size: 15, color: ink)
                      : (passed
                            ? const Icon(Icons.check, size: 9, color: ink)
                            : null),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast
                        ? Colors.transparent
                        : dotColor.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Card(
              color: highlight ? amber.withValues(alpha: 0.12) : null,
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${stop.name} (${stop.code})',
                            style: TextStyle(
                              fontWeight: highlight
                                  ? FontWeight.bold
                                  : FontWeight.w600,
                              color: highlight ? amber : null,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'PF ${stop.platform}  •  ${stop.distanceKm} km  •  Day ${stop.day}',
                            style: const TextStyle(fontSize: 12, color: muted),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Arr: ${stop.actualArr}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: stop.delayMin > 0 ? redAccent : greenAccent,
                          ),
                        ),
                        Text(
                          'Dep: ${stop.actualDep}',
                          style: const TextStyle(fontSize: 12, color: muted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChatTab extends StatefulWidget {
  final String room;
  final String name;
  final Future<void> Function([String? extraSummary]) onShareScreenshot;

  const ChatTab({
    super.key,
    required this.room,
    required this.name,
    required this.onShareScreenshot,
  });

  @override
  State<ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends State<ChatTab> {
  final input = TextEditingController();
  late final stream = messages(widget.room);

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void toast(String s) {
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }

  Future<bool> signedIn() async {
    if (demo || user != null) return true;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      builder: (s) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, color: amber, size: 36),
            const SizedBox(height: 8),
            const Text(
              'Msg bhejne ya vote karne ke liye Google login karein',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.login),
              onPressed: () => Navigator.pop(s, true),
              label: const Text('Continue with Google'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return false;
    try {
      await login();
    } catch (e) {
      toast('Login fail: $e');
    }
    return user != null;
  }

  Future<bool> _ensureGuidelines() async {
    if (acceptedGuidelines) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Community Guidelines'),
        content: const Text(
          '• Sirf sahi aur helpful train/station updates post karein.\n'
          '• Spam, galat afwah, ya abusive bhasha mana hai.\n'
          '• Apna PNR ya personal mobile number kabhi public chat me na daalein.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('I Agree'),
          ),
        ],
      ),
    );
    if (ok == true) {
      acceptGuidelines();
      return true;
    }
    return false;
  }

  Future<void> guard(Future<void> Function() action) async {
    if (!await signedIn()) return;
    if (!await _ensureGuidelines()) return;
    try {
      await action();
    } catch (e) {
      toast('Error: $e');
    }
  }

  Future<void> post() => guard(() async {
    final t = input.text.trim();
    if (t.isEmpty) return;
    final err = await send(widget.room, t);
    if (err == null) {
      input.clear();
    } else {
      toast(err);
    }
  });

  Future<void> _reportDialog(Msg m) async {
    const reasons = [
      'Spam / Repeat',
      'Galat jaankari',
      'Abusive / Ashleel',
      'Other',
    ];
    final chosen = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('Report Message'),
        children: [
          for (final r in reasons)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, r),
              child: Text(r),
            ),
        ],
      ),
    );
    if (chosen == null) return;
    await guard(() async {
      await report(widget.room, m, reason: chosen);
      toast('Report admin review ke liye bhej di gayi hai');
    });
  }

  Widget thumb(Msg m, bool up) => TextButton.icon(
    style: TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      minimumSize: Size.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    onPressed: () => guard(() => vote(widget.room, m, up)),
    icon: Icon(
      up ? Icons.thumb_up_alt_outlined : Icons.thumb_down_alt_outlined,
      size: 16,
      color: up ? greenAccent : redAccent,
    ),
    label: Text(
      '${up ? m.likes : m.dislikes}',
      style: TextStyle(color: up ? greenAccent : redAccent, fontSize: 13),
    ),
  );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Set<String>>(
    valueListenable: blockedUsers,
    builder: (context, blocked, _) => StreamBuilder<List<Msg>>(
      stream: stream,
      builder: (context, snap) {
        final rawList = snap.data ?? [];
        final list = rawList.where((m) => !blocked.contains(m.author)).toList();
        final top =
            list
                .where(
                  (m) => m.pinned || (m.likes >= 5 && m.likes > m.dislikes),
                )
                .toList()
              ..sort((a, b) => b.likes - a.likes);
        final topLines = top.take(3).map((m) => '• ${m.text}').toList();
        final banner = topLines.isEmpty
            ? 'Important updates yahan aayenge'
            : topLines.join('\n');

        return Column(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: amber,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.campaign, color: ink, size: 18),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'IMPORTANT UPDATES',
                          style: TextStyle(
                            color: ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        tooltip: 'Share Screenshot on WhatsApp',
                        icon: const Icon(Icons.share, color: ink, size: 20),
                        onPressed: () => widget.onShareScreenshot(banner),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    banner,
                    style: const TextStyle(
                      color: ink,
                      fontWeight: FontWeight.bold,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: snap.hasError
                  ? Center(child: Text('${snap.error}'))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      itemCount: list.length,
                      itemBuilder: (_, idx) {
                        final m = list[idx];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 10, 6, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      m.author,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: amber,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      m.timeLabel,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: muted,
                                      ),
                                    ),
                                    const Spacer(),
                                    PopupMenuButton<String>(
                                      padding: EdgeInsets.zero,
                                      onSelected: (v) {
                                        if (v == 'Copy') {
                                          Clipboard.setData(
                                            ClipboardData(text: m.text),
                                          );
                                          toast('Copied');
                                        } else if (v == 'WhatsApp') {
                                          widget.onShareScreenshot(m.text);
                                        } else if (v == 'Report') {
                                          _reportDialog(m);
                                        } else if (v == 'Block') {
                                          blockUser(m.author);
                                          toast(
                                            '${m.author} ko block kar diya gaya',
                                          );
                                        }
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'Copy',
                                          child: Text('Copy'),
                                        ),
                                        PopupMenuItem(
                                          value: 'WhatsApp',
                                          child: Text('WhatsApp Share'),
                                        ),
                                        PopupMenuItem(
                                          value: 'Report',
                                          child: Text('Report'),
                                        ),
                                        PopupMenuItem(
                                          value: 'Block',
                                          child: Text('Block User'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  m.text,
                                  style: const TextStyle(fontSize: 15),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    thumb(m, true),
                                    const SizedBox(width: 8),
                                    thumb(m, false),
                                  ],
                                ),
                              ],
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
                  controller: input,
                  maxLength: 200,
                  decoration: InputDecoration(
                    hintText: 'Live update likhein (e.g. Coach B2 me bheed)...',
                    counterText: '',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.send, color: amber),
                      onPressed: post,
                    ),
                  ),
                  onSubmitted: (_) => post(),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
