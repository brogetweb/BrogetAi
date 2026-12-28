/// Hotel data for the app, the same SAMPLE set the website shows.
///
/// The hotel supplier (BOS hotel API) is working on its test server but is not connected to our
/// backend yet, so names and prices here are made up and nothing can be paid for. Every hotel
/// screen says "Preview". To go live, replace [searchHotels] with an API call returning [Hotel]
/// and set [hotelsAreSamples] to false.
const hotelsAreSamples = true;

class HotelRoom {
  const HotelRoom({required this.id, required this.name, required this.photo, required this.bed, required this.size, required this.sleeps, required this.breakfast, required this.freeCancellation, required this.price});
  final String id;
  final String name;
  final String photo;
  final String bed;
  final String size;
  final int sleeps;
  final bool breakfast;
  final bool freeCancellation;
  final int price;
}

class Hotel {
  const Hotel({required this.id, required this.name, required this.city, required this.area, required this.stars, required this.rating, required this.photos, required this.about, required this.amenities, required this.rooms, required this.price});
  final String id;
  final String name;
  final String city;
  final String area;
  final int stars;
  final double rating;
  final List<String> photos;
  final String about;
  final List<String> amenities;
  final List<HotelRoom> rooms;

  /// Cheapest room, per night, before tax.
  final int price;
}

class StaySearch {
  const StaySearch({required this.city, required this.checkIn, required this.checkOut, required this.rooms, required this.adults});
  final String city;
  final DateTime checkIn;
  final DateTime checkOut;
  final int rooms;
  final int adults;
  int get nights => checkOut.difference(checkIn).inDays.clamp(1, 30);
  String get guests => '$rooms room${rooms > 1 ? 's' : ''}, $adults adult${adults > 1 ? 's' : ''}';
}

enum _Kind { coast, hill, city }

class _Place {
  const _Place(this.city, this.kind, this.base, this.areas, this.cover);
  final String city;
  final _Kind kind;
  final int base;
  final List<String> areas;
  final String cover;
}

const _places = [
  _Place('Goa', _Kind.coast, 3200, ['Calangute', 'Candolim', 'Anjuna', 'Palolem', 'Panaji', 'Morjim'], 'cliff-pool'),
  _Place('Mumbai', _Kind.city, 4200, ['Bandra', 'Andheri East', 'Colaba', 'Powai', 'Juhu', 'Lower Parel'], 'night-pool'),
  _Place('Delhi', _Kind.city, 3000, ['Connaught Place', 'Aerocity', 'Karol Bagh', 'Saket', 'Hauz Khas', 'Paharganj'], 'white-house'),
  _Place('Bengaluru', _Kind.city, 2900, ['Indiranagar', 'Koramangala', 'MG Road', 'Whitefield', 'Hebbal', 'Jayanagar'], 'courtyard'),
  _Place('Jaipur', _Kind.city, 2600, ['Bani Park', 'C Scheme', 'Amer Road', 'Malviya Nagar', 'Civil Lines', 'Vaishali Nagar'], 'courtyard'),
  _Place('Udaipur', _Kind.hill, 3100, ['Lake Pichola', 'Fateh Sagar', 'Hanuman Ghat', 'Sajjangarh Road', 'Old City', 'Ambamata'], 'lake-view'),
  _Place('Manali', _Kind.hill, 2400, ['Old Manali', 'Vashisht', 'Mall Road', 'Solang Road', 'Aleo', 'Naggar Road'], 'hill-view'),
  _Place('Srinagar', _Kind.hill, 3000, ['Dal Lake', 'Nishat', 'Rajbagh', 'Boulevard Road', 'Nigeen Lake', 'Lal Chowk'], 'lake-view'),
  _Place('Kochi', _Kind.coast, 2700, ['Fort Kochi', 'Marine Drive', 'Mattancherry', 'Vypin', 'Edappally', 'Kumbalangi'], 'tree-deck'),
  _Place('Hyderabad', _Kind.city, 2700, ['Banjara Hills', 'HITEC City', 'Gachibowli', 'Jubilee Hills', 'Begumpet', 'Secunderabad'], 'terrace-pool'),
  _Place('Chennai', _Kind.coast, 2600, ['T Nagar', 'Besant Nagar', 'ECR', 'Mylapore', 'Guindy', 'Egmore'], 'deck-pool'),
  _Place('Pune', _Kind.city, 2500, ['Koregaon Park', 'Viman Nagar', 'Shivajinagar', 'Baner', 'Hinjewadi', 'Camp'], 'room-light'),
];

const _covers = {
  _Kind.coast: ['cliff-pool', 'tree-deck', 'garden-pool', 'room-wood', 'deck-pool', 'room-loft'],
  _Kind.hill: ['lake-view', 'hill-view', 'room-loft', 'room-wood', 'terrace-pool', 'room-suite'],
  _Kind.city: ['courtyard', 'night-pool', 'white-house', 'room-light', 'terrace-pool', 'room-suite'],
};

