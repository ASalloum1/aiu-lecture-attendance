# Attendance and absence by recorded teaching time (C2)

The project owner chose duration weighting on 2026-12-29 for FR29. The
[AIU attendance rules](https://www.aiu.edu.sy/en/attendance-and-examinations)
refer to semester teaching hours. The application reports progress from saved
records, without determining exam eligibility or withdrawal.

For one student, subject and selected period, sum the scheduled minutes
(end minus start) of lectures with a saved status for that student. Exclude
cancelled lectures. An unmarked lecture contributes nothing. Count each
duration once, using the corrected status.

- Attendance (%) = 100 × (present minutes + late minutes) / total minutes.
- Absence (%) = 100 × (absent minutes + excused minutes) / total minutes.

The project records no arrival time, so late counts in full. An excuse
remains visible as a separate status but does not erase missed hours.
Counting meetings equally would give short and long classes the same weight.
Display two decimal places only at the end. With no counted time, show no
data instead of percentages.
