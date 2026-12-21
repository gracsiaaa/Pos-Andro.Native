# GEMINI.md — Permanent Project Instructions

## 1. Project Identity
- **Application Name**: `POS`
- **Dart Package**: `pos_andro`
- **Android Application ID**: `com.posandro.pos_andro`
- **Version**: `1.0.0+1`
- **Platform**: Android only (Portrait smartphone target; `minSdk 24`, `compileSdk 36`, `targetSdk 36`)
- **Stack**: Flutter `3.47.1` (stable), Dart `3.13.1`, SQLite (`sqflite`), Riverpod, GoRouter
- **Language & Currency**: Bahasa Indonesia UI; Indonesian Rupiah (`IDR`) stored as whole `int`
- **Purpose**: Offline academic POS demonstration (no internet, Laravel API, MySQL, or Firebase)

## 2. Current State & Architecture
- **Roadmap**: Official 5-task roadmap (`TASK 001` Legacy `000–006` = `APPROVED`; `TASK 002` Legacy `007–011` = `IN PROGRESS`; `TASK 003` Legacy `012–017`; `TASK 004` Legacy `018–021`; `TASK 005` Legacy `022–024`). Do not create additional main tasks.
- **Implemented (`TASK 001` — `APPROVED`)**:
  - Bootstrap entry in `lib/main.dart` and `lib/app.dart` (`PosApp`, plus debug-only `--dart-define=DESIGN_PREVIEW=true` gate) and `scripts/dev_env.ps1`.
  - Centralized Material 3 light design tokens in `lib/core/theme/` (`app_colors.dart`, `app_typography.dart`, `app_spacing.dart`, `app_radius.dart`, `app_dimensions.dart`, `app_shadows.dart`, `app_theme.dart`) and locally bundled `Plus Jakarta Sans` (`400`, `500`, `600`, `700` + `OFL.txt`) in `assets/fonts/`.
  - 13 business-independent reusable widgets in `lib/core/widgets/` and interactive dev-only showcase in `lib/features/design_preview/presentation/design_system_preview_screen.dart` with widget & responsive tests under `test/` (validated on Xiaomi POCO F6, 14 screenshots).
- **Active (`TASK 002` — `IN PROGRESS`)**: SQLite persistence (`sqflite`), demo seeder, business services, Splash/Login & session management, Riverpod state management, GoRouter role-based navigation, and SQLite-backed Dashboard (`DASH-001`–`003`). Do not build full Task 003/004 operational screens ahead of schedule.

## 3. Mandatory Reading Order Before Any Implementation
Before writing code or changing configuration in future sessions, read in order:
1. `GEMINI.md` (this file)
2. `AGENTS.md`
3. [docs/DEVELOPMENT_PROGRESS.md](docs/DEVELOPMENT_PROGRESS.md)
4. [docs/DECISIONS.md](docs/DECISIONS.md)
5. [docs/PROJECT_SPEC.md](docs/PROJECT_SPEC.md)
6. [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
7. [docs/BUSINESS_RULES.md](docs/BUSINESS_RULES.md)
8. [docs/DATABASE_SCHEMA.md](docs/DATABASE_SCHEMA.md)
9. [docs/FEATURE_MATRIX.md](docs/FEATURE_MATRIX.md)
10. [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md)
11. [docs/TESTING_STRATEGY.md](docs/TESTING_STRATEGY.md)

## 4. Environment Initialization (Every Shell Session)
Always activate project-local caches before running Flutter, Dart, or Gradle commands in Windows PowerShell 5.1:
```powershell
. .\scripts\dev_env.ps1
```
- `GRADLE_USER_HOME` = `D:\DevCache\Gradle`
- `PUB_CACHE` = `D:\DevCache\Pub`
- Never use `setx`, never modify global PowerShell profiles, never store caches inside `D:\Code\PosAndro`, and preserve `Gradle 9.3.1` / `AGP 9.1.0` / `Java 25` (`D:\Android\jbr`).

## 5. Project Boundaries & Source-of-Truth Hierarchy
Decision hierarchy:
1. Explicit current Product Owner instructions
2. Approved engineering assignments
3. Documented project decisions ([docs/DECISIONS.md](docs/DECISIONS.md))
4. Existing Laravel functional evidence (`D:\Code\pos`)
5. Visual screenshot reference (`KasirFLow.pdf` pages 1 & 5 — visual style only)
6. Existing implementation conventions

Strict boundaries:
- **Workspace**: Work only inside `D:\Code\PosAndro`. Never create `D:\Code\pos\PosAndro`, `D:\Code\PosAndro\pos_andro`, or `D:\Code\PosAndro\PosAndro`.
- **Laravel (`D:\Code\pos`)**: Strictly read-only reference. Never modify files, read `.env`, access live databases, execute PHP/Artisan/Composer, or add backend/API calls.
- **Visual Reference (`KasirFLow.pdf`)**: Preserve at `D:\Code\PosAndro\KasirFLow.pdf`. Use visual styling only; ignore all text, branding, or business flows inside the PDF.
- **Unresolved Decisions**: Never silently resolve conflicting requirements or unconfirmed `Pending`/`Proposed` decisions; flag them explicitly.

## 6. Coding, UI, Database, and Testing Rules
- **Scope Control**: Work strictly on the currently assigned task. Preserve existing working code and avoid unrelated refactoring.
- **Dependencies**: Do not add dependencies outside the approved task scope.
- **UI Consistency**: Follow tokens, spacing, radii, and reusable components in [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md). Avoid duplicate widgets or hardcoded styles.
- **Architecture & Business Logic**: Keep raw SQL and financial logic out of UI widgets. Enforce authorization checks in business services, not just navigation/UI.
- **Database Consistency**: Follow [docs/DATABASE_SCHEMA.md](docs/DATABASE_SCHEMA.md). Store money as `INTEGER` rupiah, enable foreign keys (`PRAGMA foreign_keys = ON`), execute multi-table writes inside a single `sqflite` transaction using the provided transaction executor, and avoid nested independent transactions.
- **Business Rules**: Follow [docs/BUSINESS_RULES.md](docs/BUSINESS_RULES.md). Never silently alter business rules or hardcode production business data (demo seed data only belongs in the designated seeder).
- **Testing & Quality**: Run `dart format`, `flutter analyze`, `flutter test`, and targeted verification before completion. Never claim tests passed without actual execution output.

## 7. Reporting & Progress Tracking
- Update [docs/DEVELOPMENT_PROGRESS.md](docs/DEVELOPMENT_PROGRESS.md) upon completing an assigned task (only mark tasks `COMPLETED` after actual verification).
- Report incomplete work, pending device checks, warnings, and unresolved blockers honestly with exact command exit codes and file paths.
- Follow the final reporting structure requested by the active task prompt (in Bahasa Indonesia when specified).
- **Review ZIP Storage Policy**: Store all review ZIPs directly in `D:\Code\PosAndro\` (never `D:\Code\`, Desktop, or Downloads), exclude `*.zip`, `build/`, `.dart_tool/`, `.gradle/`, `.git/`, caches, `.apk`/`.aab`, `local.properties`, `key.properties`, keystores, `.env`, secrets, runtime user DBs, and PDFs, never overwrite existing ZIPs, and verify via `ZipFile.OpenRead`.
