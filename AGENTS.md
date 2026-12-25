# Project Working Agreement

These instructions apply to every team member and AI assistant working in this repository.

## Project Scope and Requirements

- Project: university lecture management and student attendance tracking.
- Use `docs/requirements/project-requirements.pdf` as the source of truth for scope and application behavior. If it is unavailable, ask for it before making requirements-dependent changes.
- If a user request conflicts with the PDF, explain the conflict and wait for clarification before making any changes. Do not silently override the requirements.
- Treat the PDF as fixed scope. Move directly from requirement mapping to implementation and verification; add no features outside the agreed requirements.
- Ask targeted questions only for missing, ambiguous, or conflicting information needed for implementation.
- Required technologies: Flutter, Dart, and a local SQLite database.
- The application has Arabic interfaces with RTL support, and its core features work offline. English repository documentation does not change the application's language requirements.
- Read the existing code and conventions before editing. Use the simplest solution that fully satisfies the requirements.

## Workflow References

- Follow the procedures documented in this repository directly.
- Track implementation tasks in GitHub Issues. For requests such as `implement #123`, follow the assigned-issue procedure in `docs/agents/issue-tracker.md`. Run planning and assignment steps only when explicitly requested.
- Use the standard issue labels defined in `docs/agents/triage-labels.md`.
- Use a single root `GLOSSARY.md` and `docs/adr/` for domain terminology and consequential implementation decisions. See `docs/agents/domain.md`.

## Required Tools and Setup

- Use GitHub MCP for GitHub operations and `ui-ux-pro-max` for interface design, implementation, and UX review.
- Before the relevant work, check whether these capabilities are already available. If either is missing, set it up using the active assistant's supported installation mechanism and the verified upstream instructions below. Reuse existing installations and preserve existing configuration.
- Complete supported setup steps yourself. Request user involvement only for required sign-in, permissions, or steps the environment cannot perform. Report a setup blocker instead of claiming an unavailable capability is ready.
- Setup permission does not authorize commits, pushes, pull requests, or merges.

### GitHub MCP

