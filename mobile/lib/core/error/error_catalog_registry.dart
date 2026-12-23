import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';

final class const ErrorCatalogEntry({
  required final String code,
  required final int httpStatus,
  required final String domain,
  required final bool retryable,
  required final ClientAction clientAction,
  required final String descriptionEn,
  required final String uiMessageRu,
  final String? uiMessageEn,
}) {
  static ErrorCatalogEntry? tryFromJson(Map<Object?, Object?> json) {
    if (json case {
      'code': final String code,
      'http_status': final int httpStatus,
      'domain': final String domain,
      'retryable': final bool retryable,
      'client_action': final String rawAction,
      'description_en': final String descriptionEn,
      'ui_message_ru': final String uiMessageRu,
    }) {
      final rawEn = json['ui_message_en'];
      return ErrorCatalogEntry(
        code: code,
        httpStatus: httpStatus,
        domain: domain,
        retryable: retryable,
        clientAction: ClientAction.fromWire(rawAction),
        descriptionEn: descriptionEn,
        uiMessageRu: uiMessageRu,
        uiMessageEn: rawEn is String && rawEn.trim().isNotEmpty ? rawEn : null,
      );
    }
    return null;
  }
}

final class const ErrorCatalogRegistry(
  final Map<String, ErrorCatalogEntry> _entries,
) {
  factory fromJsonString(String rawJson) {
    final Object? decoded = jsonDecode(rawJson);
    final entries = <String, ErrorCatalogEntry>{};
    if (decoded case {'errors': final Map<Object?, Object?> rawErrors}) {
      for (final entry in rawErrors.entries) {
        if (entry case MapEntry(
          key: final String code,
          value: final Map<Object?, Object?> itemJson,
        )) {
          final parsed = ErrorCatalogEntry.tryFromJson(itemJson);
          if (parsed != null) {
            entries[code] = parsed;
          }
        }
      }
    }
    return .new(Map.unmodifiable(entries));
  }

  static const String assetPath = 'assets/errors/error_catalog.json';

  static Future<ErrorCatalogRegistry> loadFromAsset([
    AssetBundle? bundle,
  ]) async {
    final raw = await (bundle ?? rootBundle).loadString(assetPath);
    return ErrorCatalogRegistry.fromJsonString(raw);
  }

  ErrorCatalogEntry? lookup(String code) => _entries[code];

  AppFailure resolve({
    required String errorCode,
    String? serverMessage,
    List<ErrorDetail> details = const [],
    String? traceId,
    int? httpStatus,
  }) {
    final entry = lookup(errorCode);
    if (entry != null) {
      return AppFailure(
        errorCode: entry.code,
        clientAction: entry.clientAction,
        uiMessageRu: entry.uiMessageRu,
        uiMessageEn: entry.uiMessageEn,
        message: serverMessage,
        details: details,
        traceId: traceId,
        httpStatus: httpStatus ?? entry.httpStatus,
        retryable: entry.retryable,
      );
    }
    return AppFailure(
      errorCode: errorCode,
      clientAction: ClientAction.showBanner,
      uiMessageRu: 'Не удалось выполнить запрос. Попробуйте ещё раз.',
      uiMessageEn: 'Request failed. Please try again.',
      message: serverMessage,
      details: details,
      traceId: traceId,
      httpStatus: httpStatus,
    );
  }
}