const _names = {
  _Kind.coast: ['Salt & Palm Resort', 'Driftwood House', 'Palm Court Villas', 'Blue Shutter Stay', 'Teak Deck Retreat', 'Casa Marina Inn'],
  _Kind.hill: ['Pinewater Lodge', 'Cloudline Retreat', 'Cedar Loft', 'Stone Hearth House', 'Lakeside Terrace', 'Amber Hall'],
  _Kind.city: ['Courtyard Nine', 'Indigo Night Hotel', 'The White Portico', 'Glasshouse Suites', 'Lantern Street Hotel', 'Amber Hall'],
};

const _tiers = [
  (stars: 5, factor: 3.1, rating: 4.7, amenities: ['Pool', 'Spa', 'Free Wi-Fi', 'Restaurant', 'Gym', 'Airport pickup']),
  (stars: 4, factor: 1.9, rating: 4.4, amenities: ['Pool', 'Free Wi-Fi', 'Restaurant', 'Gym', 'Parking']),
  (stars: 4, factor: 1.7, rating: 4.3, amenities: ['Pool', 'Free Wi-Fi', 'Restaurant', 'Parking']),
  (stars: 3, factor: 1.15, rating: 4.0, amenities: ['Free Wi-Fi', 'Restaurant', 'Parking', 'Air conditioning']),
  (stars: 5, factor: 2.6, rating: 4.6, amenities: ['Pool', 'Spa', 'Free Wi-Fi', 'Restaurant', 'Parking']),
  (stars: 3, factor: 1.0, rating: 3.9, amenities: ['Free Wi-Fi', 'Air conditioning', 'Room service']),
];

String hotelPhoto(String name) => 'assets/images/hotels/$name.jpg';
int _round(num n) => (n / 50).round() * 50 - 1;

final List<Hotel> _hotels = [
  for (final p in _places)
    for (var i = 0; i < p.areas.length; i++) _build(p, i),
];

Hotel _build(_Place p, int i) {
  final tier = _tiers[i];
  final from = _round(p.base * tier.factor);
  final rooms = [
    HotelRoom(id: 'standard', name: 'Standard room', photo: hotelPhoto('room-light'), bed: '1 queen bed', size: '220 sq ft', sleeps: 2, breakfast: false, freeCancellation: i.isEven, price: from),
    HotelRoom(id: 'deluxe', name: 'Deluxe room', photo: hotelPhoto(p.kind == _Kind.hill ? 'room-wood' : 'room-king'), bed: '1 king bed', size: '300 sq ft', sleeps: 3, breakfast: true, freeCancellation: true, price: _round(from * 1.28)),
    HotelRoom(id: 'suite', name: 'Suite', photo: hotelPhoto(p.kind == _Kind.city ? 'room-suite' : 'room-loft'), bed: '1 king bed and sofa bed', size: '480 sq ft', sleeps: 4, breakfast: true, freeCancellation: true, price: _round(from * 1.85)),
  ];
  final photos = <String>{_covers[p.kind]![i], 'room-king', tier.amenities.contains('Pool') ? 'sea-deck' : 'room-light', 'room-light', 'room-suite', 'room-wood', 'room-loft'}.take(5).map(hotelPhoto).toList();
  return Hotel(
    id: '${p.city}-${i + 1}'.toLowerCase(),
    name: _names[p.kind]![i],
    city: p.city,
    area: p.areas[i],
    stars: tier.stars,
    rating: tier.rating,
    photos: photos,
    about: 'A ${tier.stars} star stay in ${p.areas[i]}, ${p.city}, with ${tier.amenities.take(3).join(', ')} and a front desk that is open all day.',
    amenities: tier.amenities,
    rooms: rooms,
    price: from,
  );
}

List<String> get hotelCityNames => [for (final p in _places) p.city];

/// Cover photo and lowest price for each city, for the destination grid.
List<({String city, String photo, int from})> get hotelDestinations => [
      for (final p in _places)
        (city: p.city, photo: hotelPhoto(p.cover), from: _hotels.where((h) => h.city == p.city).map((h) => h.price).reduce((a, b) => a < b ? a : b)),
    ];

Future<List<Hotel>> searchHotels(StaySearch s) async {
  // A short pause so the loading animation reads as a real search.
  await Future<void>.delayed(const Duration(milliseconds: 650));
  return _hotels.where((h) => h.city == s.city).toList();
}

/// Stay total. GST on rooms: 5% up to ₹7,500 a night, 18% above that.
({int nights, int base, int rate, double gst, double total}) stayTotal(HotelRoom room, StaySearch s) {
  final nights = s.nights;
  final base = room.price * nights * s.rooms;
  final rate = room.price > 7500 ? 18 : 5;
  final gst = (base * rate).round() / 100;
  return (nights: nights, base: base, rate: rate, gst: gst, total: base + gst);
}
