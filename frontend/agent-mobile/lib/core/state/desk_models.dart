enum KycStatus { pending, review, verified }

enum CibilState { pending, checking, ready }

enum LoanStatus { draft, submitted, review, needsDocs }

extension KycLabel on KycStatus {
  String get label => switch (this) {
    KycStatus.pending => 'Pending',
    KycStatus.review => 'In review',
    KycStatus.verified => 'Verified',
  };
}

extension LoanLabel on LoanStatus {
  String get label => switch (this) {
    LoanStatus.draft => 'Draft',
    LoanStatus.submitted => 'Submitted',
    LoanStatus.review => 'In review',
    LoanStatus.needsDocs => 'Needs documents',
  };
}

class ConsentRecord {
  ConsentRecord({required this.purpose, required this.at});

  final String purpose;
  final DateTime at;
}

class DeskDocument {
  DeskDocument({required this.name, required this.kind});

  final String name;
  final String kind;
}

class Customer {
  Customer({
    required this.id,
    required this.name,
    required this.phone,
    required this.city,
    required this.kyc,
    this.sampleScore,
    this.noted,
    this.dob,
    this.gender = '',
    this.fatherName = '',
    this.motherName = '',
    this.pan = '',
    this.aadhaar = '',
    this.aadhaarName = '',
    this.aadhaarDob,
    this.email = '',
    this.address = '',
    this.state = '',
    this.pin = '',
    this.cibil = CibilState.pending,
    List<ConsentRecord>? consents,
    List<DeskDocument>? documents,
  }) : consents = consents ?? [],
       documents = documents ?? [];

  final String id;
  String name;
  String phone;
  String city;
  KycStatus kyc;
  int? sampleScore;
  DateTime? noted;
  DateTime? dob;
  String gender;
  String fatherName;
  String motherName;
  String pan;
  String aadhaar;
  String aadhaarName;
  DateTime? aadhaarDob;
  String email;
  String address;
  String state;
  String pin;
  CibilState cibil;
  final List<ConsentRecord> consents;
  final List<DeskDocument> documents;
}

class LoanFile {
  LoanFile({
    required this.id,
    required this.customerId,
    required this.amount,
    required this.purpose,
    required this.note,
    required this.status,
    required this.created,
  });

  final String id;
  final String customerId;
  final int amount;
  final String purpose;
  final String note;
  LoanStatus status;
  final DateTime created;
}

class DeskNotice {
  DeskNotice({required this.title, required this.body, this.read = false, DateTime? at}) : at = at ?? DateTime.now();

  final String title;
  final String body;
  final DateTime at;
  bool read;
}

enum WalletKind { topUp, usage, withdraw }

enum WalletStatus { pending, success, failed }

class WalletEntry {
  WalletEntry({required this.id, required this.kind, required this.amount, required this.status, required this.note, DateTime? at}) : at = at ?? DateTime.now();

  final String id;
  final WalletKind kind;
  final double amount;
  WalletStatus status;
  final String note;
  final DateTime at;
}

class DeskToast {
  DeskToast({required this.id, required this.ok, required this.title, this.detail});

  final int id;
  final bool ok;
  final String title;
  final String? detail;
}
