import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_repository.dart';
import 'package:yazykoved_mobile/features/auth/presentation/auth_cubit.dart';
import 'package:yazykoved_mobile/features/auth/presentation/auth_state.dart';

UserDomainModel _makeUser({
  String id = '018f0000-0000-7000-8000-000000000001',
  String email = 'user@example.com',
  List<String> interests = const ['daily'],
}) => UserDomainModel.createNew(
  id: id,
  email: email,
  displayName: 'Анна',
  nativeLanguage: 'ru',
  targetLanguage: 'en',
  interests: interests,
);

AuthSession _makeSession({
  String id = '018f0000-0000-7000-8000-000000000001',
  String email = 'user@example.com',
  List<String> interests = const ['daily'],
}) => AuthSession(
  accessToken: 'access-token-1',
  refreshToken: 'refresh-token-1',
  tokenType: 'bearer',
  expiresInSeconds: 3600,
  user: _makeUser(id: id, email: email, interests: interests),
);

final class _FakeAuthSessionCoordinator() implements AuthSessionCoordinator {
  final List<({String event, bool openPlacement})> events = [];

  @override
  void clearOpenPlacement() {
    events.add((event: 'clearOpenPlacement', openPlacement: false));
  }

  @override
  void markAuthenticated({bool openPlacement = false}) {
    events.add((event: 'markAuthenticated', openPlacement: openPlacement));
  }

  @override
  void markLoggedOut() {
    events.add((event: 'markLoggedOut', openPlacement: false));
  }
}

final class _FakeAuthRepository() implements AuthRepository {
  final List<({String email, String password})> loginCalls = [];
  final List<
    ({
      String email,
      String password,
      String displayName,
      List<AuthInterest> interests,
      String? idempotencyKey,
    })
  >
  registerCalls = [];
  int logoutCalls = 0;
  int deleteAccountCalls = 0;

  Future<Result<AuthSession, AppFailure>> Function({
    required String email,
    required String password,
  })?
  onLogin;

  Future<Result<AuthSession, AppFailure>> Function({
    required String email,
    required String password,
    required String displayName,
    required List<AuthInterest> interests,
    required String nativeLanguage,
    required String targetLanguage,
    required String? idempotencyKey,
  })?
  onRegister;

  Future<Result<void, AppFailure>> Function()? onLogout;
  Future<Result<void, AppFailure>> Function()? onDeleteAccount;
  Future<Result<OAuthAuthResult, AppFailure>> Function(
    OAuthProviderKind provider,
    List<AuthInterest> interests,
  )?
  onOAuthSignIn;
  final List<OAuthProviderKind> oauthCalls = [];

  @override
  Future<Result<OAuthAuthResult, AppFailure>> signInWithProvider(
    OAuthProviderKind provider, {
    List<AuthInterest> interests = const [],
    String nativeLanguage = 'ru',
    String targetLanguage = 'en',
  }) {
    oauthCalls.add(provider);
    final handler = onOAuthSignIn;
    if (handler != null) {
      return handler(provider, interests);
    }
    return Future<Result<OAuthAuthResult, AppFailure>>.value(
      Ok(
        OAuthAuthResult(
          session: _makeSession(email: '${provider.wireValue}@example.com'),
          isNewUser: false,
        ),
      ),
    );
  }

  @override
  Future<Result<AuthSession, AppFailure>> login({
    required String email,
    required String password,
  }) {
    loginCalls.add((email: email, password: password));
    final handler = onLogin;
    if (handler != null) {
      return handler(email: email, password: password);
    }
    return Future<Result<AuthSession, AppFailure>>.value(
      Ok(_makeSession(email: email)),
    );
  }

