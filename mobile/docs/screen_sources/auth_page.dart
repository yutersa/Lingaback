import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/error_banner_presenter.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/features/auth/domain/auth_models.dart';
import 'package:yazykoved_mobile/features/auth/presentation/auth_cubit.dart';
import 'package:yazykoved_mobile/features/auth/presentation/auth_state.dart';

final class const AuthPage({
  final ErrorBannerController? errorBannerController,
  super.key,
}) extends StatefulWidget {
  @override
  State<AuthPage> createState() => _AuthPageState();
}

final class _AuthPageState() extends State<AuthPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _displayNameController = TextEditingController();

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
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(context.l10n.authTitle, style: AppTypography.display),
                  const SizedBox(height: 8),
                  Text(
                    context.l10n.authSubtitle,
                    style: AppTypography.body.copyWith(
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surfacePrimary,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderHairline),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: BlocBuilder<AuthCubit, AuthState>(
                        builder: (context, state) => switch (state) {
                          final AuthFormState form => _buildForm(context, form),
                          AuthRegistrationPrompt() => _buildOnboardingPrompt(
                            context,
                          ),
                          AuthAuthenticated() => _buildOnboardingPrompt(
                            context,
                          ),
                        },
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

  Widget _buildForm(BuildContext context, AuthFormState form) {
    final l10n = context.l10n;
    final cubit = context.read<AuthCubit>();
    final formError = form.fieldErrors['_form'];
    final displayNameError = form.fieldErrors['display_name'];
    final emailError = form.fieldErrors['email'];
    final passwordError = form.fieldErrors['password'];
    final interestsError = form.fieldErrors['interests'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AuthModeToggle(
          selectedMode: form.mode,
          enabled: !form.isSubmitting,
          loginLabel: l10n.authTabLogin,
          registerLabel: l10n.authTabRegister,
          onSelect: cubit.switchMode,
        ),
        if (formError != null) ...[
          const SizedBox(height: 16),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.dangerTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.danger),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: InlineFieldError(message: formError),
            ),
          ),
        ],
        if (form.mode == AuthMode.register) ...[
          const SizedBox(height: 20),
          Text(l10n.authDisplayNameLabel, style: AppTypography.bodyStrong),
          const SizedBox(height: 8),
          TextField(
            controller: _displayNameController,
            enabled: !form.isSubmitting,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            decoration: InputDecoration(hintText: l10n.authDisplayNameHint),
            onChanged: cubit.updateDisplayName,
          ),
          if (displayNameError != null) ...[
            const SizedBox(height: 6),
            InlineFieldError(message: displayNameError),
          ],
        ],
        const SizedBox(height: 16),
        Text(l10n.authEmailLabel, style: AppTypography.bodyStrong),
        const SizedBox(height: 8),
        TextField(
          controller: _emailController,
          enabled: !form.isSubmitting,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          autofillHints: const [AutofillHints.email],
          decoration: InputDecoration(hintText: l10n.authEmailHint),
          onChanged: cubit.updateEmail,
        ),
        if (emailError != null) ...[
          const SizedBox(height: 6),
          InlineFieldError(message: emailError),
        ],
        const SizedBox(height: 16),
        Text(l10n.authPasswordLabel, style: AppTypography.bodyStrong),
        const SizedBox(height: 8),
        TextField(
          controller: _passwordController,
          enabled: !form.isSubmitting,
          obscureText: form.obscurePassword,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: [
            if (form.mode == AuthMode.login)
              AutofillHints.password
            else
              AutofillHints.newPassword,
          ],
          decoration: InputDecoration(
            hintText: l10n.authPasswordHint,
            suffixIcon: SizedBox(
              width: 48,
              height: 48,
              child: IconButton(
                onPressed: form.isSubmitting
                    ? null
                    : cubit.toggleObscurePassword,
                tooltip: form.obscurePassword
                    ? l10n.authShowPassword
                    : l10n.authHidePassword,
                icon: Icon(
                  form.obscurePassword ? AppIcons.eye : AppIcons.eyeSlash,
                  size: 20,
                  color: AppColors.inkSecondary,
                ),
              ),
            ),
          ),
          onChanged: cubit.updatePassword,
          onSubmitted: (_) => _submit(context),
        ),
        if (passwordError != null) ...[
          const SizedBox(height: 6),
          InlineFieldError(message: passwordError),
        ],
        if (form.mode == AuthMode.register) ...[
          const SizedBox(height: 20),
          Text(l10n.authInterestsTitle, style: AppTypography.bodyStrong),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final interest in AuthInterest.values)
                _buildInterestChip(
                  context: context,
                  interest: interest,
                  isSelected: form.selectedInterests.contains(interest),
                  enabled: !form.isSubmitting,
                  onSelected: () => cubit.toggleInterest(interest),
                ),
            ],
          ),
          if (interestsError != null) ...[
            const SizedBox(height: 6),
            InlineFieldError(message: interestsError),
          ],
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: form.isSubmitting ? null : () => _submit(context),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: form.isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.surfacePrimary,
                  ),
                )
              : Text(
                  form.mode == AuthMode.login
                      ? l10n.authSubmitLogin
                      : l10n.authSubmitRegister,
                ),
        ),
      ],
    );
  }

  Widget _buildInterestChip({
    required BuildContext context,
    required AuthInterest interest,
    required bool isSelected,
    required bool enabled,
    required VoidCallback onSelected,
  }) => FilterChip(
    showCheckmark: false,
    selected: isSelected,
    label: Text(
      _interestLabel(context, interest),
      style: AppTypography.caption.copyWith(
        color: isSelected ? AppColors.surfacePrimary : AppColors.inkPrimary,
        fontWeight: FontWeight.w600,
      ),
    ),
    onSelected: enabled ? (_) => onSelected() : null,
  );

  Widget _buildOnboardingPrompt(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<AuthCubit>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.successTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.success),
            ),
            child: const SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Icon(
                  AppIcons.checkCircle,
                  size: 24,
                  color: AppColors.success,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.authOnboardingTitle, style: AppTypography.headline),
        const SizedBox(height: 8),
        Text(
          l10n.authOnboardingSubtitle,
          style: AppTypography.body.copyWith(color: AppColors.inkSecondary),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: cubit.startPlacementAfterRegistration,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: Text(l10n.authOnboardingStartPlacement),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: cubit.skipPlacementToLearn,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          child: Text(l10n.authOnboardingSkipToA1),
        ),
      ],
    );
  }
}

final class const _AuthModeToggle({
  required final AuthMode selectedMode,
  required final bool enabled,
  required final String loginLabel,
  required final String registerLabel,
  required final void Function(AuthMode mode) onSelect,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surfaceSecondary,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.borderHairline),
    ),
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(
            child: _ModeTabButton(
              label: loginLabel,
              isSelected: selectedMode == AuthMode.login,
              enabled: enabled,
              onTap: () => onSelect(AuthMode.login),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _ModeTabButton(
              label: registerLabel,
              isSelected: selectedMode == AuthMode.register,
              enabled: enabled,
              onTap: () => onSelect(AuthMode.register),
            ),
          ),
        ],
      ),
    ),
  );
}

final class const _ModeTabButton({
  required final String label,
  required final bool isSelected,
  required final bool enabled,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Material(
    color: isSelected ? AppColors.surfacePrimary : Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: isSelected
          ? const BorderSide(color: AppColors.borderHairline)
          : BorderSide.none,
    ),
    child: InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Text(
              label,
              style: AppTypography.bodyStrong.copyWith(
                color: isSelected
                    ? AppColors.inkPrimary
                    : AppColors.inkSecondary,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
