import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/l10n/l10n_extension.dart';
import 'package:yazykoved_mobile/core/theme/design_system.dart';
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
      final isOffline = snapshot.isOffline;
      final disableAnimations = MediaQuery.disableAnimationsOf(context);
      final duration = disableAnimations ? Duration.zero : AppMotion.modalFade;
      final hasOfflinePack =
          snapshot.cachedExerciseCount > 0 || snapshot.cachedPassageCount > 0;
      final label = isOffline
          ? (hasOfflinePack
                ? context.l10n.syncOfflinePackAvailable(
                    snapshot.cachedExerciseCount,
                    snapshot.cachedPassageCount,
                  )
                : context.l10n.offlineBannerText)
          : context.l10n.syncingBannerText;

      return AnimatedSize(
        duration: duration,
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: duration,
          child: !snapshot.shouldShowBanner
              ? const SizedBox.shrink(key: ValueKey<String>('hidden'))
              : Padding(
                  key: ValueKey<bool>(isOffline),
                  padding: margin,
                  child: Center(
                    child: Semantics(
                      liveRegion: true,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          color: isOffline
                              ? SemanticCluster.amber.chipFill
                              : AppColors.surfaceMattePill,
                          shape: const StadiumBorder(),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isOffline)
                                Icon(
                                  AppIcons.wifiSlash,
                                  size: 16,
                                  color: SemanticCluster.amber.accent,
                                )
                              else
                                const _SyncingSpinnerIcon(),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  label,
                                  style: AppTypography.meta.copyWith(
                                    color: AppColors.inkBodySoft,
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
        ),
      );
    },
  );
}

final class const _SyncingSpinnerIcon() extends StatefulWidget {
  @override
  State<_SyncingSpinnerIcon> createState() => _SyncingSpinnerIconState();
}

final class _SyncingSpinnerIconState()
    extends State<_SyncingSpinnerIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _disableAnimations = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    _disableAnimations = disableAnimations;
    if (disableAnimations) {
      _controller
        ..stop()
        ..value = 0;
      return;
    }
    if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const icon = Icon(
      AppIcons.arrowsClockwise,
      size: 16,
      color: AppColors.inkBodySoft,
    );
    if (_disableAnimations) {
      return icon;
    }
    return RotationTransition(turns: _controller, child: icon);
  }
}
