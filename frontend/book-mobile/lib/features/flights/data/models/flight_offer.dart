/// One bookable flight as returned by the search API.
class FlightOffer {
  const FlightOffer({
    required this.id,
    required this.airline,
    required this.code,
    required this.fromCode,
    required this.toCode,
    required this.depart,
    required this.arrive,
    required this.duration,
    required this.stops,
    required this.price,
    this.airlineCode = '',
    this.flightKey = '',
    this.fareId = '',
    this.baseFare = 0,
    this.taxes = 0,
    this.cabinBaggage = '7 kg',
    this.checkInBaggage = '15 kg',
    this.refundable = true,
  });

  final String id;
  final String airline;
  final String code;
  final String airlineCode;
  final String fromCode;
  final String toCode;
  final String depart;
  final String arrive;
  final String duration;
  final int stops;
  final int price;
  final String flightKey;
  final String fareId;
  final int baseFare;
  final int taxes;
  final String cabinBaggage;
  final String checkInBaggage;
  final bool refundable;

  String get logoCode {
    if (airlineCode.trim().isNotEmpty) return airlineCode.trim().toUpperCase();
    final part = code.trim().split(RegExp(r'\s+')).first;
    return part.toUpperCase();
  }

  factory FlightOffer.fromApi(Map<String, dynamic> json) {
    final airlineCode = '${json['airlineCode'] ?? ''}';
    final flightNumber = '${json['flightNumber'] ?? ''}';
    return FlightOffer(
      id: '${json['id'] ?? ''}',
      airline: '${json['airlineName'] ?? airlineCode}',
      airlineCode: airlineCode,
      code: [airlineCode, flightNumber].where((part) => part.isNotEmpty).join(' '),
      fromCode: '${json['fromCode'] ?? ''}',
      toCode: '${json['toCode'] ?? ''}',
      depart: '${json['depart'] ?? ''}',
      arrive: '${json['arrive'] ?? ''}',
      duration: '${json['duration'] ?? ''}',
      stops: (json['stops'] as num?)?.toInt() ?? 0,
      price: (json['price'] as num?)?.round() ?? 0,
      flightKey: '${json['flightKey'] ?? ''}',
      fareId: '${json['fareId'] ?? ''}',
      baseFare: (json['baseFare'] as num?)?.round() ?? 0,
      taxes: (json['taxes'] as num?)?.round() ?? 0,
      cabinBaggage: '${json['cabinBaggage'] ?? '7KG'}',
      checkInBaggage: '${json['checkInBaggage'] ?? '15KG'}',
      refundable: json['refundable'] == true,
    );
  }
}
