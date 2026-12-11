import 'package:intl/intl.dart';

/// Month labels are English section headers ('January 2025'); the locale must
/// be explicit because DateFormat with no locale follows the ambient Intl/
/// device locale — silently localizing labels on non-English devices, and
/// throwing LocaleDataException for locales whose data is never initialized
/// (only `en_US` ships by default).
const _labelLocale = 'en_US';

/// Calendar helpers for month/week bucketing in the screenshot timeline.
///
/// All "day" arithmetic is calendar-based and time-of-day independent:
/// comparisons normalize to midnight components, so a 23:59 timestamp and a
/// 00:01 timestamp on the same date are treated as the same day.
class DateUtils {
  DateUtils._();

  /// Returns a friendly time ago string, e.g., "5 mins ago", "Just now"
  static String timeAgo(DateTime date) {
    final Duration diff = DateTime.now().difference(date);
    // Calendar days, not elapsed 24-hour blocks: this class documents that
    // every "day" arithmetic is time-of-day independent, but `Duration.inDays`
    // floors a 365-day span that crosses a spring-forward to 364, so exactly
    // one-year-old entries fell into the "months" bucket, and a 30-day span
    // read as "0 months" against a 31-day one.
    final days = daysBetween(date, DateTime.now());

    // `>=` rather than `>`: exactly 365 days is "1 year ago", not
    // "12 months ago", and exactly 30 days is "1 month ago", not "30 days
    // ago". The old strict comparison pushed both boundaries into the
    // smaller unit and produced "12 months ago" for a one-year-old entry.
    if (days >= 365) {
      final years = days ~/ 365;
      return '$years ${years == 1 ? 'year' : 'years'} ago';
    }
    if (days >= 30) {
      final months = days ~/ 30;
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    }
    if (days > 0) {
      return days == 1 ? '1 day ago' : '$days days ago';
    }
    if (diff.inHours > 0) {
      return diff.inHours == 1 ? '1 hour ago' : '${diff.inHours} hours ago';
    }
    if (diff.inMinutes > 0) {
      return diff.inMinutes == 1 ? '1 min ago' : '${diff.inMinutes} mins ago';
    }
    return 'Just now';
  }

  /// Checks if two dates fall on the same calendar day
  static bool isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  /// Checks if two dates fall in the same calendar month and year.
  static bool isSameMonth(DateTime date1, DateTime date2) {
    return date1.year == date2.year && date1.month == date2.month;
  }

  /// Start of the ISO week (Monday 00:00:00.000) containing [date].
  /// Locale-agnostic: Dart's `weekday` is 1=Monday..7=Sunday regardless of
  /// locale, so weeks always start on Monday.
  /// DST-safe: the shift back to Monday is done with wall-clock day numbers
  /// in the `DateTime` constructor, never with a 24-hour `Duration`. A
  /// Duration-based subtract lands on 01:00 (or 23:00, or the wrong day)
  /// when the span crosses a DST transition that happens at midnight,
  /// which silently dropped 00:00-01:00 screenshots from "this week"
  /// filters in zones like Asia/Beirut or America/Santiago.
  static DateTime startOfWeek(DateTime date) {
    return DateTime(
      date.year,
      date.month,
      date.day - (date.weekday - DateTime.monday),
    );
  }

  /// End of the ISO week (Sunday 23:59:59.999) containing [date].
  /// Sunday is found by wall-clock day arithmetic (same DST rationale as
  /// [startOfWeek]); the returned value is rebuilt from components so its
  /// time of day is always exactly end-of-day.
  static DateTime endOfWeek(DateTime date) {
    final start = startOfWeek(date);
    final sunday = DateTime(start.year, start.month, start.day + 6);
    return DateTime(sunday.year, sunday.month, sunday.day, 23, 59, 59, 999);
  }

