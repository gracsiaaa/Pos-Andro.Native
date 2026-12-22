# Project Overview — PosAndro

## 1. Identitas

**PosAndro** adalah aplikasi Point of Sale (POS) Android yang dibangun dengan Flutter. Pendekatannya offline-first: data bisnis disimpan pada perangkat menggunakan SQLite, sehingga fungsi inti tidak bergantung pada layanan backend/cloud.

## 2. Tujuan aplikasi

Project menyediakan alur operasional toko dalam satu aplikasi:
- mengelola katalog produk dan stok;
- mencatat penjualan dan pembayaran;
- menghasilkan struk digital;
- mengelola arus kas;
- menyajikan ringkasan dan laporan;
- membatasi akses berdasarkan peran pengguna.

## 3. Peta fitur

| Modul | Cakupan yang ditemukan |
|---|---|
| Authentication | Splash, login, pemulihan sesi, hashing password lokal |
| Dashboard | Ringkasan penjualan/keuntungan dan grafik |
| POS | Katalog, pencarian, keranjang, checkout, struk |
| Products | Tambah, ubah, dan nonaktifkan/hapus aman produk |
| Categories | Pengelolaan kategori dan daftar produk per kategori |
| Suppliers | Pengelolaan pemasok |
| Stock | Penyesuaian dan histori mutasi stok |
| Transactions | Riwayat transaksi dan void sesuai role |
| Cash | Kas masuk/keluar dan ringkasan |
| Reports | Laporan penjualan dan keuntungan berdasarkan periode |
| Users / Profile | Manajemen pengguna dan profil |
| Design Preview | Preview komponen UI untuk development |

Detail perilaku, batasan, dan aturan tiap fitur harus merujuk ke `FEATURE_MATRIX.md` dan `BUSINESS_RULES.md`.

## 4. Teknologi dan tanggung jawab

- **Flutter/Dart:** aplikasi dan antarmuka Android.
- **SQLite (`sqflite`):** penyimpanan data lokal.
- **Riverpod:** state management dan dependency wiring.
- **GoRouter:** navigasi dan route guard.
- **Shared Preferences:** preferensi/sesi lokal sesuai implementasi.
- **Crypto:** hashing untuk autentikasi lokal.
- **Intl:** pemformatan tanggal dan angka.

## 5. Struktur kode

```text
lib/
├── main.dart                 # Entry point dan ProviderScope
├── app.dart                  # Root app, theme, router
├── core/
│   ├── constants/
│   ├── database/             # AppDatabase, schema, demo seeder
│   ├── errors/
│   ├── providers/
│   ├── router/
│   ├── theme/
│   ├── utils/
│   └── widgets/
└── features/
    ├── auth/
    ├── cash/
    ├── categories/
    ├── dashboard/
    ├── design_preview/
    ├── pos/
    ├── products/
    ├── profile/
    ├── reports/
    ├── stock/
    ├── suppliers/
    ├── transactions/
    └── users/
```

Pemisahan `data`, `domain`, dan `presentation` diterapkan sesuai kebutuhan tiap feature. Jangan memaksakan folder/layer kosong pada feature sederhana.

## 6. Alur transaksi tingkat tinggi

Alur checkout melibatkan validasi, otorisasi, pemeriksaan ulang produk/stok, penyimpanan transaksi dan detail, pengurangan stok, serta pencatatan kas untuk pembayaran tunai. Operasi multi-langkah dikoordinasikan dalam transaksi database agar perubahan terkait berhasil atau dibatalkan bersama.

Rincian urutan dan komponen aktual tersedia pada `ARCHITECTURE.md`; aturan validasi dan invariant ada di `BUSINESS_RULES.md`.

## 7. Peran pengguna

Aplikasi mengenal peran Owner, Admin, dan Kasir. Jangan menyimpulkan akses hanya dari tampilan menu; otorisasi juga harus ditegakkan pada service/domain layer. Matriks hak akses resmi merujuk pada `BUSINESS_RULES.md` dan `FEATURE_MATRIX.md`.

## 8. Batasan penting

- Project Android-only; jangan menambahkan target platform lain tanpa keputusan eksplisit.
- Data tersimpan lokal pada perangkat dan tidak otomatis tersinkron antarperangkat.
- Checkout debit/QRIS adalah pencatatan metode pembayaran, bukan payment gateway.
- Akun dan data demo hanya untuk pengembangan/pengujian.
- Build release memerlukan konfigurasi signing yang sesuai sebelum distribusi.

## 9. Roadmap resmi

Project menggunakan lima task utama sebagaimana dicatat pada `DEVELOPMENT_PROGRESS.md`:
1. Foundation, Architecture & Design System.
2. Database, Business Logic, Authentication & Dashboard.
3. POS, Checkout & Inventory Management.
4. Transactions, Finance, Reports & User Management.
5. Integration Testing, Final Refinement & Release APK.

Selalu periksa status dan bukti terbaru sebelum menganggap task selesai.
