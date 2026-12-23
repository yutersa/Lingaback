import 'package:meta/meta.dart';

@immutable
final class const LocalDate(final int year, final int month, final int day)
    implements Comparable<LocalDate> {
  factory fromDateTime(DateTime localDateTime) =>
      LocalDate(localDateTime.year, localDateTime.month, localDateTime.day);

  factory parse(String formattedString) {
    final parts = formattedString.split('-');
    if (parts.length != 3) {
      throw FormatException('Invalid date format: $formattedString');
    }
    return LocalDate(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  int differenceInDays(LocalDate other) {
    final a = DateTime.utc(year, month, day);
    final b = DateTime.utc(other.year, other.month, other.day);
    return a.difference(b).inDays;
  }

  LocalDate addDays(int days) {
    final next = DateTime.utc(year, month, day).add(Duration(days: days));
    return LocalDate(next.year, next.month, next.day);
  }

  bool isBefore(LocalDate other) => compareTo(other) < 0;
  bool isAfter(LocalDate other) => compareTo(other) > 0;

  @override
  int compareTo(LocalDate other) => differenceInDays(other);

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      year == other.year &&
      month == other.month &&
      day == other.day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}
