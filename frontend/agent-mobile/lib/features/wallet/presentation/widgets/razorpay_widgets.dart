import 'package:flutter/material.dart';
import 'package:beroget_agent/core/widgets/ui.dart';

const razorpayBlue = Color(0xFF0B5CFF);

const razorpayBlueDeep = Color(0xFF072A87);

const razorpayBlueLight = Color(0xFF2B6BFF);

enum RazorpayPhase { ready, paying, verifying, paid, failed }

class RazorpayMethod extends StatelessWidget {
  const RazorpayMethod({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF7FF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE9DEFA)),
        ),
        child: Column(
          children: [
            Icon(icon, color: razorpayBlue, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5, color: dashNavy),
            ),
          ],
        ),
      ),
    );
  }
}

class RazorpayLiveDot extends StatefulWidget {
  const RazorpayLiveDot({super.key});

  @override
  State<RazorpayLiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<RazorpayLiveDot> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.35, end: 1.0).animate(c),
      child: Container(
        width: 9,
        height: 9,
        decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle),
      ),
    );
  }
}
