# AIU MAP project structure

On 2026-12-22 the project owner chose the exact Dart file paths shown on pages 10–11 of the university PDF. Grouping related classes within those files keeps the tree identical to the handout. The trade-off is that the authentication screen and theme files now contain several widgets. Files for unfinished tasks contain only a comment identifying the relevant issue.

`AuthProvider` owns the current session and notifies the route builder when authentication changes. A logout invalidates pending sign-ins. `AuthService` verifies credentials and rechecks the active user before writing account changes. Keeping the session notifier in the service would combine those responsibilities. The provider uses Flutter's existing `ChangeNotifier` and `ListenableBuilder` mechanism.

The section DAO maps SQLite results to section, subject and instructor models. The section list uses the models for saved details and keeps transient form selections locally. The database schema, permissions and offline behavior are unchanged.
