/// One import for screens that still use the old flat API file. New code should import
/// the feature API it needs (`features/<feature>/data/<feature>_api.dart`).
library;

export 'package:beroget_agent/core/network/api_client.dart' show apiBase, ApiException, ApiErrorKind, AgentApi, SessionTokens;
export 'package:beroget_agent/features/auth/data/auth_api.dart';
export 'package:beroget_agent/features/cibil/data/credit_api.dart';
export 'package:beroget_agent/features/customers/data/customer_api.dart';
export 'package:beroget_agent/features/kyc/data/kyc_api.dart';
export 'package:beroget_agent/features/wallet/data/wallet_api.dart';
