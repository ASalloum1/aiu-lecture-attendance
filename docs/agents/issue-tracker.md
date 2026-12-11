# Issue Tracker: GitHub

Track project tasks in GitHub Issues:
https://github.com/ASalloum1/aiu-lecture-attendance

## Planning and Assignment

Perform these steps only when planning or assignment is explicitly requested:

1. Divide the university PDF requirements into implementation specifications under `docs/specs/`. Preserve the required behavior and reference the relevant PDF sections and requirement IDs.
2. Review the specifications with the user before converting them into implementation issues. Clarify only information needed to implement the stated requirements.
3. Publish each agreed specification as a parent GitHub Issue containing its full scope and testing decisions. Create its implementation issues as native sub-issues, with acceptance checks and native blocking relationships. Keep the existing issue numbers when organizing previously published tasks.
4. Assign each student one specification and the issues belonging to it, using confirmed team members and GitHub usernames. Do not guess identities or assignments.

## Implementing an Assigned Issue

Each student works through the issues in their assigned specification one at a time. A request such as `implement #123`, or its natural-language equivalent, starts implementation of that issue.

1. Use GitHub MCP to read the requested implementation issue and its comments. Read its parent specification issue and the relevant existing code without requiring the student to copy the issue text.
2. Check the issue's dependencies. If a blocker is unresolved, report it and wait for direction instead of implementing another issue automatically.
3. Implement the requested issue within its specification's scope, following the branch workflow in `AGENTS.md`.
4. Run the issue's acceptance checks and the relevant project checks.
5. Summarize the changes, verification results, and remaining problems. Follow the commit, push, and pull request permissions in `AGENTS.md`.

Stop after the requested issue. Start the next issue when the student requests it. Do not regenerate specifications, create additional issues, or change assignments unless explicitly requested.

## Workflow

- Use the configured GitHub MCP connection.
- Verify the repository and authenticated account before writing.
- Create tasks only for implementing, testing, or documenting the university requirements.
- Include the relevant PDF requirement IDs where applicable, task scope, acceptance checks, and dependencies.
- Keep one implementation task per issue.
- Read the issue and its comments before starting work.
- Assign an issue to the team member responsible for it.
- Record blockers and questions in the issue.
- Link the implementation pull request to its issue.
- Close an issue after its acceptance checks pass and its implementation is merged.
- Follow the label meanings in `triage-labels.md`.
- Creating issues or changing their state requires an authorized task; reading an issue does not authorize edits.

## Dependencies

Use native issue dependencies when supported by the available connection. Otherwise, record `Blocked by: #<number>` in the issue body. Start dependent work after its blockers are resolved.

## Pull Requests as a Request Surface

PRs as a request surface: no.
