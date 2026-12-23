import 'dart:math' as math;

import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

const List<String> _shortMonthsRu = [
  'янв',
  'фев',
  'мар',
  'апр',
  'мая',
  'июн',
  'июл',
  'авг',
  'сен',
  'окт',
  'ноя',
  'дек',
];

String formatNumber(int value) {
  final negative = value < 0;
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  if (negative) {
    buffer.write('-');
  }
  final len = digits.length;
  for (var i = 0; i < len; i++) {
    if (i > 0 && (len - i) % 3 == 0) {
      buffer.write('\u00A0');
    }
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

String formatDecimal(double value, {int fractionDigits = 1}) {
  if (!value.isFinite) {
    return '0';
  }
  final safeDigits = fractionDigits < 0 ? 0 : fractionDigits;
  if (safeDigits == 0) {
    return formatNumber(value.round());
  }
  final scale = math.pow(10, safeDigits).toInt();
  final scaled = (value.abs() * scale).round();
  if (scaled == 0) {
    return '0,${'0' * safeDigits}';
  }
  final intPart = scaled ~/ scale;
  final fracPart = (scaled % scale).toString().padLeft(safeDigits, '0');
  final prefix = value.isNegative ? '-' : '';
  return '$prefix${formatNumber(intPart)},$fracPart';
}

String formatCountdown(Duration remaining) {
  final totalSeconds = remaining.isNegative ? 0 : remaining.inSeconds;
  if (totalSeconds >= 3600) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}';
  }
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}

String formatRelativeDateRu(
  DateTime targetUtc, {
  required DateTime nowUtc,
  required AppLocalizations l10n,
}) {
  final target = targetUtc.toUtc();
  final now = nowUtc.toUtc();
  final targetDay = DateTime.utc(target.year, target.month, target.day);
  final nowDay = DateTime.utc(now.year, now.month, now.day);
  final diffDays = targetDay.difference(nowDay).inDays;

  return switch (diffDays) {
    0 => l10n.dateToday,
    1 => l10n.dateTomorrow,
    -1 => l10n.dateYesterday,
    > 1 => l10n.dateInDays(diffDays),
    _ => _formatCalendarDateRu(targetDay, nowDay.year),
  };
}

String _formatCalendarDateRu(DateTime date, int currentYear) {
  final monthName = _shortMonthsRu[date.month - 1];
  if (date.year == currentYear) {
    return '${date.day} $monthName';
  }
  return '${date.day} $monthName ${date.year}';
}
