# Skema Database SQLite (`DATABASE_SCHEMA.md`)

Dokumen ini mendefinisikan rancangan skema database SQLite lokal untuk **POS (`pos_andro`)** dengan mengacu pada migrasi dan model referensi Laravel di `D:\Code\pos` (`database/migrations/0001_01_01_000000_create_users_table.php` dan `2026_09_03_000001_create_pos_schema_tables.php`).

> **Catatan Status**: Skema 9 tabel SQLite aktual telah diimplementasikan pada `TASK 002` di `lib/core/database/database_schema.dart`, `lib/core/database/app_database.dart`, dan `lib/core/database/demo_seeder.dart`, termasuk kolom idempotensi `checkout_key` (`DEC-020`).

## 1. Prinsip Desain SQLite

1. **Primary Key Integer**: Seluruh tabel bisnis memakai `id INTEGER PRIMARY KEY AUTOINCREMENT`.
2. **Mata Uang Integer Rupiah**: Seluruh kolom nominal uang (`purchase_price`, `selling_price`, `subtotal`, `discount`, `tax`, `total`, `paid_amount`, `change_amount`, `amount`) disimpan sebagai `INTEGER` dalam satuan rupiah penuh (menggantikan `decimal(15, 2)` MySQL).
3. **Representasi Boolean**: Disimpan sebagai `INTEGER NOT NULL DEFAULT 1` (`0` = false, `1` = true) dengan constraint `CHECK (col IN (0, 1))`.
4. **Penegakan Foreign Key Eksplisit**: Setiap pembukaan koneksi database `sqflite` wajib mengeksekusi `PRAGMA foreign_keys = ON;`.
5. **Keunikan & Integritas**: Nomor invoice (`transactions.invoice_number`), `categories.slug`, `roles.name`, `users.email`, `products.sku`, serta `products.barcode` (jika tidak `NULL`) bersifat `UNIQUE`.
6. **Snapshot Historis**: `transaction_details` menyimpan salinan `product_name`, `unit_price`, dan `purchase_price` pada saat transaksi terjadi.
7. **Representasi Tanggal & Timestamp**:
   - Kolom tanggal bisnis (`transactions.date`, `cash_transactions.date`) menggunakan format ISO-8601 `TEXT` `'YYYY-MM-DD'`.
   - Kolom timestamp (`created_at`, `updated_at`) menggunakan format ISO-8601 `TEXT` konsisten (mis. `'YYYY-MM-DDTHH:MM:SS'`).
8. **Batas Transaksi Eksplisit & Migrasi Terversi**: Perubahan skema dikelola via `version` pada `openDatabase(..., onCreate, onUpgrade)`, dan operasi multi-tabel berjalan di dalam satu `db.transaction((txn) async { ... })`.
9. **Keamanan Kata Sandi & Seeding Idempoten**: Kata sandi di tabel `users` tidak pernah disimpan sebagai teks biasa (harus menggunakan hash kriptografis + salt). Proses seeding startup hanya berjalan bila tabel inti belum terisi sehingga tidak terjadi duplikasi saat aplikasi dibuka ulang.
10. **Perlindungan Integritas Historis**: Penghapusan master data (`users`, `categories`, `products`) yang masih direferensikan oleh transaksi dilindungi dengan `ON DELETE RESTRICT` dan logika bisnis soft-deactivation (`is_active = 0`).

## 2. Perbedaan MySQL (Laravel) vs SQLite (`pos_andro`)

| Aspek | Laravel + MySQL (`D:\Code\pos`) | Flutter + SQLite (`pos_andro`) |
| --- | --- | --- |
| Tipe Uang | `DECIMAL(15, 2)` | `INTEGER` (rupiah bulat) |
| Enum | `ENUM(...)` bawaan MySQL | `TEXT` + `CHECK (col IN (...))` |
| Boolean | `TINYINT(1)` / `boolean` | `INTEGER` + `CHECK (col IN (0, 1))` |
| Foreign Key Enforcement | Aktif default di InnoDB | Wajib `PRAGMA foreign_keys = ON` per koneksi |
| Tabel Infrastruktur Laravel | `password_reset_tokens`, `sessions`, `cache`, `jobs` | **Dihilangkan** (tidak relevan untuk offline single-device mobile app) |
| Konkurensi & Row Locking | `Product::where(...)->lockForUpdate()` (InnoDB row lock) | **Tidak ada `FOR UPDATE` di SQLite**. Digantikan koordinasi transaksi tunggal `sqflite` (`db.transaction`) dengan pembacaan ulang stok terbaru di awal/dalam transaksi `txn` secara sekuensial tanpa *nested independent transactions*. |

