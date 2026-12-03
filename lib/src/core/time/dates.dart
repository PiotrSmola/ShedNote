// Calendar-day helpers and locale-aware date formatting used by loans and search results.

import 'package:intl/intl.dart';

DateTime dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

bool isBeforeDay(DateTime a, DateTime b) => dateOnly(a).isBefore(dateOnly(b));

String formatDay(DateTime value, String localeName) => DateFormat.yMMMMd(localeName).format(value);
