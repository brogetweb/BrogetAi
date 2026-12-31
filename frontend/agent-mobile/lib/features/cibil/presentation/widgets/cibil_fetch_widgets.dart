import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/utils/pay_launch.dart' if (dart.library.html) 'package:beroget_agent/core/utils/pay_launch_web.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/core/theme/app_colors.dart';
import 'package:beroget_agent/core/theme/app_motion.dart';
import 'package:beroget_agent/core/theme/app_radius.dart';
import 'package:beroget_agent/core/theme/app_spacing.dart';
import 'package:beroget_agent/core/theme/app_typography.dart';
import 'package:beroget_agent/core/widgets/app_ui.dart';
import 'package:beroget_agent/core/widgets/score_gauge.dart';
import 'package:beroget_agent/features/cibil/presentation/pages/cibil_fetch_page.dart';

const cibilfetchConsent = 'I agree to share my data for verification purposes';

class CibilFetchFetching extends StatelessWidget {
  const CibilFetchFetching({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 36, 20, 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x142F6BFF), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: Column(
        children: [
          const SizedBox(width: 42, height: 42, child: CircularProgressIndicator(strokeWidth: 3, color: dashBlue)),
          const SizedBox(height: 18),
          const Text(
            'Requesting the credit report',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: dashNavy),
          ),
          const SizedBox(height: 6),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF5C677A), fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Name, mobile, gender, and PAN are sent to TransUnion CIBIL with the customer’s consent.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF8B95A7), fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class CibilFetchConsentForm extends StatelessWidget {
  const CibilFetchConsentForm({
    super.key,
    required this.customer,
    required this.missing,
    required this.agreed,
    required this.gender,
    required this.onAgree,
    required this.onGender,
    required this.onSubmit,
  });

  final Customer customer;
  final String missing;
  final bool agreed;
  final String gender;
  final ValueChanged<bool?> onAgree;
  final ValueChanged<String> onGender;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final ready = missing.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Get the report',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: dashNavy, letterSpacing: -0.4),
        ),
        const SizedBox(height: 6),
        const Text(
          'Confirm the customer, pick gender, accept consent, then fetch CIBIL Broget.',
          style: TextStyle(color: Color(0xFF64748B), height: 1.4, fontSize: 13),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: deskShadow,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFE6EAF0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: Color(0xFFEAF1FF), shape: BoxShape.circle),
                    child: Text(
                      customer.name.isEmpty ? 'C' : customer.name.trim()[0].toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w800, color: dashBlue, fontSize: 18),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customer.name,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: dashNavy),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          customer.phone.isEmpty ? 'Mobile missing' : '+91 ${phoneLabel(customer.phone)}',
                          style: const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: ready ? const Color(0xFFE8F8EE) : const Color(0xFFFFF1F2), borderRadius: BorderRadius.circular(999)),
                    child: Text(
                      ready ? 'Ready' : 'Incomplete',
                      style: TextStyle(color: ready ? const Color(0xFF16A34A) : const Color(0xFFDC2626), fontWeight: FontWeight.w800, fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  CibilFetchDetailChip(label: 'DOB', value: customer.dob == null ? 'Missing' : cibilfetchIso(customer.dob!)),
                  CibilFetchDetailChip(label: 'Email', value: customer.email.isEmpty ? 'Missing' : customer.email),
                  CibilFetchDetailChip(label: 'PAN', value: customer.pan.isEmpty ? 'Missing' : maskPan(customer.pan)),
                ],
              ),
              if (missing.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFFFF1F2), borderRadius: BorderRadius.circular(14)),
                  child: Text(
                    missing,
                    style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w700, fontSize: 12, height: 1.35),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: ready ? () => onAgree(!(agreed)) : null,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: agreed ? const Color(0xFFBFDBFE) : const Color(0xFFE6EAF0)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(agreed ? Icons.check_circle : Icons.radio_button_unchecked, color: agreed ? dashBlue : const Color(0xFFB0B8C6)),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Customer consent',
                          style: TextStyle(fontWeight: FontWeight.w800, color: dashNavy),
                        ),
                        SizedBox(height: 4),
                        Text(cibilfetchConsent, style: TextStyle(color: Color(0xFF64748B), fontSize: 13, height: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: deskShadow,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFE6EAF0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Gender (as per PAN)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: dashNavy),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final option in const ['Male', 'Female']) ...[
                    if (option == 'Female') const SizedBox(width: 10),
                    Expanded(
                      child: Material(
                        color: gender == option ? const Color(0xFFEAF1FF) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: ready ? () => onGender(option) : null,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: gender == option ? dashBlue : const Color(0xFFE6EBF5), width: gender == option ? 1.4 : 1),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  gender == option ? Icons.check_circle : Icons.circle_outlined,
                                  size: 18,
                                  color: gender == option ? dashBlue : const Color(0xFFB0B8C6),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  option,
                                  style: TextStyle(fontWeight: FontWeight.w800, color: gender == option ? dashBlue : dashNavy),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFFFFF6E5), borderRadius: BorderRadius.circular(16)),
          child: const Text(
            'Each CIBIL Broget check takes ₹61.36 from your wallet.',
            style: TextStyle(color: Color(0xFF92400E), fontWeight: FontWeight.w700, height: 1.4, fontSize: 13),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: onSubmit,
          style: FilledButton.styleFrom(
            backgroundColor: dashBlue,
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xFFBFDBFE),
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          child: const Text('Get CIBIL Broget report'),
        ),
      ],
    );
  }
}

