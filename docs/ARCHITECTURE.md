# Arsitektur Aplikasi (`ARCHITECTURE.md`)

Dokumen ini mendefinisikan arsitektur target berbasis **Feature-First** yang pragmatis untuk aplikasi **POS (`pos_andro`)**, serta membedakan secara tegas kondisi terimplementasi saat ini dengan rancangan target.

## 1. Status Arsitektur Saat Ini vs Target

- **Status Saat Ini (`TASK 002`)**:
  - `TASK 001` (`APPROVED`): fondasi Android-only, `lib/core/theme/` (`AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppTheme`), 13 widget bersama `lib/core/widgets/`, serta layar pratinjau debug-only `DESIGN_PREVIEW`.
  - `TASK 002` (`IN PROGRESS` — Implementasi Selesai): `lib/core/database/` (9 tabel SQLite, `PRAGMA foreign_keys = ON`, `DemoSeeder` 30 hari, `resetDemoData`), `lib/core/utils/` (formatter & PBKDF2-HMAC-SHA256), `lib/core/providers/` & `lib/core/router/` (Riverpod + GoRouter guard peran/status aktif), 8 repository + 8 business service lintas modul, serta UI `SplashScreen`, `LoginScreen`, `DashboardScreen` (`SalesProfitChart`), dan `PosPlaceholderScreen`.
- **Target Tahap Berikutnya (`TASK 003`–`TASK 005`)**:
  - Layar POS, Keranjang, Checkout, Struk Digital, Inventori, Riwayat/Void Transaksi, Kas, Laporan, Profil, Manajemen User, dan rilis APK akhir sesuai [DEVELOPMENT_PROGRESS.md](DEVELOPMENT_PROGRESS.md).

## 2. Struktur Direktori Target (`lib/`)

```text
lib/
  main.dart
  app.dart
  core/
    constants/
    database/
    errors/
    router/
    theme/
    utils/
    widgets/
  features/
    auth/
    dashboard/
    pos/
    products/
    categories/
    suppliers/
    stock/
    transactions/
    cash/
    reports/
    users/
    profile/
```

### Aturan Lapisan Pragmatis per Fitur
Setiap direktori di bawah `lib/features/<feature>/` dapat memiliki subdirektori berikut **hanya jika kompleksitasnya membenarkan**:
- `data/` — repository, data source SQLite, dan pemetaan model.
- `domain/` — entitas, enum, layanan bisnis (*service*), atau validator domain jika dibutuhkan lintas lapisan.
- `presentation/` — layar (*screen*), widget khusus fitur, dan controller/provider Riverpod.

> **Larangan Lapisan Kosong**: Fitur sederhana (misalnya `profile` atau `categories`) tidak perlu dipaksa memiliki subdirektori `domain/` atau abstraksi interface satu-implementasi jika tidak memberi nilai tambah nyata.

## 3. Tanggung Jawab Komponen

| Komponen | Lokasi Umum | Tanggung Jawab |
| --- | --- | --- |
| **Screens** | `features/<fitur>/presentation/` | Mengatur layout layar, `SafeArea`, membaca state Riverpod, dan memicu aksi user ke controller/notifier. |
| **Reusable Widgets** | `core/widgets/` & `features/<fitur>/presentation/widgets/` | Komponen UI terstandar sesuai [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) tanpa logika bisnis/SQL. |
| **Providers** | `features/<fitur>/presentation/` & `core/` | Menyediakan dependensi (database, repository, service) dan state UI melalui Riverpod. |
| **Controllers / Notifiers** | `features/<fitur>/presentation/` | Mengelola state layar (loading, data, error), validasi input UI, dan memanggil service/repository. |
| **Services** | `features/<fitur>/domain/` atau `application/` | Mengorkestrasi alur kerja bisnis lintas modul, validasi aturan bisnis, cek otorisasi level bisnis, dan koordinasi transaksi database atomik. |
| **Repositories** | `features/<fitur>/data/` | Mengenkapsulasi kueri SQLite (`sqflite`) dan konversi `Map<String, Object?>` <-> model Dart. |
| **Data Models** | `features/<fitur>/data/` atau `domain/` | Representasi immutable entitas domain/baris tabel dengan tipe rupiah `int`. |
| **Database Helpers** | `core/database/` | Inisialisasi koneksi `sqflite`, aktivasi `PRAGMA foreign_keys = ON`, eksekusi migrasi terversi, dan demo seeder/reset. |
| **Validators** | `core/utils/` & `features/<fitur>/` | Validasi format input (harga, kuantitas positif, SKU, email, panjang teks) sebelum diproses service. |
| **Navigation Guards** | `core/router/` | Proteksi rute GoRouter berdasarkan status login, `is_active`, serta izin peran (`Owner`, `Admin`, `Cashier`). |