- Use the [official GitHub MCP server](https://github.com/github/github-mcp-server). Follow its current setup instructions for the actual AI client and operating system; do not assume a particular editor or configuration format.
- If no GitHub MCP connection exists, configure the official server in that client's supported MCP settings. Prefer the hosted server when the client supports it; otherwise follow the documented local setup.
- Keep authentication secrets outside the repository and committed configuration. Let the user complete any required account authorization.
- Verify setup with a read-only request against the intended repository and confirm the account has the access required for the requested task. A configuration entry alone is not proof of a working connection.
- Use GitHub MCP for repository, issue, pull request, and review operations. Use local Git commands for working-tree changes and branch management. Do not silently substitute GitHub CLI if MCP is unavailable.

### UI/UX Guidance

- Use `ui-ux-pro-max` as this project's visual-design skill. Load its `SKILL.md` before UI work and follow guidance appropriate to Flutter, Arabic, and RTL.
- If it is missing, install it from the [upstream project](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill), following its current instructions for the active assistant. Use a supported skill location without overwriting an existing installation or customizing a copy.
- Verify that the assistant can discover and read the installed skill, and that any scripts needed for the task run successfully. If a new session is required, report that requirement before claiming the skill is active.
- Before frontend design work, read `frontend-skill.md` in the existing decisions directory, or `decisions/frontend-skill.md` if no decisions directory exists. On first design use, record `ui-ux-pro-max`, the date, and the reason: Flutter interface design and Arabic/RTL usability. Reuse it for later UI tasks; change it only at the user's explicit request.
- Skill recommendations must stay within the university requirements and the established stack.

## Branches and Merge Flow

- `main`: stable versions ready for submission.
- `sandbox`: integration of the team's work and verification before a release.
- Task branches: one independent branch per task, created from the latest `sandbox`.
- Use descriptive names, such as `feature/student-management`, `fix/attendance-duplicate`, or `docs/project-report`.
- Task pull requests must target `sandbox`.
- Release pull requests must go from `sandbox` to `main`.
- Workflow: `task branch -> sandbox -> main`.
- Make changes and commits on task branches. Do not work or commit directly on `main` or `sandbox`.
- If a required branch is missing, stop and ask the user before substituting another branch or changing the workflow.

## Task Workflow

1. Inspect the current branch and Git status before editing. Preserve existing changes and keep teammates' work outside your task.
2. For an issue implementation request, read the issue, its comments, its parent specification issue, and the relevant code. Use the existing acceptance checks and define any additional verification needed for that issue before implementation.
3. Fetch the latest `sandbox` before starting a task. Create a separate task branch from it, or resume the existing branch for the same issue. Preserve local changes and never overwrite a teammate's work.
4. Make only the necessary changes while preserving the agreed technologies and architecture.
5. Run the relevant checks and inspect the diff for unrelated changes, secrets, and temporary files.
6. For a student implementing an assigned issue, the implementation request includes permission to publish that task for review. After the required checks pass, commit only the task changes, push the task branch, and open a pull request to `sandbox` linked to the issue. If the branch already has an open pull request to `sandbox`, update it instead of creating a duplicate. Apply the same steps to review fixes. Students stop at review and never merge.
7. Report the pull request link, changes, checks, results, and remaining issues. If a required check or publication step is blocked, explain what remains and do not claim the task is submitted. For other tasks, commit, push, or open a pull request only when requested.

## Review and Merge

- When commits are requested, keep each commit focused on one task with a clear subject.
- Before proposing a task merge into `sandbox`, update the task branch with the latest `sandbox`, resolve conflicts while preserving the team's work, and rerun affected checks.
- Use `.github/pull_request_template.md` for pull request descriptions. Include the change, verification evidence, and remaining limitations or issues.
- The repository owner (`ASalloum1`) reviews student submissions and decides when to merge. The owner may explicitly delegate review and conditional merge to an assistant. The owner's changes and merge decisions do not require a second team member's approval. Review the integrated application before releasing `sandbox` to `main`.
- Merge into `main` only for an agreed release after the required checks pass.
- Verify local Git remotes with Git. Use the configured GitHub MCP connection to confirm the corresponding repository, access, and branch protection settings rather than assuming they exist.

## Implementation Quality and Verification

- Reuse existing components and follow the project's structure, naming conventions, and state management approach.
- Preserve SQLite relationships and constraints. Validate permissions and inputs when implementing the related features.
- Keep plaintext passwords and secrets out of source code, Git files, and logs.
- Use layout properties appropriate for RTL and verify Arabic text and error messages.
- Run static analysis and relevant tests using the project's actual configuration once it exists.
- Verify every new user-facing feature or changed end-to-end flow with end-to-end tests in the project's established framework.
- When adding or changing a test as evidence, observe it fail before the fix or when the behavior it protects is deliberately broken, then pass after correction.
- Do not disable tests or weaken assertions to hide failures. Report unrun checks and their blockers.

## Protecting the Team's Work

- Obtain explicit permission before deleting files or directories, or running Git or database operations that could cause data loss.
- Do not run `reset --hard`, `clean`, force pushes, or branch deletions without permission for the specific operation.
- Preserve unrelated changes. Ask when resolving a conflict would require changing a teammate's work or expanding the task's scope.
- Record consequential architecture, data ownership, or service decisions in `docs/adr/`, following `docs/agents/domain.md`.
- Update this file when the agreed workflow changes. Keep tool settings and commands in their authoritative configuration files.

## Protect Spec 04 (Attendance and Reports)

### Who builds and explains

masaghannam builds PDF units 5 (FR23-FR30) and 6 (FR31-FR36). In the submission interview **masaghannam explains unit 5 and the reports of unit 6 (FR34, FR35)** and **Ahmed Salloum explains the rest of unit 6: search, date filter and home statistics (FR31-FR33, FR36)**. The file-by-file split is at the top of `docs/specs/04-attendance-reports-submission.md`.

### Rules for any other task

Spec 04 reads the data that specs 02 and 03 create. While building those, people and AI assistants must:

1. Not edit, rename, move or delete Spec 04 files (listed in the table in the spec file, plus their widgets, models and tests). If one has a bug or needs a change, tell masaghannam first.
2. In shared files (`lib/config/app_routes.dart`, `lib/screens/dashboard/dashboard_screen.dart`), add lines and keep the attendance, history, reports and home statistics code. When resolving a merge conflict, keep both sides.
3. Save data the way Spec 04 reads it:
   - `lectures.lecture_date` as `YYYY-MM-DD`; `start_time` and `end_time` as 24-hour `HH:MM`.
   - `lectures.status` as `scheduled`, `completed` or `cancelled`. Cancel a lecture by changing its status, never by deleting it.
   - Each instructor row linked to an `instructor` user through `instructors.user_id`.
   - Withdraw a student by setting `enrollments.status` to `withdrawn`, never by deleting the row.
4. Keep the eight-table schema unchanged.
5. Before opening a pull request, run all tests, including `test/attendance_ui_test.dart`. Do not edit, skip or weaken a Spec 04 test to make it pass.
