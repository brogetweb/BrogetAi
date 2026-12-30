// Business rules and formatting for bus booking. Pure Dart, no Flutter and no network.

/// Most seats one person can book in one go.
const maxBusSeats = 6;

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
