import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import 'package:broget_book/core/network/api_exception.dart';
import 'package:broget_book/core/network/dio_client.dart';
import 'package:broget_book/core/network/interceptors/auth_interceptor.dart';
import 'package:broget_book/features/bookings/data/booking_store.dart';
import 'package:broget_book/features/profile/data/profile_store.dart';

export 'package:broget_book/core/network/api_exception.dart';
export 'package:broget_book/core/network/dio_client.dart' show bookApiBase;

String digitsPhone(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.length >= 10) return digits.substring(digits.length - 10);
  return digits;
}

/// Thin typed layer over the app's [Dio]. Every method returns parsed JSON or throws [BookApiException].
///
/// * `auth: true` sends the traveller token; an expired token is refreshed once automatically.
/// * `timeout` stretches the wait for slow supplier calls (bus search can take over 30 s).
/// * `cancel` stops the call when the screen that asked for it goes away.
class BookApi {
  BookApi(this._dio);

  static final BookApi instance = BookApi(buildBookDio());

  final Dio _dio;

  Dio get dio => _dio;

  Options _options({bool auth = false, Duration? timeout, ResponseType? type}) =>
      Options(extra: {authKey: auth}, receiveTimeout: timeout, sendTimeout: timeout == null ? null : const Duration(seconds: 30), responseType: type);

  Future<Response<T>> _send<T>(Future<Response<T>> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw BookApiException.fromDio(e);
    }
  }

  static Map<String, dynamic> _map(Object? data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  /// GET a JSON object.
  Future<Map<String, dynamic>> getJson(String path, {bool auth = false, Duration? timeout, Map<String, dynamic>? query, CancelToken? cancel}) async {
    final res = await _send(
      () => _dio.get<dynamic>(
        path,
        queryParameters: query,
        options: _options(auth: auth, timeout: timeout),
        cancelToken: cancel,
      ),
    );
    return _map(res.data);
  }

  /// POST JSON and read a JSON object back. Never retried automatically.
  Future<Map<String, dynamic>> postJson(String path, Object body, {bool auth = false, Duration? timeout, CancelToken? cancel}) async {
    final res = await _send(
      () => _dio.post<dynamic>(
        path,
        data: body,
        options: _options(auth: auth, timeout: timeout),
        cancelToken: cancel,
      ),
    );
    return _map(res.data);
  }

  /// GET raw bytes (ticket PDFs), with the file name from Content-Disposition when the server sends one.
  Future<({Uint8List bytes, String? filename})> getBytes(String path, {bool auth = false}) async {
    final res = await _send(
      () => _dio.get<List<int>>(
        path,
        options: _options(auth: auth, timeout: const Duration(seconds: 45), type: ResponseType.bytes),
      ),
    );
    return (bytes: Uint8List.fromList(res.data ?? const []), filename: _filename(res.headers));
  }

  static String? _filename(Headers headers) {
    final disposition = headers.value('content-disposition') ?? '';
    return RegExp(r'filename="?([^";]+)"?').firstMatch(disposition)?.group(1);
  }

  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    String city = '',
    String gender = 'Male',
  }) {
    return postJson('/book/auth/register', {
      'fullName': fullName,
      'email': email,
      'phone': digitsPhone(phone),
      'password': password,
      'city': city,
      'gender': gender,
    });
  }

  Future<Map<String, dynamic>> login({required String emailOrPhone, required String password}) {
    final key = emailOrPhone.trim();
    final normalized = RegExp(r'^\d').hasMatch(key) ? digitsPhone(key) : key;
    return postJson('/book/auth/login', {'emailOrPhone': normalized, 'password': password});
  }

  /// Needs a signed-in traveller. The server checks the current password first.
  Future<Map<String, dynamic>> changePassword({required String currentPassword, required String newPassword}) {
    return postJson('/book/auth/change-password', {'currentPassword': currentPassword, 'newPassword': newPassword}, auth: true);
  }

  Future<Map<String, dynamic>> quoteFlight({required double netFare, required String sector}) {
    return postJson('/book/flights/quote', {'netFare': netFare, 'sector': sector});
  }

  Future<Map<String, dynamic>> createFlightCheckout({
    required double netFare,
    required String sector,
    required Map<String, dynamic> flight,
    required List<Map<String, dynamic>> passengers,
    String? payMobile,
  }) {
    return postJson('/book/flights/checkout', {
      'netFare': netFare,
      'sector': sector,
      'flight': flight,
      'passengers': passengers,
      if (payMobile != null && payMobile.isNotEmpty) 'payMobile': digitsPhone(payMobile),
    }, auth: true);
  }

  Future<Map<String, dynamic>> flightOrderStatus(String requestId) {
    return getJson('/book/flights/orders/${Uri.encodeComponent(requestId)}', auth: true);
  }

  Future<Map<String, dynamic>> confirmDemoFlightPay(String requestId) {
    return postJson('/book/flights/orders/${Uri.encodeComponent(requestId)}/demo-pay', const <String, dynamic>{}, auth: true);
  }

  Future<Map<String, dynamic>> searchFlights({
    required String origin,
    required String destination,
    required String travelDateIso,
    int adults = 1,
    String cabin = '0',
    bool guest = false,
    CancelToken? cancel,
  }) {
    final signedIn = !guest && ProfileStore.instance.hasToken;
    return postJson(
      signedIn ? '/book/flights/search' : '/book/flights/search/guest',
      {'origin': origin, 'destination': destination, 'travelDate': travelDateIso, 'adults': adults, 'cabin': cabin, 'bookingType': 0},
      auth: signedIn,
      timeout: const Duration(seconds: 45),
      cancel: cancel,
    );
  }

  Future<({Uint8List bytes, String filename, String pnr})> downloadTicketPdf(BookBooking booking) async {
    final res = await _send(
      () => _dio.post<List<int>>(
        '/book/flights/ticket-pdf',
        data: {
          'bookingId': booking.id,
          'pnr': booking.pnr,
          'airline': booking.airline,
          'flightCode': booking.flightCode,
          'fromCode': booking.fromCode,
          'toCode': booking.toCode,
          'date': booking.date,
          'depart': booking.depart,
          'arrive': booking.arrive,
          'duration': booking.duration,
          'travellerName': booking.travellerName,
          'email': booking.email,
          'phone': booking.phone,
          'total': booking.total,
          'cabin': booking.cabin,
        },
        options: _options(timeout: const Duration(seconds: 45), type: ResponseType.bytes),
      ),
    );
    final filename = _filename(res.headers) ?? 'eticket-${booking.id}.pdf';
    final pnr = booking.pnr.isNotEmpty ? booking.pnr : filename.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    return (bytes: Uint8List.fromList(res.data ?? const []), filename: filename, pnr: pnr);
  }

  Future<String> saveAndOpenTicketPdf(BookBooking booking) async {
    final file = await downloadTicketPdf(booking);
    return savePdfAndOpen(file.bytes, file.filename);
  }
}

