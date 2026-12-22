# PosAndro

<p align="center">
  <strong>Offline-first Point of Sale for Android</strong><br>
  Flutter · SQLite · Riverpod · GoRouter
</p>

PosAndro adalah aplikasi kasir Android berbasis Flutter. Data operasional seperti produk, kategori, pemasok, stok, transaksi, kas, dan sesi pengguna dikelola secara lokal menggunakan SQLite dan penyimpanan preferensi perangkat. Aplikasi dapat digunakan tanpa koneksi internet setelah terpasang.

> **Status proyek:** dokumentasi ini menjelaskan struktur dan kemampuan yang ditemukan pada source code yang disertakan. Periksa `docs/DEVELOPMENT_PROGRESS.md` dan `docs/TASK005.md` untuk status task dan bukti validasi terakhir.

## ✨ Fitur utama

- **Point of Sale** — katalog produk, pencarian, keranjang, checkout, dan struk digital.
- **Inventaris** — produk, kategori, pemasok, penyesuaian stok, dan riwayat mutasi.
- **Transaksi & keuangan** — riwayat transaksi, pembatalan sesuai otorisasi, pencatatan kas masuk/keluar.
- **Laporan** — ringkasan penjualan dan keuntungan berdasarkan rentang tanggal.
- **Pengguna** — autentikasi lokal, profil, dan hak akses Owner, Admin, serta Kasir.
- **UI system** — tema dan komponen reusable dengan font Plus Jakarta Sans.

Pembayaran debit dan QRIS pada implementasi ini dicatat sebagai metode pembayaran; aplikasi tidak terhubung ke bank atau memproses perpindahan dana.

## 🧱 Teknologi

| Area | Teknologi |
|---|---|
| Framework | Flutter / Dart |
| Database lokal | SQLite melalui `sqflite` |
| State management | Riverpod |
| Navigasi | GoRouter |
| Preferensi lokal | `shared_preferences` |
| Hashing | `crypto` |
| Format tanggal/angka | `intl` |
| UI | Material 3 + Plus Jakarta Sans |

## 🚀 Mulai dalam 5 langkah

### 1. Siapkan toolchain

Lingkungan acuan yang dicatat proyek:
- Flutter SDK **3.47.1** (Dart **3.13.1**)
- JDK **25**
- Android Studio dan Android SDK Platform **36**
- Android Build Tools **36.0.0**
- Android Platform Tools
- NDK **28.2.13676358** dan CMake **4.1.2**

Gunakan versi yang sama untuk mengurangi perbedaan lingkungan. Pastikan `flutter` dan `java` dapat dipanggil dari PowerShell.

### 2. Buka folder proyek

Ekstrak repository, lalu buka PowerShell pada direktori yang berisi `pubspec.yaml`.

```powershell
cd D:\Code\PosAndro
```

### 3. Siapkan cache (Windows dengan drive D:)

Pada setiap sesi PowerShell baru, jalankan:

```powershell
. .\scripts\dev_env.ps1
```

Skrip ini mengarahkan cache Pub dan Gradle ke `D:\DevCache`. Jika tidak memiliki drive D:, gunakan alternatif pada [Getting Started](docs/GETTING_STARTED.md).

### 4. Ambil dependensi dan periksa environment

```powershell
flutter --version
java -version
flutter doctor -v
flutter pub get
```

Selesaikan masalah Android toolchain yang dilaporkan `flutter doctor` sebelum melanjutkan.

### 5. Jalankan aplikasi

Hubungkan ponsel Android dengan USB debugging atau nyalakan emulator dari Android Studio.

```powershell
flutter devices
flutter run
```

Jika lebih dari satu perangkat terdeteksi:

```powershell
flutter run -d ID_PERANGKAT
```

## 🧪 Validasi sebelum commit

Jalankan dari root project:

```powershell
dart format lib test
flutter analyze
flutter test -j 1
```

Untuk pemeriksaan lengkap beserta build APK release pada lingkungan Windows yang menggunakan drive D::

```powershell
.\scripts\verify_release.ps1
```

APK hasil build berada di:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## 🗂️ Peta direktori

```text
lib/
├── app.dart
├── main.dart
├── core/
│   ├── database/       # Database, schema, demo seeder
│   ├── providers/      # Provider bersama
│   ├── router/         # Konfigurasi navigasi
│   ├── theme/          # Design tokens dan theme
│   ├── utils/          # Formatter dan validator
│   └── widgets/        # Komponen UI reusable
└── features/
    ├── auth/ dashboard/ design_preview/
    ├── pos/ products/ categories/ suppliers/
    ├── stock/ transactions/ cash/ reports/
    └── users/ profile/
```

## 📚 Dokumentasi proyek

| Dokumen | Isi |
|---|---|
| [Getting Started](docs/GETTING_STARTED.md) | Instalasi toolchain, inisialisasi, run pertama, dan troubleshooting |
| [Project Overview](docs/PROJECT_OVERVIEW.md) | Ringkasan produk, fitur, teknologi, dan batasan |
| [Developer Guide](docs/DEVELOPER_GUIDE.md) | Alur kerja harian, standar kode, testing, dan Git |
| [Documentation Index](docs/DOCUMENTATION_INDEX.md) | Peta seluruh dokumentasi yang tersedia |
| [Architecture](docs/ARCHITECTURE.md) | Struktur dan alur arsitektur |
| [Business Rules](docs/BUSINESS_RULES.md) | Aturan bisnis dan validasi |
| [Database Schema](docs/DATABASE_SCHEMA.md) | Skema tabel dan relasi |
| [Design System](docs/DESIGN_SYSTEM.md) | Token, komponen, dan pedoman UI |
| [Feature Matrix](docs/FEATURE_MATRIX.md) | Daftar fitur dan cakupannya |
| [Decisions](docs/DECISIONS.md) | Catatan keputusan teknis |
| [Development Progress](docs/DEVELOPMENT_PROGRESS.md) | Roadmap dan status pengerjaan |
| [Testing Strategy](docs/TESTING_STRATEGY.md) | Strategi pengujian |
| [Task 005](docs/TASK005.md) | Integrasi, finalisasi, dan release |

## 🔐 Data dan keamanan

- Gunakan data demo untuk pengembangan dan pengujian.
- Database operasional disimpan di perangkat; mengkloning repository tidak memindahkan database dari perangkat lain.
- Jangan commit file rahasia, database pengguna, signing key, atau konfigurasi lokal.
- Jangan menganggap pencatatan debit/QRIS sebagai integrasi pembayaran sungguhan.

## 🤝 Kontribusi

Sebelum mengubah kode, baca `AGENTS.md`, `GEMINI.md`, dan dokumen terkait di `docs/`. Pertahankan pola arsitektur, aturan bisnis, dan keputusan yang sudah disepakati. Perbarui dokumentasi progres ketika task benar-benar selesai dan sertakan hasil perintah validasi yang dijalankan.
