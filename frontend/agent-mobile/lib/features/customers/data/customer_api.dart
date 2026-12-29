import 'package:beroget_agent/core/network/api_client.dart';

class SavedCustomer {
  SavedCustomer({
    required this.id,
    required this.name,
    required this.firstName,
    required this.lastName,
    required this.mobile,
    required this.email,
    required this.pan,
    required this.dateOfBirth,
    required this.cibil,
    this.score,
  });

  final String id;
  final String name;
  final String firstName;
  final String lastName;
  final String mobile;
  final String email;
  final String pan;
  final String dateOfBirth;
  final String cibil;
  final int? score;

  factory SavedCustomer.fromJson(Map<String, dynamic> json) {
    final raw = json['score'];
    return SavedCustomer(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      firstName: '${json['firstName'] ?? ''}',
      lastName: '${json['lastName'] ?? ''}',
      mobile: '${json['mobile'] ?? ''}',
      email: '${json['email'] ?? ''}',
      pan: '${json['pan'] ?? ''}',
      dateOfBirth: '${json['dateOfBirth'] ?? ''}',
      cibil: '${json['cibil'] ?? 'Not checked'}',
      score: raw == null ? null : int.tryParse('$raw'),
    );
  }
}

Future<SavedCustomer> createCustomer({
  required String accessToken,
  required String firstName,
  required String lastName,
  required String mobile,
  required String dateOfBirth,
  required String email,
  required String pan,
}) async {
  final body = await AgentApi.instance.post(
    '/customers',
    {'firstName': firstName, 'lastName': lastName, 'mobile': mobile, 'dateOfBirth': dateOfBirth, 'email': email, 'pan': pan},
    token: accessToken,
    fallback: 'Could not save the customer.',
  );
  return SavedCustomer.fromJson(body);
}

Future<List<SavedCustomer>> listMyCustomers(String accessToken) async {
  final rows = await AgentApi.instance.getList('/customers/mine', token: accessToken, fallback: 'Could not load your customers.');
  return rows.map(SavedCustomer.fromJson).toList();
}

Future<void> deleteMyCustomer({required String accessToken, required String id}) async {
  await AgentApi.instance.delete('/customers/mine/$id', token: accessToken, fallback: 'Could not delete the customer.');
}

Future<SavedCustomer> updateCustomer({
  required String accessToken,
  required String id,
  required String firstName,
  required String lastName,
  required String mobile,
  required String dateOfBirth,
  required String email,
  required String pan,
}) async {
  final body = await AgentApi.instance.patch(
    '/customers/mine/$id',
    {'firstName': firstName, 'lastName': lastName, 'mobile': mobile, 'dateOfBirth': dateOfBirth, 'email': email, 'pan': pan},
    token: accessToken,
    fallback: 'Could not update the customer.',
  );
  return SavedCustomer.fromJson(body);
}
