import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/widgets/ui.dart';

class AddCustomerField extends StatelessWidget {
  const AddCustomerField({
    super.key,
    required this.label,
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboard,
    this.caps,
    this.formatters,
    this.prefix,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboard;
  final TextCapitalization? caps;
  final List<TextInputFormatter>? formatters;
  final String? prefix;

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: Color(0xFFE2E8F0)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: dashNavy),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboard,
          textCapitalization: caps ?? TextCapitalization.none,
          inputFormatters: formatters,
          style: const TextStyle(fontWeight: FontWeight.w700, color: dashNavy, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFFB0B8C6), fontWeight: FontWeight.w600),
            prefixIcon: Icon(icon, size: 18, color: const Color(0xFF8B95A7)),
            prefixText: prefix == null ? null : '$prefix  ',
            prefixStyle: const TextStyle(color: dashNavy, fontWeight: FontWeight.w800),
            filled: true,
            fillColor: const Color(0xFFF7F9FC),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: border,
            enabledBorder: border,
            focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              borderSide: BorderSide(color: dashBlue, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}

class AddCustomerDateField extends StatelessWidget {
  const AddCustomerDateField({super.key, required this.value, required this.onTap});

  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final empty = value == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Date of birth',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: dashNavy),
        ),
        const SizedBox(height: 6),
        Material(
          color: const Color(0xFFF7F9FC),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 18, color: Color(0xFF8B95A7)),
                  const SizedBox(width: 10),
                  Text(
                    empty ? 'Select date' : prettyDate(value!),
                    style: TextStyle(color: empty ? const Color(0xFFB0B8C6) : dashNavy, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

String addcustomerIso(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}

class AddCustomerUpperCase extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
