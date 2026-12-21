# Spesifikasi Proyek (`PROJECT_SPEC.md`)

Dokumen ini mendefinisikan spesifikasi fungsional dan batasan proyek **POS (`pos_andro`)** sebagai panduan permanen implementasi aplikasi mobile Android offline.

## 1. Identitas & Tujuan Aplikasi

| Atribut | Nilai |
| --- | --- |
| Nama Tampilan Aplikasi | `POS` |
| Nama Proyek Dart | `pos_andro` |
| Application ID Android | `com.posandro.pos_andro` |
| Versi Awal | `1.0.0+1` |
| Bahasa Aplikasi | Bahasa Indonesia |
| Mata Uang | Rupiah Indonesia (`IDR`, disimpan sebagai bilangan bulat/`int`) |
| Tujuan | Demonstrasi akademik aplikasi Point of Sale (POS) Android offline |

Aplikasi `pos_andro` dibangun untuk mendemonstrasikan alur operasional kasir, manajemen inventori, pencatatan kas, dan pelaporan penjualan/laba secara mandiri langsung di perangkat smartphone Android tanpa bergantung pada server atau jaringan internet.

## 2. Target Pengguna & Peran

Aplikasi mendukung tiga peran pengguna tetap (mengacu pada `app/Enums/RoleEnum.php` di referensi Laravel):

| Role Key (`roles.name`) | Nama Tampilan | Fokus Penggunaan |
| --- | --- | --- |
| `owner` | `Owner / Manager` | Pemantauan kinerja bisnis (dashboard, laporan penjualan & laba), pengelolaan master produk/stok/kas, serta akses POS |
| `admin` | `Administrator` | Operasional penuh, pembatalan transaksi (*void*), manajemen akun pengguna, serta reset data demo |
| `cashier` | `Kasir` | Operasional kasir harian (katalog POS, keranjang, checkout, struk digital) dan riwayat transaksi pribadi |

> **Catatan Otorisasi**: Rincian hak akses tiap peran beserta perbedaan antara kode Laravel dan keputusan desain mobile didokumentasikan secara lengkap pada [FEATURE_MATRIX.md](FEATURE_MATRIX.md) dan [DECISIONS.md](DECISIONS.md).

## 3. Target Platform & Perilaku Offline

- **Platform**: Android saja (`android/`). Tidak menargetkan iOS, Web, atau Desktop.
- **Perangkat Target**: Smartphone Android fisik dengan orientasi utama **Portrait**.
- **Kompatibilitas SDK**: `minSdk = 24`, `compileSdk = 36`, `targetSdk = 36`.
- **Operasi Offline Penuh**:
  - Seluruh data disimpan secara lokal menggunakan **SQLite** (`sqflite`).
  - Tidak memerlukan koneksi internet, server Laravel, MySQL, REST API, Firebase, atau layanan cloud apa pun untuk seluruh operasi bisnis normal.
  - Tidak ada mekanisme sinkronisasi otomatis dua arah maupun satu arah antara database MySQL Laravel dan database SQLite Flutter.

## 4. Hubungan dengan Aplikasi Laravel (`D:\Code\pos`)

- Aplikasi Laravel di `D:\Code\pos` tetap berjalan terpisah dengan database MySQL miliknya dan **bersifat strictly read-only** sebagai referensi perilaku fungsional.
- Aplikasi Flutter (`D:\Code\PosAndro`) adalah proyek independen yang mengimplementasikan ulang aturan bisnis terverifikasi ke dalam Dart dan SQLite.
- Referensi visual tampilan hanya diambil dari `KasirFLow.pdf` (halaman 1 dan 5); seluruh klaim bisnis, teks deskripsi fitur, merek, maupun alur kerja di dalam PDF tersebut diabaikan.

## 5. Ruang Lingkup Fungsional (Modul Utama)

Aplikasi mencakup 19 modul/kapabilitas utama berikut:

