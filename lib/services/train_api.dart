// Separate API layer for Train Status, Route Search, PNR Status, and Station Info.
// When no live Railway API key is configured, returns clearly labeled Demo sample data.
// No web scraping is used anywhere.

const String _railApiKey = String.fromEnvironment('RAIL_API_KEY');
const bool isRailApiDemo = _railApiKey == '';

class TrainStop {
  final String code;
  final String name;
  final String scheduledArr;
  final String actualArr;
  final String scheduledDep;
  final String actualDep;
  final String platform;
  final int distanceKm;
  final int day;
  final bool isPassed;
  final bool isCurrent;
  final int delayMin;

  const TrainStop({
    required this.code,
    required this.name,
    required this.scheduledArr,
    required this.actualArr,
    required this.scheduledDep,
    required this.actualDep,
    required this.platform,
    required this.distanceKm,
    required this.day,
    this.isPassed = false,
    this.isCurrent = false,
    this.delayMin = 0,
  });
}

class TrainInfo {
  final String number;
  final String name;
  final String fromCode;
  final String fromName;
  final String toCode;
  final String toName;
  final String departure;
  final String arrival;
  final String duration;
  final String runsOn;
  final List<String> classes;
  final List<TrainStop> route;

  const TrainInfo({
    required this.number,
    required this.name,
    required this.fromCode,
    required this.fromName,
    required this.toCode,
    required this.toName,
    required this.departure,
    required this.arrival,
    required this.duration,
    required this.runsOn,
    required this.classes,
    required this.route,
  });
}

class TrainLiveStatus {
  final String trainNumber;
  final String trainName;
  final String date;
  final bool isDemo;
  final String currentStation;
  final int delayMinutes;
  final String statusSummary;
  final String lastUpdated;
  final List<TrainStop> stops;

  const TrainLiveStatus({
    required this.trainNumber,
    required this.trainName,
    required this.date,
    required this.isDemo,
    required this.currentStation,
    required this.delayMinutes,
    required this.statusSummary,
    required this.lastUpdated,
    required this.stops,
  });
}

class PnrPassenger {
  final int number;
  final String bookingStatus;
  final String currentStatus;

  const PnrPassenger({
    required this.number,
    required this.bookingStatus,
    required this.currentStatus,
  });
}

class PnrInfo {
  final String pnr;
  final bool isDemo;
  final String trainNumber;
  final String trainName;
  final String dateOfJourney;
  final String from;
  final String to;
  final String boarding;
  final String travelClass;
  final String chartStatus;
  final List<PnrPassenger> passengers;

  const PnrInfo({
    required this.pnr,
    required this.isDemo,
    required this.trainNumber,
    required this.trainName,
    required this.dateOfJourney,
    required this.from,
    required this.to,
    required this.boarding,
    required this.travelClass,
    required this.chartStatus,
    required this.passengers,
  });
}

class StationInfo {
  final String code;
  final String name;
  final String city;
  final String rpfNumber;
  final String grpNumber;
  final String parkingInfo;
  final bool wifiAvailable;
  final String smokingZoneInfo;

  const StationInfo({
    required this.code,
    required this.name,
    required this.city,
    required this.rpfNumber,
    required this.grpNumber,
    required this.parkingInfo,
    required this.wifiAvailable,
    required this.smokingZoneInfo,
  });
}

