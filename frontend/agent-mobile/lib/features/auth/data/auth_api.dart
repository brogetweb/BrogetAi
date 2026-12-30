import 'package:beroget_agent/core/network/api_client.dart';

class AgentAccount {
  AgentAccount({required this.id, required this.email, required this.name, required this.phone, required this.city});

  final String id;
  final String email;
  final String name;
  final String phone;
  final String city;

  factory AgentAccount.fromJson(Map<String, dynamic> json) {
    return AgentAccount(
      id: '${json['id'] ?? ''}',
      email: '${json['email'] ?? ''}',
      name: '${json['name'] ?? ''}',
      phone: '${json['phone'] ?? ''}',
      city: '${json['city'] ?? ''}',
    );
  }
}

class AgentSession {
  AgentSession({required this.accessToken, required this.refreshToken, required this.user});

  final String accessToken;
  final String refreshToken;
  final AgentAccount user;
}

Future<AgentSession> loginAgent(String email, String password) async {
  final body = await AgentApi.instance.post('/auth/agent/login', {'email': email, 'password': password}, fallback: 'Could not sign in.');
  final user = body['user'];
  if (user is! Map) throw ApiException('Could not sign in.');
  return AgentSession(
    accessToken: '${body['accessToken'] ?? ''}',
    refreshToken: '${body['refreshToken'] ?? ''}',
    user: AgentAccount.fromJson(Map<String, dynamic>.from(user)),
  );
}

/// Ends the session on the server. Never throws: signing out must always work offline.
Future<void> logoutAgent(String refreshToken) async {
  try {
    await AgentApi.instance.post('/auth/logout', {'refreshToken': refreshToken});
  } catch (_) {}
}
