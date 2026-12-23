import 'dart:async';
import 'dart:developer' as developer;

import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/client_action.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class const ErrorBannerState({
  final AppFailure? activeBanner,
  final Map<String, String> inlineFieldErrors = const {},
  final bool isOffline = false,
  final bool isSyncing = false,
}) {
  ErrorBannerState copyWith({
    AppFailure? activeBanner,
    bool clearBanner = false,
    Map<String, String>? inlineFieldErrors,
    bool? isOffline,
    bool? isSyncing,
  }) => ErrorBannerState(
    activeBanner: clearBanner ? null : (activeBanner ?? this.activeBanner),
    inlineFieldErrors: inlineFieldErrors ?? this.inlineFieldErrors,
    isOffline: isOffline ?? this.isOffline,
    isSyncing: isSyncing ?? this.isSyncing,
  );
}

final class ErrorBannerController({
  final void Function()? onForceLogout,
  final Duration bannerDuration = const Duration(milliseconds: 4000),
}) extends ChangeNotifier {
  ErrorBannerState _state = const ErrorBannerState();
  Timer? _dismissTimer;

  ErrorBannerState get state => _state;

  void present(AppFailure failure, {bool triggerForceLogout = true}) {
    switch (failure.clientAction) {
      case ClientAction.none:
        developer.log(
          'Ignored client action error=${failure.errorCode} traceId=${failure.traceId ?? '-'}',
          name: 'ErrorBannerController',
        );
      case ClientAction.refreshToken:
        return;
      case ClientAction.forceLogout:
        if (_state.activeBanner?.clientAction == ClientAction.forceLogout &&
            _state.activeBanner?.errorCode == failure.errorCode) {
          return;
        }
        if (triggerForceLogout) {
          onForceLogout?.call();
        }
        _showTopBanner(failure);
      case ClientAction.showInline:
        final errors = <String, String>{};
        for (final detail in failure.details) {
          errors[detail.field] = detail.issue;
        }
        if (errors.isEmpty) {
          errors['_form'] = failure.uiMessageRu;
        }
        _state = _state.copyWith(inlineFieldErrors: Map.unmodifiable(errors));
        notifyListeners();
      case ClientAction.showBanner:
        _showTopBanner(failure);
      case ClientAction.queueRetry:
        _state = _state.copyWith(isOffline: true);
        notifyListeners();
    }
  }

  void presentForeground(AppFailure failure, {bool triggerForceLogout = true}) {
    if (failure.clientAction == ClientAction.queueRetry) {
      present(
        AppFailure(
          errorCode: failure.errorCode,
          clientAction: ClientAction.showBanner,
          uiMessageRu: failure.uiMessageRu,
          uiMessageEn: failure.uiMessageEn,
          message: failure.message,
          details: failure.details,
          traceId: failure.traceId,
          httpStatus: failure.httpStatus,
          retryable: failure.retryable,
        ),
        triggerForceLogout: triggerForceLogout,
      );
      return;
    }
    present(failure, triggerForceLogout: triggerForceLogout);
  }

  void _showTopBanner(AppFailure failure) {
    _dismissTimer?.cancel();
    _state = _state.copyWith(activeBanner: failure);
    notifyListeners();
    _dismissTimer = Timer(bannerDuration, dismissBanner);
  }

  void dismissBanner() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    if (_state.activeBanner == null) {
      return;
    }
    _state = _state.copyWith(clearBanner: true);
    notifyListeners();
  }

  void clearInlineErrors([String? field]) {
    if (_state.inlineFieldErrors.isEmpty) {
      return;
    }
    if (field == null) {
      _state = _state.copyWith(inlineFieldErrors: const {});
      notifyListeners();
      return;
    }
    if (!_state.inlineFieldErrors.containsKey(field)) {
      return;
    }
    final next = Map<String, String>.of(_state.inlineFieldErrors)
      ..remove(field);
    _state = _state.copyWith(inlineFieldErrors: Map.unmodifiable(next));
    notifyListeners();
  }

  void setNetworkStatus({bool? isOffline, bool? isSyncing}) {
    final nextOffline = isOffline ?? _state.isOffline;
    final nextSyncing = isSyncing ?? _state.isSyncing;
    if (nextOffline == _state.isOffline && nextSyncing == _state.isSyncing) {
      return;
    }
    _state = _state.copyWith(isOffline: nextOffline, isSyncing: nextSyncing);
    notifyListeners();
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    super.dispose();
  }
}

final class const InlineFieldError({required final String message, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Padding(
        padding: EdgeInsets.only(top: 1),
        child: Icon(AppIcons.warningCircle, size: 16, color: AppColors.danger),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          message,
          style: AppTypography.caption.copyWith(color: AppColors.danger),
        ),
      ),
    ],
  );
}

final class const _ErrorBannerScope({
  required final ErrorBannerController controller,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(covariant _ErrorBannerScope oldWidget) =>
      controller != oldWidget.controller;
}

final class const ErrorBannerHost({
  required final ErrorBannerController controller,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  static ErrorBannerController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_ErrorBannerScope>()
      ?.controller;

  @override
  Widget build(BuildContext context) => _ErrorBannerScope(
    controller: controller,
    child: Stack(
      children: [
        child,
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final banner = controller.state.activeBanner;
            if (banner == null) {
              return const SizedBox.shrink();
            }
            final closeLabel = Localizations.of<AppLocalizations>(
              context,
              AppLocalizations,
            )?.actionClose;
            final langCode =
                Localizations.maybeLocaleOf(context)?.languageCode ?? 'ru';
            return Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Semantics(
                    liveRegion: true,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.dangerTint,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.danger),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
                        child: Row(
                          children: [
                            const Icon(
                              AppIcons.warningCircle,
                              size: 20,
                              color: AppColors.danger,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                banner.localizedMessage(langCode),
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.inkPrimary,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 48,
                              height: 48,
                              child: Semantics(
                                label: closeLabel,
                                button: true,
                                child: Material(
                                  type: MaterialType.transparency,
                                  child: IconButton(
                                    onPressed: controller.dismissBanner,
                                    icon: const Icon(
                                      AppIcons.x,
                                      size: 20,
                                      color: AppColors.inkPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    ),
  );
}
