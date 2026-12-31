import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:beroget_agent/core/state/providers.dart';
import 'package:beroget_agent/core/network/api.dart';
import 'package:beroget_agent/core/widgets/ui.dart';
import 'package:beroget_agent/features/kyc/presentation/widgets/kyc_widgets.dart';

class KycDocumentsPage extends ConsumerStatefulWidget {
  const KycDocumentsPage({super.key});

  @override
  ConsumerState<KycDocumentsPage> createState() => _KycDocumentsPageState();
}

class _KycDocumentsPageState extends ConsumerState<KycDocumentsPage> {
  var aadhaar = false;
  var pan = false;
  var selfie = false;
  var address = false;
  var submitted = false;
  var sending = false;
  var error = '';
  final files = <String, ({String name, String data})>{};

  bool get ready => aadhaar && pan && selfie;

  Future<void> pick(String kind, void Function(bool) mark) async {
    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(withData: true, type: FileType.custom, allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf']);
    } catch (_) {
      // Storage permission refused or the picker could not open.
      if (mounted) setState(() => error = 'Could not open your files. Allow file access and try again.');
      return;
    }
    if (!mounted) return;
    final picked = result?.files ?? const <PlatformFile>[];
    final file = picked.isEmpty ? null : picked.first;
    if (file == null || file.bytes == null) return;
    if (file.size > 5 * 1024 * 1024) {
      setState(() => error = 'Each file must be 5 MB or smaller.');
      return;
    }
    setState(() {
      files[kind] = (name: file.name, data: base64Encode(file.bytes!));
      mark(true);
      submitted = false;
      error = '';
    });
  }

  Future<void> submit() async {
    if (!ready) {
      setState(() => error = 'Add Aadhaar, PAN, and a selfie before you submit.');
      return;
    }
    final store = ref.read(agentStoreProvider);
    setState(() => sending = true);
    try {
      for (final entry in files.entries) {
        await submitKycDocument(accessToken: store.accessToken, kind: entry.key, fileName: entry.value.name, dataBase64: entry.value.data);
      }
      if (!mounted) return;
      setState(() {
        sending = false;
        submitted = true;
        error = '';
      });
      store.showToast(true, 'KYC submitted', 'The documents are with the super admin.');
    } on ApiException catch (caught) {
      if (!mounted) return;
      setState(() {
        sending = false;
        error = caught.message;
      });
      store.showToast(false, 'Could not submit KYC', caught.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(agentStoreProvider);
    final step = submitted ? 1 : 0;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  KycBar(store: store),
                  const SizedBox(height: 16),
                  const Text(
                    'KYC Documents',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5, color: dashNavy),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Please upload the required documents to complete your KYC verification.',
                    style: TextStyle(color: Color(0xFF8B95A7), fontSize: 13, height: 1.35),
                  ),
                  const SizedBox(height: 16),
                  KycSteps(step: step),
                  const SizedBox(height: 14),
                  KycDocCard(
                    icon: const Icon(Icons.fingerprint, color: Color(0xFFF97316), size: 22),
                    iconWash: const Color(0xFFFFF1E6),
                    title: 'Aadhaar Card',
                    required: true,
                    hint: 'Upload clear photo or PDF (Front Side)',
                    verified: false,
                    pending: aadhaar,
                    attached: aadhaar,
                    onUpload: () => pick('Aadhaar', (value) => aadhaar = value),
                    onRemove: () => setState(() {
                      aadhaar = false;
                      files.remove('Aadhaar');
                      submitted = false;
                    }),
                    uploadLabel: 'Upload Document',
                    uploadNote: 'JPG, PNG or PDF (Max 5 MB)',
                    preview: Text(
                      files['Aadhaar']?.name ?? 'Aadhaar',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy),
                    ),
                  ),
                  const SizedBox(height: 12),
                  KycDocCard(
                    icon: const KycPanMark(),
                    iconWash: const Color(0xFFEAF1FF),
                    title: 'PAN Card',
                    required: true,
                    hint: 'Upload clear photo or PDF',
                    verified: false,
                    pending: pan,
                    attached: pan,
                    onUpload: () => pick('PAN', (value) => pan = value),
                    onRemove: () => setState(() {
                      pan = false;
                      files.remove('PAN');
                      submitted = false;
                    }),
                    uploadLabel: 'Upload Document',
                    uploadNote: 'JPG, PNG or PDF (Max 5 MB)',
                    preview: Text(
                      files['PAN']?.name ?? 'PAN',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy),
                    ),
                  ),
                  const SizedBox(height: 12),
                  KycDocCard(
                    icon: const Icon(Icons.account_circle_outlined, color: dashBlue, size: 22),
                    iconWash: const Color(0xFFEAF1FF),
                    title: 'Selfie with Photo',
                    required: true,
                    hint: 'Take a clear selfie (Your face should be clearly visible)',
                    verified: false,
                    pending: selfie,
                    attached: selfie,
                    onUpload: () => pick('Selfie', (value) => selfie = value),
                    onRemove: () => setState(() {
                      selfie = false;
                      files.remove('Selfie');
                      submitted = false;
                    }),
                    uploadLabel: 'Take Photo',
                    uploadNote: 'or select from gallery',
                    camera: true,
                    preview: Text(
                      files['Selfie']?.name ?? 'Selfie',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy),
                    ),
                  ),
                  const SizedBox(height: 12),
                  KycDocCard(
                    icon: const Icon(Icons.home_outlined, color: Color(0xFFEA580C), size: 22),
                    iconWash: const Color(0xFFFFF6E5),
                    title: 'Address Proof',
                    required: false,
                    hint: 'Upload any one: Electricity Bill, Bank Statement, Rent Agreement etc.',
                    verified: false,
                    pending: address,
                    attached: address,
                    onUpload: () => pick('Address', (value) => address = value),
                    onRemove: () => setState(() {
                      address = false;
                      files.remove('Address');
                    }),
                    uploadLabel: 'Upload Document',
                    uploadNote: 'JPG, PNG or PDF (Max 5 MB)',
                    preview: Text(
                      files['Address']?.name ?? 'Address proof',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: dashNavy),
                    ),
                  ),
                  if (error.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      error,
                      style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ],
                  if (submitted) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Documents sent. Verification is in progress.',
                      style: TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.w700),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton(
                onPressed: submitted || sending ? null : submit,
                style: FilledButton.styleFrom(
                  backgroundColor: dashBlue,
                  disabledBackgroundColor: const Color(0xFFBFDBFE),
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                child: Text(
                  sending
                      ? 'Sending'
                      : submitted
                      ? 'Verification in progress'
                      : 'Submit for Verification',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
