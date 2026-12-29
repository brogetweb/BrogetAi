import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:printing/printing.dart';
import 'package:beroget_agent/core/network/api.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/cibil/presentation/widgets/cibil_fetch_widgets.dart';

class CibilFetchPage extends ConsumerStatefulWidget {
  const CibilFetchPage({required this.id, super.key});

  final String id;

  @override
  ConsumerState<CibilFetchPage> createState() => _CibilFetchPageState();
}

class _CibilFetchPageState extends ConsumerState<CibilFetchPage> {
  var gender = '';
  var agreed = false;
  var loading = false;
  var missing = '';
  Customer? customer;
  int? score;
  String message = '';
  String reportId = '';
  String reportUrl = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final found = ref.read(agentStoreProvider).customerById(widget.id);
      if (!mounted) return;
      setState(() {
        customer = found;
        missing = found == null ? '' : cibilfetchMissing(found);
      });
    });
  }

  Future<void> submit() async {
    final person = customer;
    final store = ref.read(agentStoreProvider);
    if (person == null || loading) return;
    if (!agreed) {
      store.showToast(false, 'Consent is required', cibilfetchConsent);
      return;
    }
    if (gender.isEmpty) {
      store.showToast(false, 'Select gender', 'CIBIL needs the customer’s gender as per PAN.');
      return;
    }
    final names = person.name.trim().split(RegExp(r'\s+'));
    if (names.length < 2) {
      store.showToast(false, 'Name needs two parts', 'The credit report needs a first name and a last name.');
      return;
    }
    if (store.lowBalance) {
      store.showToast(false, 'Low balance', 'Add ${inr(store.chargeRupees)} before this credit check.');
      return;
    }
    setState(() => loading = true);
    store.markChecking(person);
    try {
      final report = await requestCreditReport(
        accessToken: store.accessToken,
        firstName: names.first,
        lastName: names.sublist(1).join(' '),
        mobile: person.phone.replaceAll(RegExp(r'\D'), ''),
        dateOfBirth: cibilfetchIso(person.dob!),
        email: person.email.trim(),
        pan: person.pan.trim().toUpperCase(),
        gender: gender,
      );
      if (report.score != null) {
        store.recordCibil(person, report.score!);
      } else {
        store.recordCreditMessage(person, report.message);
      }
      if (!mounted) return;
      setState(() {
        loading = false;
        score = report.score;
        message = report.message;
        reportId = report.id;
        reportUrl = report.reportUrl;
        customer = person;
      });
      store.showToast(true, 'Report ready', report.score == null ? report.message : '${person.name} · ${report.score}');
      store.loadChecks();
      store.loadWallet();
    } on ApiException catch (error) {
      store.clearChecking(person);
      if (!mounted) return;
      setState(() => loading = false);
      final low = error.message.toLowerCase().contains('low balance');
      store.showToast(false, low ? 'Low balance' : 'Report was not ready', error.message);
      if (low) store.loadWallet();
    }
  }

  @override
  Widget build(BuildContext context) {
    final person = customer;
    return Scaffold(
      backgroundColor: dashWash,
      appBar: AppBar(
        flexibleSpace: const DeskAppBarBackground(),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: const Text('Credit report', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          if (person == null)
            const Text('That customer is not on this desk.', style: TextStyle(color: muted))
          else if (loading)
            CibilFetchFetching(name: person.name)
          else if (message.isNotEmpty)
            CibilFetchResult(customer: person, score: score, message: message, reportId: reportId, reportUrl: reportUrl)
          else
            CibilFetchConsentForm(
              customer: person,
              missing: missing,
              agreed: agreed,
              gender: gender,
              onAgree: (value) => setState(() => agreed = value ?? false),
              onGender: (value) => setState(() => gender = value),
              onSubmit: missing.isEmpty ? submit : null,
            ),
        ],
      ),
    );
  }
}

class CreditReportActions extends ConsumerStatefulWidget {
  const CreditReportActions({required this.reportId, this.compact = false, this.canDelete = true, super.key});

  final String reportId;
  final bool compact;
  final bool canDelete;

  @override
  ConsumerState<CreditReportActions> createState() => _CreditReportActionsState();
}

class _CreditReportActionsState extends ConsumerState<CreditReportActions> {
  String? busy;

  Future<void> open(bool print) async {
    if (widget.reportId.isEmpty || busy != null) return;
    final store = ref.read(agentStoreProvider);
    setState(() => busy = print ? 'print' : 'download');
    try {
      final file = await downloadCreditReportPdf(accessToken: store.accessToken, id: widget.reportId);
      if (print) {
        await Printing.layoutPdf(name: file.filename, onLayout: (_) async => file.bytes);
      } else {
        await Printing.sharePdf(bytes: file.bytes, filename: file.filename);
      }
    } on ApiException catch (error) {
      store.showToast(false, print ? 'Print' : 'Download', error.message);
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  Future<void> remove() async {
    if (widget.reportId.isEmpty || busy != null) return;
    final store = ref.read(agentStoreProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this report?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: const Text('This removes the credit check from your panel. You cannot undo it.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => busy = 'delete');
    try {
      await deleteMyCreditReport(accessToken: store.accessToken, id: widget.reportId);
      await store.loadChecks();
      store.showToast(true, 'Deleted', 'That credit check is gone from your panel.');
    } on ApiException catch (error) {
      store.showToast(false, 'Delete', error.message);
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Print PDF',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: busy == null ? () => open(true) : null,
            icon: Icon(busy == 'print' ? Icons.hourglass_top_rounded : Icons.print_outlined, color: dashBlue, size: 20),
          ),
          IconButton(
            tooltip: 'Download PDF',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: busy == null ? () => open(false) : null,
            icon: Icon(busy == 'download' ? Icons.hourglass_top_rounded : Icons.download_outlined, color: dashBlue, size: 20),
          ),
          if (widget.canDelete)
            IconButton(
              tooltip: 'Delete',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              onPressed: busy == null ? remove : null,
              icon: Icon(busy == 'delete' ? Icons.hourglass_top_rounded : Icons.delete_outline, color: const Color(0xFFDC2626), size: 20),
            ),
        ],
      );
    }
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: busy == null ? () => open(true) : null,
                icon: const Icon(Icons.print_outlined),
                label: Text(busy == 'print' ? 'Printing…' : 'Print PDF'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: dashBlue,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: busy == null ? () => open(false) : null,
                icon: const Icon(Icons.download_outlined),
                label: Text(busy == 'download' ? 'Saving…' : 'Download PDF'),
                style: FilledButton.styleFrom(
                  backgroundColor: dashBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
        if (widget.canDelete) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: busy == null ? remove : null,
              icon: const Icon(Icons.delete_outline),
              label: Text(busy == 'delete' ? 'Deleting…' : 'Delete report'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
