# Project Specifications

Status: approved and published as four parent specification issues with native implementation sub-issues.

## Source and Scope

The [university requirements PDF](../requirements/project-requirements.pdf) is the source of truth. This is an unchanged copy of `AIU_MAP_FinalProject_20261PDF_261211_162600.pdf`.

These specifications cover the semester assignment only. They follow the four-part work distribution suggested on PDF page 13. Implementation is limited to the required application and submission materials. The PDF's possible future server synchronization is outside the current assignment.

## Specification Map

| Specification | GitHub parent | Primary functional requirements | Additional PDF sections |
| --- | --- | --- | --- |
| [01: Foundation, Database, and Authentication](01-foundation-database-authentication.md) | [#21](https://github.com/ASalloum1/aiu-lecture-attendance/issues/21) | FR1-FR5 | Roles on page 2; database on pages 4-10; project structure on pages 10-11; common interface on page 12 |
| [02: Students, Instructors, and Subjects](02-students-instructors-subjects.md) | [#22](https://github.com/ASalloum1/aiu-lecture-attendance/issues/22) | FR6-FR13 | Relevant screens on pages 11-12; validations on page 12 |
| [03: Sections, Enrollment, and Lectures](03-sections-enrollment-lectures.md) | [#23](https://github.com/ASalloum1/aiu-lecture-attendance/issues/23) | FR14-FR22 | Relevant screens on pages 11-12; database relationships on pages 6-9 |
| [04: Attendance, Reports, and Submission](04-attendance-reports-submission.md) | [#24](https://github.com/ASalloum1/aiu-lecture-attendance/issues/24) | FR23-FR36 | Dashboard and attendance screens on pages 11-12; shared testing and submission on pages 13-15 |

Each numbered functional requirement has one primary specification. Cross-specification integration must preserve those responsibilities. Student assignments will be decided later.

## Shared Requirements

- Use Flutter, Dart, and local SQLite, as specified by the PDF.
- Core application functions must work offline.
- Application interfaces are Arabic and support RTL. Repository documentation is in English.
- Follow the PDF's proposed models, database access, services, screens, state updates, and shared widgets without introducing a different architecture for this assignment.
- Provide the specified Drawer navigation, AppBar with screen title and logout action, consistent colors, Arabic-capable typography, and meaningful icons. The foundation supplies the shared interface; each feature supplies its own screens.
- Validate required fields, permissions, dates, duplicates, and allowed states in the relevant feature. Required-field validation follows the database's NOT NULL constraints.
- Validate provided email addresses for the format described in the PDF and reject spaces. Email uniqueness has the unresolved detail below.
- Preserve the PDF's eight-table schema, relationships, uniqueness constraints, allowed values, and indexes. Resolve contradictions with the user before changing the supplied design.
- Each contributor tests their own part, supplies screenshots of their screens, and explains their contribution. Integration, relevant UI corrections, and bug fixing are shared responsibilities; specification 04 coordinates the final submission.

## Approved Testing Approach

Use the complete user flow through the application interface and the real local SQLite database as the primary test boundary. Verify observable results and required rejection cases. Reopen saved records, including after restarting the application where persistence is relevant, to verify that data was retained.

Use focused database checks for schema constraints that cannot be established reliably from a screen alone. Do not treat implementation details or mocked persistence as proof of the required behavior. No application code or existing application tests are present when these specifications are written; a test framework has not been selected here.

## Unresolved Details

### C1: Email Uniqueness

PDF page 12 requires non-duplicate email addresses, but the supplied users and students table definitions do not declare their email columns UNIQUE. The document does not specify whether uniqueness is per table or shared across user and student records. Confirm that scope before implementing duplicate-email checks. Do not silently drop the written requirement or invent a new database constraint.

### C2: Attendance and Absence Percentages

FR29 requires a student's attendance percentage for a subject; the learning objectives on PDF page 1 and the reports screen on page 12 also require absence percentage. The PDF does not define either formula, how late and excused states affect them, or which lectures form their denominators. Confirm both formulas and their counted lectures before implementation. Do not assume absence is 100 minus attendance. Recording all four attendance states and displaying their counts does not require inventing these formulas.

## Execution Checkpoint

The specification and task breakdown have been approved. The parent issues contain the specifications, and their native sub-issues contain the implementation tasks and blocking relationships. Student assignments remain deferred. Start with specification 01 only when implementation is requested, and implement one requested sub-issue at a time.