class CibilFetchDetailChip extends StatelessWidget {
  const CibilFetchDetailChip({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 96),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEF1F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFF8B95A7), fontWeight: FontWeight.w700, fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(color: dashNavy, fontWeight: FontWeight.w800, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class CibilFetchResult extends ConsumerStatefulWidget {
  const CibilFetchResult({super.key, required this.customer, required this.score, required this.message, required this.reportId, this.reportUrl = ''});

  final Customer customer;
  final int? score;
  final String message;
  final String reportId;
  final String reportUrl;

  @override
  ConsumerState<CibilFetchResult> createState() => _ResultState();
}

class _ResultState extends ConsumerState<CibilFetchResult> {
  Future<void> _openReport() async {
    final uri = Uri.tryParse(widget.reportUrl);
    if (uri == null || !await launchPayment(uri)) {
      if (mounted) ref.read(agentStoreProvider).showToast(false, 'Full report', 'Could not open the report link.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final score = widget.score;
    final customer = widget.customer;
    final message = widget.message;
    final inRange = score != null && score >= scoreMin && score <= scoreMax;
    final band = inRange ? scoreBand(score) : null;
    final place = [customer.city, customer.state].where((s) => s.trim().isNotEmpty).join(', ');
    final updated = customer.noted == null ? 'Just now' : prettyDate(customer.noted!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppEntrance(
          child: _ScoreHero(name: customer.name, place: place, score: score, band: band, message: inRange ? '' : message, updated: updated),
        ),
        const SizedBox(height: AppSpace.betweenCards),
        AppEntrance(
          index: 1,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Score summary', style: AppText.heading),
                const SizedBox(height: AppSpace.titleToContent),
                if (band != null) _InfoRow(icon: Icons.straighten_rounded, label: 'Range', value: band.range),
                if (message.isNotEmpty) _InfoRow(icon: Icons.description_outlined, label: 'Report', value: message),
                _InfoRow(icon: Icons.schedule_rounded, label: 'Fetched', value: updated, last: true),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.betweenCards),
        AppEntrance(
          index: 2,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Customer', style: AppText.heading),
                const SizedBox(height: AppSpace.titleToContent),
                _InfoRow(icon: Icons.phone_iphone_rounded, label: 'Mobile', value: '+91 ${maskPhone(customer.phone)}'),
                if (customer.pan.isNotEmpty) _InfoRow(icon: Icons.badge_outlined, label: 'PAN', value: maskPan(customer.pan)),
                if (customer.aadhaar.isNotEmpty) _InfoRow(icon: Icons.fingerprint_rounded, label: 'Aadhaar', value: maskAadhaar(customer.aadhaar)),
                if (customer.email.isNotEmpty) _InfoRow(icon: Icons.alternate_email_rounded, label: 'Email', value: customer.email, last: true),
              ],
            ),
          ),
        ),
        if (widget.reportUrl.isNotEmpty) ...[
          const SizedBox(height: AppSpace.section),
          AppButton(label: 'View full CIBIL report', onPressed: _openReport, kind: AppButtonKind.secondary, icon: Icons.open_in_new_rounded),
        ],
        if (widget.reportId.isNotEmpty) ...[const SizedBox(height: AppSpace.lg), CreditReportActions(reportId: widget.reportId)],
        const SizedBox(height: AppSpace.lg),
        AppButton(label: 'Done', onPressed: () => Navigator.of(context).pop()),
      ],
    );
  }
}

