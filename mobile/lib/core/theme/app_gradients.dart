import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';

abstract final class const AppGradients._() {
  static const LinearGradient nightCatalog = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.nightCatalogTop,
      AppColors.nightCatalogMid,
      AppColors.nightCatalogBottom,
    ],
    stops: [0.0, 0.55, 1.0],
  );

  static const LinearGradient primaryIntroCta = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFB8B8B8)],
  );

  static const LinearGradient topScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF000000), Color(0xD9000000), Color(0x00000000)],
    stops: [0.0, 0.45, 1.0],
  );

  static const LinearGradient topNavScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF000000),
      Color(0xF0000000),
      Color(0x73000000),
      Color(0x00000000),
    ],
    stops: [0.0, 0.46, 0.74, 1.0],
  );

  static const RadialGradient topLeftCornerScrim = RadialGradient(
    center: Alignment.topLeft,
    radius: 1.15,
    colors: [Color(0x8C000000), Color(0x38000000), Color(0x00000000)],
    stops: [0.0, 0.48, 1.0],
  );

  static const RadialGradient topRightCornerScrim = RadialGradient(
    center: Alignment.topRight,
    radius: 1.15,
    colors: [Color(0x8C000000), Color(0x38000000), Color(0x00000000)],
    stops: [0.0, 0.48, 1.0],
  );

  static const LinearGradient bottomScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00000000), Color(0xD9000000), Color(0xFF000000)],
    stops: [0.0, 0.55, 1.0],
  );

  static const LinearGradient bottomNavScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x00000000),
      Color(0xA3000000),
      Color(0xF2000000),
      Color(0xFF000000),
    ],
    stops: [0.0, 0.42, 0.74, 1.0],
  );

  static const RadialGradient backlightHalo = RadialGradient(
    radius: 0.85,
    colors: [AppColors.backlightHalo, Color(0x00FFFFFF)],
  );

  static const LinearGradient tabSocialActive = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.tabSocialStart, AppColors.tabSocialEnd],
  );

  static LinearGradient cluster(SemanticCluster cluster) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [cluster.gradientTop, cluster.gradientBottom],
  );

  static RadialGradient ambientWash(
    SemanticCluster cluster, {
    Alignment center = const Alignment(0.75, 0.0),
    double radius = 1.25,
  }) {
    final mid =
        Color.lerp(cluster.ambientGlow, AppColors.surfaceAmbientBase, 0.55) ??
        AppColors.surfaceAmbientBase;
    return RadialGradient(
      center: center,
      radius: radius,
      colors: [cluster.ambientGlow, mid, AppColors.surfaceAmbientBase],
      stops: const [0.0, 0.55, 1.0],
    );
  }

  static LinearGradient editorialTile(EditorialPalette palette) =>
      LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [palette.gradientTop, palette.gradientBottom],
      );

  static SweepGradient clusterSweep(SemanticCluster cluster) => SweepGradient(
    transform: const GradientRotation(-math.pi / 2),
    colors: [
      cluster.gradientTop,
      cluster.gradientTop,
      cluster.gradientBottom,
      cluster.gradientTop,
      cluster.gradientTop,
    ],
    stops: const [0.0, 0.06, 0.5, 0.94, 1.0],
  );
}
