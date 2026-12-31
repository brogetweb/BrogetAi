import 'package:flutter/widgets.dart';

/// Spacing scale. Use only these values; the parent decides the gaps, reusable widgets have no
/// outer margin.
abstract final class AppSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Left and right padding of every screen.
  static const double screen = lg;

  /// Inner padding of a card.
  static const double card = lg;

  /// Gap between two cards in a list.
  static const double betweenCards = md;

  /// Gap between two sections of a screen.
  static const double section = xl;

  /// Gap from a section title to its content.
  static const double titleToContent = md;

  /// Gap from a field label to the field.
  static const double labelToInput = sm;

  /// Gap between two form fields.
  static const double betweenFields = lg;

  /// Gap from an icon to its text.
  static const double iconToText = sm;

  /// Minimum touch target.
  static const double touch = 48;

  /// Room under the last item so a bottom bar of [barHeight] never covers it.
  static double bottomClearance(BuildContext context, {double barHeight = 0}) => barHeight + xl + MediaQuery.paddingOf(context).bottom;
}
