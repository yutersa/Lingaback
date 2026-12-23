import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';

abstract interface class ConnectivityMonitor() {
  Stream<bool> get onOnlineChanged;

  Future<bool> checkOnline();

  Future<void> dispose();
}

final class ConnectivityPlusMonitor({Connectivity? connectivity})
    implements ConnectivityMonitor {
  final Connectivity _connectivity = connectivity ?? Connectivity();

  @override
  Stream<bool> get onOnlineChanged => _connectivity.onConnectivityChanged
      .map(_isAnyOnline)
      .handleError((Object _) {})
      .distinct();

  @override
  Future<bool> checkOnline() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return _isAnyOnline(results);
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return true;
    }
  }

  @override
  Future<void> dispose() async {}

  static bool _isAnyOnline(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);
}
