import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/auth/presentation/auth_cubit.dart';
import 'package:yazykoved_mobile/features/auth/presentation/auth_state.dart';
import 'package:yazykoved_mobile/features/trial/domain/guest_trial_models.dart';

final class const AuthPage({
  final ErrorBannerController? errorBannerController,
  final bool? showVkAuth,
  final GuestTrialStore? guestTrialStore,
  final VoidCallback? onStartGuestTrial,
  super.key,
}) extends StatefulWidget {
  static const bool _vkAuthEnabledByEnv = bool.fromEnvironment(
    'ENABLE_VK_AUTH',
  );

  @override
  State<AuthPage> createState() => _AuthPageState();
}

final class _AuthPageState() extends State<AuthPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _displayNameController = TextEditingController();
  GuestTrialResult? _lastTrialResult;

  @override
  void initState() {
    super.initState();
    unawaited(_loadTrialResult());
  }

  Future<void> _loadTrialResult() async {
    GuestTrialStore? store = widget.guestTrialStore;
    if (store == null) {
      try {
        store = context.read<GuestTrialStore>();
      } on Object {
        store = null;
      }
    }
    if (store == null) {
      return;
    }
    final result = await store.readLastResult();
    if (!mounted || result == null) {
      return;
    }
    setState(() => _lastTrialResult = result);
  }

  late final Listenable _formControllersListenable = Listenable.merge([
    _emailController,
    _passwordController,
    _displayNameController,
  ]);

  bool _canSubmit(AuthFormState form) {
    final isRegister = form.mode == AuthMode.register;
    final emailValue = _emailController.text.isNotEmpty
        ? _emailController.text
        : form.email;
    final passwordValue = _passwordController.text.isNotEmpty
        ? _passwordController.text
        : form.password;
    final displayNameValue = _displayNameController.text.isNotEmpty
        ? _displayNameController.text
        : form.displayName;
    return !form.isSubmitting &&
        emailValue.trim().isNotEmpty &&
        passwordValue.isNotEmpty &&
        (!isRegister || displayNameValue.trim().isNotEmpty);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    final l10n = context.l10n;
    unawaited(
      context.read<AuthCubit>().submit(
        emailEmptyMessage: l10n.authValidationEmailEmpty,
        emailInvalidMessage: l10n.authValidationEmailInvalid,
        passwordLengthMessage: l10n.authValidationPasswordLength,
        displayNameEmptyMessage: l10n.authValidationDisplayNameEmpty,
        displayNameLengthMessage: l10n.authValidationDisplayNameLength,
      ),
    );
  }

  String _interestLabel(BuildContext context, AuthInterest interest) {
    final l10n = context.l10n;
    return switch (interest) {
      AuthInterest.daily => l10n.authInterestDaily,
      AuthInterest.travel => l10n.authInterestTravel,
      AuthInterest.business => l10n.authInterestBusiness,
      AuthInterest.culture => l10n.authInterestCulture,
      AuthInterest.science => l10n.authInterestScience,
    };
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<AuthCubit, AuthState>(
        listenWhen: (previous, current) {
          final prevBanner = previous is AuthFormState
              ? previous.bannerFailure
              : null;
          final currBanner = current is AuthFormState
              ? current.bannerFailure
              : null;
          return prevBanner != currBanner && currBanner != null;
        },
        listener: (context, state) {
          if (state case AuthFormState(:final bannerFailure?)) {
            final bannerController =
                widget.errorBannerController ??
                ErrorBannerHost.maybeOf(context);
            bannerController?.presentForeground(bannerFailure);
            context.read<AuthCubit>().clearBannerFailure();
          }
        },
      ),
      BlocListener<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state case final AuthFormState form) {
            if (form.email.isEmpty && _emailController.text.isNotEmpty) {
              _emailController.clear();
            }
            if (form.password.isEmpty && _passwordController.text.isNotEmpty) {
              _passwordController.clear();
            }
            if (form.displayName.isEmpty &&
                _displayNameController.text.isNotEmpty) {
              _displayNameController.clear();
            }
          }
        },
      ),
    ],
    child: Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, state) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: switch (state) {
              final AuthFormState form => KeyedSubtree(
                key: const ValueKey<String>('auth-form'),
                child: _buildFormScreen(context, form),
              ),
              AuthRegistrationPrompt() => KeyedSubtree(
                key: const ValueKey<String>('auth-registration-prompt'),
                child: _buildOnboardingPrompt(context),
              ),
              AuthAuthenticated() => const KeyedSubtree(
                key: ValueKey<String>('auth-authenticated'),
                child: EditorialLoadingState(),
              ),
            },
          ),
        ),
      ),
    ),
  );

  Widget _buildFormScreen(BuildContext context, AuthFormState form) {
    final l10n = context.l10n;
    final cubit = context.read<AuthCubit>();
    final formError = form.fieldErrors['_form'];
    final displayNameError = form.fieldErrors['display_name'];
    final emailError = form.fieldErrors['email'];
    final passwordError = form.fieldErrors['password'];
    final interestsError = form.fieldErrors['interests'];
    final isRegister = form.mode == AuthMode.register;
    final showVk = widget.showVkAuth ?? AuthPage._vkAuthEnabledByEnv;

    return Stack(
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 32, bottom: 112),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: EditorialSlideEntrance(
                  duration: const Duration(milliseconds: 450),
                  beginOffset: const Offset(0, 0.04),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(l10n.authTitle, style: AppTypography.h1),
                            const SizedBox(height: 8),
                            Text(
                              l10n.authSubtitle,
                              style: AppTypography.subtitle,
                            ),
                            if (_lastTrialResult case final trialResult?) ...[
                              const SizedBox(height: 16),
                              DecoratedBox(
                                key: const ValueKey<String>(
                                  'auth-guest-trial-banner',
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.successTint,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.actionRow,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        AppIcons.checkCircle,
                                        size: 18,
                                        color: AppColors.success,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          l10n.authGuestTrialCompletedBanner(
                                            trialResult.xpEarned,
                                            trialResult.estimatedCefr,
                                          ),
                                          style: AppTypography.caption.copyWith(
                                            color: AppColors.inkBodySoft,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      UnderlineTabBar(
                        tabs: [l10n.authTabLogin, l10n.authTabRegister],
                        selectedIndex: isRegister ? 1 : 0,
                        enabled: !form.isSubmitting,
                        onChanged: (index) => cubit.switchMode(
                          index == 0 ? AuthMode.login : AuthMode.register,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 20),
                            if (formError != null) ...[
                              EditorialFormErrorNotice(message: formError),
                              const SizedBox(height: 16),
                            ],
                            AnimatedSize(
                              duration: AppMotion.modalFade,
                              curve: Curves.easeOutCubic,
                              alignment: Alignment.topCenter,
                              child: AnimatedSwitcher(
                                duration: AppMotion.modalFade,
                                child: isRegister
                                    ? Padding(
                                        key: const ValueKey<bool>(true),
                                        padding: const EdgeInsets.only(
                                          bottom: 16,
                                        ),
                                        child: EditorialTextField(
                                          controller: _displayNameController,
                                          label: l10n.authDisplayNameLabel,
                                          hintText: l10n.authDisplayNameHint,
                                          errorText: displayNameError,
                                          enabled: !form.isSubmitting,
                                          textInputAction: TextInputAction.next,
                                          autofillHints: const [
                                            AutofillHints.name,
                                          ],
                                          onChanged: cubit.updateDisplayName,
                                        ),
                                      )
                                    : const SizedBox.shrink(
                                        key: ValueKey<bool>(false),
                                      ),
                              ),
                            ),
                            EditorialTextField(
                              controller: _emailController,
                              label: l10n.authEmailLabel,
                              hintText: l10n.authEmailHint,
                              errorText: emailError,
                              enabled: !form.isSubmitting,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              onChanged: cubit.updateEmail,
                            ),
                            const SizedBox(height: 16),
                            EditorialTextField(
                              controller: _passwordController,
                              label: l10n.authPasswordLabel,
                              hintText: l10n.authPasswordHint,
                              errorText: passwordError,
                              obscureText: form.obscurePassword,
                              enabled: !form.isSubmitting,
                              textInputAction: TextInputAction.done,
                              autofillHints: [
                                if (isRegister)
                                  AutofillHints.newPassword
                                else
                                  AutofillHints.password,
                              ],
                              suffixIcon: IconButton(
                                onPressed: form.isSubmitting
                                    ? null
                                    : cubit.toggleObscurePassword,
                                tooltip: form.obscurePassword
                                    ? l10n.authShowPassword
                                    : l10n.authHidePassword,
                                icon: Icon(
                                  form.obscurePassword
                                      ? AppIcons.eye
                                      : AppIcons.eyeSlash,
                                  size: 20,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                              onChanged: cubit.updatePassword,
                              onSubmitted: (_) {
                                if (context.read<AuthCubit>().state
                                    case final AuthFormState current
                                    when _canSubmit(current)) {
                                  _submit(context);
                                }
                              },
                            ),
                            AnimatedSize(
                              duration: AppMotion.modalFade,
                              curve: Curves.easeOutCubic,
                              alignment: Alignment.topCenter,
                              child: AnimatedSwitcher(
                                duration: AppMotion.modalFade,
                                child: isRegister
                                    ? Padding(
                                        key: const ValueKey<bool>(true),
                                        padding: const EdgeInsets.only(top: 20),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Text(
                                              l10n.authInterestsTitle,
                                              style: AppTypography.meta
                                                  .copyWith(
                                                    color:
                                                        AppColors.inkSecondary,
                                                  ),
                                            ),
                                            const SizedBox(height: 10),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 10,
                                              children: [
                                                for (final interest
                                                    in AuthInterest.values)
                                                  EditorialFilterChip(
                                                    label: _interestLabel(
                                                      context,
                                                      interest,
                                                    ),
                                                    selected: form
                                                        .selectedInterests
                                                        .contains(interest),
                                                    cluster:
                                                        SemanticCluster.amber,
                                                    onTap: form.isSubmitting
                                                        ? null
                                                        : () => cubit
                                                              .toggleInterest(
                                                                interest,
                                                              ),
                                                  ),
                                              ],
                                            ),
                                            if (interestsError != null) ...[
                                              const SizedBox(height: 10),
                                              EditorialFormErrorNotice(
                                                message: interestsError,
                                              ),
                                            ],
                                          ],
                                        ),
                                      )
                                    : const SizedBox.shrink(
                                        key: ValueKey<bool>(false),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                const Expanded(
                                  child: ColoredBox(
                                    color: AppColors.borderGhost,
                                    child: SizedBox(height: 1),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  child: Text(
                                    l10n.authSocialDivider,
                                    style: AppTypography.meta.copyWith(
                                      color: AppColors.inkTertiary,
                                    ),
                                  ),
                                ),
                                const Expanded(
                                  child: ColoredBox(
                                    color: AppColors.borderGhost,
                                    child: SizedBox(height: 1),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SecondaryGhostPillButton(
                              key: const ValueKey<String>('auth-google-button'),
                              label: l10n.authContinueWithGoogle,
                              onPressed: form.isSubmitting
                                  ? null
                                  : () => unawaited(
                                      cubit.signInWithProvider(
                                        OAuthProviderKind.google,
                                      ),
                                    ),
                            ),
                            if (showVk) ...[
                              const SizedBox(height: 10),
                              SecondaryGhostPillButton(
                                key: const ValueKey<String>('auth-vk-button'),
                                label: l10n.authContinueWithVk,
                                onPressed: form.isSubmitting
                                    ? null
                                    : () => unawaited(
                                        cubit.signInWithProvider(
                                          OAuthProviderKind.vk,
                                        ),
                                      ),
                              ),
                            ],
                            if (widget.onStartGuestTrial
                                case final onStartTrial?) ...[
                              const SizedBox(height: 10),
                              SecondaryGhostPillButton(
                                key: const ValueKey<String>(
                                  'auth-guest-trial-button',
                                ),
                                label: l10n.authTryGuestLessonButton,
                                onPressed: form.isSubmitting
                                    ? null
                                    : () {
                                        AppHaptics.lightTap();
                                        onStartTrial();
                                      },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: EditorialScrim(direction: ScrimDirection.top, height: 28),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              const EditorialScrim(
                direction: ScrimDirection.bottom,
                height: 96,
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: ListenableBuilder(
                      listenable: _formControllersListenable,
                      builder: (context, _) => PrimaryPillButton(
                        label: isRegister
                            ? l10n.authSubmitRegister
                            : l10n.authSubmitLogin,
                        isLoading: form.isSubmitting,
                        onPressed: _canSubmit(form)
                            ? () => _submit(context)
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOnboardingPrompt(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<AuthCubit>();

    return Stack(
      children: [
        Positioned.fill(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AmbientColorWashCard(
                      cluster: SemanticCluster.mint,
                      glowAlignment: const Alignment(-0.7, -0.5),
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SemanticGlyph(
                            cluster: SemanticCluster.mint,
                            shape: SemanticGlyphShape.flower,
                            size: 72,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            l10n.authOnboardingTitle,
                            style: AppTypography.h2,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.authOnboardingSubtitle,
                            style: AppTypography.subtitle,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    PrimaryPillButton(
                      label: l10n.authOnboardingStartPlacement,
                      margin: EdgeInsets.zero,
                      onPressed: cubit.startPlacementAfterRegistration,
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: SecondaryGhostPillButton(
                        label: l10n.authOnboardingSkipToA1,
                        onPressed: cubit.skipPlacementToLearn,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: EditorialScrim(direction: ScrimDirection.top, height: 28),
        ),
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: EditorialScrim(direction: ScrimDirection.bottom, height: 36),
        ),
      ],
    );
  }
}
