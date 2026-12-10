import 'package:intl/intl.dart';

/// Labels rendered by this extension are English literals — 'Today at 4:30 PM'
/// is hardcoded English already — so the pattern formatting must not follow
/// the ambient Intl/device locale either. Left implicit, month names and
/// AM/PM markers silently localize on non-English devices (mixed-language
/// labels), and intl throws LocaleDataException for any locale whose data is
/// used without it being initialized; only `en_US` data ships by default.
const _labelLocale = 'en_US';

/// The single canonical set of `DateTime` formatting/predicate helpers.
///
/// History: an in-flight edit renamed this extension and left a near-duplicate
/// `date_time_extensions.dart` scratch file behind. Both member surfaces are
/// merged here and that duplicate is gone, so no library in the app ever sees
/// two competing extensions on `DateTime` (which would make every
/// `someDate.toRelativeString()` call ambiguous).
///
/// Reference-time aware members ([toRelativeString], [isSameDayAs] and the
/// `*On` predicates) accept an explicit `reference` so callers and tests can
/// pin "now" instead of depending on the wall clock.
extension DateTimeExtensions on DateTime {
  /// Formats the date to a standardized string (e.g., "Oct 24, 2023").
  String toStandardFormat() =>
      DateFormat('MMM d, yyyy', _labelLocale).format(this);

  /// Same as [toStandardFormat] under the shorter name used by older call
  /// sites (kept so both spellings resolve to one implementation).
  String toShortDateString() => toStandardFormat();

  /// Formats the date to a compact numerical string (e.g., "10/24/2023").
  String toCompactFormat() =>
      DateFormat('MM/dd/yyyy', _labelLocale).format(this);

  /// Formats the date as day-month-year with a two-digit day
  /// (e.g., "24 Oct 2023").
  String get formatted => DateFormat('dd MMM yyyy', _labelLocale).format(this);

  /// Date plus 24-hour time (e.g., "24 Oct 2023 16:30").
  String get formattedWithTime =>
      DateFormat('dd MMM yyyy HH:mm', _labelLocale).format(this);

  /// Month-and-year label (e.g., "Oct 2023"), used for section headers.
  String get monthYear => DateFormat('MMM yyyy', _labelLocale).format(this);

  /// Formats only the clock part as 'h:mm a' (e.g., '4:30 PM').
  String toTimeString() => DateFormat('h:mm a', _labelLocale).format(this);

  /// True when this date falls on the same calendar day as [other].
  ///
  /// Compares year/month/day fields only, so the time of day is irrelevant
  /// and mixed local/UTC operands on the same calendar day still match.
  bool isSameDayAs(DateTime other) =>
      year == other.year && month == other.month && day == other.day;

  /// Returns true if this date is today.
  bool get isToday => isSameDayAs(DateTime.now());

  /// Returns true if this date is tomorrow.
  bool get isTomorrow => dayOffsetFrom(DateTime.now()) == 1;

  /// Returns true if this date is yesterday.
  bool get isYesterday => dayOffsetFrom(DateTime.now()) == -1;

  /// True when this date is the same calendar day as [reference].
  bool isTodayOn(DateTime reference) => isSameDayAs(reference);

  /// True when this date is the calendar day before [reference].
  bool isYesterdayOn(DateTime reference) => dayOffsetFrom(reference) == -1;

  /// True when this date is the calendar day after [reference].
  bool isTomorrowOn(DateTime reference) => dayOffsetFrom(reference) == 1;

  /// Whole calendar days between this date and [reference] (negative when
  /// this date is in the past). Midnight-normalized, so wall-clock time and
  /// DST transitions never shift the result.
  /// DST-safe: the midnight difference is taken on UTC-anchored values so
  /// every day is exactly 24 hours. Subtracting local midnights instead
  /// yields 23-/25-hour spans on DST days, and `Duration.inDays` truncates
  /// toward zero, so "23 hours" collapsed to 0 and yesterday was labeled
  /// "Today" (and a tomorrow became a "Today") in DST-observing zones.
  int dayOffsetFrom(DateTime reference) {
    final self = DateTime.utc(year, month, day);
    final base = DateTime.utc(reference.year, reference.month, reference.day);
    return self.difference(base).inDays;
  }

  /// Returns a human-readable relative string including the time
  /// (e.g. 'Today at 4:30 PM', 'Yesterday at 9:00 AM', 'Tomorrow at 8:00 PM',
  /// or 'Oct 24, 2023' for anything further away).
  ///
  /// Pass [reference] to evaluate "today"/"yesterday" against a pinned clock
  /// instead of [DateTime.now].
  String toRelativeString({DateTime? reference}) {
    final now = reference ?? DateTime.now();
    if (isTodayOn(now)) return 'Today at ${toTimeString()}';
    if (isYesterdayOn(now)) return 'Yesterday at ${toTimeString()}';
    if (isTomorrowOn(now)) return 'Tomorrow at ${toTimeString()}';
    return toStandardFormat();
  }

