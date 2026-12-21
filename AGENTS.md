# AGENTS.md — Engineering Guidelines for AI Coding Agents

This document defines general engineering standards for AI coding agents working in `D:\Code\PosAndro`. It complements [GEMINI.md](GEMINI.md); both documents apply equally and must remain consistent.

## 1. Workspace Boundaries
- **Repository Root**: `D:\Code\PosAndro` (Android-only Flutter project; do not generate `ios`, `windows`, `linux`, `macos`, or `web` folders).
- **Read-Only Reference**: `D:\Code\pos` is strictly read-only. Do not write, delete, execute, or read `.env`/secrets from it.
- **Protected Assets**: Preserve `D:\Code\PosAndro\KasirFLow.pdf` and `scripts\dev_env.ps1`.
- **Cache Isolation**: Dot-source `. .\scripts\dev_env.ps1` in PowerShell before running `flutter`, `dart`, or Gradle commands so `GRADLE_USER_HOME` (`D:\DevCache\Gradle`) and `PUB_CACHE` (`D:\DevCache\Pub`) remain on drive `D:`.

## 2. Project Structure & File Organization
- Follow the feature-first structure defined in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md):
  - `lib/core/` for shared constants, database helper/migrations, errors, router, theme, formatters/validators, and reusable widgets.
  - `lib/features/<feature>/` for feature modules (`auth`, `dashboard`, `pos`, `products`, `categories`, `suppliers`, `stock`, `transactions`, `cash`, `reports`, `users`, `profile`).
- **Pragmatic Layering**: Use `data/`, `domain/`, and `presentation/` inside a feature only when complexity warrants it. Do not create empty folders or single-use wrapper classes.
- **Do Not Create Ahead of Schedule**: Only create files required by the active task.

## 3. Naming Conventions
- **Files & Directories**: `snake_case.dart` (e.g., `transaction_service.dart`, `pos_screen.dart`).
- **Classes, Enums, Typedefs**: `UpperCamelCase` (e.g., `TransactionService`, `PaymentMethod`).
- **Variables, Parameters, Methods**: `lowerCamelCase`.
- **Private Members**: Prefix with `_`.
- **SQLite Tables & Columns**: `snake_case` matching [docs/DATABASE_SCHEMA.md](docs/DATABASE_SCHEMA.md) (e.g., `transaction_details.unit_price`).
- **Identifiers**: Use stable IDs from [docs/BUSINESS_RULES.md](docs/BUSINESS_RULES.md), [docs/FEATURE_MATRIX.md](docs/FEATURE_MATRIX.md), and [docs/DECISIONS.md](docs/DECISIONS.md) when referencing rules, features, or decisions.

## 4. Source Code Quality Standards
- Format all Dart files with `dart format lib test`.
- Pass `flutter analyze` with zero errors and zero warnings; never silence lints with `// ignore` unless strictly justified and documented.
- Keep widgets concise and composable; extract repeated UI sections into shared widgets in `lib/core/widgets/` or feature-local widgets.
- Never use `double` or `num` for rupiah currency calculations or storage; use `int` rupiah throughout.
- Validate all untrusted or user-supplied inputs at form and service boundaries before persistence.

## 5. Dependency Management
- Approved core stack (to be added only in their designated tasks per [docs/DEVELOPMENT_PROGRESS.md](docs/DEVELOPMENT_PROGRESS.md)):
  - `sqflite` (+ `path`), `flutter_riverpod`, `go_router` (and local assets/utilities only when approved).
- Do not add unrequested packages (no `dio`, `firebase_*`, `http`, `google_fonts`, or network-dependent libraries).
- Preserve `pubspec.lock` whenever dependencies are resolved.

## 6. UI Component Reuse & Responsiveness
- Implement and reuse shared design tokens (`AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`) and components (`AppButton`, `AppCard`, `AppTextField`, etc.) defined in [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md).
- Ensure every screen fits compact smartphone viewports (`320`–`430` dp width), uses `SafeArea`, handles soft keyboards without overflow, and supports text scaling.

## 7. Business Logic Separation
- **Presentation Layer**: Renders state and dispatches user actions to Riverpod controllers/notifiers. Must never execute SQL or compute financial/stock invariants directly.
- **Service Layer**: Owns business rules, validation, authorization enforcement, and multi-repository transaction coordination (mirroring Laravel services mapped in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)).
- **Data / Repository Layer**: Encapsulates `sqflite` queries and model mapping.

## 8. Database Access Restrictions
- Enable `PRAGMA foreign_keys = ON` on every database connection open.
- Never instantiate multiple `Database` connections; use the centralized database helper.
- Multi-step operations (e.g., checkout, void, demo reset) must run inside one `Database.transaction((txn) async { ... })` block, passing `Transaction` / `DatabaseExecutor` down to participating repositories/services.
- Never open nested independent transactions inside an active `txn`.
- Never store plaintext passwords; use salted cryptographic hashing for local demo accounts.

## 9. Testing Expectations
- Cover business invariants with unit and `sqflite` integration tests aligned with [docs/TESTING_STRATEGY.md](docs/TESTING_STRATEGY.md).
- Cover UI screens with widget tests verifying compact widths (`320x568` / `360x640`), empty/loading/error states, and absence of overflow.
- Report exact commands, exit codes, and pass/fail counts. Mark untested hardware/device checks as `PENDING`.

## 10. Documentation & Existing Code Preservation
- Keep [docs/DEVELOPMENT_PROGRESS.md](docs/DEVELOPMENT_PROGRESS.md) synchronized after each completed task.
- Record new architectural or product decisions in [docs/DECISIONS.md](docs/DECISIONS.md) rather than leaving them implicit in code.
- Preserve existing working code outside the active task scope; do not delete or overwrite existing user files.

## 11. Official Five-Task Roadmap
Top-level tracking uses the official 5-task roadmap (no extra main tasks may be added); legacy task `000`–`024` mappings are preserved in [docs/DEVELOPMENT_PROGRESS.md](docs/DEVELOPMENT_PROGRESS.md) and [docs/DECISIONS.md](docs/DECISIONS.md):
- `TASK 001` — Foundation, Architecture & Design System (Legacy `000–006`): `APPROVED`
- `TASK 002` — Database, Business Logic, Authentication & Dashboard (Legacy `007–011`)
- `TASK 003` — POS, Checkout & Inventory Management (Legacy `012–017`)
- `TASK 004` — Transactions, Finance, Reports & User Management (Legacy `018–021`)
- `TASK 005` — Integration Testing, Final Refinement & Release APK (Legacy `022–024`)

## 12. Review Archive (ZIP) Policy
- **Mandatory Location**: All review ZIP archives from Task `002` onward MUST be saved directly inside `D:\Code\PosAndro\` (e.g., `D:\Code\PosAndro\PosAndro-Task002-Review.zip`). Never save review ZIPs in `D:\Code\`, Desktop, or Downloads.
- **Explicit Source List & Non-Overwrite**: Build archives from an explicit source file list so the archive never includes itself or prior ZIPs. Never overwrite existing review archives; use a revision suffix if re-archiving is needed.
- **Mandatory Exclusions**: Exclude all `*.zip`, `build/`, `.dart_tool/`, `.gradle/`, `.git/`, caches, `.apk`, `.aab`, `android/local.properties`, `key.properties`, keystores (`*.keystore`, `*.jks`), `.env`, credentials/secrets, runtime databases containing user data, reference PDFs (`*.pdf`), and temporary/generated build artifacts.
- **Verification**: Verify every generated ZIP with `ZipFile.OpenRead` and inspect every entry before reporting completion. Do not include review ZIPs in version control.
