# Strategi Pengujian (`TESTING_STRATEGY.md`)

Dokumen ini menetapkan strategi pengujian menyeluruh untuk memverifikasi kebenaran logika bisnis, integritas SQLite, ketahanan UI smartphone, serta kelayakan rilis **POS (`pos_andro`)**.

> **Status Saat Ini (`TASK 002`)**: Fondasi desain (`TASK 001`) serta seluruh 37 aturan bisnis (`AUTH-BR-*`, `POS-BR-*`, `STOCK-BR-*`, `CASH-BR-*`, `REPORT-BR-*`, `MOB-BR-*`), integritas SQLite, seeder 30 hari, autentikasi/otorisasi, dan layar Login + Dashboard telah dipetakan dan diverifikasi melalui `40/40` kasus uji otomatis (`flutter test`). Layar UI `TASK 003`–`005` akan menambahkan uji widget & E2E lanjutan sesuai jadwal.

## 1. Lapisan Pengujian

| Lapisan | Cakupan | Tujuan Utama |
| --- | --- | --- |
| **1. Unit Tests** | Kalkulasi subtotal/diskon/pajak/total/kembalian, validator input, generator invoice, pemetaan model, hash kata sandi | Memastikan aturan aritmetika rupiah `int` dan validasi murni bebas bug tanpa ketergantungan UI. |
| **2. Widget Tests** | Komponen `core/widgets/`, seluruh layar fitur, interaksi form, state loading/empty/error | Memverifikasi rendering, navigasi lokal, pencegahan *overflow* di ukuran kecil, dan integritas UI. |
| **3. Repository Tests** | Kueri SQLite tiap repository menggunakan database in-memory / file temp `sqflite` | Memastikan SQL valid, constraint `CHECK`/`UNIQUE`/`FK` bekerja, dan mapping model akurat. |
| **4. Database Integration Tests** | Migrasi berversi, seeder demo 30 hari, kolaborasi `TransactionService` + `StockService` + `CashService` + `ReportService` | Memastikan atomisitas transaksi (`commit`/`rollback`), konsistensi stok, kas, dan laporan historis. |
| **5. End-to-End Workflow Tests** | Alur lengkap dari Login -> POS -> Cart -> Checkout -> Receipt -> Riwayat/Void -> Laporan/Dashboard | Memastikan seluruh lapisan (UI + Riverpod + GoRouter + Service + SQLite) terintegrasi mulus. |
| **6. Physical Android Device Testing** | Instalasi & eksekusi APK pada smartphone Android fisik (`adb`) | Memvalidasi perilaku nyata layar sentuh, performa SQLite, orientasi portrait, dan tanpa crash runtime. |
| **7. Regression Testing** | Eksekusi ulang seluruh `flutter analyze` dan `flutter test` setiap akhir task | Menjamin perubahan baru tidak merusak perilaku yang sudah terverifikasi sebelumnya. |
| **8. Manual UI Review** | Inspeksi visual menyeluruh terhadap kesesuaian [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) | Menilai kejelasan kontras, spasi, keterbacaan Bahasa Indonesia, dan ergonomis satu tangan. |

## 2. Skenario Penerimaan Konkret (*Acceptance Scenarios*)

### Skenario 1 — Transaksi Tunai Berhasil (`POS-BR-004`–`012`, `STOCK-BR-001`, `CASH-BR-001`)
- **Data Awal**:
  - Stok awal produk: `100`
  - Harga jual (`selling_price`): `10000`
  - Harga beli (`purchase_price`): `6000`
  - Kuantitas dibeli: `5`
  - Nominal bayar (`paid_amount`): `60000`, metode `cash`
- **Hasil yang Diharapkan**:
  - `total` = `50000`
  - `change_amount` = `10000`
  - Sisa `products.stock` = `95`
  - Baris `cash_transactions` bertipe `in` tercatat dengan `amount` = `50000` (bukan `60000`)
  - Laba kotor = `(10000 * 5) - (6000 * 5)` = `20000`
  - Terbentuk 1 baris `transactions` berstatus `completed` dengan format `INV-yyyyMMdd-0001`
  - Terbentuk `transaction_details` dengan snapshot `unit_price = 10000` dan `purchase_price = 6000`
  - Terbentuk 1 baris `stock_movements` tipe `out`, `quantity = 5`, `stock_before = 100`, `stock_after = 95`

