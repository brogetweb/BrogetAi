import 'package:broget_book/core/utils/json_read.dart';
import 'package:broget_book/features/bus/domain/bus_rules.dart';

/// Bus data as the backend sends it (/book/bus/...).
class BusCity {
  const BusCity(this.id, this.name);
  final String id;
  final String name;
  factory BusCity.fromJson(Map<String, dynamic> j) => BusCity(jsonString(j['id']), jsonString(j['name']));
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
  factory BusStop.fromJson(Map<String, dynamic> j) => BusStop(
    id: jsonString(j['id']),
    name: jsonString(j['name']),
    address: jsonString(j['address']),
    landmark: jsonString(j['landmark']),
    time: jsonString(j['time']),
  );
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
    id: jsonString(j['id']),
    operatorName: jsonString(j['operator']),
    type: jsonString(j['type']),
    ac: jsonBool(j['ac']),
    sleeper: jsonBool(j['sleeper']),
    seater: jsonBool(j['seater']),
    depart: jsonString(j['depart']),
    arrive: jsonString(j['arrive']),
    durationMinutes: jsonInt(j['durationMinutes']),
    seatsLeft: jsonInt(j['seatsLeft']),
    fromPrice: jsonDouble(j['fromPrice']),
    boarding: jsonList(j['boarding']).map(BusStop.fromJson).toList(),
    dropping: jsonList(j['dropping']).map(BusStop.fromJson).toList(),
    policy: jsonString(j['policy']),
    mTicket: jsonBool(j['mTicket']),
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
    searchId: jsonString(j['searchId']),
    from: BusCity.fromJson(jsonMap(j['from'])),
    to: BusCity.fromJson(jsonMap(j['to'])),
    date: jsonString(j['date']),
    buses: jsonList(j['buses']).map(BusTrip.fromJson).toList(),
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
  const BusSeat({
    required this.number,
    required this.row,
    required this.column,
    required this.deck,
    required this.length,
    required this.width,
    required this.available,
    required this.ladies,
    required this.price,
  });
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
    number: jsonString(j['number']),
    row: jsonInt(j['row']),
    column: jsonInt(j['column']),
    deck: jsonString(j['deck']) == 'upper' ? 'upper' : 'lower',
    length: jsonInt(j['length']).clamp(1, 3),
    width: jsonInt(j['width']).clamp(1, 3),
    available: jsonBool(j['available']),
    ladies: jsonBool(j['ladies']),
    price: jsonDouble(j['price']),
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
    final need = jsonMap(r['need']);
    return BusSeatMap(
      environment: jsonString(r['environment']),
      bus: BusTrip.fromJson(jsonMap(r['bus'])),
      seats: jsonList(r['seats']).map(BusSeat.fromJson).toList(),
      needDob: jsonBool(need['dob']),
      needId: jsonBool(need['idProof']),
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
    final trip = jsonMap(j['trip']);
    return BusOrder(
      requestId: jsonString(j['requestId']),
      status: jsonString(j['status']),
      testBooking: jsonBool(j['testBooking']),
      total: jsonDouble(j['total']),
      netFare: jsonDouble(j['netFare']),
      fee: jsonDouble(j['markup']) + jsonDouble(j['gst']),
      pnr: jsonString(j['pnr']),
      fromCity: jsonString(trip['fromCity']),
      toCity: jsonString(trip['toCity']),
      date: jsonString(trip['date']),
      operatorName: jsonString(trip['operator']),
      type: jsonString(trip['type']),
      depart: jsonString(trip['depart']),
      arrive: jsonString(trip['arrive']),
      boarding: jsonString(jsonMap(trip['boarding'])['name']),
      dropping: jsonString(jsonMap(trip['dropping'])['name']),
      seats: jsonList(j['passengers']).map((p) => jsonString(p['seat'])).toList(),
      travellerName: jsonString(j['travellerName']),
      hasRazorpay: j['razorpay'] is Map,
      holdUntil: DateTime.tryParse(jsonString(j['holdUntil'])),
    );
  }
}
