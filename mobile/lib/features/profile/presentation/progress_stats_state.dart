import 'package:flutter/foundation.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/features/profile/domain/progress_stats_models.dart';

@immutable
sealed class const ProgressStatsState();

final class const ProgressStatsLoading({
  final ProgressPeriod period = ProgressPeriod.days90,
}) extends ProgressStatsState;

final class const ProgressStatsError({
  required final AppFailure failure,
  required final ProgressPeriod period,
}) extends ProgressStatsState;

final class const ProgressStatsLoaded({
  required final ProgressStatsSnapshot snapshot,
  final bool isRefreshing = false,
}) extends ProgressStatsState;
