import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_cubit.dart';
import 'package:yazykoved_mobile/features/sync/presentation/sync_state.dart';

final class const SyncStatusBanner({
  final EdgeInsetsGeometry margin = const EdgeInsets.only(bottom: 12),
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocBuilder<SyncCubit, SyncState>(
    builder: (context, state) {
      final snapshot = state.snapshot;
      if (!snapshot.shouldShowBanner) {
        return const SizedBox.shrink();
      }

      final isOffline = snapshot.isOffline;
      final backgroundColor = isOffline
          ? AppColors.warningTint
          : AppColors.surfaceSecondary;
      final borderColor = isOffline
          ? AppColors.warning
          : AppColors.borderHairline;
      final iconColor = isOffline ? AppColors.warning : AppColors.inkSecondary;
      final icon = isOffline ? AppIcons.wifiSlash : AppIcons.arrowsClockwise;
      final label = isOffline
          ? context.l10n.offlineBannerText
          : context.l10n.syncingBannerText;

      return Padding(
        padding: margin,
        child: Semantics(
          liveRegion: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(icon, size: 18, color: iconColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.inkPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