### Skenario 2 — Stok Tidak Mencukupi (`POS-BR-004`, `MOB-BR-008`)
- **Data Awal**:
  - Stok tersedia di database: `3`
  - Kuantitas diminta saat checkout: `5`
- **Hasil yang Diharapkan**:
  - Checkout ditolak dengan pesan galat stok tidak mencukupi.
  - Stok produk di database tetap `3`.
  - Tidak ada baris baru di `transactions` berstatus `completed` maupun `transaction_details`.
  - Tidak ada baris baru di `stock_movements` atau `cash_transactions`.
  - Tidak ada penulisan parsial ke database (*full rollback*).

### Skenario 3 — Transaksi Non-Tunai (`POS-BR-010`, `POS-BR-011`, `CASH-BR-002`, `DEC-017`)
- **Data Awal**:
  - Metode pembayaran: `qris` (dicatat saja tanpa payment gateway eksternal)
  - `total`: `50000`, `paid_amount`: `50000`, `discount`: `0`, `tax`: `0`
- **Hasil yang Diharapkan**:
  - Transaksi berhasil dengan status `completed`.
  - `change_amount` = `0`.
  - Stok produk berkurang sesuai kuantitas pembelian dan `stock_movements` tercatat.
  - **Tidak** ada catatan kas masuk fisik di tabel `cash_transactions`.

### Skenario 4 — Void Transaksi Tunai Berhasil (`STOCK-BR-002`, `CASH-BR-003`, `REPORT-BR-001`)
- **Data Awal**:
  - Menggunakan transaksi `completed` dari Skenario 1 (stok `95`, kas masuk `50000`).
  - Dilakukan oleh peran `Admin` dengan konfirmasi.
- **Hasil yang Diharapkan**:
  - Status transaksi berubah menjadi `voided`.
  - Stok produk kembali ke `100` dengan `stock_movements` tipe `return` (`stock_before = 95`, `stock_after = 100`).
  - Terbentuk baris `cash_transactions` tipe `out` sebesar `50000` (`reference_type = 'void_sale'`).
  - Efek kas bersih dari transaksi tersebut menjadi `0` (`50000 - 50000`).
  - Laporan penjualan/laba & metrik dashboard mengecualikan transaksi yang di-void.
  - Rekaman historis transaksi dan detailnya tetap tersimpan dan dapat dilihat di riwayat.

### Skenario 5 — Penolakan Void Ganda (`CASH-BR-004`, `MOB-BR-007`)
- **Data Awal**:
  - Transaksi sudah berstatus `voided` (dari Skenario 4).
- **Hasil yang Diharapkan**:
  - Permintaan void kedua ditolak oleh service maupun UI.
  - Stok produk tidak bertambah lagi (tetap `100`).
  - Tidak ada catatan kas keluar pembalik tambahan.

### Skenario 6 — Pencegahan Pengiriman Checkout Ganda (`MOB-BR-006`)
- **Data Awal**:
  - Pengguna mengetuk tombol proses pembayaran dua kali secara cepat saat proses berjalan.
- **Hasil yang Diharapkan**:
  - Hanya **satu** transaksi penjualan yang tersimpan.
  - Stok produk hanya berkurang satu kali.
  - Kas masuk (bila tunai) hanya tercatat satu kali.

### Skenario 7 — Persistensi Setelah Aplikasi Dimulai Ulang (*App Restart*)
- **Data Awal**:
  - Aplikasi sudah melakukan transaksi baru dan penyesuaian stok, lalu ditutup penuh dan dibuka kembali.
- **Hasil yang Diharapkan**:
  - Data SQLite lokal tetap utuh setelah restart.
  - Transaksi baru dan stok terkini tetap terbaca konsisten.
  - Data seed awal **tidak** terduplikasi saat startup ulang.

### Skenario 8 — Otorisasi Peran, Sesi Offline, & Integritas Admin Terakhir (`AUTH-BR-001`–`003`, `MOB-BR-011`, `MOB-BR-012`, `DEC-015`, `DEC-016`)
- **Data Awal**:
  - Pengujian lintas peran `Owner`, `Admin`, dan `Cashier`, termasuk akun `is_active = 0`, sesi *remember device*, *demo quick-fill*, dan kondisi hanya 1 `Admin` aktif tersisa.
