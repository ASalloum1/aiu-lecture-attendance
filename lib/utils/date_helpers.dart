/// The first and last dates a lecture can have, as in the add lecture screen.
final firstLectureDate = DateTime(1);
final lastLectureDate = DateTime(9999, 12, 31);

/// Dates are stored as text "YYYY-MM-DD", so comparing text compares dates.
String isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// The dates chosen in a filter; a missing end is open.
typedef Period = ({DateTime? from, DateTime? to});
const Period allDates = (from: null, to: null);

/// True when [date] is inside [period].
bool inPeriod(String date, Period period) {
  final (:from, :to) = period;
  return (from == null || date.compareTo(isoDate(from)) >= 0) &&
      (to == null || date.compareTo(isoDate(to)) <= 0);
}
