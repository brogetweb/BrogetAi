import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:broget_book/core/network/book_api.dart';
import 'package:broget_book/features/flights/data/models/flight_offer.dart';

/// Flight data for the screens. Turns raw API JSON into [FlightOffer] models.
class FlightRepository {
  FlightRepository._();
  static final FlightRepository instance = FlightRepository._();

  final _api = BookApi.instance;

  /// Live fares for one route and day. [travelDateIso] is YYYY-MM-DD, [cabin] the BOS cabin code.
  Future<List<FlightOffer>> search({
    required String origin,
    required String destination,
    required String travelDateIso,
    required int adults,
    required String cabin,
    CancelToken? cancel,
  }) async {
    final data = await _api.searchFlights(
      origin: origin,
      destination: destination,
      travelDateIso: travelDateIso,
      adults: adults,
      cabin: cabin,
      guest: true,
      cancel: cancel,
    );
    return (data['flights'] as List? ?? const []).whereType<Map>().map((row) => FlightOffer.fromApi(Map<String, dynamic>.from(row))).toList();
  }
}

final flightRepositoryProvider = Provider<FlightRepository>((ref) => FlightRepository.instance);