- **Hasil yang Diharapkan**:
  - `Cashier` tidak dapat mengakses atau menjalankan Manajemen User, fitur administratif, melihat harga beli (`purchase_price`), Laporan Penjualan/Keuntungan, atau Manajemen Kas.
  - `Cashier` tidak dapat melihat riwayat transaksi milik pengguna lain.
  - `Owner` dapat mengakses Dashboard, POS/Checkout, Produk/Kategori/Supplier/Stok, semua riwayat transaksi, Kas, dan Laporan Penjualan/Keuntungan, namun **ditolak** saat mencoba Void transaksi, Manajemen User, atau Reset Data Demo.
  - Operasi bisnis terlarang ditolak di lapisan service (`MOB-BR-012`) walaupun rute/fungsi dipanggil langsung.
  - Akun dengan `is_active = 0` ditolak saat login (termasuk lewat *demo quick-fill*) dan sesi *remember device*-nya dibersihkan saat startup/akses rute (`AUTH-BR-003`).
  - Upaya menghapus atau menonaktifkan **Admin aktif terakhir** tanpa Admin aktif lain ditolak oleh service (`MOB-BR-011`).

### Skenario 9 — Integritas Harga Historis (`POS-BR-005`, `REPORT-BR-003`)
- **Data Awal**:
  - Transaksi historis tersimpan dengan `unit_price = 10000`, `purchase_price = 6000`.
  - Admin/Owner mengubah harga produk master menjadi `selling_price = 12000`, `purchase_price = 7500`.
- **Hasil yang Diharapkan**:
  - Tampilan detail/struk transaksi lama tetap menampilkan harga jual `10000`.
  - Laporan keuntungan historis tetap menghitung COGS `6000` dan laba kotor berdasarkan data historis `transaction_details`.

### Skenario 10 — Reset Data Demo (`MOB-BR-008`, Strategi Reset `DATABASE_SCHEMA.md`)
- **Data Awal**:
  - Data telah dimodifikasi (ada transaksi tambahan, produk baru, perubahan stok).
  - Admin memicu fitur Reset Data Demo.
- **Hasil yang Diharapkan**:
  - Dialog konfirmasi eksplisit muncul sebelum eksekusi; pembatalan tidak mengubah data apa pun.
  - Setelah dikonfirmasi, seluruh data lama diganti secara atomik di dalam satu transaksi SQLite.
  - Data seed awal (3 role, 3 akun demo, 8 kategori, 5 supplier, 50 produk, 100 transaksi 30 hari terakhir) terbentuk ulang bersih tanpa duplikasi.
  - State aplikasi (Riverpod providers) langsung diperbarui agar UI menampilkan data baru.

## 3. Persyaratan Pengujian UI & Ketahanan Perangkat

Setiap layar yang diimplementasikan mulai Task `006`–`023` wajib lulus pengujian widget dan tinjauan layout untuk kondisi berikut:
- **Lebar Layar Ringkas hingga Besar**: Uji pada viewport lebar `320`, `360`, `390`, `412`, dan `430` dp tanpa *RenderFlex overflow*.
- **Interaksi Keyboard Lunak**: Membuka keyboard pada layar Login, Pencarian POS, Input Nominal Tunai, Form Produk, dan Form Kas tidak boleh menyebabkan overflow atau menutup tombol aksi utama tanpa bisa di-scroll.
- **Nama Produk Panjang**: Nama produk 60–100 karakter harus terbungkus (*ellipsis* / multi-baris rapi) tanpa merusak tinggi kartu atau mendorong harga keluar layar.
- **Nilai Mata Uang Besar**: Format rupiah hingga ratusan juta (mis. `Rp 999.999.999`) tidak terpotong pada kartu metrik Dashboard, baris Laporan, Checkout, maupun Struk.
- **Skala Teks Aksesibilitas**: Uji dengan `textScaler` > `1.0` (mis. `1.3`) tanpa error layout.
- **State Kosong, Pemuatan, dan Galat**: Setiap layar daftar dan laporan harus teruji menampilkan `AppEmptyState`, `AppLoadingState`, dan `AppErrorState` dengan benar.