1. **Authentication (`auth`)**: Login lokal berbasis email dan kata sandi menggunakan data pengguna di SQLite, opsi *remember device*, bantuan *demo account quick-fill* pada layar login, pemeriksaan status akun aktif (`is_active`), validasi ulang sesi tersimpan, serta logout (`DEC-016`).
2. **Dashboard (`dashboard`)**: Ringkasan metrik hari ini (total penjualan, jumlah transaksi selesai, laba kotor, jumlah produk stok menipis, saldo kas hari ini), grafik penjualan/laba 7 hari, produk terlaris bulan berjalan, dan transaksi terbaru.
3. **Point of Sale (`pos`)**: Katalog produk aktif dengan stok tersedia, filter kategori, serta pencarian berbasis teks untuk nama produk, SKU, dan kode barcode.
4. **Shopping Cart (`pos`)**: Penambahan item ke keranjang, pengaturan kuantitas bilangan bulat positif, penghapusan item, validasi batas stok tersedia, dan perhitungan subtotal otomatis (tanpa kontrol edit diskon/pajak di UI awal per `DEC-017`).
5. **Checkout (`pos`)**: Pemilihan metode pembayaran (`cash`, `debit`, `qris` — `qris` dan `debit` dicatat saja tanpa gateway; `credit` di luar cakupan UI awal per `DEC-017`), input nominal pembayaran tunai (termasuk tombol cepat dan uang pas), kalkulasi kembalian, serta pemrosesan transaksi atomik dengan diskon dan pajak default `0`.
6. **Digital Receipt (`pos`/`transactions`)**: Tampilan struk transaksi digital di layar smartphone setelah checkout berhasil maupun dari detail riwayat transaksi (pengganti fungsi cetak browser di Laravel).
7. **Products (`products`)**: Daftar produk, detail, tambah/ubah produk, penetapan harga beli/jual, stok minimum, status aktif, serta penonaktifan aman jika produk sudah pernah ditransaksikan.
8. **Categories (`categories`)**: Daftar, tambah, ubah, dan hapus kategori (dengan perlindungan jika kategori masih memiliki produk).
9. **Suppliers (`suppliers`)**: Daftar, detail (beserta daftar produk terkait), tambah, ubah, dan hapus supplier.
10. **Stock Management (`stock`)**: Penyesuaian stok langsung ke nilai target (*stock adjustment*) dengan pencatatan catatan perubahan dan selisih otomatis.
11. **Stock Movement History (`stock`)**: Riwayat mutasi stok (`in`, `out`, `adjustment`, `return`) lengkap dengan filter produk, tipe mutasi, dan tanggal.
12. **Transaction History (`transactions`)**: Daftar riwayat transaksi (cakupan seluruh transaksi untuk Owner/Admin, transaksi pribadi untuk Kasir), filter tanggal & status, serta detail rincian item dan nominal.
13. **Transaction Cancellation / Void (`transactions`)**: Pembatalan transaksi berstatus `completed` oleh Admin dengan pengembalian stok (`return`), pencatatan kas keluar pembalik (jika tunai), dan perubahan status menjadi `voided`.
14. **Cash Management (`cash`)**: Pemantauan ringkasan kas masuk, kas keluar, dan saldo harian serta pencatatan kas manual masuk/keluar (`manual_entry`).
15. **Sales Reports (`reports`)**: Laporan penjualan berdasarkan rentang tanggal meliputi total transaksi, total pendapatan, total diskon, rincian per metode pembayaran, rata-rata harian, dan rincian harian.
16. **Profit Reports (`reports`)**: Laporan keuntungan kotor berdasarkan rentang tanggal (pendapatan, HPP/COGS berbasis `purchase_price` historis, laba kotor, persentase margin rata-rata, dan rincian per produk).
17. **User Management (`users`)**: Pengelolaan akun pengguna oleh Admin (daftar, tambah, ubah, aktif/nonaktif akun, serta hapus akun yang belum memiliki riwayat transaksi) dengan perlindungan agar Admin aktif terakhir tidak terhapus atau dinonaktifkan tanpa Admin aktif pengganti (`DEC-016`).
18. **Profile (`profile`)**: Pembaruan informasi profil pengguna yang sedang login (edit nama/email dan ubah kata sandi lokal, tanpa fitur hapus akun sendiri).
19. **Demo Data Reset (`demo`)**: Fitur khusus demonstrasi akademik bagi Admin untuk mengatur ulang seluruh data SQLite ke kondisi awal yang konsisten secara atomik dengan konfirmasi eksplisit.

