import 'package:flutter/foundation.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';

enum AuthMode() {
  login,
  register,
}

@immutable
sealed class const AuthState();

@immutable
final class const AuthFormState({
  final AuthMode mode = AuthMode.login,
  final String email = '',
  final String password = '',
  final String displayName = '',
  final Set<AuthInterest> selectedInterests = const {},
  final bool obscurePassword = true,
  final bool isSubmitting = false,
  final Map<String, String> fieldErrors = const {},
  final AppFailure? bannerFailure,
  final String? pendingRegisterIdempotencyKey,
}) extends AuthState {
  AuthFormState copyWith({
    AuthMode? mode,
    String? email,
    String? password,
    String? displayName,
    Set<AuthInterest>? selectedInterests,
    bool? obscurePassword,
    bool? isSubmitting,
    Map<String, String>? fieldErrors,
    AppFailure? bannerFailure,
    bool clearBannerFailure = false,
    String? pendingRegisterIdempotencyKey,
    bool clearPendingRegisterIdempotencyKey = false,
  }) => AuthFormState(
    mode: mode ?? this.mode,
    email: email ?? this.email,
    password: password ?? this.password,
    displayName: displayName ?? this.displayName,
    selectedInterests: selectedInterests ?? this.selectedInterests,
    obscurePassword: obscurePassword ?? this.obscurePassword,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    fieldErrors: fieldErrors ?? this.fieldErrors,
    bannerFailure: clearBannerFailure
        ? null
        : (bannerFailure ?? this.bannerFailure),
    pendingRegisterIdempotencyKey: clearPendingRegisterIdempotencyKey
        ? null
        : (pendingRegisterIdempotencyKey ?? this.pendingRegisterIdempotencyKey),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthFormState &&
          runtimeType == other.runtimeType &&
          mode == other.mode &&
          email == other.email &&
          password == other.password &&
          displayName == other.displayName &&
          _setEquals(selectedInterests, other.selectedInterests) &&
          obscurePassword == other.obscurePassword &&
          isSubmitting == other.isSubmitting &&
          _mapEquals(fieldErrors, other.fieldErrors) &&
          bannerFailure == other.bannerFailure &&
          pendingRegisterIdempotencyKey == other.pendingRegisterIdempotencyKey;

  @override
  int get hashCode => Object.hash(
    mode,
    email,
    password,
    displayName,
    Object.hashAllUnordered(selectedInterests),
    obscurePassword,
    isSubmitting,
    Object.hashAllUnordered(
      fieldErrors.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    bannerFailure,
    pendingRegisterIdempotencyKey,
  );
}

@immutable
final class const AuthRegistrationPrompt(final AuthSession session)
    extends AuthState {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthRegistrationPrompt &&
          runtimeType == other.runtimeType &&
          session == other.session;

  @override
  int get hashCode => session.hashCode;
}

@immutable
final class const AuthAuthenticated(
  final AuthSession session, {
  required final bool openPlacement,
}) extends AuthState {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthAuthenticated &&
          runtimeType == other.runtimeType &&
          session == other.session &&
          openPlacement == other.openPlacement;

  @override
  int get hashCode => Object.hash(session, openPlacement);
}

bool _setEquals<T>(Set<T> a, Set<T> b) =>
    identical(a, b) || (a.length == b.length && a.containsAll(b));

bool _mapEquals<K, V>(Map<K, V> a, Map<K, V> b) {
  if (identical(a, b)) {
    return true;
  }
  if (a.length != b.length) {
    return false;
  }
  for (final entry in a.entries) {
    if (!b.containsKey(entry.key) || b[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}
