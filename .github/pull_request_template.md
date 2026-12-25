## Summary

<!-- Briefly explain the requirement or problem and the resulting behavior. -->
<!-- Show the smallest useful diagram, diff sketch, pseudocode, or file tree. -->

**Requirement or task:** <PDF requirement ID or agreed task>

**Merge route:** <task-branch -> sandbox, or sandbox -> main>

```text
<smallest diagram, diff sketch, or tree showing the change>
```

## Evidence

- **Before:** <screenshot, output, or failing test run>
  **After:** <screenshot, output, or passing test run>

<!-- Name the exact checks and results. Include Arabic/RTL screenshots for UI changes. -->
<!-- For added or changed tests, include evidence of failure before correction and success after it. -->
<!-- For documentation-only changes, a before/after diff and concrete review evidence are sufficient. -->

**Unrun checks and blockers:** <details, or None>

## Merge Danger

**Door:** <one-way or two-way>

<!-- Explain hard-to-reverse changes and rollback limits when relevant. -->

**Blast Radius:** <one-word description of the affected scope>

<!-- Describe affected behavior and possible consequences. Include SQLite schema/data impacts when relevant. -->

**Remaining issues:** <details, or None>

## Spec 04 Protection

- [ ] All tests pass, including `test/attendance_ui_test.dart`, with no Spec 04 test edited or skipped.
- [ ] No Spec 04 file changed, or masaghannam agreed (see "Protect Spec 04" in `AGENTS.md`).