## 4. Aturan Arsitektur Wajib

1. **Larangan Raw SQL di Widget**: Widget tidak boleh mengeksekusi query SQLite atau mengimpor `sqflite`.
2. **Larangan Logika Finansial di Widget**: Perhitungan subtotal, diskon, pajak, total, kembalian, dan laba kotor harus berada di layanan/logika bisnis teruji, bukan di dalam `build()`.
3. **Isolasi Akses Database**: Seluruh operasi SQLite berada di lapisan `data/` (`core/database/` dan `*Repository`).
4. **Orkestrasi oleh Service**: Alur bisnis kompleks dan lintas modul dikoordinasikan oleh *service*.
5. **Enkapsulasi Repository**: Repository membungkus akses tabel dan hanya menerima `DatabaseExecutor` (`Database` atau `Transaction`) agar dapat ikut dalam transaksi bersama.
6. **Manajemen State**: Riverpod mengelola state aplikasi dan injeksi dependensi secara terstruktur.
7. **Navigasi**: GoRouter mengelola seluruh rute, pengalihan pasca-login berdasarkan peran, dan guard akses.
8. **Otorisasi Berlapis**: Pemeriksaan hak akses **wajib** ada di operasi bisnis (*service*), bukan hanya menyembunyikan tombol di UI atau guard rute.
9. **Representasi Uang Integer Rupiah**: Seluruh nilai moneter di Dart dan SQLite menggunakan bilangan bulat `int` rupiah (bukan `double`).
10. **Konteks Transaksi Bersama**: Operasi lintas modul (seperti checkout POS, void transaksi, dan reset data demo) wajib berjalan dalam satu transaksi SQLite bersama (`db.transaction((txn) async { ... })`).
11. **Executor Transaksi Tunggal**: Setiap repository/service peserta transaksi wajib menggunakan objek `DatabaseExecutor` (`txn`) yang diteruskan oleh koordinator transaksi.
12. **Larangan Nested Independent Transactions**: Dilarang membuka `db.transaction(...)` baru di dalam fungsi yang sudah memegang `txn` aktif untuk mencegah *deadlock* / *database locked* di SQLite.
13. **Bebas Ketergantungan Sirkular**: Aliran ketergantungan searah (`Presentation -> Service -> Repository -> Core Database`); antar fitur hanya berkomunikasi melalui service/kontrak bersama tanpa siklus impor.
14. **Reusabilitas UI & Theme**: Seluruh layar wajib memakai token tema (`AppColors`, `AppTypography`, `AppSpacing`) dan widget bersama di `core/widgets/`.
15. **Hindari Abstraksi Tidak Perlu**: Jangan membuat abstract interface, factory, atau DTO berlapis jika hanya ada satu implementasi SQLite lokal.

## 5. Pemetaan Layanan Laravel ke Dart

