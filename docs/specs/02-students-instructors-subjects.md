# SPEC 02: Students, Instructors, and Subjects

Status: approved and published as [SPEC 02, issue #22](https://github.com/ASalloum1/aiu-lecture-attendance/issues/22).

Source: [university requirements PDF](../requirements/project-requirements.pdf), FR6-FR13 on page 3, relevant database definitions on pages 5-6, screens on pages 11-12, and the second work package on page 13. Apply the [shared requirements and testing rules](README.md).

> **Spec 04 depends on this work.** Before changing code, read "Protect Spec 04" in `AGENTS.md`: the date and status formats to save, the files not to change, and the tests that must still pass.

## Problem Statement

Staff need to maintain student, instructor, and subject information, find students and subjects, and inspect a student's registered subjects and attendance history.

## Solution

Provide the required academic-record screens and local data operations, using the foundation's database and permissions. Connect the student-detail view to the enrollment and attendance records produced by the other specifications.

## User Stories

1. **FR6:** As authorized academic staff, I want to add a student's university number, name, email, and phone, so that the student is recorded in the system.
2. **FR7:** As authorized academic staff, I want to view the registered student list, so that I can find and manage student records.
3. **FR8:** As authorized academic staff, I want to edit a student's personal and academic details, so that the stored information stays correct.
4. **FR9:** As authorized academic staff, I want to delete an unreferenced student or deactivate a student whose related records prevent deletion, so that I can manage student status without breaking those records.
5. **FR10:** As an authorized user, I want to view a student's details, registered subjects, and attendance history, so that I can inspect the student's academic record.
6. **FR11:** As authorized academic staff, I want to search students by name or university number, so that I can find a specific student.
7. **FR12:** As authorized academic staff, I want to add instructors and edit their details, so that instructors can be used in academic records.
8. **FR13:** As authorized academic staff, I want to add subjects, edit their code, name, and credit hours, and search the subject list, so that I can maintain and find the required subject records. Subject search is also specified by the screen description on PDF page 11.

## Implementation Decisions

- Reuse the supplied students, instructors, subjects, and related users records. Follow the schema contract in specification 01.
- An instructor is linked to an existing user account as specified by the supplied user_id relationship. Account creation and password management remain in specification 01.
- Provide the student list, add/edit interactions, student details, instructor-management interactions, and subject-management interactions needed by these requirements, including subject search from PDF page 11. Use the existing shared Arabic interface and state-update approach.
- Use the supplied student fields for personal and academic details; do not expand the student data model.
- Respect the restricted-deletion relationships when implementing FR9 and use the supplied active flag for deactivation. Do not create student login accounts: the PDF's student records and staff user accounts are different entities.
- Student-detail ownership is in this specification. Enrollment information comes from specification 03 and saved attendance information comes from specification 04; display the resulting records without duplicating their write operations.
- Enforce required fields, student-number and subject-code uniqueness, and the relevant source validations. Apply C1 before choosing the scope of email uniqueness checks.

## Testing Decisions

Test user-visible results through the applicable screens with the real local database:

- **FR6:** A valid student can be saved and reopened with the entered details. Missing required values and duplicate university numbers are rejected.
- **FR7:** Saved students appear in the list.
- **FR8:** Edited personal and academic values appear correctly and remain saved after reopening.
- **FR9:** An unreferenced student can be deleted. A referenced student is not deleted in violation of the supplied relationships and can be deactivated while related records remain intact.
- **FR10:** Student details show that student's stored information, registered subjects, and attendance records once their producing specifications are integrated.
- **FR11:** Searches by name and university number return the matching student records.
- **FR12:** Instructor records can be added and updated with their correct user-account link.
- **FR13:** Subject records can be added and their code, name, and credit hours updated. Subject-management search returns matching saved records, as required on PDF page 11. Duplicate subject codes are rejected.
- Provided email addresses follow the PDF's format and whitespace rules. Duplicate-email checks follow the resolved C1 decision.
- Relevant permissions, Arabic/RTL presentation, state updates, and local persistence are preserved.

At specification drafting time, no application tests are present. Follow the shared approved testing approach and reuse project checks established during implementation.

## Out of Scope

Staff account authentication, student enrollment writes, lecture management, attendance recording, and report calculations. Additional record types or management operations not required by the PDF.

## Further Notes

- Depends on specification 01 for the local database, staff accounts, permissions, and shared interface.
- Complete FR10 integration with the records produced by specifications 03 and 04.
- Each contributor supplies tests, screen captures, and a contribution description for their own implementation.
- Apply resolved C1: reject duplicate provided emails within students; an email in users alone does not prevent a student record.

## Implementation Sub-issues

- [#4: Add, list, and search students](https://github.com/ASalloum1/aiu-lecture-attendance/issues/4)
- [#5: Edit, delete, or deactivate students safely](https://github.com/ASalloum1/aiu-lecture-attendance/issues/5)
- [#6: Add and update instructor records](https://github.com/ASalloum1/aiu-lecture-attendance/issues/6)
- [#7: Add, update, and search subjects](https://github.com/ASalloum1/aiu-lecture-attendance/issues/7)
- [#18: Show complete student details with subjects and attendance](https://github.com/ASalloum1/aiu-lecture-attendance/issues/18)
