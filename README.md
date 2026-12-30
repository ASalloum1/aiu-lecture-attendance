# AIU Lecture Attendance

A semester assignment for university lecture management and student attendance, using Flutter, Dart, and local SQLite. The application uses Arabic RTL interfaces and works locally.

## Requirements and Specifications

Implement only the [university requirements](docs/requirements/project-requirements.pdf). The [specification index](docs/specs/README.md) records the approved scope, testing approach, and unresolved details.

| Specification | Scope | GitHub issue |
| --- | --- | --- |
| 01 | Foundation, database, and authentication | [#21](https://github.com/ASalloum1/aiu-lecture-attendance/issues/21) |
| 02 | Students, instructors, and subjects | [#22](https://github.com/ASalloum1/aiu-lecture-attendance/issues/22) |
| 03 | Sections, enrollment, and lectures | [#23](https://github.com/ASalloum1/aiu-lecture-attendance/issues/23) |
| 04 | Attendance, reports, and submission | [#24](https://github.com/ASalloum1/aiu-lecture-attendance/issues/24) |

Each specification issue contains its implementation sub-issues and their blocking relationships. Student assignments are decided separately.

## Working on an Issue

1. Open this repository in your coding assistant and read [AGENTS.md](AGENTS.md).
2. Open your assigned specification and the implementation issue you want to work on.
3. Ask the assistant to `implement #<issue-number>`.
4. The assistant reads that issue and its parent specification, checks blockers, implements the requested issue, and runs its acceptance checks. It stops before the next issue.

An issue marked `needs-info` requires its stated clarification. `ready-for-agent` does not override open blockers. See the [issue workflow](docs/agents/issue-tracker.md).

## Branches and Pull Requests

Task branches start from `sandbox`. Task pull requests target `sandbox`; release pull requests go from `sandbox` to `main`. Follow [AGENTS.md](AGENTS.md) for permissions, review, and verification.

Use the [pull request template](.github/pull_request_template.md) when a pull request is requested.

## Application Setup

Install Flutter matching the Dart SDK constraint in [pubspec.yaml](pubspec.yaml), an Android SDK/emulator or an iOS development environment, then run `flutter pub get`. Dependencies are locked in `pubspec.lock`.

The first Android build may download the SDK/NDK components requested by [the Gradle configuration](android/app/build.gradle.kts). Flutter, package, and Gradle caches must be writable. Application runtime does not need these setup downloads or an internet connection.

For a fresh local demonstration database, supply an external JSON file containing a nonempty `DEMO_PASSWORD` value (keep this file outside the repository and restrict access to it). Do not use a real staff password. Run:

```bash
flutter run --dart-define-from-file=/absolute/path/to/demo-defines.json
```

The four demonstration usernames are `admin`, `registrar`, `instructor`, and `supervisor`. They share the externally supplied demo password; each stored password hash has its own random salt. First launch creates the database and these accounts atomically. Reopening retains the data and never resets credentials. An empty/missing password rejects first-time database initialization. Compile-time defines are embedded in demo binaries, so do not distribute these builds with real credentials.

The app opens in Arabic RTL, follows the system light/dark theme, and uses local SQLite without a network service. Signing out clears the in-memory session and navigation history. An administrator can create staff accounts from `المستخدمون` in the Drawer, using a username, full name, password, role, and optional email. Usernames are unique ignoring letter case. Provided emails must have the form `name@domain.tld` without spaces and must be unique within `users`, ignoring letter case; a student may use the same address separately. New accounts are active by default and can sign in after reopening the app. Every signed-in role can change its own password from `تغيير كلمة المرور` in the Drawer. Enter a nonempty new password and choose `حفظ كلمة المرور`; the salted hash persists, and the old password no longer signs in. A session ending or switching while hashing cancels the change.

Administrators and registrars can add students from `الطلاب`, search by name or university number, and manage sections from `الشعب الدراسية`. Saving a student refreshes the current search. A university number and full name are required. Student email addresses are optional and unique within `students` ignoring letter case. A student can be edited, deactivated, or deleted when no enrollment or attendance refers to it, and the details page shows the registered subjects and attendance history. Both roles also manage subjects from `المواد الدراسية`. Administrators link instructor accounts to instructor records from `المدرسون`.

## Verification

```bash
flutter analyze
flutter test test --dart-define-from-file=/absolute/path/to/demo-defines.json
flutter test integration_test/auth_flow_test.dart -d emulator-5554 --no-uninstall \
  --dart-define-from-file=/absolute/path/to/demo-defines.json
flutter test integration_test/staff_account_flow_test.dart -d emulator-5554 --no-uninstall \
  --dart-define-from-file=/absolute/path/to/demo-defines.json
flutter test integration_test/student_flow_test.dart -d emulator-5554 --no-uninstall \
  --dart-define-from-file=/absolute/path/to/demo-defines.json
flutter test integration_test/password_change_flow_test.dart -d emulator-5554 --no-uninstall \
  --dart-define-from-file=/absolute/path/to/demo-defines.json
```

The first-party Flutter integration runner drives the real Arabic UI with the native sqflite plugin. Use a dedicated test emulator without existing application data: Flutter installs a test build with the application's package ID and may replace an incompatible installation. `--no-uninstall` retains the test app after the run. Host SQLite contract checks use sqflite_common_ffi, not mocked persistence. Test fixtures use newly created system temporary directories and never open the normal application database. Keep their artifacts when investigating a failure. No model calls or AI replay cache are involved.

On the current Linux test host, the emulator's Impeller/OpenGLES renderer crashes in host gfxstream. Native verification uses the runtime-only `--no-enable-impeller` option on the test commands above. This does not change application renderer defaults; default-renderer verification remains blocked on that host. Flutter warns that the opt-out is deprecated. Verify offline operation with airplane mode on and Wi-Fi/mobile data off on the dedicated test emulator.

Android package: `edu.aiu.aiu_lecture_attendance`. iOS bundle identifier: `edu.aiu.aiuLectureAttendance`. iOS requires verification on Apple tooling.