## 3. Spesifikasi 9 Tabel Bisnis

### 3.1 `roles`
- **Tujuan**: Menyimpan daftar peran pengguna tetap (`owner`, `admin`, `cashier`).
- **Kolom & Constraint**:
  | Kolom | Tipe SQLite | Null | Default | Constraint / Keterangan |
  | --- | --- | --- | --- | --- |
  | `id` | `INTEGER` | NO | - | `PRIMARY KEY AUTOINCREMENT` |
  | `name` | `TEXT` | NO | - | `UNIQUE`, cek `name IN ('owner', 'admin', 'cashier')` |
  | `display_name` | `TEXT` | NO | - | Nama tampilan peran |
  | `created_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
  | `updated_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
- **Indeks**: Indeks unik otomatis dari `UNIQUE(name)`.
- **Perilaku Delete/Update**: Direferensikan `users.role_id` dengan `ON DELETE RESTRICT`.
- **Aturan Bisnis Terkait**: `AUTH-BR-001`.

### 3.2 `users`
- **Tujuan**: Menyimpan akun pengguna lokal beserta peran, status aktif, dan hash kata sandi.
- **Kolom & Constraint**:
  | Kolom | Tipe SQLite | Null | Default | Constraint / Keterangan |
  | --- | --- | --- | --- | --- |
  | `id` | `INTEGER` | NO | - | `PRIMARY KEY AUTOINCREMENT` |
  | `role_id` | `INTEGER` | NO | - | `FOREIGN KEY (role_id) REFERENCES roles(id) ON DELETE RESTRICT ON UPDATE CASCADE` |
  | `name` | `TEXT` | NO | - | Nama lengkap pengguna |
  | `email` | `TEXT` | NO | - | `UNIQUE` |
  | `password_hash` | `TEXT` | NO | - | Hash kriptografis + salt (bukan plaintext) |
  | `is_active` | `INTEGER` | NO | `1` | `CHECK (is_active IN (0, 1))` |
  | `created_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
  | `updated_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
- **Indeks**: `idx_users_role_id` pada `(role_id)`, indeks unik pada `(email)`.
- **Perilaku Delete/Update**: Direferensikan oleh `transactions`, `stock_movements`, dan `cash_transactions` dengan `ON DELETE RESTRICT` (`AUTH-BR-002`). Admin aktif terakhir dilindungi agar tidak dihapus atau dinonaktifkan tanpa Admin aktif lainnya (`MOB-BR-011`).
- **Aturan Bisnis Terkait**: `AUTH-BR-001`, `AUTH-BR-002`, `AUTH-BR-003`, `MOB-BR-011`.

### 3.3 `categories`
- **Tujuan**: Mengelompokkan produk untuk manajemen inventori dan filter katalog POS.
- **Kolom & Constraint**:
  | Kolom | Tipe SQLite | Null | Default | Constraint / Keterangan |
  | --- | --- | --- | --- | --- |
  | `id` | `INTEGER` | NO | - | `PRIMARY KEY AUTOINCREMENT` |
  | `name` | `TEXT` | NO | - | Nama kategori |
  | `slug` | `TEXT` | NO | - | `UNIQUE` |
  | `description` | `TEXT` | YES | `NULL` | Deskripsi opsional |
  | `created_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
  | `updated_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
- **Indeks**: Indeks unik otomatis pada `(slug)`.
- **Perilaku Delete/Update**: Direferensikan `products.category_id` dengan `ON DELETE RESTRICT`.
- **Aturan Bisnis Terkait**: Kategori yang masih memiliki produk tidak boleh dihapus (`CategoryController::destroy`).

### 3.4 `suppliers`
- **Tujuan**: Menyimpan data pemasok produk.
- **Kolom & Constraint**:
  | Kolom | Tipe SQLite | Null | Default | Constraint / Keterangan |
  | --- | --- | --- | --- | --- |
  | `id` | `INTEGER` | NO | - | `PRIMARY KEY AUTOINCREMENT` |
  | `name` | `TEXT` | NO | - | Nama supplier |
  | `phone` | `TEXT` | YES | `NULL` | Nomor telepon |
  | `email` | `TEXT` | YES | `NULL` | Alamat email |
  | `address` | `TEXT` | YES | `NULL` | Alamat fisik |
  | `contact_person` | `TEXT` | YES | `NULL` | Nama narahubung |
  | `created_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
  | `updated_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