  /// True when this date is in the future relative to [reference]
  /// (defaults to now). Compares instants, not calendar days.
  bool isAfterNow({DateTime? reference}) =>
      isAfter(reference ?? DateTime.now());

  /// True when this date is strictly before the start of today.
  ///
  /// Compares against midnight, not the current instant, so "today at 8 AM"
  /// is not classified as past at 6 PM.
  bool get isPast => isBefore(DateTime.now().startOfDay);

  /// Start of this date's calendar day (00:00:00.000).
  DateTime get startOfDay => DateTime(year, month, day);

  /// End of this date's calendar day (23:59:59.999).
  DateTime get endOfDay => DateTime(year, month, day, 23, 59, 59, 999);

  /// First day of this date's month at midnight.
  DateTime get startOfMonth => DateTime(year, month);

  /// Last day of this date's month at 23:59:59.999.
  DateTime get endOfMonth =>
      DateTime(year, month, DateTime(year, month + 1, 0).day, 23, 59, 59, 999);

  /// True when this date falls in the same calendar month as [other].
  bool isSameMonthAs(DateTime other) =>
      year == other.year && month == other.month;

  /// First day of this date's week (Monday-based, matching the app's
  /// weekly analytics buckets).
  ///
  /// Uses wall-clock day arithmetic, not `subtract(Duration(days: n))`: across
  /// a midnight DST transition the Duration form lands on 23:00 the previous
  /// day or 01:00 on Monday, so "this week" filters silently dropped the first
  /// hour of Monday (same fix as [DateUtils.startOfWeek]).
  DateTime get startOfWeek =>
      DateTime(year, month, day - (weekday - DateTime.monday));

  /// Last instant of this date's week (Sunday 23:59:59.999).
  ///
  /// Uses calendar-day arithmetic instead of `add(Duration(days: 7))`: across
  /// a DST change the Duration form is 23/25 hours and lands on Saturday
  /// 23:59:59.999 or Monday 00:59:59.999 instead of Sunday night.
  DateTime get endOfWeek => DateTime(
    startOfWeek.year,
    startOfWeek.month,
    startOfWeek.day + 7,
  ).subtract(const Duration(milliseconds: 1));

  /// Number of days in this date's month (28..31).
  int get daysInMonth => DateTime(year, month + 1, 0).day;

  /// True when this date is the last day of its month.
  bool get isLastDayOfMonth => day == daysInMonth;

  /// This date shifted by [months], clamped to the target month's length so
  /// `Jan 31 + 1 month` lands on Feb 28/29 instead of overflowing into March.
  DateTime addMonths(int months) {
    final target = DateTime(year, month + months);
    final lastDay = DateTime(target.year, target.month + 1, 0).day;
    return DateTime(
      target.year,
      target.month,
      day > lastDay ? lastDay : day,
      hour,
      minute,
      second,
      millisecond,
      microsecond,
    );
  }

  /// Relative date without the clock part ('Today', 'Yesterday', 'Tomorrow',
  /// otherwise the [toStandardFormat] rendering).
  String toRelativeDateString({DateTime? reference}) {
    final now = reference ?? DateTime.now();
    final offset = dayOffsetFrom(now);
    if (offset == 0) return 'Today';
    if (offset == -1) return 'Yesterday';
    if (offset == 1) return 'Tomorrow';
    return toStandardFormat();
  }

  /// True when this date and [other] fall on the same week (Monday start),
  /// independent of time-of-day.
  bool isSameWeekAs(DateTime other) => startOfWeek == other.startOfWeek;

  /// A friendly relative day-year label: `Mar 4` for the current year and
  /// `Mar 4, 2024` for older captures, without repeating the full date in
  /// list rows.
  String toCompactDateString({DateTime? reference}) {
    final now = reference ?? DateTime.now();
    final formatter = DateFormat(
      year == now.year ? 'd MMM' : 'd MMM yyyy',
      _labelLocale,
    );
    return formatter.format(this);
  }
}

/// Greeting/deadline helpers for the home header.
extension HeaderDateLabels on DateTime {
  /// `Good morning`, `Good afternoon`, `Good evening` by local hour.
  String get greeting {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  /// True when the date is in a previous calendar year.
  bool get isLastYear => year < DateTime.now().year;
}
