import 'package:flutter/material.dart';
import 'package:beroget_agent/core/widgets/ui.dart';

class DeskDeskBar extends StatelessWidget {
  const DeskDeskBar({super.key, required this.index, required this.onPick});

  final int index;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.home_outlined, Icons.home, 'Home'),
      (Icons.people_outline, Icons.people, 'Customers'),
      (Icons.speed_outlined, Icons.speed, 'CIBIL'),
      (Icons.person_outline, Icons.person, 'Profile'),
    ];
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Container(
          height: 56,
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0xFFEEF1F6))),
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onPick(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(index == i ? items[i].$2 : items[i].$1, size: 22, color: index == i ? dashBlue : const Color(0xFF8B95A7)),
                        const SizedBox(height: 2),
                        Text(
                          items[i].$3,
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: index == i ? dashBlue : const Color(0xFF8B95A7)),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
