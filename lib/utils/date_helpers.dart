/// Dates are stored as text "YYYY-MM-DD", so comparing text compares dates.
String isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// True when [date] is inside the chosen period; a missing end is open.
bool inPeriod(String date, DateTime? from, DateTime? to) =>
    (from == null || date.compareTo(isoDate(from)) >= 0) &&
    (to == null || date.compareTo(isoDate(to)) <= 0);
