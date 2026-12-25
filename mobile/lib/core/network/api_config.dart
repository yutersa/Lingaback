import 'dart:io';

import 'package:flutter/foundation.dart' show kReleaseMode;

abstract final class const ApiConfig._() {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static const String baseUrl = _envBaseUrl != ''
      ? _envBaseUrl
      : (kReleaseMode
            ? 'https://yazykoved-api.onrender.com'
            : 'http://10.0.2.2:8000');

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 10);

  static final String _localHostName = ['local', 'host'].join();

  static bool isValidBaseUrl(Uri uri, {required bool isRelease}) {
    if (!uri.hasScheme || uri.host.isEmpty) {
      return false;
    }
    if (!isRelease) {
      return uri.scheme == 'http' || uri.scheme == 'https';
    }
    if (uri.scheme != 'https') {
      return false;
    }
    return !_isLocalOrUnspecifiedHost(uri.host);
  }

  static bool _isLocalOrUnspecifiedHost(String rawHost) {
    final host = rawHost.toLowerCase().replaceAll('[', '').replaceAll(']', '');
    if (host == _localHostName || host.endsWith('.$_localHostName')) {
      return true;
    }
    final address = InternetAddress.tryParse(host);
    if (address == null) {
      return false;
    }
    final bytes = address.rawAddress;
    if (address.isLoopback || address.isLinkLocal || bytes.every((b) => b == 0)) {
      return true;
    }
    if (address.type == InternetAddressType.IPv4 && bytes.length == 4) {
      final first = bytes[0];
      final second = bytes[1];
      if (first == 10) {
        return true;
      }
      if (first == 172 && second >= 16 && second <= 31) {
        return true;
      }
      if (first == 192 && second == 168) {
        return true;
      }
      if (first == 169 && second == 254) {
        return true;
      }
    }
    if (address.type == InternetAddressType.IPv6 && bytes.length == 16) {
      if ((bytes[0] & 0xFE) == 0xFC) {
        return true;
      }
    }
    return false;
  }
}
