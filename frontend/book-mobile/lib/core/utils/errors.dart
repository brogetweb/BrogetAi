import 'dart:async';
import 'dart:io';

import 'package:broget_book/core/network/book_api.dart';

/// Turns any error into a short sentence a traveller understands. Never shows a stack trace.
String friendlyError(Object error) {
  if (error is BookApiException) return _clean(error.message);
  if (error is TimeoutException) return 'This is taking longer than usual. Please try again.';
  if (error is SocketException || error is HttpException) return 'No internet connection. Check your network and try again.';
  final text = '$error';
  if (RegExp(r'SocketException|Failed host lookup|Connection (refused|reset|closed)|Network is unreachable', caseSensitive: false).hasMatch(text)) {
    return 'No internet connection. Check your network and try again.';
  }
  if (text.length < 140 && !text.contains('Exception') && !text.contains('Error:') && !text.contains('http')) return text;
  return 'Something went wrong on our side. Please try again.';
}

/// True when the error is about the connection, so screens can show an offline picture.
bool isOfflineError(Object error) => (error is BookApiException && error.isOffline) || friendlyError(error).startsWith('No internet');

/// Server messages sometimes carry a URL or a status code. Travellers never need those.
String _clean(String message) {
  final text = message.trim();
  if (text.isEmpty || RegExp(r'https?://|Request failed \(\d+\)').hasMatch(text)) {
    return 'We could not complete this request. Please try again.';
  }
  return text;
}
