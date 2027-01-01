import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
import 'package:yazykoved_mobile/core/utils/uuid_v7.dart';
import 'package:yazykoved_mobile/features/feedback/domain/content_feedback_models.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

final class const ContentReportSheet({
  required final ContentReportKind contentKind,
  required final String contentId,
  final ContentFeedbackRepository? repository,
  final UuidV7? uuidV7,
  super.key,
}) extends StatefulWidget {
  static Future<bool?> show(
    BuildContext context, {
    required ContentReportKind contentKind,
    required String contentId,
    ContentFeedbackRepository? repository,
    UuidV7? uuidV7,
  }) => showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceElevated,
    barrierColor: AppColors.scrimBarrier,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.modal)),
    ),
    builder: (_) => ContentReportSheet(
      contentKind: contentKind,
      contentId: contentId,
      repository: repository,
      uuidV7: uuidV7,
    ),
  );

  @override
  State<ContentReportSheet> createState() => _ContentReportSheetState();
}

final class _ContentReportSheetState() extends State<ContentReportSheet> {
  final TextEditingController _commentController = TextEditingController();
  ContentReportReason _selectedReason = ContentReportReason.typo;
  bool _isSubmitting = false;
  bool _submitted = false;
  String? _errorMessage;
  String? _pendingKey;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  ContentFeedbackRepository? _resolveRepository(BuildContext context) {
    if (widget.repository case final repo?) {
      return repo;
    }
    try {
      return context.read<ContentFeedbackRepository>();
    } on Object {
      return null;
    }
  }

  UuidV7 _resolveUuid(BuildContext context) {
    if (widget.uuidV7 case final gen?) {
      return gen;
    }
    try {
      return context.read<UuidV7>();
    } on Object {
      return UuidV7();
    }
  }

  String _reasonLabel(AppLocalizations l10n, ContentReportReason reason) =>
      switch (reason) {
        ContentReportReason.typo => l10n.reportReasonTypo,
        ContentReportReason.wrongAnswer => l10n.reportReasonWrongAnswer,
        ContentReportReason.audioIssue => l10n.reportReasonAudio,
        ContentReportReason.unclearPrompt => l10n.reportReasonUnclear,
        ContentReportReason.other => l10n.reportReasonOther,
      };

  Future<void> _submit() async {
    if (_isSubmitting || _submitted) {
      return;
    }
    final repo = _resolveRepository(context);
    if (repo == null) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    final key = _pendingKey ??= _resolveUuid(context).generate();
    final result = await repo.submitReport(
      contentKind: widget.contentKind,
      contentId: widget.contentId,
      reason: _selectedReason,
      comment: _commentController.text,
      idempotencyKey: key,
    );
    if (!mounted) {
      return;
    }
    switch (result) {
      case Ok():
        AppHaptics.success();
        setState(() {
          _isSubmitting = false;
          _submitted = true;
          _pendingKey = null;
        });
        await Future<void>.delayed(const Duration(milliseconds: 700));
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      case Err(:final failure):
        AppHaptics.error();
        final lang = Localizations.maybeLocaleOf(context)?.languageCode ?? 'ru';
        setState(() {
          _isSubmitting = false;
          _errorMessage = failure.localizedMessage(lang);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottomInset =
        MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.trackInactive,
                  borderRadius: BorderRadius.circular(2),
                ),
                child: const SizedBox(width: 36, height: 4),
              ),
            ),
            const SizedBox(height: 18),
            Text(l10n.reportContentSheetTitle, style: AppTypography.h2),
            const SizedBox(height: 6),
            Text(
              l10n.reportContentSheetSubtitle,
              style: AppTypography.subtitle,
            ),
            const SizedBox(height: 18),
            if (_submitted)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.successTint,
                  borderRadius: BorderRadius.circular(AppRadii.actionRow),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        AppIcons.checkCircle,
                        size: 20,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.reportSubmittedNotice,
                          style: AppTypography.bodyStrong.copyWith(
                            color: AppColors.inkPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final reason in ContentReportReason.values)
                    EditorialFilterChip(
                      label: _reasonLabel(l10n, reason),
                      selected: _selectedReason == reason,
                      onTap: _isSubmitting
                          ? null
                          : () {
                              AppHaptics.selection();
                              setState(() {
                                _selectedReason = reason;
                                _pendingKey = null;
                              });
                            },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              EditorialTextField(
                controller: _commentController,
                hintText: l10n.reportCommentHint,
                maxLines: 3,
                enabled: !_isSubmitting,
                onChanged: (_) {
                  _pendingKey = null;
                },
              ),
              if (_errorMessage case final errorText?) ...[
                const SizedBox(height: 12),
                EditorialFormErrorNotice(message: errorText),
              ],
              const SizedBox(height: 20),
              PrimaryPillButton(
                label: l10n.reportSubmitAction,
                isLoading: _isSubmitting,
                margin: EdgeInsets.zero,
                onPressed: _isSubmitting ? null : () => unawaited(_submit()),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
