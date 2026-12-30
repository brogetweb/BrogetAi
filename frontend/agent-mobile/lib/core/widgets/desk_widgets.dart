import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/theme/colors.dart';

class BrandLockup extends StatelessWidget {
  const BrandLockup({this.light = false, super.key});

  final bool light;

  @override
  Widget build(BuildContext context) {
    final title = light ? Colors.white : ink;
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF4F46E5), Color(0xFF8B5CF6), Color(0xFFD946EF)],
            ),
          ),
          child: Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: Colors.white),
              boxShadow: deskShadow,
            ),
            child: const Text(
              'B',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Broget',
                style: TextStyle(color: title, fontWeight: FontWeight.w800, fontSize: 20, letterSpacing: -0.6),
              ),
              TextSpan(
                text: 'AI',
                style: TextStyle(color: light ? const Color(0xFFC7D2FE) : indigo, fontWeight: FontWeight.w800, fontSize: 20, letterSpacing: -0.6),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class SoftCard extends StatelessWidget {
  const SoftCard({required this.child, this.padding = const EdgeInsets.all(16), this.onTap, super.key});

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(borderRadius: radius, boxShadow: deskShadow),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: line),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({required this.label, required this.color, super.key});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

Color kycColor(KycStatus status) => switch (status) {
  KycStatus.pending => const Color(0xFFB45309),
  KycStatus.review => indigo,
  KycStatus.verified => const Color(0xFF047857),
};

Color loanColor(LoanStatus status) => switch (status) {
  LoanStatus.draft => muted,
  LoanStatus.submitted => indigo,
  LoanStatus.review => const Color(0xFF6D28D9),
  LoanStatus.needsDocs => const Color(0xFFB45309),
};

InputDecoration deskField(String label, String hint) {
  const border = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(16)),
    borderSide: BorderSide(color: line),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: const Color(0xFFF4F6F8),
    labelStyle: const TextStyle(color: muted, fontWeight: FontWeight.w600),
    hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
    border: border,
    enabledBorder: border,
    focusedBorder: const OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)),
      borderSide: BorderSide(color: indigo, width: 1.4),
    ),
  );
}

class DeskButton extends StatelessWidget {
  const DeskButton({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: ink,
          disabledBackgroundColor: const Color(0xFFD6D3D1),
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        child: Text(label),
      ),
    );
  }
}

/// Gradient behind every AppBar (pass as `flexibleSpace`), with two faint rings for depth.
class DeskAppBarBackground extends StatelessWidget {
  const DeskAppBarBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: deskHeaderGradient),
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(right: -36, top: -80, child: _ring(140)),
            Positioned(right: 70, top: -50, child: _ring(70)),
          ],
        ),
      ),
    );
  }

  Widget _ring(double size) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.06)),
  );
}
