// Calendar-day helpers and locale-aware date formatting shared by loans, upkeep, Start and search results.

import 'package:intl/intl.dart';

DateTime dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

bool isBeforeDay(DateTime a, DateTime b) => dateOnly(a).isBefore(dateOnly(b));

int daysUntil(DateTime due, DateTime today) => DateTime.utc(
  due.year,
  due.month,
  due.day,
).difference(DateTime.utc(today.year, today.month, today.day)).inDays;

String formatDay(DateTime value, String localeName) => DateFormat.yMMMMd(localeName).format(value);

String formatLongDate(DateTime value, String localeName) {
  final text = DateFormat.yMMMMEEEEd(localeName).format(value);
  return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}