  /// Stable bucket key for a month, e.g. `2025-01`. Zero-padded, sortable as
  /// a plain string.
  static String monthKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}';
  }

  /// Human month label for a date, e.g. `January 2025`.
  static String monthLabel(DateTime date) {
    return DateFormat('MMMM yyyy', _labelLocale).format(date);
  }

  /// Human month label from a [monthKey] string (`2025-01` -> `January 2025`).
  /// Returns [key] unchanged when it does not parse.
  static String monthLabelForKey(String key) {
    final parts = key.split('-');
    if (parts.length != 2) return key;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) return key;
    return DateFormat('MMMM yyyy', _labelLocale).format(DateTime(year, month));
  }

  /// Whole calendar days between two dates, ignoring time-of-day.
  /// Negative when [from] is after [to]; DST-safe because the difference is
  /// computed on UTC-anchored midnight values, not local wall clocks.
  static int daysBetween(DateTime from, DateTime to) {
    final a = DateTime.utc(from.year, from.month, from.day);
    final b = DateTime.utc(to.year, to.month, to.day);
    return b.difference(a).inDays;
  }

  /// Number of days in [month] (1-12) of [year], honoring leap years.
  /// Month 12 is handled naturally: `DateTime(year, 13)` rolls to Jan of the
  /// next year, so "day 0 of next month" is always this month's last day.
  /// DST-safe by construction: day 0 is normalized with calendar components
  /// only. The previous implementation subtracted a real 24-hour `Duration`
  /// from the next month's local midnight, and in zones whose DST transition
  /// lands at midnight on a month's last day (e.g. Asia/Beirut 2024-03-31,
  /// a 23-hour day) the subtraction skipped back a second day and reported
  /// 30 days for March. That off-by-one flowed into [clampToMonthEnd] and
  /// [addMonths], silently landing month arithmetic on the day before
  /// month-end for users in those zones.
  static int daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  /// Clamps [date]'s day to the last valid day of its own month.
  /// `2025-02-31` inputs (constructed via overflow) land on `2025-02-28`;
  /// already-valid dates pass through with time preserved.
  static DateTime clampToMonthEnd(DateTime date) {
    final max = daysInMonth(date.year, date.month);
    if (date.day <= max) return date;
    return DateTime(
      date.year,
      date.month,
      max,
      date.hour,
      date.minute,
      date.second,
      date.millisecond,
      date.microsecond,
    );
  }

  /// Adds [months] calendar months, clamping the day to the end of the
  /// target month: Jan 31 + 1 month -> Feb 28 (Feb 29 in leap years).
  ///
  /// Negative offsets roll the year back correctly. The target month is
  /// resolved by the `DateTime` constructor (which normalizes month 0 to
  /// December of the previous year) instead of manual `~/` + `%` arithmetic:
  /// Dart's `~/` truncates toward zero while `%` is Euclidean, so
  /// `Jan 2025 - 1 month` previously landed on December 2025.
  static DateTime addMonths(DateTime date, int months) {
    final target = DateTime(date.year, date.month + months);
    final maxDay = daysInMonth(target.year, target.month);
    final day = date.day > maxDay ? maxDay : date.day;
    return DateTime(
      target.year,
      target.month,
      day,
      date.hour,
      date.minute,
      date.second,
      date.millisecond,
      date.microsecond,
    );
  }

  /// Subtracts [months] calendar months with end-of-month clamping.
  static DateTime subtractMonths(DateTime date, int months) =>
      addMonths(date, -months);

  /// Start of the calendar day (00:00:00.000) containing [date].
  static DateTime startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// End of the calendar day (23:59:59.999) containing [date].
  static DateTime endOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

  /// Start of the calendar month (day 1, 00:00) containing [date].
  static DateTime startOfMonth(DateTime date) =>
      DateTime(date.year, date.month);

  /// End of the calendar month (last day, 23:59:59.999) containing [date].
  static DateTime endOfMonth(DateTime date) => DateTime(
    date.year,
    date.month,
    daysInMonth(date.year, date.month),
    23,
    59,
    59,
    999,
  );

  /// True when [date] falls inside the inclusive range [start]..[end].
  static bool isWithin(DateTime date, DateTime start, DateTime end) =>
      !date.isBefore(start) && !date.isAfter(end);

  /// Inclusive day count of the month containing [date] (28-31).
  static int daysInMonthOf(DateTime date) => daysInMonth(date.year, date.month);

  /// Short weekday label for [date] (`Mon`, `Tue`, ...), English-only for
  /// the same locale-stability reason as [monthLabel].
  static String weekdayLabel(DateTime date) =>
      DateFormat('EEE', _labelLocale).format(date);

  /// Compact day label for chart axes (`1`, `15`, `31`).
  static String dayLabel(DateTime date) => '${date.day}';

  /// Inclusive list of the calendar days from [start] to [end].
  ///
  /// Returns an empty list when [end] precedes [start] rather than throwing,
  /// so a reversed range in a chart config renders nothing instead of
  /// crashing the dashboard. Times are normalized to midnight.
  static List<DateTime> daysBetweenInclusive(DateTime start, DateTime end) {
    final first = startOfDay(start);
    final last = startOfDay(end);
    if (last.isBefore(first)) return const [];
    final days = <DateTime>[];
    for (
      var day = first;
      !day.isAfter(last);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      days.add(day);
    }
    return days;
  }

  /// Whole calendar days from [from] to [to]; negative when [to] is earlier.
  ///
  /// Unlike `Duration.inDays` this is DST-safe: it compares normalized
  /// midnights, so a spring-forward day still counts as one day.
  static int signedDaysBetween(DateTime from, DateTime to) =>
      daysBetween(from, to);

  /// True when [date] is today's calendar day.
  static bool isToday(DateTime date) => isSameDay(date, DateTime.now());

  /// True when [date] falls on a Saturday or Sunday.
  static bool isWeekend(DateTime date) =>
      date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

  /// The most recent [count] month starts, newest first, ending with the
  /// month containing [anchor]. Used to seed month-picker chips.
  static List<DateTime> recentMonths(DateTime anchor, {int count = 6}) {
    if (count <= 0) return const [];
    return List<DateTime>.generate(
      count,
      (index) => startOfMonth(subtractMonths(anchor, index)),
    );
  }

  /// Human label for the span between two dates (`Today`, `Yesterday`,
  /// `3 days ago`, `12 Jan 2025`), for timeline group headers.
  static String relativeDayLabel(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final delta = signedDaysBetween(date, reference);
    if (delta == 0) return 'Today';
    if (delta == 1) return 'Yesterday';
    if (delta > 1 && delta < 7) return '$delta days ago';
    return DateFormat('d MMM yyyy', _labelLocale).format(date);
  }

  /// Calendar days remaining from [now] until the start of [target]'s day,
  /// negative once it has passed. Used for "in 3 days" countdowns on bills.
  static int daysUntil(DateTime target, {DateTime? now}) =>
      signedDaysBetween(now ?? DateTime.now(), target);

  /// True when [date] is within the last [days] calendar days of [now]
  /// (inclusive of today), e.g. a "new this week" badge on a screenshot.
  static bool isWithinLastDays(DateTime date, int days, {DateTime? now}) {
    if (days <= 0) return false;
    final delta = signedDaysBetween(date, now ?? DateTime.now());
    return delta >= 0 && delta < days;
  }

  /// A compact range label for two optional bounds, e.g. `Mar 3 – Mar 9`,
  /// `Since Mar 3`, `Until Mar 9` or `All time` when both are null.
  static String rangeLabel(DateTime? start, DateTime? end) {
    final formatter = DateFormat('d MMM', _labelLocale);
    if (start == null && end == null) return 'All time';
    if (end == null) return 'Since ${formatter.format(start!)}';
    if (start == null) return 'Until ${formatter.format(end)}';
    if (isSameDay(start, end)) return formatter.format(start);
    final sameYear = start.year == end.year;
    final startLabel = DateFormat(
      sameYear ? 'd MMM' : 'd MMM yyyy',
      _labelLocale,
    ).format(start);
    final endLabel = isSameDay(end, DateTime.now())
        ? 'Today'
        : DateFormat('d MMM', _labelLocale).format(end);
    return '$startLabel – $endLabel';
  }
}

/// Week and range helpers for the calendar filter sheet.
extension CalendarRangeHelpers on DateTime {
  /// True when this date falls in the same ISO week as [other] (Monday
  /// start), independent of time-of-day.
  bool isSameWeekAs(DateTime other) =>
      DateUtils.startOfWeek(this) == DateUtils.startOfWeek(other);

  /// The first and last day of this date's week, as a record.
  (DateTime, DateTime) get weekBounds =>
      (DateUtils.startOfWeek(this), DateUtils.endOfWeek(this));

  /// The date shifted by [days] calendar days with the time-of-day reset to
  /// midnight, which keeps filters stable across DST boundaries.
  DateTime plusCalendarDays(int days) => DateTime(year, month, day + days);
}
