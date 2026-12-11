# SPEC 01: Foundation, Database, and Authentication

Status: approved and published as [SPEC 01, issue #21](https://github.com/ASalloum1/aiu-lecture-attendance/issues/21).

Source: [university requirements PDF](../requirements/project-requirements.pdf), pages 1-2, 4-12, and the first work package on page 13. Shared scope, testing rules, and resolved clarification C1 are defined in the [specification index](README.md).

## Problem Statement

University staff need a local application that keeps academic and attendance data consistently and allows each user to access the functions permitted for their role.

## Solution

Provide the Flutter application foundation, the supplied SQLite database, the shared Arabic interface, and the required login and user-account functions. Other specifications build their feature screens and operations on this foundation.

## User Stories

1. **FR1:** As a user, I want to sign in with my username and password, so that I can access the application.
2. **FR2:** As a user, I want the application to identify my role after sign-in, so that I can use the functions permitted for that role.
3. **FR3:** As an authorized administrator, I want to add user accounts with the required details and role, so that the required staff can use the system.
4. **FR4:** As a signed-in user, I want to log out and return to the login screen, so that my session ends.
5. **FR5:** As a user, I want to change my password, so that I can update my account credentials.
6. As a user, I want the application to store its data locally, so that I can use its core functions offline.
7. As an Arabic-speaking user, I want Arabic RTL screens and consistent navigation, so that I can access the required modules clearly.

## Implementation Decisions

- Use Flutter and Dart with local SQLite. The foundation initializes the database and shared navigation, theme, Arabic/RTL support, and application state updates required by the PDF.
- Follow the supplied application structure and separation of models, database access, services, screens, and shared widgets. Choose only the implementation details necessary for the assignment.
- User roles are admin, registrar, instructor, and supervisor. Apply the responsibilities on PDF page 2: full administration; academic data management and student registration; the instructor's lectures and attendance recording; and report viewing, respectively.
- Account records use the supplied password_hash field rather than storing plaintext passwords. Do not add a remote identity service or additional authentication flows.
- Provide the required login, account creation, and password-change interactions. The PDF does not prescribe a separate screen for each interaction.
- Provide the shared Drawer and AppBar, including logout and the current screen title. Destination screens belong to their respective specifications.
- Create the supplied eight tables and indexes. Feature operations on these tables belong to specifications 02-04; creating a table does not make all its business operations part of this specification.

### Database Contract

All eight tables use an auto-incrementing integer id primary key. Follow the source's required/optional columns and defaults.

| Table | Supplied columns after id | Relationships and constraints |
| --- | --- | --- |
| users | username, password_hash, full_name, email, user_type, is_active, created_at | Required unique username; required password hash, full name, and role; role restricted to the four supplied values; active defaults to 1; creation timestamp defaults to current time |
| students | student_number, full_name, email, phone, department, enrollment_year, is_active, created_at | Required unique student number and required full name; active defaults to 1; creation timestamp defaults to current time |
| instructors | user_id, employee_number, specialization | Required unique user reference; employee number is unique when provided |
| subjects | subject_code, subject_name, credit_hours, department, is_active | Required unique code and required name; required credit hours default to 1; active defaults to 1 |
| sections | subject_id, instructor_id, section_number, semester, academic_year | All supplied columns required; references to subject and instructor; unique subject, section number, semester, and academic year combination |
| enrollments | student_id, section_id, enrolled_at, status | Required student and section references; required timestamp defaults to current time; required status is active or withdrawn and defaults to active; unique student-section pair |
| lectures | section_id, lecture_date, start_time, end_time, topic, status, created_at | Required section, date, and times; required status is scheduled, completed, or cancelled and defaults to scheduled; required creation timestamp defaults to current time |
| attendance | lecture_id, student_id, attendance_status, notes, recorded_by, recorded_at | Required lecture and student references; required status is present, absent, late, or excused; optional recording-user reference; required recording timestamp defaults to current time; unique lecture-student pair |

- Enable foreign keys. All supplied foreign keys use restricted deletion except the optional attendance recording-user reference, which is set to null when that referenced user is deleted. This database rule does not introduce a user-deletion feature.
- Preserve the source indexes on student number, subject code, section instructor, enrollment section/status, lecture section/date, attendance student/status, and attendance lecture.
- The complete SQL definitions in the source remain authoritative for types, nullability, and defaults. C1 requires per-table email validation without adding SQLite email constraints.

## Testing Decisions

Use the approved application-to-SQLite boundary and observable outcomes. Verify:

- **FR1:** Correct credentials open the permitted application area; incorrect credentials do not open it.
- **FR2:** The four roles receive the access described in the PDF; a role cannot use functions outside its responsibilities.
- **FR3:** An authorized user can save a valid account; duplicate usernames and missing required details are rejected with suitable messages. Reject duplicate provided emails within users; an email in students alone does not prevent account creation (C1).
- **FR4:** Logout returns to login and ends access through the previous session.
- **FR5:** After a successful password change, the new password works and the old password no longer authenticates that account.
- The application initializes the eight-table database, retains saved data after reopening, and operates locally without a network connection.
- Focused SQLite checks verify the specified foreign keys, uniqueness constraints, allowed states, defaults, and indexes.
- Arabic text, RTL layout, shared navigation, and the logout action work in the completed applicable screens.

At specification drafting time, there is no existing application test suite to reuse. Use the approved test boundary and reuse project checks as implementation establishes them; this specification does not add a second testing architecture.

## Out of Scope

Student, instructor, subject, section, enrollment, lecture, attendance, and report feature implementations owned by specifications 02-04. Features not required by the university PDF.

## Further Notes

- This specification has no preceding application specification and is the first implementation section.
- Supply the foundation and database contract needed by the remaining specifications. The sub-issues below track the approved implementation scope.
- Apply resolved C1 for account email uniqueness, as recorded in the specification index.

## Implementation Sub-issues

- [#1: Run the local app with login, role-aware navigation, and logout](https://github.com/ASalloum1/aiu-lecture-attendance/issues/1)
- [#2: Create staff user accounts with the required role and validation](https://github.com/ASalloum1/aiu-lecture-attendance/issues/2)
- [#3: Change the signed-in user password](https://github.com/ASalloum1/aiu-lecture-attendance/issues/3)
