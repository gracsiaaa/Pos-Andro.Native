# Hasil flutter test

```text
00:00 +0: loading test/widget_test.dart
00:00 +0: test/widget_test.dart: Default PosApp initializes local DB on splash and navigates to LoginScreen
00:24 +1: test/widget_test.dart: Default PosApp LoginScreen renders without overflow on compact 320x568 viewport
00:33 +2: test/widget_test.dart: Debug PosApp renders DesignSystemPreviewScreen when preview is enabled
00:35 +3: loading test/core/database/database_and_seeder_test.dart
00:46 +3: test/core/database/database_and_seeder_test.dart: SQLite schema enforces PRAGMA foreign_keys, 9 tables, and checkout_key uniqueness (DEC-020)
00:57 +4: test/core/database/database_and_seeder_test.dart: DemoSeeder creates idempotent 30-day dataset with hashed credentials and exact counts
01:03 +5: test/core/database/database_and_seeder_test.dart: AppDatabase.resetDemoData atomically restores exact baseline counts (MOB-BR-008)
01:13 +6: loading test/core/utils/core_utils_test.dart
01:23 +6: test/core/utils/core_utils_test.dart: CurrencyFormatter formats positive, zero, negative, and large integer rupiah
01:23 +7: test/core/utils/core_utils_test.dart: CurrencyFormatter formats compact Indonesian units cleanly
01:23 +8: test/core/utils/core_utils_test.dart: DateFormatter formats ISO dates, compact invoice date, timestamps, and greetings
01:23 +9: test/core/utils/core_utils_test.dart: PasswordHasher hashes with PBKDF2-HMAC-SHA256 salt and verifies accurately
01:25 +10: test/core/utils/core_utils_test.dart: BusinessValidators validates email, passwords, money, quantities, discounts, and methods
01:25 +11: loading test/core/widgets/design_system_widgets_test.dart
01:38 +11: test/core/widgets/design_system_widgets_test.dart: AppButton triggers callback when enabled
01:49 +12: test/core/widgets/design_system_widgets_test.dart: AppButton ignores taps when disabled
01:49 +13: test/core/widgets/design_system_widgets_test.dart: AppButton loading state prevents duplicate interaction and keeps layout size
01:51 +14: test/core/widgets/design_system_widgets_test.dart: AppTextField toggles password visibility cleanly
01:55 +15: test/core/widgets/design_system_widgets_test.dart: AppTextField displays form validation message
01:56 +16: test/core/widgets/design_system_widgets_test.dart: AppSearchField clear action clears text and notifies caller
01:58 +17: test/core/widgets/design_system_widgets_test.dart: AppSegmentedControl switches selected value
01:59 +18: test/core/widgets/design_system_widgets_test.dart: AppDialog returns true on confirmation and false on cancel
02:02 +19: test/core/widgets/design_system_widgets_test.dart: AppBottomSheet opens and closes cleanly
02:04 +20: test/core/widgets/design_system_widgets_test.dart: AppSnackbar shows feedback without overlapping old snackbar
02:06 +21: test/core/widgets/design_system_widgets_test.dart: AppEmptyState and AppErrorState execute action callbacks
02:08 +22: loading test/features/task004_task005/task004_and_task005_widget_test.dart
02:17 +22: test/features/task004_task005/task004_and_task005_widget_test.dart: Admin can navigate Transactions, Cash, Reports, Users, and Profile (with Demo Reset)
02:42 +23: test/features/task004_task005/task004_and_task005_widget_test.dart: Cashier is blocked from Cash, Reports, and Users routes and cannot see Demo Reset
02:51 +24: loading test/features/services/business_services_test.dart
02:58 +24: test/features/services/business_services_test.dart: AUTH-BR-001, AUTH-BR-002, AUTH-BR-003, MOB-BR-011, MOB-BR-012: auth, remember-device, user protection & RBAC
03:10 +25: test/features/services/business_services_test.dart: POS-BR-001–012, STOCK-BR-001, CASH-BR-001–002, MOB-BR-001–006: POS catalog, checkout, idempotency & rollback
03:17 +26: test/features/services/business_services_test.dart: STOCK-BR-002, STOCK-BR-003, CASH-BR-003, CASH-BR-004, REPORT-BR-001–003, MOB-BR-007, MOB-BR-009, MOB-BR-010: void, stock, cash, historical price & reports
03:30 +27: test/features/services/business_services_test.dart: TASK 003 Inventory Services: createProduct initial stock movement, SKU/barcode uniqueness, delete vs deactivate, Category & Supplier CRUD, Stock adjustment validation
03:41 +28: test/features/services/business_services_test.dart: MOB-BR-008: rollback after cash write failure, reopen and retry
03:55 +29: test/features/services/business_services_test.dart: POS: reject price changes and prevent sales with disabled session
04:07 +30: test/features/services/business_services_test.dart: POS-BR-012: invoice sequence continues after 9999
04:18 +31: test/features/services/business_services_test.dart: Reset demo requires a current Admin and clears remembered sessions
04:37 +32: loading test/features/design_preview/design_system_preview_screen_test.dart
04:44 +32: test/features/design_preview/design_system_preview_screen_test.dart: Preview screen switches across Tampilan, Komponen, and Interaksi
04:50 +33: test/features/design_preview/design_system_preview_screen_test.dart: Interaksi tab dialogs, bottom sheets, snackbars, and retry work
04:51 +34: test/features/design_preview/design_system_preview_screen_test.dart: Komponen tab search clear and validation work
04:52 +35: test/features/design_preview/design_system_preview_screen_test.dart: All preview tabs render without overflow at 320x568
04:53 +36: test/features/design_preview/design_system_preview_screen_test.dart: All preview tabs render without overflow at 360x640
04:53 +37: test/features/design_preview/design_system_preview_screen_test.dart: All preview tabs render without overflow at 390x844
04:54 +38: test/features/design_preview/design_system_preview_screen_test.dart: All preview tabs render without overflow at 412x915
04:54 +39: test/features/design_preview/design_system_preview_screen_test.dart: All preview tabs render without overflow at 430x932
04:55 +40: test/features/design_preview/design_system_preview_screen_test.dart: All preview tabs render without overflow at compact 320x568 with textScale 1.0
04:55 +41: test/features/design_preview/design_system_preview_screen_test.dart: All preview tabs render without overflow at compact 320x568 with textScale 1.3
04:55 +42: test/features/design_preview/design_system_preview_screen_test.dart: All preview tabs render without overflow at compact 320x568 with textScale 1.5
04:56 +43: loading test/features/pos_inventory/pos_and_inventory_widget_test.dart
04:58 +43: test/features/pos_inventory/pos_and_inventory_widget_test.dart: Cart +/-, cash & QRIS checkout render without overflow at 320dp
05:00 +44: test/features/pos_inventory/pos_and_inventory_widget_test.dart: CheckoutNotifier double-submit guard creates only one transaction (DEC-020, MOB-BR-006)
05:02 +45: test/features/pos_inventory/pos_and_inventory_widget_test.dart: Compact 320x568 viewport & large Rupiah / long product name render with zero RenderFlex overflow across Cart & Checkout
05:02 +46: loading test/features/auth_dashboard/auth_and_dashboard_widget_test.dart
05:04 +46: test/features/auth_dashboard/auth_and_dashboard_widget_test.dart: Login flow validates input, rejects wrong credentials, and routes Owner to Dashboard + Logout dialog works
05:08 +47: test/features/auth_dashboard/auth_and_dashboard_widget_test.dart: Admin routes to /pos with Dashboard access; Cashier routes to /pos without Dashboard access
05:10 +48: test/features/auth_dashboard/auth_and_dashboard_widget_test.dart: Remembered disabled user is rejected on startup and cleared from session (AUTH-BR-003)
05:11 +49: test/features/auth_dashboard/auth_and_dashboard_widget_test.dart: DashboardScreen renders loading, error, empty, large rupiah & long names cleanly across 320-430dp and textScale 1.0-1.5
05:13 +50: All tests passed!
```
