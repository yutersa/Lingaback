import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_repository.dart';
import 'package:yazykoved_mobile/features/auth/presentation/auth_state.dart';

final class AuthCubit({
  required final AuthRepository authRepository,
  required final AuthSessionCoordinator sessionCoordinator,
  UuidV7? uuidV7,
}) extends Cubit<AuthState> {
  this : super(const AuthFormState());

  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static const Set<String> _formFieldKeys = {
    'email',
    'password',
    'display_name',
    'interests',
  };

  final UuidV7 _uuidV7 = uuidV7 ?? UuidV7();

  void switchMode(AuthMode mode) {
    if (state case final AuthFormState form) {
      if (form.isSubmitting || form.mode == mode) {
        return;
      }
      emit(
        form.copyWith(
          mode: mode,
          fieldErrors: const {},
          clearBannerFailure: true,
          clearPendingRegisterIdempotencyKey: true,
        ),
      );
    }
  }

  void updateEmail(String value) {
    if (state case final AuthFormState form) {
      if (form.isSubmitting) {
        return;
      }
      emit(
        form.copyWith(
          email: value,
          fieldErrors: _withoutFieldErrors(form.fieldErrors, const [
            'email',
            '_form',
          ]),
          clearBannerFailure: true,
          clearPendingRegisterIdempotencyKey: true,
        ),
      );
    }
  }

  void updatePassword(String value) {
    if (state case final AuthFormState form) {
      if (form.isSubmitting) {
        return;
      }
      emit(
        form.copyWith(
          password: value,
          fieldErrors: _withoutFieldErrors(form.fieldErrors, const [
            'password',
            '_form',
          ]),
          clearBannerFailure: true,
          clearPendingRegisterIdempotencyKey: true,
        ),
      );
    }
  }

  void updateDisplayName(String value) {
    if (state case final AuthFormState form) {
      if (form.isSubmitting) {
        return;
      }
      emit(
        form.copyWith(
          displayName: value,
          fieldErrors: _withoutFieldErrors(form.fieldErrors, const [
            'display_name',
            '_form',
          ]),
          clearBannerFailure: true,
          clearPendingRegisterIdempotencyKey: true,
        ),
      );
    }
  }

  void toggleInterest(AuthInterest interest) {
    if (state case final AuthFormState form) {
      if (form.isSubmitting) {
        return;
      }
      final nextInterests = Set<AuthInterest>.of(form.selectedInterests);
      if (!nextInterests.remove(interest)) {
        nextInterests.add(interest);
      }
      emit(
        form.copyWith(
          selectedInterests: Set<AuthInterest>.unmodifiable(nextInterests),
          fieldErrors: _withoutFieldErrors(form.fieldErrors, const [
            'interests',
            '_form',
          ]),
          clearBannerFailure: true,
          clearPendingRegisterIdempotencyKey: true,
        ),
      );
    }
  }

  void toggleObscurePassword() {
    if (state case final AuthFormState form) {
      emit(form.copyWith(obscurePassword: !form.obscurePassword));
    }
  }

  void clearBannerFailure() {
    if (state case final AuthFormState form when form.bannerFailure != null) {
      emit(form.copyWith(clearBannerFailure: true));
    }
  }

  Future<void> submit({
    String emailEmptyMessage = 'Введите электронную почту.',
    String emailInvalidMessage = 'Проверьте формат электронной почты.',
    String passwordLengthMessage =
        'Пароль должен содержать от 8 до 128 символов.',
    String displayNameEmptyMessage = 'Введите ваше имя.',
    String displayNameLengthMessage = 'Имя не должно превышать 120 символов.',
  }) async {
    if (state case final AuthFormState form) {
      if (form.isSubmitting) {
        return;
      }

      final trimmedEmail = form.email.trim();
      final trimmedName = form.displayName.trim();
      final validationErrors = <String, String>{};

      if (trimmedEmail.isEmpty) {
        validationErrors['email'] = emailEmptyMessage;
      } else if (trimmedEmail.length > 255 ||
          !_emailPattern.hasMatch(trimmedEmail)) {
        validationErrors['email'] = emailInvalidMessage;
      }

      if (form.password.length < 8 || form.password.length > 128) {
        validationErrors['password'] = passwordLengthMessage;
      }

      if (form.mode == AuthMode.register) {
        if (trimmedName.isEmpty) {
          validationErrors['display_name'] = displayNameEmptyMessage;
        } else if (trimmedName.length > 120) {
          validationErrors['display_name'] = displayNameLengthMessage;
        }
      }

      if (validationErrors.isNotEmpty) {
        emit(
          form.copyWith(
            fieldErrors: Map<String, String>.unmodifiable(validationErrors),
            clearBannerFailure: true,
          ),
        );
        return;
      }

      if (form.mode == AuthMode.login) {
        emit(
          form.copyWith(
            isSubmitting: true,
            fieldErrors: const {},
            clearBannerFailure: true,
          ),
        );
        final result = await authRepository.login(
          email: trimmedEmail,
          password: form.password,
        );
        if (isClosed) {
          return;
        }
        switch (result) {
          case Ok(value: final session):
            emit(AuthAuthenticated(session, openPlacement: false));
            sessionCoordinator.markAuthenticated();
          case Err(:final failure):
            _emitFailure(form, failure);
        }
        return;
      }

      final idempotencyKey =
          form.pendingRegisterIdempotencyKey ?? _uuidV7.generate();
      final submittingForm = form.copyWith(
        isSubmitting: true,
        fieldErrors: const {},
        clearBannerFailure: true,
        pendingRegisterIdempotencyKey: idempotencyKey,
      );
      emit(submittingForm);

      final result = await authRepository.register(
        email: trimmedEmail,
        password: form.password,
        displayName: trimmedName,
        interests: form.selectedInterests.toList(growable: false),
        idempotencyKey: idempotencyKey,
      );
      if (isClosed) {
        return;
      }
      switch (result) {
        case Ok(value: final session):
          emit(AuthRegistrationPrompt(session));
        case Err(:final failure):
          _emitFailure(submittingForm, failure);
      }
    }
  }

  Future<void> signInWithProvider(OAuthProviderKind provider) async {
    if (state case final AuthFormState form) {
      if (form.isSubmitting) {
        return;
      }
      emit(
        form.copyWith(
          isSubmitting: true,
          fieldErrors: const {},
          clearBannerFailure: true,
        ),
      );
      final result = await authRepository.signInWithProvider(
        provider,
        interests: form.selectedInterests.toList(growable: false),
      );
      if (isClosed) {
        return;
      }
      switch (result) {
        case Ok(value: final oauthResult):
          if (oauthResult.isNewUser) {
            emit(AuthRegistrationPrompt(oauthResult.session));
          } else {
            emit(AuthAuthenticated(oauthResult.session, openPlacement: false));
            sessionCoordinator.markAuthenticated();
          }
        case Err(:final failure):
          _emitFailure(form, failure);
      }
    }
  }

  void startPlacementAfterRegistration() {
    if (state case AuthRegistrationPrompt(:final session)) {
      emit(AuthAuthenticated(session, openPlacement: true));
      sessionCoordinator.markAuthenticated(openPlacement: true);
    }
  }

  void skipPlacementToLearn() {
    if (state case AuthRegistrationPrompt(:final session)) {
      emit(AuthAuthenticated(session, openPlacement: false));
      sessionCoordinator.markAuthenticated();
    }
  }

  Future<void> logout() async {
    if (state case final AuthFormState form) {
      emit(form.copyWith(isSubmitting: true, clearBannerFailure: true));
    }
    await authRepository.logout();
    if (isClosed) {
      return;
    }
    emit(const AuthFormState());
    sessionCoordinator.markLoggedOut();
  }

  Future<void> deleteAccount() async {
    if (state case final AuthFormState form) {
      emit(form.copyWith(isSubmitting: true, clearBannerFailure: true));
    }
    final result = await authRepository.deleteAccount();
    if (isClosed) {
      return;
    }
    switch (result) {
      case Ok():
        emit(const AuthFormState());
        sessionCoordinator.markLoggedOut();
      case Err(:final failure):
        if (failure.clientAction == ClientAction.forceLogout) {
          emit(const AuthFormState());
          sessionCoordinator.markLoggedOut();
          return;
        }
        if (state case final AuthFormState form) {
          emit(form.copyWith(isSubmitting: false, bannerFailure: failure));
        } else {
          emit(AuthFormState(bannerFailure: failure));
        }
    }
  }

  void _emitFailure(AuthFormState baseForm, AppFailure failure) {
    final inlineErrors = <String, String>{};
    if (failure.errorCode == 'AUTH_EMAIL_ALREADY_EXISTS') {
      for (final detail in failure.details) {
        _addInlineDetail(inlineErrors, detail);
      }
      inlineErrors.putIfAbsent('email', () => failure.uiMessageRu);
      emit(
        baseForm.copyWith(
          isSubmitting: false,
          fieldErrors: Map<String, String>.unmodifiable(inlineErrors),
          clearBannerFailure: true,
        ),
      );
      return;
    }

    if (failure.errorCode == 'AUTH_INVALID_CREDENTIALS') {
      inlineErrors['_form'] = failure.uiMessageRu;
      emit(
        baseForm.copyWith(
          isSubmitting: false,
          fieldErrors: Map<String, String>.unmodifiable(inlineErrors),
          clearBannerFailure: true,
        ),
      );
      return;
    }

    if (failure.errorCode == 'VALIDATION_ERROR' ||
        failure.clientAction == ClientAction.showInline) {
      for (final detail in failure.details) {
        _addInlineDetail(inlineErrors, detail);
      }
      if (inlineErrors.isEmpty) {
        inlineErrors['_form'] = failure.uiMessageRu;
      }
      emit(
        baseForm.copyWith(
          isSubmitting: false,
          fieldErrors: Map<String, String>.unmodifiable(inlineErrors),
          clearBannerFailure: true,
        ),
      );
      return;
    }

    if (failure.clientAction == ClientAction.none ||
        failure.clientAction == ClientAction.refreshToken) {
      emit(
        baseForm.copyWith(
          isSubmitting: false,
          fieldErrors: const {},
          clearBannerFailure: true,
        ),
      );
      return;
    }

    emit(
      baseForm.copyWith(
        isSubmitting: false,
        fieldErrors: const {},
        bannerFailure: failure,
      ),
    );
  }

  static void _addInlineDetail(
    Map<String, String> inlineErrors,
    ErrorDetail detail,
  ) {
    final fieldKey = detail.field.split('.').last;
    if (_formFieldKeys.contains(fieldKey)) {
      inlineErrors[fieldKey] = detail.issue;
      return;
    }
    final existing = inlineErrors['_form'];
    inlineErrors['_form'] = existing == null || existing.isEmpty
        ? detail.issue
        : '$existing\n${detail.issue}';
  }

  static Map<String, String> _withoutFieldErrors(
    Map<String, String> current,
    List<String> keysToRemove,
  ) {
    if (current.isEmpty) {
      return const {};
    }
    final next = Map<String, String>.of(current);
    for (final key in keysToRemove) {
      next.remove(key);
    }
    return next.isEmpty ? const {} : Map<String, String>.unmodifiable(next);
  }
}