| Layanan Laravel (`D:\Code\pos\app\Services\`) | Layanan Target Dart | Tanggung Jawab Utama di Mobile |
| --- | --- | --- |
| `TransactionService.php` | `transaction_service.dart` | Memproses checkout atomik (`processTransaction`), pembuatan nomor invoice harian `INV-yyyyMMdd-0001`, dan pembatalan transaksi (`voidTransaction`). |
| `StockService.php` | `stock_service.dart` | Penurunan stok penjualan (`decrementStock`), penambahan/retur stok (`incrementStock`), dan penyesuaian stok manual (`adjustStock`) beserta log `stock_movements`. |
| `CashService.php` | `cash_service.dart` | Pencatatan arus kas masuk (`recordIn`) dan kas keluar (`recordOut`) baik otomatis dari penjualan/void tunai maupun entri manual. |
| `ReportService.php` | `report_service.dart` | Agregasi metrik dashboard, grafik penjualan/laba 7 hari, laporan penjualan rentang tanggal, dan laporan laba kotor berbasis snapshot historis. |

## 6. Diagram Arsitektur

```mermaid
flowchart TB
    UI[Presentation Layer\nScreens & Reusable Widgets] --> State[Riverpod Controllers / Notifiers]
    Router[GoRouter & Auth/Role Guards] --> UI
    State --> Services[Business Services\nTransaction, Stock, Cash, Report, Auth, Demo]
    Services --> Repos[Repositories\nProduct, Transaction, Stock, Cash, User, Category, Supplier]
    Repos --> Executor[DatabaseExecutor\nDatabase / Transaction txn]
    Executor --> DB[(SQLite via sqflite\nPRAGMA foreign_keys = ON)]
    Theme[Core Theme & Design System\nTokens + Shared Widgets] --> UI
```

## 7. Alur Startup & Alur Data

### 7.1 Alur Startup Aplikasi
```mermaid
flowchart LR
    Start([main.dart]) --> InitDB[Buka SQLite & PRAGMA foreign_keys = ON]
    InitDB --> Migrate[Jalankan Migrasi Skema Terversi]
    Migrate --> SeedCheck{Tabel roles/users kosong?}
    SeedCheck -- Ya --> Seed[Jalankan Demo Seeder Atomik]
    SeedCheck -- Tidak --> Splash
    Seed --> Splash[Splash Screen & Cek Sesi Lokal]
    Splash --> AuthCheck{Sesi aktif & is_active = 1?}
    AuthCheck -- Tidak --> Login[/login]
    AuthCheck -- Ya --> RoleRoute{Peran User}
    RoleRoute -- Owner --> Dash[/dashboard]
    RoleRoute -- Admin / Cashier --> POS[/pos]
```

### 7.2 Alur Data Transaksi Checkout (Shared Transaction Context)
```mermaid
sequenceDiagram
    actor User as Kasir / Admin / Owner
    participant UI as POS & Checkout Screen
    participant Ctrl as CheckoutNotifier (Riverpod)
    participant TxSvc as transaction_service.dart
    participant DB as SQLite (sqflite txn)
    participant StkSvc as stock_service.dart
    participant CashSvc as cash_service.dart

    User->>UI: Tekan Proses Pembayaran
    UI->>Ctrl: submitCheckout(items, method, paidAmount)
    Ctrl->>TxSvc: processTransaction(...)
    TxSvc->>TxSvc: Cek otorisasi & validasi input non-negatif
    TxSvc->>DB: db.transaction((txn) async { ... })
    TxSvc->>DB: Re-validasi produk aktif & stok tersedia (via txn)
    TxSvc->>DB: Insert transactions & transaction_details (via txn)
    TxSvc->>StkSvc: decrementStock(..., executor: txn)
    StkSvc->>DB: Update stock & insert stock_movements (via txn)
    alt paymentMethod == 'cash'
        TxSvc->>CashSvc: recordIn(..., executor: txn)
        CashSvc->>DB: Insert cash_transactions (via txn)
    end
    DB-->>TxSvc: Commit atomik
    TxSvc-->>Ctrl: Transaction + Invoice
    Ctrl-->>UI: Navigasi ke Struk Digital
```