/// Writes PDF bytes to the temp folder and opens them with the phone's viewer.
Future<String> savePdfAndOpen(Uint8List bytes, String filename) async {
  if (bytes.isEmpty) throw BookApiException('The ticket file was empty. Please try again.');
  final dir = await getTemporaryDirectory();
  final safe = filename.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  final path = '${dir.path}/$safe';
  await File(path).writeAsBytes(bytes, flush: true);
  await OpenFilex.open(path);
  return path;
}

/// The API client for providers and repositories. Override in tests with a fake Dio adapter.
final bookApiProvider = Provider<BookApi>((ref) => BookApi.instance);

String cabinCode(String cabin) {
  switch (cabin.toLowerCase()) {
    case 'business':
      return '1';
    case 'first':
      return '2';
    case 'premium economy':
    case 'premium economy ':
      return '3';
    default:
      return '0';
  }
}

/// Accepts YYYY-MM-DD or "Sun, 15 Dec 2026".
String toIsoDate(String value) {
  final iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value.trim());
  if (iso != null) return value.trim();
  const months = {
    'jan': '01',
    'feb': '02',
    'mar': '03',
    'apr': '04',
    'may': '05',
    'jun': '06',
    'jul': '07',
    'aug': '08',
    'sep': '09',
    'oct': '10',
    'nov': '11',
    'dec': '12',
  };
  final m = RegExp(r'(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})').firstMatch(value);
  if (m == null) {
    final now = DateTime.now().add(const Duration(days: 14));
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }
  final day = m.group(1)!.padLeft(2, '0');
  final month = months[m.group(2)!.toLowerCase()] ?? '01';
  final year = m.group(3)!;
  return '$year-$month-$day';
}
