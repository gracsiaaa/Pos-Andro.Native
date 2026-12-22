# Getting Started — PosAndro

Panduan ini membantu menyiapkan project pada Windows 11, mengambil dependensi, menjalankan aplikasi pada emulator/perangkat Android, dan membuat APK.

## 1. Prasyarat

Gunakan lingkungan acuan yang tercatat pada README proyek:

| Komponen | Versi acuan |
|---|---:|
| Flutter | 3.47.1 |
| Dart | 3.13.1 |
| Java / JDK | 25 |
| Android SDK Platform | 36 |
| Android Build Tools | 36.0.0 |
| Android NDK | 28.2.13676358 |
| CMake | 4.1.2 |
| Gradle | Diunduh oleh Gradle Wrapper proyek (9.3.1 pada catatan build) |

Instal Git, Flutter SDK, JDK, dan Android Studio. Pada Android Studio > **SDK Manager**, pastikan komponen Android SDK di atas tersedia. Aktifkan Android SDK Command-line Tools dan Platform Tools.

Periksa PATH dan JAVA_HOME:

```powershell
flutter --version
dart --version
java -version
echo $env:JAVA_HOME
```

## 2. Ekstrak dan buka project

Ekstrak `Pos-Andro.Native.zip` ke direktori kerja, misalnya `D:\Code\PosAndro`. Pastikan direktori tersebut langsung berisi `pubspec.yaml`, `lib`, `android`, dan `scripts`.

```powershell
Set-Location D:\Code\PosAndro
Get-ChildItem
```

Jangan menjalankan perintah Flutter dari direktori induk yang tidak memiliki `pubspec.yaml`.

## 3. Atur cache dependency

### Opsi A — tersedia drive D: (direkomendasikan untuk setup proyek ini)

Jalankan pada setiap PowerShell baru:

```powershell
. .\scripts\dev_env.ps1
```

Perintah titik-spasi tersebut penting: skrip dijalankan pada sesi PowerShell aktif agar environment variable tetap berlaku.

Skrip mengatur:
- `GRADLE_USER_HOME = D:\DevCache\Gradle`
- `PUB_CACHE = D:\DevCache\Pub`

### Opsi B — tidak tersedia drive D:

Jangan jalankan `dev_env.ps1`, karena skrip tersebut memang mensyaratkan drive D:. Atur cache ke LocalAppData untuk sesi PowerShell saat ini:

```powershell
$env:GRADLE_USER_HOME = Join-Path $env:LOCALAPPDATA 'PosAndro\Gradle'
$env:PUB_CACHE = Join-Path $env:LOCALAPPDATA 'PosAndro\Pub'
New-Item -ItemType Directory -Force -Path $env:GRADLE_USER_HOME, $env:PUB_CACHE | Out-Null
```

Gunakan opsi ini setiap membuka sesi PowerShell baru. `scripts/verify_release.ps1` memanggil skrip drive D:, jadi pada opsi B jalankan perintah validasi/build secara manual seperti pada bagian 7.

## 4. Konfigurasi Android SDK

Lihat lokasi Android SDK melalui Android Studio > **Settings > Languages & Frameworks > Android SDK**. Jika Flutter belum menemukannya, atur lokasi yang benar:

```powershell
flutter config --android-sdk "C:\Users\USERNAME\AppData\Local\Android\Sdk"
```

Ganti contoh path tersebut dengan lokasi SDK pada komputer Anda. Atur JDK yang digunakan Flutter jika diperlukan:

```powershell
flutter config --jdk-dir "$env:JAVA_HOME"
```

Tinjau lisensi Android dan diagnosis toolchain:

```powershell
flutter doctor --android-licenses
flutter doctor -v
```

Pastikan bagian Android toolchain tidak memiliki masalah yang menghalangi build.

## 5. Ambil dependency dan inisialisasi lokal

Project ini **sudah merupakan project Flutter yang diinisialisasi**. Anda tidak perlu menjalankan `flutter create` lagi. Menjalankan `flutter create .` dapat mengubah file platform dan konfigurasi yang sudah disesuaikan.

Dari root project:

```powershell
flutter pub get
```

