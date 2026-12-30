import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:broget_book/core/network/book_api.dart';
import 'package:broget_book/core/utils/json_read.dart';
import 'package:broget_book/features/bus/data/models/bus_models.dart';

/// Bus booking over the same backend routes the website uses (/book/bus/...).
/// Only environment "production" sells real tickets. "uat" and "mock" are tests and take no money.
class BusRepository {
  BusRepository._();
  static final BusRepository instance = BusRepository._();
  final _api = BookApi.instance;
  final _cityCache = <String, Future<List<BusCity>>>{};

  /// Cities matching [text]; the big ones when empty. Cached per query.
  Future<List<BusCity>> cities(String text) {
    final q = text.trim().toLowerCase();
    return _cityCache.putIfAbsent(q, () async {
      try {
        final r = await _api.getJson('/book/bus/cities?q=${Uri.encodeQueryComponent(q)}');
        return jsonList(r['cities']).map(BusCity.fromJson).toList();
      } catch (e) {
        _cityCache.remove(q);
        rethrow;
      }
    });
  }

  /// Routes the server already searched for, with buses (shown on the Buses tab).
  Future<({bool checking, String environment, List<BusRoute> routes})> available() async {
    final r = await _api.getJson('/book/bus/available', timeout: const Duration(seconds: 60));
    return (checking: jsonBool(r['checking']), environment: jsonString(r['environment']), routes: jsonList(r['routes']).map(BusRoute.fromJson).toList());
  }

  Future<BusSearchResult> search({required String fromId, required String toId, required String date, CancelToken? cancel}) async {
    final r = await _api.postJson('/book/bus/search', {'from': fromId, 'to': toId, 'date': date}, timeout: const Duration(seconds: 75), cancel: cancel);
    return BusSearchResult(
      searchId: jsonString(r['searchId']),
      environment: jsonString(r['environment']),
      buses: jsonList(r['buses']).map(BusTrip.fromJson).toList(),
    );
  }

  Future<BusSeatMap> seatMap({required String searchId, required String busId, CancelToken? cancel}) async {
    final r = await _api.postJson('/book/bus/seat-map', {'searchId': searchId, 'busId': busId}, timeout: const Duration(seconds: 60), cancel: cancel);
    return BusSeatMap.fromJson(r);
  }

  /// Holds the seats with the operator and creates the order (login needed).
  Future<BusOrder> hold({
    required String searchId,
    required String busId,
    String? boardingId,
    String? droppingId,
    required List<BusPassengerInput> passengers,
    required String mobile,
    required double expectedFare,
  }) async {
    final r = await _api.postJson(
      '/book/bus/checkout',
      {
        'searchId': searchId,
        'busId': busId,
        if (boardingId != null && boardingId.isNotEmpty) 'boardingId': boardingId,
        if (droppingId != null && droppingId.isNotEmpty) 'droppingId': droppingId,
        'passengers': passengers.map((p) => p.toJson()).toList(),
        'mobile': digitsPhone(mobile),
        'expectedFare': expectedFare,
      },
      auth: true,
      timeout: const Duration(seconds: 90),
    );
    return BusOrder.fromJson(r);
  }

  /// Test environments only: completes the booking without payment.
  Future<BusOrder> confirmTest(String requestId) async {
    final r = await _api.postJson('/book/bus/orders/${Uri.encodeComponent(requestId)}/confirm-test', {}, auth: true, timeout: const Duration(seconds: 120));
    return BusOrder.fromJson(r);
  }

  Future<BusOrder> order(String requestId) async {
    final r = await _api.getJson('/book/bus/orders/${Uri.encodeComponent(requestId)}', auth: true);
    return BusOrder.fromJson(r);
  }

  Future<List<BusOrder>> orders() async {
    final r = await _api.getJson('/book/bus/orders', auth: true);
    return jsonList(r['orders']).map(BusOrder.fromJson).toList();
  }

  Future<String> openTicket(BusOrder o) async {
    final file = await _api.getBytes('/book/bus/orders/${Uri.encodeComponent(o.requestId)}/ticket', auth: true);
    return savePdfAndOpen(file.bytes, file.filename ?? 'bus-ticket-${o.requestId}.pdf');
  }
}

/// Same fee rule as the server (4% fee, 18% GST on the fee). Only for showing the total before the hold.

final busRepositoryProvider = Provider<BusRepository>((ref) => BusRepository.instance);
