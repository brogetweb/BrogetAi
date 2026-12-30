import 'package:beroget_agent/core/network/api_client.dart';

Future<void> submitKycDocument({required String accessToken, required String kind, required String fileName, String? dataBase64}) async {
  await AgentApi.instance.post(
    '/kyc-documents',
    {'kind': kind, 'fileName': fileName, if (dataBase64 != null && dataBase64.isNotEmpty) 'dataBase64': dataBase64},
    token: accessToken,
    fallback: 'Could not upload the document.',
    timeout: const Duration(seconds: 30),
  );
}
