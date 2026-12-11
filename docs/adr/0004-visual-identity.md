# Visual identity «سَكينة» with Readex Pro

On 2026-12-11 the user approved direction «سَكينة» (ui-ux-pro-max "Soft UI Evolution") for the existing screens, built with `ui-ux-pro-max` as recorded in [frontend-skill.md](frontend-skill.md). Its typography is replaced by the font from direction «نبض»: Readex Pro, a variable font (wght 160–700) under the SIL Open Font License, bundled at `assets/fonts/readex_pro/` with its licence so the app needs no network. This supersedes the "system Arabic-capable typography" clause of frontend-skill.md.

`lib/theme/app_theme.dart` holds every colour; widgets read theme roles, never hex values.

| Token | Light | Dark |
| --- | --- | --- |
| Primary (Material `primary`) | #4F46E5 | #A5B4FC |
| On primary | #FFFFFF | #1E1B4B |
| Accent (`tertiary`) | #16A34A | #4ADE80 |
| Background | #F5F6FB | #12121F |
| Card (`surface`) | #FFFFFF | #1C1C2E |
| Soft tint (`secondaryContainer`) | #EEF0FF | #2A2A45 |
| Text (`onSurface`) | #1E1B4B | #ECECF8 |
| Secondary text (`onSurfaceVariant`) | #5B5B7A | #B4B4CC |
| Error | #DC2626 | #FCA5A5 |

The approved values are used as given. The direction did not specify the dark-mode secondary text, tint, or error, or the remaining Material roles, so those were derived. `test/visual_identity_test.dart` checks that each text and background pair meets WCAG AA. The shapes are 12 px fields and buttons, 16 px cards, and two layered low-opacity shadows. Inputs are filled with a 2 px primary focus border. Only the login header has the indigo gradient. Icons are Material Rounded or Outlined.

Alternatives the user did not choose:

- «منارة» (Swiss Modernism 2.0): navy and amber, IBM Plex Sans Arabic, flat cards with 8 px corners and hairline borders.
- «نبض» (Material 3 Expressive): teal, pill shapes, tonal cards. Only its font was adopted.

The design's own fonts, Noto Kufi Arabic and Noto Sans Arabic, were replaced with Readex Pro at the user's request.

After reviewing the Android implementation, the user approved limiting system text scaling to 1.0–1.5× because larger Arabic text caused clipped labels and an unusable role menu. Page headings grow to at most 1.15× to preserve their hierarchy on narrow phones. This deliberately limits larger accessibility text settings; scrolling and wrapping remain available. Keeping unlimited scaling would require a broader layout redesign, which was not selected.

Field labels remain above their inputs, wrap without ellipses, and merge into the input's accessibility semantics. The role field uses the same leading icon treatment as other inputs and a rounded expansion arrow. Drawer destinations use outlined icons consistently. The login button reads «تسجيل الدخول». Dark cards have a subtle themed border in addition to the layered shadows, since shadows alone do not clearly separate dark surfaces.
