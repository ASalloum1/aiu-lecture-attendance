# Email uniqueness within each table

On 2026-12-11 the user resolved SPEC 01 clarification C1: provided email addresses are unique within `users` and within `students` separately. Staff accounts and student records are separate entities, so the same person may use the same address once in each table; global uniqueness would impose an unspecified relationship between them.

Validate duplicate emails in application writes and preserve the supplied SQLite schema. This does not provide a database-level guarantee against writes that bypass application validation. A cross-table identity model or additional SQLite constraints are outside this decision.
