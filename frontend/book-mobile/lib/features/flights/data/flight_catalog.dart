/// Airports offered in the app's From and To pickers.
const cities = ['New Delhi (DEL)', 'Mumbai (BOM)', 'Bengaluru (BLR)', 'Hyderabad (HYD)', 'Chennai (MAA)', 'Goa (GOI)', 'Jaipur (JAI)', 'Dubai (DXB)'];

/// "Mumbai (BOM)" to "BOM".
String codeOf(String place) {
  final match = RegExp(r'\(([^)]+)\)').firstMatch(place);
  return match?.group(1) ?? place.substring(0, 3).toUpperCase();
}
