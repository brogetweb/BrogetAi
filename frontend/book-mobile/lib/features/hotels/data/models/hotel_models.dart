// Hotel data shapes shared by every hotel screen.

class HotelRoom {
  const HotelRoom({
    required this.id,
    required this.name,
    required this.photo,
    required this.bed,
    required this.size,
    required this.sleeps,
    required this.breakfast,
    required this.freeCancellation,
    required this.price,
  });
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
  const Hotel({
    required this.id,
    required this.name,
    required this.city,
    required this.area,
    required this.stars,
    required this.rating,
    required this.photos,
    required this.about,
    required this.amenities,
    required this.rooms,
    required this.price,
  });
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

  // Value equality, so the same search reuses the same cached result.
  @override
  bool operator ==(Object other) =>
      other is StaySearch && other.city == city && other.checkIn == checkIn && other.checkOut == checkOut && other.rooms == rooms && other.adults == adults;

  @override
  int get hashCode => Object.hash(city, checkIn, checkOut, rooms, adults);
}
