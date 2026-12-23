import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_tokens.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/widgets/editorial_buttons.dart';

final class const FloatingTranslucentDock({
  required final String title,
  required final String description,
  required final SemanticCluster cluster,
  required final VoidCallback? onAction,
  required final String actionSemanticsLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(AppRadii.dock)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceDock,
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadii.dock),
            ),
            border: Border.all(color: AppColors.borderDock),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 88, maxHeight: 112),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 14, 14),
              child: Row(
                children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: AppMotion.dockCrossFade,
                      child: KeyedSubtree(
                        key: ValueKey<String>(
                          '$title|$description|${cluster.name}',
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodyStrong.copyWith(
                                  color: cluster.accent,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                description,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.body.copyWith(
                                  fontSize: 14,
                                  color: AppColors.inkPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  CircularActionButton(
                    icon: AppIcons.arrowRight,
                    onPressed: onAction,
                    semanticsLabel: actionSemanticsLabel,
                    size: 68,
                    iconSize: 24,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
