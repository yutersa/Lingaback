import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_icons.dart';
import 'package:yazykoved_mobile/core/theme/app_tokens.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';
import 'package:yazykoved_mobile/core/widgets/semantic_glyph.dart';

final class const EditorialTextField({
  final TextEditingController? controller,
  final String? label,
  final String? hintText,
  final String? errorText,
  final bool obscureText = false,
  final bool enabled = true,
  final TextInputType? keyboardType,
  final TextInputAction? textInputAction,
  final Iterable<String>? autofillHints,
  final int maxLines = 1,
  final Widget? suffixIcon,
  final ValueChanged<String>? onChanged,
  final ValueChanged<String>? onSubmitted,
  final FocusNode? focusNode,
  final SemanticCluster cluster = SemanticCluster.amber,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final labelText = label;
    final resolvedError = errorText;
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.actionRow),
      borderSide: BorderSide.none,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (labelText != null && labelText.isNotEmpty) ...[
          Text(
            labelText,
            style: AppTypography.meta.copyWith(color: AppColors.inkSecondary),
          ),
          const SizedBox(height: 8),
        ],
        TextField(
          controller: controller,
          focusNode: focusNode,
          obscureText: obscureText,
          enabled: enabled,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          maxLines: maxLines,
          cursorColor: cluster.accent,
          style: AppTypography.body,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: AppTypography.subtitle,
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: AppColors.surfaceMattePill,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 16,
            ),
            border: fieldBorder,
            enabledBorder: fieldBorder,
            disabledBorder: fieldBorder,
            focusedBorder: fieldBorder,
          ),
        ),
        if (resolvedError != null && resolvedError.isNotEmpty) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              resolvedError,
              style: AppTypography.meta.copyWith(
                color: SemanticCluster.coral.accent,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

final class const BorderlessAuraTextField({
  final TextEditingController? controller,
  final String? hintText,
  final bool enabled = true,
  final TextInputAction? textInputAction,
  final ValueChanged<String>? onChanged,
  final ValueChanged<String>? onSubmitted,
  final FocusNode? focusNode,
  final SemanticCluster cluster = SemanticCluster.amber,
  final SemanticGlyphShape? backgroundGlyph,
  final bool animateFlip = false,
  super.key,
}) extends StatelessWidget {
  static const int _pauseMs = 280;
  static const int _flipMs = 700;
  static const int _textFadeMs = 400;
  static const int _totalMs = _pauseMs + _flipMs + _textFadeMs;
  static const double _flipStart = _pauseMs / _totalMs;
  static const double _flipEnd = (_pauseMs + _flipMs) / _totalMs;
  static const double _initialOpacity = 0.6;
  static const double _settledOpacity = 0.18;
  static const double _settledSigma = 9;
  static const double _maxTiltRadians = math.pi * 0.38;

  Widget _buildGlyph({
    required SemanticGlyphShape glyph,
    required double size,
    required double angle,
    required double sigma,
    required double opacity,
  }) {
    final painted = SemanticGlyph(
      cluster: cluster,
      shape: glyph,
      size: size,
      opacity: opacity.clamp(0.0, 1.0),
    );
    final rotated = angle == 0
        ? painted
        : Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: painted,
          );
    if (sigma <= 0.05) {
      return rotated;
    }
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
      child: rotated,
    );
  }

  @override
  Widget build(BuildContext context) {
    final glyph = backgroundGlyph;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final shouldAnimate = animateFlip && glyph != null && !disableAnimations;

    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      textAlign: TextAlign.center,
      textInputAction: textInputAction,
      cursorColor: cluster.accent,
      cursorWidth: 2,
      cursorHeight: 40,
      minLines: 1,
      maxLines: 3,
      style: AppTypography.h2,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: AppTypography.subtitle.copyWith(
          color: const Color(0xFFC8C8C8),
        ),
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.zero,
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 300.0;
          final heroGlyphSize = (availableWidth * 0.55).clamp(88.0, 220.0);

          if (!shouldAnimate) {
            return Stack(
              alignment: Alignment.center,
              children: [
                if (glyph != null)
                  RepaintBoundary(
                    child: IgnorePointer(
                      child: animateFlip
                          ? _buildGlyph(
                              glyph: glyph,
                              size: heroGlyphSize,
                              angle: 0,
                              sigma: _settledSigma,
                              opacity: _settledOpacity,
                            )
                          : SemanticGlyph(
                              cluster: cluster,
                              shape: glyph,
                              size: 88,
                              opacity: 0.16,
                            ),
                    ),
                  ),
                field,
              ],
            );
          }

          return TweenAnimationBuilder<double>(
            key: ValueKey<SemanticGlyphShape>(glyph),
            tween: Tween<double>(begin: 0, end: 1),
            duration: const Duration(milliseconds: _totalMs),
            child: field,
            builder: (context, t, target) {
              final flipT = const Interval(
                _flipStart,
                _flipEnd,
                curve: Curves.easeInOutCubic,
              ).transform(t);
              final textT = const Interval(
                _flipEnd,
                1,
                curve: Curves.easeOut,
              ).transform(t);
              final angle = math.sin(flipT * math.pi) * _maxTiltRadians;
              final sigma = flipT * _settledSigma;
              final opacity =
                  _initialOpacity -
                  ((_initialOpacity - _settledOpacity) * flipT);
              final resolvedTarget = target ?? field;

              return Stack(
                alignment: Alignment.center,
                children: [
                  RepaintBoundary(
                    child: IgnorePointer(
                      child: _buildGlyph(
                        glyph: glyph,
                        size: heroGlyphSize,
                        angle: angle,
                        sigma: sigma,
                        opacity: opacity,
                      ),
                    ),
                  ),
                  if (textT >= 1.0)
                    resolvedTarget
                  else
                    Opacity(
                      opacity: textT.clamp(0.0, 1.0),
                      child: resolvedTarget,
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

final class const EditorialFormErrorNotice({
  required final String message,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: SemanticCluster.coral.chipFill,
      borderRadius: BorderRadius.circular(AppRadii.actionRow),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(
            AppIcons.warningCircle,
            size: 18,
            color: SemanticCluster.coral.accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTypography.meta.copyWith(
                color: SemanticCluster.coral.accent,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
