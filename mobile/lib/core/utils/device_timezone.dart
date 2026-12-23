import 'dart:io';

import 'package:flutter/services.dart';

typedef DeviceTimezoneProvider = Future<String> Function();

const MethodChannel defaultDeviceTimezoneChannel = MethodChannel(
  'yazykoved/permissions',
);

final RegExp _ianaShapePattern = RegExp(
  r'^[A-Za-z0-9_+\-]+(?:/[A-Za-z0-9_+\-]+)*$',
);
final RegExp _customGmtOffsetPattern = RegExp('^GMT[+-]');

String sanitizeIanaTimezone(String? raw) {
  final trimmed = raw?.trim();
  if (trimmed == null ||
      trimmed.isEmpty ||
      trimmed.length > 64 ||
      trimmed.contains('..') ||
      _customGmtOffsetPattern.hasMatch(trimmed) ||
      !_ianaShapePattern.hasMatch(trimmed)) {
    return 'UTC';
  }
  return trimmed;
}

Future<String> readDeviceTimezone({
  MethodChannel channel = defaultDeviceTimezoneChannel,
}) async {
  if (identical(channel, defaultDeviceTimezoneChannel) && !Platform.isAndroid) {
    return 'UTC';
  }
  try {
    final raw = await channel.invokeMethod<String>('getTimeZoneId');
    return sanitizeIanaTimezone(raw);
  } on MissingPluginException {
    return 'UTC';
  } on PlatformException {
    return 'UTC';
  }
}