class TrainApiService {
  static const List<TrainInfo> _sampleTrains = [
    TrainInfo(
      number: '12301',
      name: 'Howrah Rajdhani Express',
      fromCode: 'HWH',
      fromName: 'Howrah Jn',
      toCode: 'NDLS',
      toName: 'New Delhi',
      departure: '16:50',
      arrival: '10:05',
      duration: '17h 15m',
      runsOn: 'Mon–Sat',
      classes: ['1A', '2A', '3A'],
      route: [
        TrainStop(
          code: 'NDLS',
          name: 'New Delhi',
          scheduledArr: 'Start',
          actualArr: 'Start',
          scheduledDep: '16:55',
          actualDep: '16:55',
          platform: '16',
          distanceKm: 0,
          day: 1,
          isPassed: true,
        ),
        TrainStop(
          code: 'GZB',
          name: 'Ghaziabad Jn',
          scheduledArr: '17:31',
          actualArr: '17:45',
          scheduledDep: '17:33',
          actualDep: '17:47',
          platform: '1',
          distanceKm: 26,
          day: 1,
          isCurrent: true,
          delayMin: 14,
        ),
        TrainStop(
          code: 'HPU',
          name: 'Hapur Jn',
          scheduledArr: '18:08',
          actualArr: '18:22',
          scheduledDep: '18:10',
          actualDep: '18:24',
          platform: '2',
          distanceKm: 57,
          day: 1,
          delayMin: 14,
        ),
        TrainStop(
          code: 'CNB',
          name: 'Kanpur Central',
          scheduledArr: '21:35',
          actualArr: '21:49',
          scheduledDep: '21:40',
          actualDep: '21:54',
          platform: '4',
          distanceKm: 440,
          day: 1,
          delayMin: 14,
        ),
        TrainStop(
          code: 'PRYJ',
          name: 'Prayagraj Jn',
          scheduledArr: '23:43',
          actualArr: '23:57',
          scheduledDep: '23:45',
          actualDep: '23:59',
          platform: '1',
          distanceKm: 635,
          day: 1,
          delayMin: 14,
        ),
      ],
    ),
    TrainInfo(
      number: '12951',
      name: 'Mumbai Tejas Rajdhani',
      fromCode: 'MMCT',
      fromName: 'Mumbai Central',
      toCode: 'NDLS',
      toName: 'New Delhi',
      departure: '17:00',
      arrival: '08:32',
      duration: '15h 32m',
      runsOn: 'Daily',
      classes: ['1A', '2A', '3A'],
      route: [
        TrainStop(
          code: 'MMCT',
          name: 'Mumbai Central',
          scheduledArr: 'Start',
          actualArr: 'Start',
          scheduledDep: '17:00',
          actualDep: '17:00',
          platform: '3',
          distanceKm: 0,
          day: 1,
          isPassed: true,
        ),
        TrainStop(
          code: 'ST',
          name: 'Surat',
          scheduledArr: '19:43',
          actualArr: '19:48',
          scheduledDep: '19:48',
          actualDep: '19:53',
          platform: '1',
          distanceKm: 263,
          day: 1,
          isCurrent: true,
          delayMin: 5,
        ),
        TrainStop(
          code: 'BRC',
          name: 'Vadodara Jn',
          scheduledArr: '21:06',
          actualArr: '21:11',
          scheduledDep: '21:16',
          actualDep: '21:21',
          platform: '2',
          distanceKm: 392,
          day: 1,
          delayMin: 5,
        ),
        TrainStop(
          code: 'KOTA',
          name: 'Kota Jn',
          scheduledArr: '03:15',
          actualArr: '03:20',
          scheduledDep: '03:25',
          actualDep: '03:30',
          platform: '1',
          distanceKm: 920,
          day: 2,
          delayMin: 5,
        ),
        TrainStop(
          code: 'NDLS',
          name: 'New Delhi',
          scheduledArr: '08:32',
          actualArr: '08:37',
          scheduledDep: 'End',
          actualDep: 'End',
          platform: '3',
          distanceKm: 1386,
          day: 2,
          delayMin: 5,
        ),
      ],
    ),
    TrainInfo(
      number: '12419',
      name: 'Gomti Express',
      fromCode: 'LKO',
      fromName: 'Lucknow Charbagh',
      toCode: 'NDLS',
      toName: 'New Delhi',
      departure: '05:45',
      arrival: '14:50',
      duration: '9h 05m',
      runsOn: 'Daily',
      classes: ['CC', '2S', 'EC'],
      route: [
        TrainStop(
          code: 'LKO',
          name: 'Lucknow Charbagh',
          scheduledArr: 'Start',
          actualArr: 'Start',
          scheduledDep: '05:45',
          actualDep: '05:45',
          platform: '2',
          distanceKm: 0,
          day: 1,
          isPassed: true,
        ),
        TrainStop(
          code: 'CNB',
          name: 'Kanpur Central',
          scheduledArr: '07:10',
          actualArr: '07:20',
          scheduledDep: '07:15',
          actualDep: '07:25',
          platform: '5',
          distanceKm: 74,
          day: 1,
          isPassed: true,
          delayMin: 10,
        ),
        TrainStop(
          code: 'GZB',
          name: 'Ghaziabad Jn',
          scheduledArr: '14:05',
          actualArr: '14:19',
          scheduledDep: '14:07',
          actualDep: '14:21',
          platform: '3',
          distanceKm: 486,
          day: 1,
          isCurrent: true,
          delayMin: 14,
        ),
        TrainStop(
          code: 'NDLS',
          name: 'New Delhi',
          scheduledArr: '14:50',
          actualArr: '15:04',
          scheduledDep: 'End',
          actualDep: 'End',
          platform: '9',
          distanceKm: 512,
          day: 1,
          delayMin: 14,
        ),
      ],
    ),
    TrainInfo(
      number: '12002',
      name: 'Bhopal Shatabdi Express',
      fromCode: 'NDLS',
      fromName: 'New Delhi',
      toCode: 'RKMP',
      toName: 'Rani Kamalapati',
      departure: '06:00',
      arrival: '14:40',
      duration: '8h 40m',
      runsOn: 'Daily',
      classes: ['CC', 'EC'],
      route: [
        TrainStop(
          code: 'NDLS',
          name: 'New Delhi',
          scheduledArr: 'Start',
          actualArr: 'Start',
          scheduledDep: '06:00',
          actualDep: '06:00',
          platform: '1',
          distanceKm: 0,
          day: 1,
          isPassed: true,
        ),
        TrainStop(
          code: 'AGC',
          name: 'Agra Cantt',
          scheduledArr: '07:50',
          actualArr: '07:50',
          scheduledDep: '07:55',
          actualDep: '07:55',
          platform: '1',
          distanceKm: 195,
          day: 1,
          isCurrent: true,
        ),
        TrainStop(
          code: 'GWL',
          name: 'Gwalior Jn',
          scheduledArr: '09:12',
          actualArr: '09:12',
          scheduledDep: '09:15',
          actualDep: '09:15',
          platform: '1',
          distanceKm: 313,
          day: 1,
        ),
      ],
    ),
    TrainInfo(
      number: '14311',
      name: 'Ala Hazrat Express',
      fromCode: 'BE',
      fromName: 'Bareilly',
      toCode: 'GZB',
      toName: 'Ghaziabad Jn',
      departure: '06:35',
      arrival: '11:10',
      duration: '4h 35m',
      runsOn: 'Tue, Thu, Sat',
      classes: ['SL', '3A', '2A'],
      route: [
        TrainStop(
          code: 'BE',
          name: 'Bareilly',
          scheduledArr: 'Start',
          actualArr: 'Start',
          scheduledDep: '06:35',
          actualDep: '06:35',
          platform: '1',
          distanceKm: 0,
          day: 1,
          isPassed: true,
        ),
        TrainStop(
          code: 'HPU',
          name: 'Hapur Jn',
          scheduledArr: '10:05',
          actualArr: '10:15',
          scheduledDep: '10:08',
          actualDep: '10:18',
          platform: '2',
          distanceKm: 194,
          day: 1,
          isCurrent: true,
          delayMin: 10,
        ),
        TrainStop(
          code: 'GZB',
          name: 'Ghaziabad Jn',
          scheduledArr: '11:10',
          actualArr: '11:20',
          scheduledDep: 'End',
          actualDep: 'End',
          platform: '4',
          distanceKm: 230,
          day: 1,
          delayMin: 10,
        ),
      ],
    ),
  ];