  @override
  Future<Result<AuthSession, AppFailure>> register({
    required String email,
    required String password,
    required String displayName,
    required List<AuthInterest> interests,
    String nativeLanguage = 'ru',
    String targetLanguage = 'en',
    String? idempotencyKey,
  }) {
    registerCalls.add((
      email: email,
      password: password,
      displayName: displayName,
      interests: interests,
      idempotencyKey: idempotencyKey,
    ));
    final handler = onRegister;
    if (handler != null) {
      return handler(
        email: email,
        password: password,
        displayName: displayName,
        interests: interests,
        nativeLanguage: nativeLanguage,
        targetLanguage: targetLanguage,
        idempotencyKey: idempotencyKey,
      );
    }
    return Future<Result<AuthSession, AppFailure>>.value(
      Ok(
        _makeSession(
          email: email,
          interests: [for (final item in interests) item.wireValue],
        ),
      ),
    );
  }

  @override
  Future<Result<UserDomainModel, AppFailure>> fetchMe() async =>
      Ok(_makeUser());

  @override
  Future<Result<UserDomainModel?, AppFailure>> readCachedUser() async =>
      Ok(_makeUser());

  @override
  Future<Result<void, AppFailure>> logout() {
    logoutCalls += 1;
    final handler = onLogout;
    if (handler != null) {
      return handler();
    }
    return Future<Result<void, AppFailure>>.value(
      const Ok<void, AppFailure>(null),
    );
  }

  @override
  Future<Result<void, AppFailure>> deleteAccount() {
    deleteAccountCalls += 1;
    final handler = onDeleteAccount;
    if (handler != null) {
      return handler();
    }
    return Future<Result<void, AppFailure>>.value(
      const Ok<void, AppFailure>(null),
    );
  }
}