## 6. Batasan Aplikasi Mobile & Adaptasi Autentikasi Offline

### 6.1 Fitur di Luar Ruang Lingkup (*Out of Scope*)
Kecuali diminta secara eksplisit pada tugas mendatang, hal berikut **tidak** termasuk dalam ruang lingkup proyek:
- REST API atau integrasi backend Laravel
- Koneksi langsung ke database MySQL
- Firebase atau layanan cloud backend apa pun
- Sinkronisasi cloud maupun sinkronisasi multi-toko
- Payment gateway daring (integrasi Midtrans/QRIS dinamis/EDC)
- Cetak ke printer thermal Bluetooth
- Pemindaian barcode melalui kamera perangkat *(pencarian barcode & SKU tetap didukung penuh melalui input teks)*
- Login biometrik (sidik jari/wajah)
- Layanan email eksternal (SMTP/API)
- Layanan SMS eksternal
- Infrastruktur deployment produksi (Play Store release, CI/CD cloud, backend hosting)

### 6.2 Adaptasi Autentikasi Offline yang Disetujui (`DEC-016`)
Pemeriksaan pada `D:\Code\pos\routes\auth.php` dan `D:\Code\pos\app\Http\Controllers\ProfileController.php` menunjukkan adanya fitur bawaan Laravel Breeze yang bergantung pada layanan server/email. Sesuai keputusan **`DEC-016` (`Approved`)**, autentikasi offline mobile menetapkan:

- **Kapabilitas yang Didukung**:
  - Login lokal dengan email & kata sandi ter-hash (`users.password_hash`, tanpa plaintext).
  - Logout dan *remember device* (dengan validasi ulang status akun aktif saat sesi dipulihkan).
  - *Demo account quick-fill* pada layar login untuk akun demo terencana (`owner@pos.test`, `admin@pos.test`, `cashier@pos.test`), yang **tidak boleh** mem-bypass pemeriksaan `is_active` maupun otorisasi peran.
  - Edit profil & ubah kata sandi lokal di menu Profil.
  - Pembuatan user serta aktivasi/penonaktifan akun melalui Manajemen User oleh `Admin`.
- **Kapabilitas Laravel yang Dikecualikan**:
  1. **Lupa Kata Sandi / Reset Password via Email** (`PasswordResetLinkController`, `NewPasswordController`, tabel `password_reset_tokens`): Dikecualikan sepenuhnya; pemulihan kata sandi ditangani secara offline oleh `Admin` aktif melalui Manajemen User.
  2. **Verifikasi Email** (`EmailVerificationPromptController`, `VerifyEmailController`, kolom `email_verified_at`): Dikecualikan dari alur login lokal.
  3. **Registrasi Mandiri Publik** (`RegisteredUserController`): Dikecualikan; seluruh akun internal dibuat oleh `Admin`.
  4. **Hapus Akun Sendiri** (`ProfileController::destroy`): Dikecualikan pada layar Profil untuk melindungi integritas historis `transactions.user_id`.
  5. **Login Biometrik & Autentikasi Eksternal**: Dikecualikan dari cakupan proyek.
- **Perlindungan Jalur Pemulihan Admin**: Admin aktif terakhir dilarang dihapus atau dinonaktifkan tanpa keberadaan minimal satu akun Admin aktif lain (*keputusan integritas data mobile tambahan*, `MOB-BR-011`).

## 7. Deliverables yang Diharapkan
1. Dokumentasi proyek permanen lengkap (`GEMINI.md`, `AGENTS.md`, `docs/*.md`).
2. Implementasi aplikasi Flutter Android-only dengan SQLite, Riverpod, GoRouter, dan Design System yang konsisten.
3. Database demo terisi otomatis dan dapat di-reset dengan data relasional realistis (30 hari historis).
4. Rangkaian pengujian terverifikasi (unit, widget, integrasi database SQLite, dan pengujian perangkat Android fisik).
5. Build APK debug dan release terverifikasi sesuai peta jalan pada [DEVELOPMENT_PROGRESS.md](DEVELOPMENT_PROGRESS.md).