- **Indeks**: `idx_suppliers_name` pada `(name)`.
- **Perilaku Delete/Update**: Direferensikan `products.supplier_id` dengan `ON DELETE SET NULL ON UPDATE CASCADE`.

### 3.5 `products`
- **Tujuan**: Menyimpan master produk, harga beli/jual terkini, stok berjalan, dan ambang stok minimum.
- **Kolom & Constraint**:
  | Kolom | Tipe SQLite | Null | Default | Constraint / Keterangan |
  | --- | --- | --- | --- | --- |
  | `id` | `INTEGER` | NO | - | `PRIMARY KEY AUTOINCREMENT` |
  | `category_id` | `INTEGER` | NO | - | `FK -> categories(id) ON DELETE RESTRICT ON UPDATE CASCADE` |
  | `supplier_id` | `INTEGER` | YES | `NULL` | `FK -> suppliers(id) ON DELETE SET NULL ON UPDATE CASCADE` |
  | `sku` | `TEXT` | NO | - | `UNIQUE` |
  | `barcode` | `TEXT` | YES | `NULL` | `UNIQUE` (SQLite mengizinkan banyak nilai `NULL` pada kolom `UNIQUE`) |
  | `name` | `TEXT` | NO | - | Nama produk |
  | `description` | `TEXT` | YES | `NULL` | Deskripsi produk |
  | `purchase_price` | `INTEGER` | NO | `0` | `CHECK (purchase_price >= 0)` |
  | `selling_price` | `INTEGER` | NO | `0` | `CHECK (selling_price >= 0)` |
  | `stock` | `INTEGER` | NO | `0` | `CHECK (stock >= 0)` |
  | `min_stock` | `INTEGER` | NO | `0` | `CHECK (min_stock >= 0)` |
  | `is_active` | `INTEGER` | NO | `1` | `CHECK (is_active IN (0, 1))` |
  | `created_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
  | `updated_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
- **Indeks**: `idx_products_category_id`, `idx_products_supplier_id`, `idx_products_name`, plus indeks unik `sku` & `barcode`.
- **Perilaku Delete/Update**: Direferensikan `transaction_details.product_id` (`ON DELETE RESTRICT`) dan `stock_movements.product_id` (`ON DELETE CASCADE`). Produk yang sudah pernah ditransaksikan tidak dihapus melainkan diset `is_active = 0` (`MOB-BR-010`).
- **Aturan Bisnis Terkait**: `POS-BR-001`, `POS-BR-002`, `POS-BR-004`, `STOCK-BR-001`–`003`, `MOB-BR-010`.

### 3.6 `stock_movements`
- **Tujuan**: Mencatat jejak audit seluruh perubahan stok produk (stok awal, penjualan, penyesuaian manual, dan retur void).
- **Kolom & Constraint**:
  | Kolom | Tipe SQLite | Null | Default | Constraint / Keterangan |
  | --- | --- | --- | --- | --- |
  | `id` | `INTEGER` | NO | - | `PRIMARY KEY AUTOINCREMENT` |
  | `product_id` | `INTEGER` | NO | - | `FK -> products(id) ON DELETE CASCADE ON UPDATE CASCADE` |
  | `user_id` | `INTEGER` | NO | - | `FK -> users(id) ON DELETE RESTRICT ON UPDATE CASCADE` |
  | `type` | `TEXT` | NO | - | `CHECK (type IN ('in', 'out', 'adjustment', 'return'))` |
  | `quantity` | `INTEGER` | NO | - | `CHECK (quantity > 0)` |
  | `stock_before` | `INTEGER` | NO | - | `CHECK (stock_before >= 0)` |
  | `stock_after` | `INTEGER` | NO | - | `CHECK (stock_after >= 0)` |
  | `reference_type` | `TEXT` | YES | `NULL` | Mis. `'initial_stock'`, `'transaction'`, `'void_transaction'`, `'manual_adjustment'` |
  | `reference_id` | `INTEGER` | YES | `NULL` | ID entitas referensi |
  | `note` | `TEXT` | YES | `NULL` | Catatan mutasi |
  | `created_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
  | `updated_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
