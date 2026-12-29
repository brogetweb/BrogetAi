import 'dart:typed_data';

import 'package:beroget_agent/core/network/api_client.dart';

class CreditReportResult {
  CreditReportResult({required this.id, required this.name, required this.message, this.score, this.reportUrl = ''});

  final String id;
  final String name;
  final String message;
  final int? score;

  /// TransUnion link to the customer's full report (AO Pay V2 Hybrid).
  final String reportUrl;

  factory CreditReportResult.fromJson(Map<String, dynamic> json) {
    final raw = json['score'];
    final parsed = raw == null ? null : int.tryParse('$raw');
    return CreditReportResult(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      message: '${json['message'] ?? ''}',
      score: parsed,
      reportUrl: '${json['reportUrl'] ?? ''}',
    );
  }
}

Future<void> deleteMyCreditReport({required String accessToken, required String id}) async {
  await AgentApi.instance.delete('/credit-reports/mine/$id', token: accessToken, fallback: 'Could not delete that report.');
}

Future<({Uint8List bytes, String filename})> downloadCreditReportPdf({required String accessToken, required String id}) {
  return AgentApi.instance.getBytes(
    '/credit-reports/mine/$id/download',
    token: accessToken,
    defaultName: 'credit-report.pdf',
    fallback: 'Could not download the report.',
    timeout: const Duration(seconds: 35),
  );
}

Future<CreditReportResult> requestCreditReport({
  required String accessToken,
  required String firstName,
  required String lastName,
  required String mobile,
  required String dateOfBirth,
  required String email,
  required String pan,
  required String gender,
}) async {
  // Never retried: each request is a paid bureau pull. The bureau can take over a minute.
  final body = await AgentApi.instance.post(
    '/credit-reports',
    {
      'firstName': firstName,
      'lastName': lastName,
      'mobile': mobile,
      'dateOfBirth': dateOfBirth,
      'email': email,
      'pan': pan,
      'gender': gender,
      'consentAcceptance': 'Yes',
    },
    token: accessToken,
    fallback: 'Could not fetch the credit report.',
    timeout: const Duration(seconds: 100),
  );
  return CreditReportResult.fromJson(body);
}

class AgentCreditCheck {
  AgentCreditCheck({required this.id, required this.name, required this.mobile, required this.status, required this.checkedAt, this.score});

  final String id;
  final String name;
  final String mobile;
  final String status;
  final DateTime checkedAt;
  final int? score;

  factory AgentCreditCheck.fromJson(Map<String, dynamic> json) {
    final raw = json['score'];
    return AgentCreditCheck(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      mobile: '${json['mobile'] ?? ''}',
      status: '${json['status'] ?? ''}',
      checkedAt: DateTime.tryParse('${json['createdAt'] ?? ''}')?.toLocal() ?? DateTime.now(),
      score: raw == null ? null : int.tryParse('$raw'),
    );
  }
}

Future<List<AgentCreditCheck>> listMyCreditReports(String accessToken) async {
  final rows = await AgentApi.instance.getList('/credit-reports/mine', token: accessToken, fallback: 'Could not load your checks.');
  return rows.map(AgentCreditCheck.fromJson).toList();
}