/// Top card: customer, the animated gauge, band chip and last updated date, on a soft brand glow.
class _ScoreHero extends StatelessWidget {
  const _ScoreHero({required this.name, required this.place, required this.score, required this.band, required this.message, required this.updated});

  final String name;
  final String place;
  final int? score;
  final ScoreBand? band;
  final String message;
  final String updated;

  @override
  Widget build(BuildContext context) {
    final tone = band?.color ?? AppColors.primary;
    return Container(
      decoration: BoxDecoration(
        borderRadius: AppRadius.cardAll,
        boxShadow: AppColors.shadow,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.alphaBlend(tone.withValues(alpha: 0.10), AppColors.surface), AppColors.surface],
          stops: const [0, 0.6],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(AppSpace.card, AppSpace.lg, AppSpace.card, AppSpace.xl),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.primaryWash, shape: BoxShape.circle),
                child: Text(name.trim().isEmpty ? 'C' : name.trim()[0].toUpperCase(), style: AppText.heading.copyWith(color: AppColors.primary)),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.heading),
                    if (place.isNotEmpty) Text(place, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption),
                  ],
                ),
              ),
              StatusBadge(label: score == null ? 'No score' : 'Report ready', tone: score == null ? StatusTone.warning : StatusTone.success),
            ],
          ),
          const SizedBox(height: AppSpace.xl),
          LayoutBuilder(
            builder: (context, c) => ScoreGauge(score: score, width: (c.maxWidth * 0.8).clamp(200.0, 300.0)),
          ),
          const SizedBox(height: AppSpace.lg),
          if (band != null) ScoreBandChip(band: band!),
          if (message.isNotEmpty) Text(message, textAlign: TextAlign.center, style: AppText.secondary),
          const SizedBox(height: AppSpace.md),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.update_rounded, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: AppSpace.xs),
              Text('Last updated $updated', style: AppText.figures(AppText.caption)),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value, this.last = false});

  final IconData icon;
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : AppSpace.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: AppSpace.iconToText),
          SizedBox(width: 72, child: Text(label, style: AppText.secondary)),
          Expanded(child: Text(value, style: AppText.figures(AppText.label))),
        ],
      ),
    );
  }
}

String cibilfetchMissing(Customer customer) {
  final gaps = <String>[];
  if (customer.name.trim().split(RegExp(r'\s+')).length < 2) gaps.add('first and last name');
  if (!RegExp(r'^[6-9]\d{9}$').hasMatch(customer.phone.replaceAll(RegExp(r'\D'), ''))) gaps.add('10-digit mobile');
  if (customer.dob == null) gaps.add('date of birth');
  if (!customer.email.contains('@')) gaps.add('email');
  if (!RegExp(r'^[A-Z]{5}\d{4}[A-Z]$').hasMatch(customer.pan.trim().toUpperCase())) gaps.add('PAN');
  if (gaps.isEmpty) return '';
  return 'Add ${gaps.join(', ')} on the customer before requesting the report.';
}

String cibilfetchIso(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}