- **Indeks**: `idx_stock_movements_product_id`, `idx_stock_movements_user_id`, `idx_stock_movements_type`, `idx_stock_movements_created_at`, `idx_stock_movements_ref (reference_type, reference_id)`.
- **Aturan Bisnis Terkait**: `STOCK-BR-001`, `STOCK-BR-002`, `STOCK-BR-003`.

### 3.7 `transactions`
- **Tujuan**: Header transaksi penjualan POS beserta total pembayaran, metode bayar, dan status selesai/void.
- **Kolom & Constraint**:
  | Kolom | Tipe SQLite | Null | Default | Constraint / Keterangan |
  | --- | --- | --- | --- | --- |
  | `id` | `INTEGER` | NO | - | `PRIMARY KEY AUTOINCREMENT` |
  | `user_id` | `INTEGER` | NO | - | `FK -> users(id) ON DELETE RESTRICT ON UPDATE CASCADE` |
  | `invoice_number` | `TEXT` | NO | - | `UNIQUE` (`INV-yyyyMMdd-0001`) |
  | `checkout_key` | `TEXT` | YES | `NULL` | `UNIQUE` — kunci idempotensi checkout (`DEC-020`, `MOB-BR-006`) |
  | `date` | `TEXT` | NO | - | Tanggal transaksi `'YYYY-MM-DD'` |
  | `subtotal` | `INTEGER` | NO | `0` | `CHECK (subtotal >= 0)` |
  | `discount` | `INTEGER` | NO | `0` | `CHECK (discount >= 0)` |
  | `tax` | `INTEGER` | NO | `0` | `CHECK (tax >= 0)` |
  | `total` | `INTEGER` | NO | `0` | `CHECK (total >= 0)` |
  | `paid_amount` | `INTEGER` | NO | `0` | `CHECK (paid_amount >= 0)` |
  | `change_amount` | `INTEGER` | NO | `0` | `CHECK (change_amount >= 0)` |
  | `payment_method` | `TEXT` | NO | `'cash'` | `CHECK (payment_method IN ('cash', 'debit', 'credit', 'qris'))` |
  | `status` | `TEXT` | NO | `'completed'` | `CHECK (status IN ('completed', 'voided', 'pending'))` |
  | `note` | `TEXT` | YES | `NULL` | Catatan transaksi |
  | `created_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
  | `updated_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
- **Indeks**: `idx_transactions_user_id`, `idx_transactions_date`, `idx_transactions_status`, indeks unik `(invoice_number)`, serta indeks unik `(checkout_key)`.
- **Perilaku Delete/Update**: Tidak pernah dihapus oleh aplikasi (`MOB-BR-009`); perubahan hanya status `'completed'` -> `'voided'`.
- **Idempotensi Checkout (`DEC-020`)**: Kolom `checkout_key TEXT UNIQUE` menjamin submit ganda/retry tidak menulis transaksi duplikat di level database (`MOB-BR-006`). Nilai `NULL` diizinkan untuk data historis seeder atau pemanggil non-idempotent.
- **Catatan `DEC-017`**: Kolom `discount` dan `tax` tetap dipertahankan di skema dengan default `0`; UI POS mobile awal hanya menampilkan `cash`, `debit`, dan `qris` (`credit` tetap didukung constraint skema tetapi di luar cakupan UI awal).
- **Aturan Bisnis Terkait**: `POS-BR-007`–`012`, `CASH-BR-004`, `REPORT-BR-001`.

### 3.8 `transaction_details`
- **Tujuan**: Baris rincian item pada setiap transaksi beserta snapshot harga beli & jual historis.
- **Kolom & Constraint**:
  | Kolom | Tipe SQLite | Null | Default | Constraint / Keterangan |
  | --- | --- | --- | --- | --- |
  | `id` | `INTEGER` | NO | - | `PRIMARY KEY AUTOINCREMENT` |
  | `transaction_id` | `INTEGER` | NO | - | `FK -> transactions(id) ON DELETE CASCADE ON UPDATE CASCADE` |
  | `product_id` | `INTEGER` | NO | - | `FK -> products(id) ON DELETE RESTRICT ON UPDATE CASCADE` |
  | `product_name` | `TEXT` | NO | - | Snapshot nama produk saat transaksi |
  | `quantity` | `INTEGER` | NO | - | `CHECK (quantity > 0)` |
  | `unit_price` | `INTEGER` | NO | - | Snapshot `selling_price` (`CHECK (unit_price >= 0)`) |
  | `purchase_price` | `INTEGER` | NO | - | Snapshot `purchase_price` (`CHECK (purchase_price >= 0)`) |
  | `discount` | `INTEGER` | NO | `0` | `CHECK (discount >= 0)` |
  | `subtotal` | `INTEGER` | NO | - | `CHECK (subtotal >= 0)` |
  | `created_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
  | `updated_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