Perintah tersebut membaca `pubspec.yaml` dan `pubspec.lock`, lalu mengambil paket yang dibutuhkan. Jangan menghapus `pubspec.lock` untuk setup biasa.

Opsional, cek struktur dan versi:

```powershell
flutter --version
flutter pub deps
```

## 6. Jalankan pada emulator atau ponsel

**Emulator**
1. Buka Android Studio > Device Manager.
2. Buat atau jalankan Android Virtual Device.
3. Tunggu sampai emulator masuk ke home screen.

**Ponsel Android**
1. Aktifkan Developer Options dan USB debugging.
2. Hubungkan ponsel dengan kabel USB.
3. Terima dialog otorisasi debugging pada ponsel.

Lalu jalankan:

```powershell
flutter devices
flutter run
```

Jika perangkat lebih dari satu:

```powershell
flutter run -d ID_PERANGKAT
```

Aplikasi memakai database lokal. Data demo dapat digunakan untuk pengujian; jangan masukkan data pelanggan atau transaksi sungguhan saat development.

## 7. Analisis, test, dan build

Jalankan berurutan:

```powershell
dart format lib test
flutter analyze
flutter test -j 1
flutter build apk --debug
```

Untuk build APK release:

```powershell
flutter build apk --release
```

Pada lingkungan drive D:, skrip otomatis proyek menjalankan dependency resolution, pemeriksaan format, analisis, test, dan build:

```powershell
.\scripts\verify_release.ps1
```

Lokasi APK:

```text
build\app\outputs\flutter-apk\app-debug.apk
build\app\outputs\flutter-apk\app-release.apk
```

Catatan: konfigurasi signing demo/debug bukan konfigurasi distribusi publik. Siapkan signing key release milik organisasi sebelum mendistribusikan aplikasi.

## 8. Preview design system

Project menyediakan layar pratinjau komponen yang hanya aktif pada mode debug dengan define:

```powershell
flutter run --dart-define=DESIGN_PREVIEW=true
```

Untuk build APK debug preview:

```powershell
flutter build apk --debug --dart-define=DESIGN_PREVIEW=true
```

Mode preview tidak menggantikan alur aplikasi normal dan tidak aktif pada release build.

## 9. Troubleshooting cepat

| Gejala | Pemeriksaan / solusi |
|---|---|
| `flutter` tidak dikenali | Tambahkan Flutter `bin` ke PATH, lalu buka ulang PowerShell. |
| Android toolchain tidak tersedia | Periksa SDK Manager, `flutter config --android-sdk`, lalu `flutter doctor -v`. |
| `JAVA_HOME` kosong atau salah | Atur `JAVA_HOME` ke direktori JDK 25 dan buka ulang terminal. |
| Cache gagal dibuat | Pastikan drive D: tersedia atau gunakan Opsi B. |
| Device tidak muncul | Jalankan `flutter devices`; periksa USB debugging/otorisasi atau status emulator. |
| Dependency belum terunduh | Jalankan `flutter pub get` dari root project dan pastikan internet tersedia. |
| Build gagal setelah ganti JDK/SDK | Cocokkan versi toolchain dengan tabel prasyarat dan baca error pertama pada output Gradle. |
| Ingin reset build lokal | Jalankan `flutter clean`, lalu `flutter pub get`; ini menghapus artefak build, bukan database aplikasi di perangkat. |

## 10. Checklist setup selesai

- [ ] `flutter --version` menunjukkan Flutter versi acuan.
- [ ] `java -version` menunjukkan JDK yang sesuai.
- [ ] `flutter doctor -v` tidak menunjukkan blocker Android.
- [ ] Cache environment sudah diatur untuk sesi terminal.
- [ ] `flutter pub get` berhasil.
- [ ] Emulator/ponsel muncul pada `flutter devices`.
- [ ] `flutter run` berhasil membuka aplikasi.
- [ ] `flutter analyze` dan `flutter test -j 1` berhasil.

Jika setup sudah selesai, lanjutkan ke [Developer Guide](DEVELOPER_GUIDE.md) dan [Architecture](ARCHITECTURE.md).
