# SPEC 04: Attendance, Reports, and Submission

Status: approved and published as [SPEC 04, issue #24](https://github.com/ASalloum1/aiu-lecture-attendance/issues/24).

Source: [university requirements PDF](../requirements/project-requirements.pdf), percentage objectives on page 1, FR23-FR30 on page 3, FR31-FR36 on page 4, attendance schema on pages 8-10, screens on pages 11-12, and testing/submission requirements on pages 13-15. Apply the [shared requirements and testing rules](README.md), including unresolved detail C2.

## Who Builds and Who Explains (masaghannam and Ahmed Salloum)

Read this before studying or presenting this specification. The unit numbers are the ones in the university requirements PDF.

| Unit in the PDF | Requirements | Built by | Explains it in the interview |
| --- | --- | --- | --- |
| 5: Attendance management | FR23-FR30 | masaghannam | **masaghannam** |
| 6: Reports (absence ranking and counts) | FR34, FR35 | masaghannam | **masaghannam** |
| 6: Search, date filter and home statistics | FR31-FR33, FR36 | masaghannam | **Ahmed Salloum** |

Where to study each unit:

| File | masaghannam explains | Ahmed explains |
| --- | --- | --- |
| `lib/screens/attendance/select_lecture_screen.dart`, `take_attendance_screen.dart`, `lib/providers/attendance_provider.dart` | Choose a lecture, mark, save (FR23-FR26, FR30) | |
| `lib/services/attendance_service.dart`, `lib/database/attendance_dao.dart` | Rules, permissions and saving | The saved records that search reads |
| `lib/screens/attendance/attendance_history_screen.dart` | View and correct (FR27, FR28) | Search and filters (FR31-FR33) |
| `lib/services/report_service.dart`, `lib/screens/reports/` | Percentage calculation (FR29), absence ranking and counts (FR34, FR35) | |
| `lib/screens/dashboard/dashboard_screen.dart` | | Home page statistics (FR36) |

## Problem Statement

Instructors need to record and correct lecture attendance. Authorized staff and supervisors need attendance history, counts, percentages, and the specified reports. The team must submit the required application, demonstration data, screenshots, and report.

## Solution

Provide the attendance and report flows on top of the existing academic records, enrollments, and lectures, then coordinate integration checks and the university submission materials. Each contributor remains responsible for evidence and documentation of their own work.

## User Stories

1. **FR23:** As an authorized instructor, I want to select a lecture and see its registered students, so that I can begin recording attendance.
2. **FR24:** As an authorized instructor, I want to mark a student present, absent, late, or excused, so that the required attendance state is recorded.
3. **FR25:** As an authorized instructor, I want to save attendance in SQLite, so that the records are stored locally.
4. **FR26:** As an authorized user, I want duplicate attendance records for the same student and lecture to be prevented, so that the attendance history stays consistent.
5. **FR27:** As an authorized user, I want to correct an attendance state, so that recording errors can be fixed.
6. **FR28:** As an authorized user, I want to view attendance by student or lecture, so that I can inspect the relevant history.
7. **FR29:** As an authorized user, I want a student's attendance and absence percentages for a subject, so that I can assess the student's attendance in that subject. Absence percentage is also required by the learning objectives on PDF page 1 and the reports screen on page 12.
8. **FR30:** As a user recording attendance, I want confirmation after records are saved successfully, so that I know the operation completed.
9. **FR31:** As an authorized user, I want to search attendance for a specific student, so that I can inspect that student's record.
10. **FR32:** As an authorized user, I want to search a subject's lectures and attendance, so that I can inspect that subject's records.
11. **FR33:** As an authorized user, I want to filter attendance by a date period, so that I can inspect the selected interval.
12. **FR34:** As an authorized report viewer, I want to see the students with the most absences in a subject, so that I can review the absence report.
13. **FR35:** As an authorized report viewer, I want counts of presence, absence, and lateness, so that I can inspect the required attendance totals.
14. **FR36:** As an authorized user, I want the required dashboard statistics, so that I can see the application's academic and attendance totals.
15. As a team member, I want to verify the integrated application, so that the required features work together before submission.
16. As a team member, I want to assemble the required source code, sample database, screenshots, and report, so that the semester assignment can be submitted and discussed.

## Implementation Decisions

- Use the supplied attendance table and its links to lectures, students, and the recording user. Obtain section membership and subject information through the existing records.
- Use exactly the supplied present, absent, late, and excused attendance states.
- Show the registered students for the chosen lecture, save their states, and allow authorized corrections without creating a second student-lecture attendance row.
- Respect staff permissions and the instructor's own lecture access. Integrate the invalid-lecture guard from FR22 so cancellation or a nonexistent lecture prevents attendance storage.
- Provide attendance recording, attendance history, student/subject/date search, the specified reports, and dashboard statistics using the shared Arabic interface.
- Cover both dashboard descriptions in the PDF: student, subject, lecture, and attendance-record totals in FR36, plus section count and today's lectures shown in the page 11 dashboard description.
- Calculate the attendance and absence percentages only after C2 is resolved. Do not invent how late/excused states or the set of counted lectures affect either percentage, or assume absence is 100 minus attendance.
- Counts and reports must reflect saved attendance and authorized corrections. Student-detail presentation remains in specification 02 and uses these saved records.
- Keep reporting inside the application; the PDF requires report views and does not request an export feature.

### Submission Contract

- Assemble the application source code and a copy of the SQLite database containing demonstration data, as required on page 13.
- Collect screenshots of every application screen. Each contributor supplies screenshots and verification of their own part.
- Compile the final report with the required cover information: assignment title, course, semester, instructor, course code, and university logo.
- Include the required student table with Arabic student name, student number, class, and contribution. Include only students who actually participated.
- Describe the implemented assignment and each participant's actual contribution, following the report guidance supplied in the course. Additional course report guidance is not present in the PDF and must be obtained when the final report is prepared.
- Package the required materials in a ZIP or RAR using the naming pattern on PDF page 14, substituting the actual class and Arabic student names. Preserve that supplied pattern rather than guessing a different academic term from the current date.
- The source requests explanation of extra features only if they exist; this project implements the required scope only.
- Attribute outside sources used, as instructed by the PDF, and prepare the team to demonstrate and discuss the submitted work. Do not invent missing student or course details.

## Testing Decisions

Use the approved user-interface-to-SQLite boundary and actual persisted records:

- **FR23:** Selecting a lecture displays its registered students.
- **FR24:** Each of the four supplied attendance states can be selected and reopened correctly.
- **FR25:** Saved attendance persists after reopening the records and restarting the application.
- **FR26:** Saving or correcting attendance does not create duplicate student-lecture rows.
- **FR27:** An authorized correction changes the saved state; users without the required permission cannot make the correction.
- **FR28:** Student and lecture history views show the corresponding saved records.
- **FR29:** After C2 is resolved, verify both approved percentage formulas against known attendance data, including their agreed boundary cases.
- **FR30:** Success confirmation appears for a successful save; an unsuccessful save is not presented as successful.
- **FR31:** Student searches show the selected student's attendance.
- **FR32:** Subject searches show the corresponding lectures and attendance records.
- **FR33:** Date filtering limits results to the selected period.
- **FR34:** The absence report identifies the students with the most recorded absences in the chosen subject.
- **FR35:** Reported presence, absence, and lateness totals match the stored states and reflect corrections.
- **FR36:** The dashboard figures match the applicable records, including the additional page 11 fields.
- Integration checks cover account permissions, academic records, registration, lecture cancellation, attendance storage, student details, and reports. The assigned owners verify and fix their own affected behavior.
- Verify local/offline use and Arabic/RTL presentation in the completed application.
- Inspect the submission archive for the required source, sample database, complete screenshots, report sections, actual contribution table, and specified filename format. These are submission checks, not additional application features.

At specification drafting time, no application tests are present. Reuse the shared approved testing approach and project checks established during implementation. Submission verification is complete only when the actual materials have been inspected.

## Out of Scope

Authentication, academic-record writes, section registration, and lecture-management interfaces owned by specifications 01-03. Features beyond the assignment, including future server synchronization and report export.

## Further Notes

- Depends on the data and permissions supplied by specifications 01-03. Integration and submission happen after their applicable functionality exists.
- Resolve C2 before implementing attendance and absence percentages; leave no unapproved formula hidden in code or tests.
- Student assignments remain undecided. Coordinating the final report does not transfer every contributor's testing, screenshots, and contribution documentation to this specification's eventual owner.

## Implementation Sub-issues

- [#12: Record lecture attendance and confirm local saves](https://github.com/ASalloum1/aiu-lecture-attendance/issues/12)
- [#13: Correct attendance and view student or lecture history](https://github.com/ASalloum1/aiu-lecture-attendance/issues/13)
- [#14: Search attendance by student or subject and filter dates](https://github.com/ASalloum1/aiu-lecture-attendance/issues/14)
- [#15: Show absence rankings and attendance counts](https://github.com/ASalloum1/aiu-lecture-attendance/issues/15)
- [#16: Show student attendance and absence percentages for a subject](https://github.com/ASalloum1/aiu-lecture-attendance/issues/16)
- [#17: Show the required dashboard statistics](https://github.com/ASalloum1/aiu-lecture-attendance/issues/17)
- [#19: Verify the integrated assignment flows](https://github.com/ASalloum1/aiu-lecture-attendance/issues/19)
- [#20: Assemble the required semester submission](https://github.com/ASalloum1/aiu-lecture-attendance/issues/20)
