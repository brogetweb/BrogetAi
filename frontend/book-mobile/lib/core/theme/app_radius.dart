import 'package:flutter/widgets.dart';

/// Corner radii: chip 8, input and button 12, card 16, sheet 24 (top corners).
abstract final class AppRadius {
  static const double chip = 8;
  static const double input = 12;
  static const double button = 12;
  static const double card = 16;
  static const double sheet = 24;

  static const chipAll = BorderRadius.all(Radius.circular(chip));
  static const inputAll = BorderRadius.all(Radius.circular(input));
  static const buttonAll = BorderRadius.all(Radius.circular(button));
  static const cardAll = BorderRadius.all(Radius.circular(card));
  static const sheetTop = BorderRadius.vertical(top: Radius.circular(sheet));
  static const pill = BorderRadius.all(Radius.circular(999));
}
