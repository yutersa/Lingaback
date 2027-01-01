import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/features/profile/domain/progress_stats_models.dart';

abstract interface class ProgressStatsRepository() {
  Future<Result<ProgressStatsSnapshot, AppFailure>> loadStats({
    ProgressPeriod period = ProgressPeriod.days90,
  });
}
