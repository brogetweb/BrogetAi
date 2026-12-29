import 'package:flutter/material.dart';

class DeskNav extends InheritedWidget {
  const DeskNav({required this.openMenu, required this.go, required this.index, required super.child, super.key});

  final VoidCallback openMenu;
  final ValueChanged<int> go;
  final int index;

  static DeskNav of(BuildContext context) {
    final nav = context.dependOnInheritedWidgetOfExactType<DeskNav>();
    assert(nav != null, 'DeskNav is missing');
    return nav!;
  }

  @override
  bool updateShouldNotify(DeskNav oldWidget) => index != oldWidget.index;
}