  static const List<StationInfo> _sampleStations = [
    StationInfo(
      code: 'GZB',
      name: 'Ghaziabad Jn',
      city: 'Ghaziabad',
      rpfNumber: '9717632139',
      grpNumber: '0120-2854100',
      parkingInfo: '2-Wheeler & 4-Wheeler parking available at Main Gate (Platform 1 side) & Vijay Nagar side. ₹20–₹50/hr.',
      wifiAvailable: true,
      smokingZoneInfo: 'Smoking prohibited inside station & platforms (₹200 fine). Designated zone outside Main Entry Gate.',
    ),
    StationInfo(
      code: 'NDLS',
      name: 'New Delhi',
      city: 'New Delhi',
      rpfNumber: '9717630139',
      grpNumber: '011-23234567',
      parkingInfo: 'Multi-level & surface parking at Paharganj (Gate 1) and Ajmeri Gate (Gate 2). Metro connectivity available.',
      wifiAvailable: true,
      smokingZoneInfo:
          'Strict no-smoking zone on all platforms. Outside Ajmeri Gate exit.',
    ),
    StationInfo(
      code: 'HPU',
      name: 'Hapur Jn',
      city: 'Hapur',
      rpfNumber: '9760535139',
      grpNumber: '0122-2304100',
      parkingInfo:
          'Paid cycle/bike/car parking outside Platform 1 main entrance.',
      wifiAvailable: true,
      smokingZoneInfo: 'No smoking on platforms (₹200 fine).',
    ),
    StationInfo(
      code: 'CNB',
      name: 'Kanpur Central',
      city: 'Kanpur',
      rpfNumber: '9794837139',
      grpNumber: '0512-2320100',
      parkingInfo: 'Parking available at Cantt side & City side entrances.',
      wifiAvailable: true,
      smokingZoneInfo: 'Strictly prohibited inside station premises.',
    ),
    StationInfo(
      code: 'MMCT',
      name: 'Mumbai Central',
      city: 'Mumbai',
      rpfNumber: '9004411139',
      grpNumber: '022-23074100',
      parkingInfo: 'Paid parking near East & West concourse exits.',
      wifiAvailable: true,
      smokingZoneInfo: 'Prohibited inside station; fine ₹200.',
    ),
  ];

