import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import 'api.dart';

/// Bus booking over the same backend routes the website uses (/book/bus/...).
/// Only environment "production" sells real tickets. "uat" and "mock" are tests and take no money.

const maxBusSeats = 6;

String _s(Object? v) => v == null ? '' : '$v';
int _i(Object? v) => v is num ? v.round() : int.tryParse('$v') ?? 0;
double _d(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
bool _b(Object? v) => v == true;
List<Map<String, dynamic>> _list(Object? v) => v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : const [];
Map<String, dynamic> _map(Object? v) => v is Map ? Map<String, dynamic>.from(v) : const {};

class BusCity {
  const BusCity(this.id, this.name);
  final String id;
  final String name;
  factory BusCity.fromJson(Map<String, dynamic> j) => BusCity(_s(j['id']), _s(j['name']));
  @override
  bool operator ==(Object other) => other is BusCity && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

class BusStop {
  const BusStop({required this.id, required this.name, required this.address, required this.landmark, required this.time});
  final String id;
  final String name;
  final String address;
  final String landmark;
  final String time;
  factory BusStop.fromJson(Map<String, dynamic> j) => BusStop(id: _s(j['id']), name: _s(j['name']), address: _s(j['address']), landmark: _s(j['landmark']), time: _s(j['time']));
}

class BusTrip {
  const BusTrip({
    required this.id,
    required this.operatorName,
    required this.type,
    required this.ac,
    required this.sleeper,
    required this.seater,
    required this.depart,
    required this.arrive,
    required this.durationMinutes,
    required this.seatsLeft,
    required this.fromPrice,
    this.boarding = const [],
    this.dropping = const [],
    this.policy = '',
    this.mTicket = false,
  });

  final String id;
  final String operatorName;
  final String type;
  final bool ac;
  final bool sleeper;
  final bool seater;
  final String depart;
  final String arrive;
  final int durationMinutes;
  final int seatsLeft;
  final double fromPrice;
  final List<BusStop> boarding;
  final List<BusStop> dropping;
  final String policy;
  final bool mTicket;

  factory BusTrip.fromJson(Map<String, dynamic> j) => BusTrip(
        id: _s(j['id']),
        operatorName: _s(j['operator']),
        type: _s(j['type']),
        ac: _b(j['ac']),
        sleeper: _b(j['sleeper']),
        seater: _b(j['seater']),
        depart: _s(j['depart']),
        arrive: _s(j['arrive']),
        durationMinutes: _i(j['durationMinutes']),
        seatsLeft: _i(j['seatsLeft']),
        fromPrice: _d(j['fromPrice']),
        boarding: _list(j['boarding']).map(BusStop.fromJson).toList(),
        dropping: _list(j['dropping']).map(BusStop.fromJson).toList(),
        policy: _s(j['policy']),
        mTicket: _b(j['mTicket']),
      );

  /// Minutes after midnight of the departure, for sorting and time filters.
  int get departMinutes => clockMinutes(depart);

  /// One of four stock photos, picked by bus type so similar buses look alike.
  String get photo {
    final t = type.toLowerCase();
    if (sleeper && !seater) return 'assets/images/buses/cabin.jpg';
    if (t.contains('volvo') || t.contains('multi')) return 'assets/images/buses/coach.jpg';
    if (sleeper) return 'assets/images/buses/double-deck.jpg';
    return 'assets/images/buses/dusk.jpg';
  }
}

class BusRoute {
  const BusRoute({required this.searchId, required this.from, required this.to, required this.date, required this.buses});
  final String searchId;
  final BusCity from;
  final BusCity to;
  final String date;
  final List<BusTrip> buses;
  factory BusRoute.fromJson(Map<String, dynamic> j) => BusRoute(
        searchId: _s(j['searchId']),
        from: BusCity.fromJson(_map(j['from'])),
        to: BusCity.fromJson(_map(j['to'])),
        date: _s(j['date']),
        buses: _list(j['buses']).map(BusTrip.fromJson).toList(),
      );
}

class BusSearchResult {
  const BusSearchResult({required this.searchId, required this.environment, required this.buses});
  final String searchId;
  final String environment;
  final List<BusTrip> buses;
  bool get isTest => environment != 'production';
}

class BusSeat {
  const BusSeat({required this.number, required this.row, required this.column, required this.deck, required this.length, required this.width, required this.available, required this.ladies, required this.price});
  final String number;
  final int row;
  final int column;
  final String deck;
  final int length;
  final int width;
  final bool available;
  final bool ladies;
  final double price;
  bool get isBerth => length > 1 || width > 1;
  factory BusSeat.fromJson(Map<String, dynamic> j) => BusSeat(
        number: _s(j['number']),
        row: _i(j['row']),
        column: _i(j['column']),
        deck: _s(j['deck']) == 'upper' ? 'upper' : 'lower',
        length: _i(j['length']).clamp(1, 3),
        width: _i(j['width']).clamp(1, 3),
        available: _b(j['available']),
        ladies: _b(j['ladies']),
        price: _d(j['price']),
      );
}

class BusSeatMap {
  const BusSeatMap({required this.environment, required this.bus, required this.seats, required this.needDob, required this.needId});
  final String environment;
  final BusTrip bus;
  final List<BusSeat> seats;
  final bool needDob;
  final bool needId;
  bool get isTest => environment != 'production';

  factory BusSeatMap.fromJson(Map<String, dynamic> r) {
    final need = _map(r['need']);
    return BusSeatMap(
      environment: _s(r['environment']),
      bus: BusTrip.fromJson(_map(r['bus'])),
      seats: _list(r['seats']).map(BusSeat.fromJson).toList(),
      needDob: _b(need['dob']),
      needId: _b(need['idProof']),
    );
  }
}

class BusPassengerInput {
  BusPassengerInput({required this.seat, this.name = '', this.gender = 'male', this.age = 0});
  final String seat;
  String name;
  String gender;
  int age;
  Map<String, dynamic> toJson() => {'seat': seat, 'name': name.trim(), 'gender': gender, 'age': age};
}

class BusOrder {
  const BusOrder({
    required this.requestId,
    required this.status,
    required this.testBooking,
    required this.total,
    required this.netFare,
    required this.fee,
    required this.pnr,
    required this.fromCity,
    required this.toCity,
    required this.date,
    required this.operatorName,
    required this.type,
    required this.depart,
    required this.arrive,
    required this.boarding,
    required this.dropping,
    required this.seats,
    required this.travellerName,
    required this.hasRazorpay,
    required this.holdUntil,
  });

  final String requestId;
  final String status;
  final bool testBooking;
  final double total;
  final double netFare;
  final double fee;
  final String pnr;
  final String fromCity;
  final String toCity;
  final String date;
  final String operatorName;
  final String type;
  final String depart;
  final String arrive;
  final String boarding;
  final String dropping;
  final List<String> seats;
  final String travellerName;
  final bool hasRazorpay;
  final DateTime? holdUntil;

  bool get ticketed => status == 'ticketed';
  bool get cancelled => status == 'cancelled';
  bool get working => status == 'paid' || status == 'ticketing' || status == 'cancelling';

  String get statusLabel => switch (status) {
        'pending' => 'Seats on hold',
        'expired' => 'Hold expired',
        'paid' || 'ticketing' => 'Issuing ticket',
        'review' => 'Under review',
        'ticketed' => 'Confirmed',
        'cancelling' => 'Cancelling',
        'cancelled' => 'Cancelled',
        'failed' => 'Failed',
        _ => status,
      };

  factory BusOrder.fromJson(Map<String, dynamic> j) {
    final trip = _map(j['trip']);
    return BusOrder(
      requestId: _s(j['requestId']),
      status: _s(j['status']),
      testBooking: _b(j['testBooking']),
      total: _d(j['total']),
      netFare: _d(j['netFare']),
      fee: _d(j['markup']) + _d(j['gst']),
      pnr: _s(j['pnr']),
      fromCity: _s(trip['fromCity']),
      toCity: _s(trip['toCity']),
      date: _s(trip['date']),
      operatorName: _s(trip['operator']),
      type: _s(trip['type']),
      depart: _s(trip['depart']),
      arrive: _s(trip['arrive']),
      boarding: _s(_map(trip['boarding'])['name']),
      dropping: _s(_map(trip['dropping'])['name']),
      seats: _list(j['passengers']).map((p) => _s(p['seat'])).toList(),
      travellerName: _s(j['travellerName']),
      hasRazorpay: j['razorpay'] is Map,
      holdUntil: DateTime.tryParse(_s(j['holdUntil'])),
    );
  }
}

class BusApi {
  BusApi._();
  static final BusApi instance = BusApi._();
  final _api = BookApi.instance;
  final _cityCache = <String, Future<List<BusCity>>>{};

  /// Cities matching [text]; the big ones when empty. Cached per query.
  Future<List<BusCity>> cities(String text) {
    final q = text.trim().toLowerCase();
    return _cityCache.putIfAbsent(q, () async {
      try {
        final r = await _api.getJson('/book/bus/cities?q=${Uri.encodeQueryComponent(q)}');
        return _list(r['cities']).map(BusCity.fromJson).toList();
      } catch (e) {
        _cityCache.remove(q);
        rethrow;
      }
    });
  }

  /// Routes the server already searched for, with buses (shown on the Buses tab).
  Future<({bool checking, String environment, List<BusRoute> routes})> available() async {
    final r = await _api.getJson('/book/bus/available', timeout: const Duration(seconds: 60));
    return (checking: _b(r['checking']), environment: _s(r['environment']), routes: _list(r['routes']).map(BusRoute.fromJson).toList());
  }

  Future<BusSearchResult> search({required String fromId, required String toId, required String date}) async {
    final r = await _api.postJson('/book/bus/search', {'from': fromId, 'to': toId, 'date': date}, timeout: const Duration(seconds: 75));
    return BusSearchResult(searchId: _s(r['searchId']), environment: _s(r['environment']), buses: _list(r['buses']).map(BusTrip.fromJson).toList());
  }

  Future<BusSeatMap> seatMap({required String searchId, required String busId}) async {
    final r = await _api.postJson('/book/bus/seat-map', {'searchId': searchId, 'busId': busId}, timeout: const Duration(seconds: 60));
    return BusSeatMap.fromJson(r);
  }

  /// Holds the seats with the operator and creates the order (login needed).
  Future<BusOrder> hold({
    required String searchId,
    required String busId,
    String? boardingId,
    String? droppingId,
    required List<BusPassengerInput> passengers,
    required String mobile,
    required double expectedFare,
  }) async {
    final r = await _api.postJson(
      '/book/bus/checkout',
      {
        'searchId': searchId,
        'busId': busId,
        if (boardingId != null && boardingId.isNotEmpty) 'boardingId': boardingId,
        if (droppingId != null && droppingId.isNotEmpty) 'droppingId': droppingId,
        'passengers': passengers.map((p) => p.toJson()).toList(),
        'mobile': digitsPhone(mobile),
        'expectedFare': expectedFare,
      },
      auth: true,
      timeout: const Duration(seconds: 90),
    );
    return BusOrder.fromJson(r);
  }

  /// Test environments only: completes the booking without payment.
  Future<BusOrder> confirmTest(String requestId) async {
    final r = await _api.postJson('/book/bus/orders/${Uri.encodeComponent(requestId)}/confirm-test', {}, auth: true, timeout: const Duration(seconds: 120));
    return BusOrder.fromJson(r);
  }

  Future<BusOrder> order(String requestId) async {
    final r = await _api.getJson('/book/bus/orders/${Uri.encodeComponent(requestId)}', auth: true);
    return BusOrder.fromJson(r);
  }

  Future<List<BusOrder>> orders() async {
    final r = await _api.getJson('/book/bus/orders', auth: true);
    return _list(r['orders']).map(BusOrder.fromJson).toList();
  }

  Future<String> openTicket(BusOrder o) async {
    final res = await _api.getBytes('/book/bus/orders/${Uri.encodeComponent(o.requestId)}/ticket', auth: true);
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/bus-ticket-${o.requestId}.pdf';
    await File(path).writeAsBytes(res.bodyBytes, flush: true);
    await OpenFilex.open(path);
    return path;
  }
}

/// Same fee rule as the server (4% fee, 18% GST on the fee). Only for showing the total before the hold.
({double fare, double fee, double total}) priceBusSeats(Iterable<double> prices) {
  final fare = prices.fold<int>(0, (sum, p) => sum + (p * 100).round());
  final fee = (fare * 0.04).round();
  final gst = (fee * 0.18).round();
  return (fare: fare / 100, fee: (fee + gst) / 100, total: (fare + fee + gst) / 100);
}

/// "10:27 PM" to minutes after midnight.
int clockMinutes(String value) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?\s*(am|pm)?$', caseSensitive: false).firstMatch(value.trim());
  if (m == null) return 0;
  final h = int.parse(m.group(1)!);
  final ap = m.group(3)?.toLowerCase();
  final hour = ap == null ? h : (h % 12) + (ap == 'pm' ? 12 : 0);
  return hour * 60 + int.parse(m.group(2)!);
}

String longTime(int minutes) => minutes > 0 ? '${minutes ~/ 60}h ${(minutes % 60).toString().padLeft(2, '0')}m' : '';

String niceIso(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
}