void main() {
  late _FakeAuthRepository repo;
  late _FakeAuthSessionCoordinator coordinator;
  late int clockMs;
  late UuidV7 uuidV7;

  setUp(() {
    repo = _FakeAuthRepository();
    coordinator = _FakeAuthSessionCoordinator();
    clockMs = 1750000000000;
    uuidV7 = UuidV7(nowMsProvider: () => clockMs++);
  });

  AuthCubit buildCubit() => AuthCubit(
    authRepository: repo,
    sessionCoordinator: coordinator,
    uuidV7: uuidV7,
  );

  group('AuthCubit validation', () {
    blocTest<AuthCubit, AuthState>(
      'emits inline email and password errors without calling repository on invalid login input',
      build: buildCubit,
      act: (cubit) async {
        cubit
          ..updateEmail('bad-email')
          ..updatePassword('1234567');
        await cubit.submit();
      },
      expect: () => [
        const AuthFormState(email: 'bad-email'),
        const AuthFormState(email: 'bad-email', password: '1234567'),
        const AuthFormState(
          email: 'bad-email',
          password: '1234567',
          fieldErrors: <String, String>{
            'email': 'Проверьте формат электронной почты.',
            'password': 'Пароль должен содержать от 8 до 128 символов.',
          },
        ),
      ],
      verify: (_) {
        expect(repo.loginCalls, isEmpty);
      },
    );

    blocTest<AuthCubit, AuthState>(
      'validates empty email, too-long password, and invalid displayName on register',
      build: buildCubit,
      act: (cubit) async {
        cubit
          ..switchMode(AuthMode.register)
          ..updateEmail('   ')
          ..updatePassword('x' * 129)
          ..updateDisplayName('   ');
        await cubit.submit();

        cubit.updateDisplayName('А' * 121);
        await cubit.submit();
      },
      verify: (cubit) {
        expect(repo.registerCalls, isEmpty);
        final state = cubit.state;
        expect(state, isA<AuthFormState>());
        if (state case final AuthFormState form) {
          expect(form.fieldErrors['email'], 'Введите электронную почту.');
          expect(
            form.fieldErrors['password'],
            'Пароль должен содержать от 8 до 128 символов.',
          );
          expect(
            form.fieldErrors['display_name'],
            'Имя не должно превышать 120 символов.',
          );
        }
      },
    );
  });

  group('AuthCubit login and register flows', () {
    final loginSession = _makeSession(email: 'ivan@example.com');

    blocTest<AuthCubit, AuthState>(
      'login success emits AuthAuthenticated(openPlacement: false) and notifies coordinator',
      build: () {
        repo.onLogin = ({required email, required password}) async =>
            Ok(loginSession);
        return buildCubit();
      },
      act: (cubit) async {
        cubit
          ..updateEmail('  ivan@example.com  ')
          ..updatePassword('strong-pass-1');
        await cubit.submit();
      },
      expect: () => [
        const AuthFormState(email: '  ivan@example.com  '),
        const AuthFormState(
          email: '  ivan@example.com  ',
          password: 'strong-pass-1',
        ),
        const AuthFormState(
          email: '  ivan@example.com  ',
          password: 'strong-pass-1',
          isSubmitting: true,
        ),
        AuthAuthenticated(loginSession, openPlacement: false),
      ],
      verify: (_) {
        expect(repo.loginCalls.length, 1);
        expect(repo.loginCalls.first.email, 'ivan@example.com');
        expect(coordinator.events, [
          (event: 'markAuthenticated', openPlacement: false),
        ]);
      },
    );

    test(
      'register emits AuthRegistrationPrompt and routes to placement or learn',
      () async {
        final session = _makeSession(
          email: 'new@example.com',
          interests: const ['travel', 'science'],
        );
        repo.onRegister = ({
          required email,
          required password,
          required displayName,
          required interests,
          required nativeLanguage,
          required targetLanguage,
          required idempotencyKey,
        }) async => Ok(session);

        final cubit1 = buildCubit()
          ..switchMode(AuthMode.register)
          ..updateDisplayName('  Мария ')
          ..updateEmail('new@example.com')
          ..updatePassword('password123')
          ..toggleInterest(AuthInterest.travel)
          ..toggleInterest(AuthInterest.science);
        await cubit1.submit();

        expect(cubit1.state, AuthRegistrationPrompt(session));
        expect(repo.registerCalls.length, 1);
        expect(repo.registerCalls.first.displayName, 'Мария');
        expect(repo.registerCalls.first.interests, [
          AuthInterest.travel,
          AuthInterest.science,
        ]);
        expect(
          UuidV7.isValid(repo.registerCalls.first.idempotencyKey ?? ''),
          isTrue,
        );
        expect(coordinator.events, isEmpty);

        cubit1.startPlacementAfterRegistration();
        expect(cubit1.state, AuthAuthenticated(session, openPlacement: true));
        expect(coordinator.events, [
          (event: 'markAuthenticated', openPlacement: true),
        ]);
        await cubit1.close();

        final coordinator2 = _FakeAuthSessionCoordinator();
        final cubit2 =
            AuthCubit(
                authRepository: repo,
                sessionCoordinator: coordinator2,
                uuidV7: uuidV7,
              )
              ..switchMode(AuthMode.register)
              ..updateDisplayName('Олег')
              ..updateEmail('oleg@example.com')
              ..updatePassword('password123');
        await cubit2.submit();

        expect(cubit2.state, AuthRegistrationPrompt(session));
        cubit2.skipPlacementToLearn();
        expect(cubit2.state, AuthAuthenticated(session, openPlacement: false));
        expect(coordinator2.events, [
          (event: 'markAuthenticated', openPlacement: false),
        ]);
        await cubit2.close();
      },
    );

    test('register retry reuses exact UUIDv7 key and editing email or interests resets it', () async {
      var attempt = 0;
      repo.onRegister =
          ({
            required email,
            required password,
            required displayName,
            required interests,
            required nativeLanguage,
            required targetLanguage,
            required idempotencyKey,
          }) async {
            attempt += 1;
            if (attempt <= 2) {
              return const Err(
                AppFailure(
                  errorCode: 'RATE_LIMIT_EXCEEDED',
                  clientAction: ClientAction.showBanner,
                  uiMessageRu: 'Слишком много запросов.',
                  httpStatus: 429,
                  retryable: true,
                ),
              );
            }
            return Ok(_makeSession(email: email));
          };

      final cubit = buildCubit()
        ..switchMode(AuthMode.register)
        ..updateDisplayName('Мария')
        ..updateEmail('retry@example.com')
        ..updatePassword('password123')
        ..toggleInterest(AuthInterest.daily);
      addTearDown(cubit.close);

      await cubit.submit();
      final firstKey = repo.registerCalls[0].idempotencyKey;
      expect(firstKey, isNotNull);
      expect(UuidV7.isValid(firstKey ?? ''), isTrue);

      await cubit.submit();
      final secondKey = repo.registerCalls[1].idempotencyKey;
      expect(secondKey, firstKey);

      cubit.updateEmail('edited@example.com');
      await cubit.submit();
      final thirdKey = repo.registerCalls[2].idempotencyKey;
      expect(thirdKey, isNotNull);
      expect(thirdKey, isNot(firstKey));

      attempt = 0;
      final cubit2 = buildCubit()
        ..switchMode(AuthMode.register)
        ..updateDisplayName('Мария')
        ..updateEmail('retry2@example.com')
        ..updatePassword('password123')
        ..toggleInterest(AuthInterest.culture);
      addTearDown(cubit2.close);

      await cubit2.submit();
      final keyBeforeInterestChange = repo.registerCalls[3].idempotencyKey;
      cubit2.toggleInterest(AuthInterest.business);
      await cubit2.submit();
      final keyAfterInterestChange = repo.registerCalls[4].idempotencyKey;
      expect(keyAfterInterestChange, isNot(keyBeforeInterestChange));
    });
  });

  group('AuthCubit error mapping and lifecycle', () {
    test('maps AUTH_EMAIL_ALREADY_EXISTS, AUTH_INVALID_CREDENTIALS, VALIDATION_ERROR, and banner failures', () async {
      final cubit = buildCubit()
        ..switchMode(AuthMode.register)
        ..updateDisplayName('Анна')
        ..updateEmail('taken@example.com')
        ..updatePassword('password123');
      addTearDown(cubit.close);

      repo.onRegister =
          ({
            required email,
            required password,
            required displayName,
            required interests,
            required nativeLanguage,
            required targetLanguage,
            required idempotencyKey,
          }) async => const Err(
            AppFailure(
              errorCode: 'AUTH_EMAIL_ALREADY_EXISTS',
              clientAction: ClientAction.showInline,
              uiMessageRu: 'Аккаунт с такой электронной почтой уже существует.',
              httpStatus: 409,
            ),
          );

      await cubit.submit();
      expect(
        (cubit.state as AuthFormState).fieldErrors['email'],
        'Аккаунт с такой электронной почтой уже существует.',
      );
      expect((cubit.state as AuthFormState).bannerFailure, isNull);

      cubit.switchMode(AuthMode.login);
      repo.onLogin = ({required email, required password}) async => const Err(
        AppFailure(
          errorCode: 'AUTH_INVALID_CREDENTIALS',
          clientAction: ClientAction.showInline,
          uiMessageRu: 'Неверная электронная почта или пароль.',
          httpStatus: 401,
        ),
      );
      await cubit.submit();
      expect(
        (cubit.state as AuthFormState).fieldErrors['_form'],
        'Неверная электронная почта или пароль.',
      );
      expect((cubit.state as AuthFormState).bannerFailure, isNull);

      repo.onLogin = ({required email, required password}) async => Err(
        AppFailure.validation(
          details: const <ErrorDetail>[
            ErrorDetail(field: 'body.email', issue: 'Неверный адрес'),
            ErrorDetail(field: 'password', issue: 'Слишком простой пароль'),
          ],
        ),
      );
      await cubit.submit();
      expect((cubit.state as AuthFormState).fieldErrors, <String, String>{
        'email': 'Неверный адрес',
        'password': 'Слишком простой пароль',
      });

      const rateLimit = AppFailure(
        errorCode: 'RATE_LIMIT_EXCEEDED',
        clientAction: ClientAction.showBanner,
        uiMessageRu: 'Слишком много запросов. Повторите попытку через минуту.',
        httpStatus: 429,
        retryable: true,
      );
      repo.onLogin = ({required email, required password}) async =>
          const Err(rateLimit);
      await cubit.submit();
      expect((cubit.state as AuthFormState).bannerFailure, rateLimit);
      cubit.clearBannerFailure();
      expect((cubit.state as AuthFormState).bannerFailure, isNull);

      const dbDown = AppFailure(
        errorCode: 'DATABASE_UNAVAILABLE',
        clientAction: ClientAction.queueRetry,
        uiMessageRu: 'База данных временно недоступна.',
        httpStatus: 503,
        retryable: true,
      );
      repo.onLogin = ({required email, required password}) async =>
          const Err(dbDown);
      await cubit.submit();
      expect((cubit.state as AuthFormState).bannerFailure, dbDown);
      cubit.clearBannerFailure();
      expect((cubit.state as AuthFormState).bannerFailure, isNull);

      const forceLogout = AppFailure(
        errorCode: 'AUTH_TOKEN_INVALID',
        clientAction: ClientAction.forceLogout,
        uiMessageRu: 'Сессия недействительна.',
        httpStatus: 401,
      );
      repo.onLogin = ({required email, required password}) async =>
          const Err(forceLogout);
      await cubit.submit();
      expect((cubit.state as AuthFormState).bannerFailure, forceLogout);
    });

    test('logout and deleteAccount invoke markLoggedOut and isClosed prevents emit after close', () async {
      final cubit = buildCubit();
      await cubit.logout();
      expect(repo.logoutCalls, 1);
      expect(cubit.state, const AuthFormState());
      expect(coordinator.events, [
        (event: 'markLoggedOut', openPlacement: false),
      ]);

      coordinator.events.clear();
      await cubit.deleteAccount();
      expect(repo.deleteAccountCalls, 1);
      expect(coordinator.events, [
        (event: 'markLoggedOut', openPlacement: false),
      ]);

      coordinator.events.clear();
      repo.onDeleteAccount = () async => const Err(
        AppFailure(
          errorCode: 'USER_NOT_FOUND',
          clientAction: ClientAction.forceLogout,
          uiMessageRu: 'Профиль не найден.',
          httpStatus: 404,
        ),
      );
      await cubit.deleteAccount();
      expect(coordinator.events, [
        (event: 'markLoggedOut', openPlacement: false),
      ]);

      const serverError = AppFailure(
        errorCode: 'INTERNAL_SERVER_ERROR',
        clientAction: ClientAction.showBanner,
        uiMessageRu: 'Ошибка сервера.',
        httpStatus: 500,
      );
      repo.onDeleteAccount = () async => const Err(serverError);
      coordinator.events.clear();
      await cubit.deleteAccount();
      expect(coordinator.events, isEmpty);
      expect((cubit.state as AuthFormState).bannerFailure, serverError);
      await cubit.close();

      final completer = Completer<Result<AuthSession, AppFailure>>();
      final slowRepo = _FakeAuthRepository()
        ..onLogin = ({required email, required password}) => completer.future;
      final slowCoordinator = _FakeAuthSessionCoordinator();
      final slowCubit =
          AuthCubit(
              authRepository: slowRepo,
              sessionCoordinator: slowCoordinator,
              uuidV7: uuidV7,
            )
            ..updateEmail('user@example.com')
            ..updatePassword('password123');

      final pendingSubmit = slowCubit.submit();
      await slowCubit.close();
      completer.complete(Ok(_makeSession()));
      await pendingSubmit;

      expect(slowCoordinator.events, isEmpty);
    });
  });
}
