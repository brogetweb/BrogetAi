import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Screens show the error and a Try again button instead of retrying silently in a loop.
Duration? noAutoRetry(int retryCount, Object error) => null;

/// How long a finished search stays in memory after its screen closes.
/// Opening the same search again inside this window shows it instantly, with no loading.
const searchCacheTime = Duration(minutes: 5);

extension CacheForRef on Ref {
  /// Keeps this provider's value for [duration] even when no screen is watching it.
  void cacheFor(Duration duration) {
    final link = keepAlive();
    final timer = Timer(duration, link.close);
    onDispose(timer.cancel);
  }
}

extension AsyncValueView<T> on AsyncValue<T> {
  /// First load with nothing to show yet: draw skeletons. A refresh keeps the old data on screen.
  bool get isFirstLoad => isLoading && !hasValue && !hasError;
}

extension CancelOnDispose on Ref {
  /// A Dio cancel token that fires when this provider is disposed or rebuilt,
  /// so a search the user walked away from (or replaced) stops downloading.
  CancelToken cancelOnDispose() {
    final token = CancelToken();
    onDispose(() {
      if (!token.isCancelled) token.cancel('provider disposed');
    });
    return token;
  }
}