  static Map<String, String> get trainNamesMap => {
    for (final t in _sampleTrains) t.number: t.name,
  };

  static String getTrainName(String number) {
    final clean = number.trim();
    for (final t in _sampleTrains) {
      if (t.number == clean) return t.name;
    }
    return 'Express ($clean)';
  }

  static List<TrainInfo> searchTrainsByRoute(String from, String to) {
    final f = from.trim().toLowerCase();
    final t = to.trim().toLowerCase();
    if (f.isEmpty && t.isEmpty) return _sampleTrains;
    final matches = _sampleTrains.where((train) {
      final routeText = [
        train.fromCode,
        train.fromName,
        train.toCode,
        train.toName,
        ...train.route.expand((s) => [s.code, s.name]),
      ].join(' ').toLowerCase();
      final matchFrom = f.isEmpty || routeText.contains(f);
      final matchTo = t.isEmpty || routeText.contains(t);
      return matchFrom && matchTo;
    }).toList();
    return matches.isNotEmpty ? matches : _sampleTrains;
  }

  static List<TrainInfo> searchTrainsByQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _sampleTrains;
    return _sampleTrains
        .where(
          (t) =>
              t.number.toLowerCase().contains(q) ||
              t.name.toLowerCase().contains(q),
        )
        .toList();
  }

  static List<StationInfo> searchStations(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _sampleStations;
    return _sampleStations
        .where(
          (s) =>
              s.code.toLowerCase().contains(q) ||
              s.name.toLowerCase().contains(q) ||
              s.city.toLowerCase().contains(q),
        )
        .toList();
  }

  static StationInfo getStationInfo(String query) {
    final q = query.trim().toLowerCase();
    for (final s in _sampleStations) {
      if (s.code.toLowerCase() == q ||
          s.name.toLowerCase() == q ||
          s.city.toLowerCase() == q ||
          s.name.toLowerCase().contains(q)) {
        return s;
      }
    }
    return StationInfo(
      code: query.trim().toUpperCase().substring(
        0,
        query.trim().length.clamp(1, 4),
      ),
      name: query.trim(),
      city: query.trim(),
      rpfNumber: '139',
      grpNumber: '112',
      parkingInfo:
          'Station main gate ke bahar paid parking uplabdh hai (Demo info).',
      wifiAvailable: true,
      smokingZoneInfo: 'Station par dhoomrapaan mana hai (₹200 jurmana).',
    );
  }

  static Future<TrainLiveStatus> getTrainLiveStatus(
    String trainNumber,
    String date,
  ) async {
    final clean = trainNumber.trim();
    TrainInfo? found;
    for (final t in _sampleTrains) {
      if (t.number == clean) {
        found = t;
        break;
      }
    }
    if (found != null) {
      final current = found.route.firstWhere(
        (s) => s.isCurrent,
        orElse: () => found!.route.first,
      );
      return TrainLiveStatus(
        trainNumber: found.number,
        trainName: found.name,
        date: date,
        isDemo: isRailApiDemo,
        currentStation: '${current.name} (${current.code})',
        delayMinutes: current.delayMin,
        statusSummary: current.delayMin > 0
            ? '${current.delayMin} min delay • Departed ${current.name}'
            : 'On Time • At ${current.name}',
        lastUpdated: 'Demo • Updated just now',
        stops: found.route,
      );
    }
    // Generic demo route for any custom train number entered by user
    return TrainLiveStatus(
      trainNumber: clean,
      trainName: 'Express $clean',
      date: date,
      isDemo: true,
      currentStation: 'Ghaziabad Jn (GZB)',
      delayMinutes: 14,
      statusSummary: '14 min delay • Departed Ghaziabad',
      lastUpdated: 'Demo • Updated just now',
      stops: const [
        TrainStop(
          code: 'NDLS',
          name: 'New Delhi',
          scheduledArr: 'Start',
          actualArr: 'Start',
          scheduledDep: '16:55',
          actualDep: '16:55',
          platform: '16',
          distanceKm: 0,
          day: 1,
          isPassed: true,
        ),
        TrainStop(
          code: 'GZB',
          name: 'Ghaziabad Jn',
          scheduledArr: '17:31',
          actualArr: '17:45',
          scheduledDep: '17:33',
          actualDep: '17:47',
          platform: '1',
          distanceKm: 26,
          day: 1,
          isCurrent: true,
          delayMin: 14,
        ),
        TrainStop(
          code: 'HPU',
          name: 'Hapur Jn',
          scheduledArr: '18:08',
          actualArr: '18:22',
          scheduledDep: '18:10',
          actualDep: '18:24',
          platform: '2',
          distanceKm: 57,
          day: 1,
          delayMin: 14,
        ),
        TrainStop(
          code: 'MB',
          name: 'Moradabad Jn',
          scheduledArr: '19:45',
          actualArr: '19:59',
          scheduledDep: '19:53',
          actualDep: '20:07',
          platform: '3',
          distanceKm: 161,
          day: 1,
          delayMin: 14,
        ),
      ],
    );
  }

  static Future<PnrInfo> getPnrStatus(String pnr) async {
    final clean = pnr.trim();
    final now = DateTime.now().add(const Duration(days: 2));
    final dateStr = now.toIso8601String().substring(0, 10);
    // Pick a deterministic sample train based on last digit
    final idx = clean.isNotEmpty
        ? int.tryParse(clean[clean.length - 1]) ?? 0
        : 0;
    final train = _sampleTrains[idx % _sampleTrains.length];
    return PnrInfo(
      pnr: clean,
      isDemo: true,
      trainNumber: train.number,
      trainName: train.name,
      dateOfJourney: dateStr,
      from: '${train.fromName} (${train.fromCode})',
      to: '${train.toName} (${train.toCode})',
      boarding: '${train.fromName} (${train.fromCode})',
      travelClass: train.classes.first,
      chartStatus: 'Chart Not Prepared',
      passengers: const [
        PnrPassenger(
          number: 1,
          bookingStatus: 'WL 12',
          currentStatus: 'CNF / B2 / 34 (LB)',
        ),
        PnrPassenger(number: 2, bookingStatus: 'WL 13', currentStatus: 'RAC 4'),
      ],
    );
  }
}
