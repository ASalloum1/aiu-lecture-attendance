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

Application implementation starts with [issue #1](https://github.com/ASalloum1/aiu-lecture-attendance/issues/1). This preparation baseline contains requirements and working instructions, not a runnable Flutter application. Run and test instructions will be added with the application setup, using the project's actual configuration.
