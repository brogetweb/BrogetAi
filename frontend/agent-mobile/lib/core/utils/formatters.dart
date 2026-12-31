String inr(num value) {
  final negative = value < 0;
  final fixed = value.abs().toStringAsFixed(2);
  final whole = fixed.split('.').first;
  final frac = fixed.substring(fixed.indexOf('.'));
  if (whole.length <= 3) return '${negative ? '-' : ''}₹$whole$frac';
  final tail = whole.substring(whole.length - 3);
  var head = whole.substring(0, whole.length - 3);
  final groups = <String>[];
  while (head.length > 2) {
    groups.insert(0, head.substring(head.length - 2));
    head = head.substring(0, head.length - 2);
  }
  if (head.isNotEmpty) groups.insert(0, head);
  return '${negative ? '-' : ''}₹${groups.join(',')},$tail$frac';
}

String stamp(DateTime value) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '${value.day} ${months[value.month - 1]} · $hour:$minute';
}

String phoneLabel(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length != 10) return phone;
  return '${digits.substring(0, 5)} ${digits.substring(5)}';
}

String prettyDate(DateTime value) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${value.day} ${months[value.month - 1]} ${value.year}';
}

String groupedAadhaar(String value) {
  final digits = value.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return '';
  final buf = StringBuffer();
  for (var i = 0; i < digits.length && i < 12; i++) {
    if (i > 0 && i % 4 == 0) buf.write(' ');
    buf.write(digits[i]);
  }
  return buf.toString();
}

String maskPan(String pan) {
  final code = pan.trim().toUpperCase();
  if (code.length < 6) return code;
  return '${code.substring(0, 5)}••••${code.substring(code.length - 1)}';
}

/// Mobile shown on screen: first two and last three digits only (98XXX XX887).
String maskPhone(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length != 10) return phone;
  return '${digits.substring(0, 2)}XXX XX${digits.substring(7)}';
}

String maskAadhaar(String value) {
  final digits = value.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 4) return digits;
  return 'XXXX XXXX ${digits.substring(digits.length - 4)}';
}

/// Two letters for an avatar ("Rohit Sharma" gives "RS"). Safe for empty or odd names.
String initialsOf(String name, {String fallback = 'C'}) {
  final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) return fallback;
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}