- **Indeks**: `idx_transaction_details_transaction_id`, `idx_transaction_details_product_id`.
- **Aturan Bisnis Terkait**: `POS-BR-003`, `POS-BR-005`, `POS-BR-006`, `REPORT-BR-003`.

### 3.9 `cash_transactions`
- **Tujuan**: Buku catatan arus kas masuk dan keluar dari penjualan tunai, void tunai, maupun pencatatan kas manual.
- **Kolom & Constraint**:
  | Kolom | Tipe SQLite | Null | Default | Constraint / Keterangan |
  | --- | --- | --- | --- | --- |
  | `id` | `INTEGER` | NO | - | `PRIMARY KEY AUTOINCREMENT` |
  | `user_id` | `INTEGER` | NO | - | `FK -> users(id) ON DELETE RESTRICT ON UPDATE CASCADE` |
  | `type` | `TEXT` | NO | - | `CHECK (type IN ('in', 'out'))` |
  | `amount` | `INTEGER` | NO | - | `CHECK (amount > 0)` |
  | `description` | `TEXT` | NO | - | Keterangan arus kas |
  | `reference_type` | `TEXT` | YES | `NULL` | Mis. `'sale'`, `'void_sale'`, `'manual_entry'` |
  | `reference_id` | `INTEGER` | YES | `NULL` | ID transaksi terkait (jika otomatis) |
  | `date` | `TEXT` | NO | - | Tanggal kas `'YYYY-MM-DD'` |
  | `created_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
  | `updated_at` | `TEXT` | NO | - | Timestamp ISO-8601 |
- **Indeks**: `idx_cash_transactions_user_id`, `idx_cash_transactions_type`, `idx_cash_transactions_date`.
- **Aturan Bisnis Terkait**: `CASH-BR-001`, `CASH-BR-002`, `CASH-BR-003`.

## 4. Diagram ER (*Entity-Relationship*)

```mermaid
erDiagram
    roles ||--o{ users : "memiliki"
    categories ||--o{ products : "mengelompokkan"
    suppliers ||--o{ products : "memasok (opsional)"
    users ||--o{ transactions : "memproses"
    users ||--o{ stock_movements : "mencatat"
    users ||--o{ cash_transactions : "mencatat"
    products ||--o{ stock_movements : "bermutasi"
    products ||--o{ transaction_details : "terjual pada"
    transactions ||--|{ transaction_details : "berisi"

    roles {
        INTEGER id PK
        TEXT name UK
        TEXT display_name
    }
    users {
        INTEGER id PK
        INTEGER role_id FK
        TEXT name
        TEXT email UK
        TEXT password_hash
        INTEGER is_active
    }
    categories {
        INTEGER id PK
        TEXT name
        TEXT slug UK
    }
    suppliers {
        INTEGER id PK
        TEXT name
        TEXT phone
        TEXT contact_person
    }
    products {
        INTEGER id PK
        INTEGER category_id FK
        INTEGER supplier_id FK
        TEXT sku UK
        TEXT barcode UK
        TEXT name
        INTEGER purchase_price
        INTEGER selling_price
        INTEGER stock
        INTEGER min_stock
        INTEGER is_active
    }
    stock_movements {
        INTEGER id PK
        INTEGER product_id FK
        INTEGER user_id FK
        TEXT type
        INTEGER quantity
        INTEGER stock_before
        INTEGER stock_after
        TEXT reference_type
        INTEGER reference_id
    }
    transactions {
        INTEGER id PK
        INTEGER user_id FK
        TEXT invoice_number UK
        TEXT checkout_key UK
        TEXT date
        INTEGER subtotal
        INTEGER discount
        INTEGER tax
        INTEGER total
        INTEGER paid_amount
        INTEGER change_amount
        TEXT payment_method
        TEXT status
    }
    transaction_details {
        INTEGER id PK
        INTEGER transaction_id FK
        INTEGER product_id FK
        TEXT product_name
        INTEGER quantity
        INTEGER unit_price
        INTEGER purchase_price
        INTEGER discount
        INTEGER subtotal
    }
    cash_transactions {
        INTEGER id PK
        INTEGER user_id FK
        TEXT type
        INTEGER amount
        TEXT description
        TEXT reference_type
        INTEGER reference_id
        TEXT date
    }
```

## 5. Urutan Pembuatan Tabel & Urutan Seeding

### Urutan `CREATE TABLE` (Memenuhi Ketergantungan Foreign Key)
1. `roles`
2. `users`
3. `categories`
4. `suppliers`
5. `products`
6. `stock_movements`
7. `transactions`
8. `transaction_details`
9. `cash_transactions`

*(Urutan penghapusan saat reset bersih mengikuti kebalikannya: `cash_transactions` -> `transaction_details` -> `transactions` -> `stock_movements` -> `products` -> `suppliers` -> `categories` -> `users` -> `roles`, di dalam satu transaksi database.)*

### Urutan Seeding
1. Seed `roles` (`owner`, `admin`, `cashier`).
2. Seed `users` (3 akun demo untuk masing-masing peran dengan kata sandi ter-hash).
3. Seed `categories` (8 kategori resmi).
4. Seed `suppliers` (5 supplier).
5. Seed `products` (50 produk lengkap dengan catatan `stock_movements` `initial_stock` sebelum simulasi transaksi historis).
6. Seed 100 `transactions` historis beserta `transaction_details`, `stock_movements` (`out`, dan `return` bila ada sampel `voided`), dan `cash_transactions` (`in` untuk `cash`, serta `out` untuk sampel `cash` yang di-`voided`).

## 6. Strategi Data Demo & Reset

### Target Volume Data Demo Awal
- **3 Roles**: `owner` (`Owner / Manager`), `admin` (`Administrator`), `cashier` (`Kasir`).
- **3 Akun Demo (`DEC-016`, khusus demonstrasi)**:
  - `Owner`: `owner@pos.test`
  - `Admin`: `admin@pos.test`
  - `Cashier`: `cashier@pos.test`
  *(Kata sandi disimpan sebagai `password_hash` PBKDF2-HMAC-SHA256 `10.000` iterasi dengan salt 16-byte; tidak pernah disimpan dalam plaintext).*
- **8 Kategori Produk**:
  1. `Makanan Ringan`
  2. `Minuman`
  3. `Makanan Instan`
  4. `Sembako`
  5. `Produk Susu`
  6. `Perawatan Tubuh`
  7. `Kebutuhan Rumah Tangga`
  8. `Alat Tulis`
- **5 Suppliers**: Data supplier ritel realistis (nama, telepon, email, alamat, contact person).
- **50 Products**:
  - Tersebar merata di 8 kategori dengan `selling_price > purchase_price` (rupiah bulat).
  - Minimal **5 produk stok menipis** positif (`0 < stock <= min_stock`).
  - Minimal **3 produk stok habis** (`stock = 0`).
- **100 Transaksi Penjualan Historis**:
  - Tersebar sepanjang **30 hari terakhir** (termasuk beberapa transaksi pada hari ini agar Dashboard langsung menampilkan angka aktual).
  - Mencakup variasi metode pembayaran (`cash`, `debit`, `qris`) serta mayoritas berstatus `completed` dan sebagian kecil sampel `voided`.

### Aturan Konsistensi Relasional Seeder & Reset
- **Tidak Memalsukan Total Dashboard**: Total di dashboard dan laporan tidak boleh di-hardcode; semuanya harus muncul otomatis dari 100 transaksi historis yang di-generate.
- **Konsistensi Stok & Kas**:
  - Stok awal produk di-set cukup tinggi sebelum simulasi 100 transaksi, lalu dikurangi mengikuti setiap item pada transaksi historis sehingga sisa stok akhir tepat menghasilkan stok normal, >= 5 produk low-stock positif, dan >= 3 produk stok habis.
  - Setiap transaksi historis `cash` menghasilkan baris `cash_transactions` tipe `in` (`sale`); jika ada sampel historis `voided`, mutasi stok `return` dan kas `out` (`void_sale`) juga dibuat konsisten.
- **Idempotensi & Reset Atomik**:
  - Startup normal mengecek apakah data sudah ada (`COUNT(*) > 0` pada `roles`/`users`); jika sudah ada, seeder tidak dijalankan ulang.
  - Fitur **Reset Data Demo** (khusus `Admin` dengan dialog konfirmasi eksplisit) menghapus dan membangun ulang seluruh data di dalam **satu transaksi SQLite atomik**, lalu memicu penyegaran seluruh provider state Riverpod.
