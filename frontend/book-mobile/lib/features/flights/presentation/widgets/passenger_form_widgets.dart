import 'package:broget_book/core/theme/app_theme.dart';
import 'package:broget_book/core/widgets/booking_ui.dart';
import 'package:broget_book/core/widgets/common_widgets.dart';
import 'package:broget_book/features/flights/data/models/passenger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class FlightPassengerCard extends StatelessWidget {
  const FlightPassengerCard({
    super.key,
    required this.index,
    required this.passenger,
    required this.international,
    required this.isLead,
    required this.onChanged,
    required this.onPickDob,
    required this.onPickPassportExpiry,
  });

  final int index;
  final Passenger passenger;
  final bool international;
  final bool isLead;
  final VoidCallback onChanged;
  final VoidCallback onPickDob;
  final VoidCallback onPickPassportExpiry;

  @override
  Widget build(BuildContext context) {
    final name = passenger.fullName;
    return BookSection(
      title: isLead ? 'Passenger 1 (lead)' : 'Passenger ${index + 1}',
      subtitle: name.isEmpty ? passenger.typeLabel : '${passenger.title} $name  ·  ${passenger.typeLabel}',
      icon: Icons.person_rounded,
      trailing: name.isEmpty ? null : InitialsAvatar(name, size: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldLabel('Traveller type'),
          SegmentTabs(
            value: passenger.type.name,
            onChanged: (value) {
              passenger.type = PassengerType.values.firstWhere((e) => e.name == value);
              passenger.dob = null;
              onChanged();
            },
            items: const [('adult', 'Adult 12+'), ('child', 'Child 2-11'), ('infant', 'Infant 0-2')],
          ),
          const SizedBox(height: Space.lg),
          const FieldLabel('Title'),
          Row(
            children: [
              for (final t in const ['Mr', 'Mrs', 'Ms', 'Mstr']) ...[
                if (t != 'Mr') const SizedBox(width: Space.sm),
                Expanded(
                  child: FlightTypeChip(
                    label: t,
                    selected: passenger.title == t,
                    onTap: () {
                      passenger.title = t;
                      if (t == 'Mrs' || t == 'Ms') passenger.gender = 'Female';
                      if (t == 'Mr' || t == 'Mstr') passenger.gender = 'Male';
                      onChanged();
                    },
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: Space.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: FlightInput(
                  label: 'First name',
                  initial: passenger.firstName,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
                  onChanged: (v) {
                    passenger.firstName = v.trim();
                    onChanged();
                  },
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: FlightInput(
                  label: 'Last name',
                  initial: passenger.lastName,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  onChanged: (v) {
                    passenger.lastName = v.trim();
                    onChanged();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          FlightTapField(
            label: 'Date of birth',
            value: passenger.dob == null ? '' : formatDob(passenger.dob),
            hint: 'Select date',
            icon: Icons.cake_outlined,
            onTap: onPickDob,
          ),
          const SizedBox(height: Space.lg),
          const FieldLabel('Gender'),
          SegmentTabs(
            value: passenger.gender,
            onChanged: (value) {
              passenger.gender = value;
              onChanged();
            },
            items: const [('Male', 'Male'), ('Female', 'Female'), ('Other', 'Other')],
          ),
          if (isLead) ...[
            const SectionDivider(vertical: Space.lg),
            _SubHeading(icon: Icons.mail_outline_rounded, text: 'Contact for ticket and alerts'),
            const SizedBox(height: Space.md),
            FlightInput(
              label: 'Email',
              initial: passenger.email,
              icon: Icons.alternate_email_rounded,
              keyboard: TextInputType.emailAddress,
              validator: (v) {
                final value = v?.trim() ?? '';
                if (!value.contains('@') || !value.contains('.')) return 'Enter a valid email';
                return null;
              },
              onChanged: (v) => passenger.email = v.trim(),
            ),
            const SizedBox(height: Space.md),
            FlightInput(
              label: 'Mobile',
              initial: passenger.phone,
              icon: Icons.call_outlined,
              keyboard: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
              validator: (v) {
                final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                if (digits.length < 10) return 'Enter a 10-digit mobile';
                return null;
              },
              onChanged: (v) => passenger.phone = v.trim(),
            ),
          ],
          if (international) ...[
            const SectionDivider(vertical: Space.lg),
            _SubHeading(icon: Icons.badge_outlined, text: 'Passport'),
            const SizedBox(height: Space.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 110,
                  child: FlightInput(
                    label: 'Nationality',
                    initial: passenger.nationality,
                    textCapitalization: TextCapitalization.characters,
                    validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
                    onChanged: (v) => passenger.nationality = v.trim().toUpperCase(),
                  ),
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: FlightInput(
                    label: 'Passport number',
                    initial: passenger.passportNumber,
                    textCapitalization: TextCapitalization.characters,
                    validator: (v) => (v == null || v.trim().length < 6) ? 'Min 6 characters' : null,
                    onChanged: (v) => passenger.passportNumber = v.trim().toUpperCase(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.md),
            FlightTapField(
              label: 'Passport expiry',
              value: passenger.passportExpiry == null ? '' : formatDob(passenger.passportExpiry),
              hint: 'Select date',
              icon: Icons.event_available_outlined,
              onTap: onPickPassportExpiry,
            ),
          ],
        ],
      ),
    );
  }
}

class _SubHeading extends StatelessWidget {
  const _SubHeading({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 16, color: bookBlueBright),
      const SizedBox(width: Space.sm),
      Text(
        text,
        style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12.5, color: bookNavy),
      ),
    ],
  );
}

class FlightTypeChip extends StatelessWidget {
  const FlightTypeChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? bookBlueBright : bookField,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? bookBlueBright : bookLine),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12, color: selected ? Colors.white : bookNavy),
        ),
      ),
    );
  }
}

class FlightTapField extends StatelessWidget {
  const FlightTapField({super.key, required this.label, required this.value, required this.icon, required this.onTap, this.hint = 'Select'});

  final String label;
  final String value;
  final String hint;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final empty = value.isEmpty;
    return Material(
      color: bookField,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: bookLine),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: bookMuted),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: flightLabelStyle),
                    Text(
                      empty ? hint : value,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14, color: empty ? const Color(0xFF94A3B8) : bookNavy),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.calendar_month_rounded, size: 18, color: bookBlueBright),
            ],
          ),
        ),
      ),
    );
  }
}

class FlightInput extends StatefulWidget {
  const FlightInput({
    super.key,
    required this.label,
    required this.initial,
    required this.onChanged,
    this.validator,
    this.keyboard,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.icon,
  });

  final IconData? icon;

  final String label;
  final String initial;
  final ValueChanged<String> onChanged;
  final String? Function(String?)? validator;
  final TextInputType? keyboard;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<FlightInput> createState() => FlightInputState();
}

class FlightInputState extends State<FlightInput> {
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: widget.keyboard,
      textCapitalization: widget.textCapitalization,
      inputFormatters: widget.inputFormatters,
      validator: widget.validator,
      onChanged: widget.onChanged,
      style: bookInputText,
      decoration: bookInputDecoration(label: widget.label, icon: widget.icon),
    );
  }
}

TextStyle get flightLabelStyle => GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: bookMuted);
