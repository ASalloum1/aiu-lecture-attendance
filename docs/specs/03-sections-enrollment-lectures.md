# SPEC 03: Sections, Enrollment, and Lectures

Status: approved and published as [SPEC 03, issue #23](https://github.com/ASalloum1/aiu-lecture-attendance/issues/23).

Source: [university requirements PDF](../requirements/project-requirements.pdf), FR14-FR22 on page 3, database definitions on pages 6-9, relevant screens on pages 11-12, and the third work package on page 13. Apply the [shared requirements and testing rules](README.md).

> **Spec 04 depends on this work.** Before changing code, read "Protect Spec 04" in `AGENTS.md`: the date and status formats to save, the files not to change, and the tests that must still pass.

## Problem Statement

Staff need to connect subjects, instructors, academic periods, and students into sections and manage the lectures whose student attendance will be recorded.

## Solution

Provide section and academic-period entry, student enrollment and withdrawal, and the required lecture schedule operations. Preserve lecture status so attendance recording can reject cancelled or nonexistent lectures.

## User Stories

1. **FR14:** As authorized academic staff, I want to specify the academic semester, so that sections belong to the correct academic period.
2. **FR15:** As authorized academic staff, I want to create a section linked to a subject, instructor, semester, and section number, so that the taught section is recorded correctly.
3. **FR16:** As authorized academic staff, I want to register a student in a section, so that the system knows which subject section the student studies.
4. **FR17:** As an authorized user, I want to view a section's registered students, so that I can see its enrollment list.
5. **FR18:** As an authorized user, I want to create a lecture with its section, date, and start and end times, so that the lecture is scheduled.
6. **FR19:** As an authorized user, I want to view lectures by day, subject, or instructor, so that I can find the relevant schedule.
7. **FR20:** As an authorized user, I want to edit a lecture's time or details, so that the schedule reflects corrections.
8. **FR21:** As an authorized user, I want to cancel a lecture while retaining its record when needed, so that its status remains available to the system.
9. **FR22:** As a user recording attendance, I want cancelled or nonexistent lectures to be rejected, so that attendance is not stored for an invalid lecture.
10. As authorized academic staff, I want to cancel a student's section registration, so that the registration screen supports the withdrawal operation shown on PDF page 12.

## Implementation Decisions

- Reuse the supplied sections, enrollments, and lectures tables and their relationships to students, instructors, and subjects.
- Represent semester and academic year through the supplied section fields. The PDF supplies eight tables and no separate academic-period table; specifying the period does not require adding a ninth table.
- Enforce the supplied unique section combination and student-section enrollment pair. Enrollment status is active or withdrawn, as specified.
- Provide the required section, registration, and lecture-schedule interfaces using the shared Arabic/RTL foundation.
- Use the lecture date, start time, end time, optional topic, and supplied lecture status values. Apply date, required-field, permission, duplicate, and state validation relevant to these operations.
- Cancellation must preserve the lecture record as required rather than introducing a lecture-deletion feature.
- Make the current lecture existence and cancellation state available to the attendance flow. Specification 04 must enforce this condition when it saves attendance; FR22 is primarily owned here and verified across the integration.
- Keep student, instructor, subject, and staff-account management in their owning specifications.

## Testing Decisions

Use the real local database through the relevant user flows:

- **FR14:** The selected semester and academic year are saved with the section and shown correctly after reopening.
- **FR15:** A section is saved with the chosen subject, instructor, period, and number; an identical prohibited section combination is rejected.
- **FR16:** Registering a student connects that student to the intended section without duplicate enrollment records.
- **FR17:** The displayed registration list reflects the students registered in that section.
- **FR18:** A lecture can be created with the required section, date, and times and then reopened from the schedule.
- **FR19:** Day, subject, and instructor selections display the corresponding lectures.
- **FR20:** Editing a lecture updates its persisted details and the displayed schedule.
- **FR21:** Cancelling a lecture records the cancelled state while retaining its record.
- **FR22:** After integration with specification 04, attendance cannot be saved for a cancelled lecture or a lecture that does not exist.
- Withdrawal through the registration interface updates the supplied enrollment state and is reflected when registration data is reopened.
- Required-field errors, invalid references, relevant date/state validation, permissions, Arabic/RTL presentation, and persistence behave correctly.

At specification drafting time, no application tests are present. Reuse the shared approved test boundary and project checks established during implementation.

## Out of Scope

Academic-record management owned by specification 02, attendance recording and reporting owned by specification 04, and scheduling features absent from the university requirements.

## Further Notes

- Depends on specification 01 and the student, instructor, and subject records from specification 02.
- Supplies section, enrollment, lecture, and lecture-status data to specification 04 and student-detail views.
- Each contributor supplies tests, screen captures, and a contribution description for their own implementation.

## Implementation Sub-issues

- [#8: Create sections for an academic period](https://github.com/ASalloum1/aiu-lecture-attendance/issues/8)
- [#9: Enroll and withdraw students and show the section roster](https://github.com/ASalloum1/aiu-lecture-attendance/issues/9)
- [#10: Create lectures and browse the schedule](https://github.com/ASalloum1/aiu-lecture-attendance/issues/10)
- [#11: Edit and cancel lectures while preserving their records](https://github.com/ASalloum1/aiu-lecture-attendance/issues/11)
