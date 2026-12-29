import 'package:broget_book/features/hotels/data/models/hotel_models.dart';

/// Stay total. GST on rooms: 5% up to ₹7,500 a night, 18% above that.
({int nights, int base, int rate, double gst, double total}) stayTotal(HotelRoom room, StaySearch s) {
  final nights = s.nights;
  final base = room.price * nights * s.rooms;
  final rate = room.price > 7500 ? 18 : 5;
  final gst = (base * rate).round() / 100;
  return (nights: nights, base: base, rate: rate, gst: gst, total: base + gst);
}
