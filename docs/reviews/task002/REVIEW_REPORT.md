# Laporan Validasi Perangkat Fisik & Tinjauan Runtime — Task 002

- **Proyek**: `POS` (`pos_andro`, `com.posandro.pos_andro`)
- **Tugas**: `TASK 002 — Database, Business Logic, Authentication & Dashboard` *(Legacy `007–011`)*
- **Status**: `TASK 002 — AWAITING ARCHITECT REVIEW`

## 1. Informasi Perangkat & Lingkungan

### 1.1 Perangkat Android Fisik
| Atribut | Nilai Aktual |
| --- | --- |
| Pabrikan / Nama Pemasaran | Xiaomi / POCO F6 |
| Model (`ro.product.model`) | `24069PC21G` (`peridot_global`) |
| Device ID (ADB) | `[REDACTED]` (`1` perangkat fisik terotorisasi) |
| Versi Android | Android `16` (API `36`) |
| Resolusi Fisik | `1220 x 2712` px |
| Densitas Layar | `480` dpi |
| Backend Rendering | Impeller (Vulkan) |

### 1.2 Artefak APK & Lingkungan Pengembangan
- **Artefak APK Debug**: `D:\Code\PosAndro\build\app\outputs\flutter-apk\app-debug.apk`
  - Ukuran: `190.629.972` bytes
  - SHA-256: `DC31493C33529D0955682204DC733C61EBDF8FEC6D564D9326530275B1F808E8`
  - Integritas ZIP/APK (`ZipFile.OpenRead`): `584` entries (`AndroidManifest.xml` ada, `10` file `.dex`, `5` pustaka native `lib/arm64-v8a/*.so`, `16` aset `assets/flutter_assets/*`)
- **Cache Isolasi**: `. .\scripts\dev_env.ps1` (`GRADLE_USER_HOME=D:\DevCache\Gradle`, `PUB_CACHE=D:\DevCache\Pub`, `TEMP=D:\DevCache\Temp`)
- **Flutter / Dart SDK**: `3.47.1` (`stable`) / `3.13.1`
- **Konfigurasi Gradle Sementara Selama Recovery SDK 35**:
  - `android/gradle.properties`: `org.gradle.jvmargs=-Xmx768m -XX:MaxMetaspaceSize=256m -XX:ReservedCodeCacheSize=96m -XX:+HeapDumpOnOutOfMemoryError`, `org.gradle.daemon=false`, `org.gradle.workers.max=1` (menghindari kegagalan alokasi memori virtual Windows saat `compileFlutterBuildDebug`).
  - `android/build.gradle.kts`: override sementara `compileSdk = 36` dan `cmake.version = "4.1.2"` untuk subproject library sambil menunggu instalasi resmi `platforms;android-35` selesai di background (`cmake;3.22.1` telah terpasang).

## 2. Hasil Automated Validation

| Pemeriksaan | Perintah | Exit Code | Hasil | Keterangan |
| --- | --- | --- | --- | --- |
| Format Check | `dart format --output=none --set-exit-if-changed lib test` | `0` | `PASS` | `74` file diperiksa, `0` perubahan |
| Static Analysis | `flutter analyze` | `0` | `PASS` | `No issues found!` |
| Full Test Suite | `flutter test -j 1` | `0` | `PASS` | `40/40` test lulus (`0` gagal) di `7` file uji |
| APK Integrity Check | `ZipFile.OpenRead` + `Get-FileHash` | `0` | `PASS` | `584` entries valid, `190.629.972` bytes |

## 3. Checklist Validasi Fungsional & Visual di POCO F6

| No. | Skenario Validasi | Status | Bukti / Catatan |
| --- | --- | --- | --- |
| 1 | Cold launch & inisialisasi SQLite (`DemoSeeder`) | `PASS` | Cold launch bersih pasca `pm clear` berhasil menginisialisasi database 9 tabel dan seeding 30 hari transaksi/kas tanpa crash (`01_splash.png`, `02_login_initial.png`). |
| 2 | Validasi form login kosong (`AUTH-002`) | `PASS` | Menekan `Masuk` saat kosong menampilkan border merah `#DC2626` dan pesan `"Email wajib diisi."` serta `"Kata sandi wajib diisi."` (`03_login_validation_error.png`). |
| 3 | Penolakan kredensial salah & verifikasi hash lokal | `PASS` | Input kredensial tidak cocok ditolak dengan pesan aman `"Email atau kata sandi salah."` pada banner & snackbar (`04_login_wrong_credentials.png`). |
| 4 | Quick-fill akun demo (`Owner`, `Admin`, `Kasir`) | `PASS` | Chip `Owner` mengisi formulir dengan password tetap masked dan snackbar informasi (`05_login_quickfill_owner.png`). |
| 5 | Interaksi keyboard lunak & anti-overflow | `PASS` | Keyboard lunak Gboard terbuka saat fokus pada field Email tanpa menutupi tombol `Masuk` atau memicu overflow (`06_login_keyboard.png`). |
| 6 | Dashboard Owner berbasis SQLite (`DASH-001`) | `PASS` | Menampilkan sapaan personal `Selamat Siang, Budi Santoso`, badge `Owner / Manager`, serta metrik SQLite langsung: Penjualan Hari Ini `Rp377.500` (Bulan ini `Rp3.636.500`), `7` Transaksi (`67` selesai bulan ini), Laba Kotor `Rp79.400`, Stok Menipis `7 Produk` (`4` habis), Saldo Kas `Rp339.000` (`07_dashboard_owner_top.png`). |
| 7 | Grafik 7 hari interaktif (`DASH-002`) | `PASS` | Ketuk batang `18 Des` memperbarui panel rincian menjadi `Tanggal 18 Des • Penjualan: Rp370.000 • Laba: Rp54.800` (`08_dashboard_owner_chart.png`). |
| 8 | Produk terlaris & transaksi terbaru (`DASH-003`) | `PASS` | Top 5 produk terjual bulan ini dan 5 transaksi terakhir (`INV-20261221-0007` s.d. `0003`) dengan badge `Selesai` tampil rapi tanpa clipping (`09_dashboard_owner_lists.png`). |
| 9 | Navigasi Owner ke `/pos` & kembali (`DEC-015`) | `PASS` | Tombol AppBar `Buka POS` mengarahkan Owner ke `/pos` dengan opsi kembali ke Dashboard (`10_dashboard_to_pos_owner.png`). |
| 10 | Persistensi sesi `Ingat perangkat ini` | `PASS` | `am force-stop` lalu cold restart langsung memulihkan sesi Owner ke `/dashboard` tanpa melewati `/login`. |
| 11 | Dialog konfirmasi keluar | `PASS` | `AppDialog` konfirmasi `Keluar dari Sesi?` tampil bersih dengan tombol `Batal` dan `Keluar` destruktif (`11_logout_confirm_dialog.png`). |
| 12 | Otorisasi peran `Kasir` (`DEC-015`) | `PASS` | Login sebagai Kasir (`Andi Pratama`) diarahkan ke `/pos`, tombol `Buka Dashboard` disembunyikan, dan pesan pembatasan peran tampil (`12_pos_cashier.png`). |
| 13 | Otorisasi peran `Admin` (`DEC-015`) | `PASS` | Login sebagai Admin (`Rina Wijaya`) masuk ke rute default `/pos`, lalu dapat membuka `/dashboard` dengan badge `Administrator` (`13_dashboard_admin.png`). |
| 14 | Logout & pembersihan sesi (`AUTH-003`) | `PASS` | Konfirmasi keluar mengembalikan aplikasi ke `/login` bersih (`14_logout.png`); cold restart ulang pasca logout tetap bertahan di `/login`. |
| 15 | Stabilitas `logcat` | `PASS` | `adb logcat -d -s flutter AndroidRuntime:E` menunjukkan `0` exception, `0` error fatal, dan `0` pesan `RenderFlex overflowed`. |

## 4. Daftar Screenshot Evidence (`docs/reviews/task002/`)

Seluruh screenshot diambil dari POCO F6 (`1220 x 2712` px) menggunakan `adb shell screencap -p` dan `adb pull`:

| File | Ukuran | Deskripsi |
| --- | --- | --- |
| `01_splash.png` | `33.968` bytes | Frame cold-launch awal sebelum redirect ke `/login` (inisialisasi DB & seeder di perangkat berlangsung `< 150` ms tanpa artificial delay; UI `SplashScreen` juga terverifikasi di widget test). |
| `02_login_initial.png` | `214.902` bytes | Layar `Masuk ke POS` awal, form kredensial, kartu `Isi Cepat Akun Demo`, banner offline, dan pill status SQLite. |
| `03_login_validation_error.png` | `216.817` bytes | Pesan validasi wajib isi pada field `Email` dan `Kata Sandi`. |
| `04_login_wrong_credentials.png` | `192.515` bytes | Penolakan kredensial salah melalui banner error dan snackbar merah. |
| `05_login_quickfill_owner.png` | `216.331` bytes | Quick-fill akun demo `Owner` dengan kata sandi tetap tersamarkan. |
| `06_login_keyboard.png` | `198.771` bytes | Tampilan form login saat keyboard lunak aktif tanpa overflow. |
| `07_dashboard_owner_top.png` | `271.280` bytes | Dashboard Owner: sapaan, badge `Owner / Manager`, dan 5 kartu ringkasan hari ini dari SQLite. |
| `08_dashboard_owner_chart.png` | `253.511` bytes | Grafik 7 hari dengan batang `18 Des` dipilih dan kartu `Produk Terlaris Bulan Ini`. |
| `09_dashboard_owner_lists.png` | `314.170` bytes | Daftar `Produk Terlaris Bulan Ini` (Top 5) dan `Transaksi Terbaru` (5 terakhir). |
| `10_dashboard_to_pos_owner.png` | `151.220` bytes | Layar `/pos` setelah navigasi Owner dari Dashboard. |
| `11_logout_confirm_dialog.png` | `224.009` bytes | Dialog konfirmasi `Keluar dari Sesi?` di atas Dashboard. |
| `12_pos_cashier.png` | `140.034` bytes | Layar `/pos` untuk akun `Kasir` (`Andi Pratama`) dengan akses Dashboard disembunyikan. |
| `13_dashboard_admin.png` | `268.699` bytes | Dashboard yang diakses oleh akun `Admin` (`Rina Wijaya`, badge `Administrator`). |
| `14_logout.png` | `214.180` bytes | Layar masuk bersih setelah sesi diakhiri. |

## 5. Catatan & Observasi

- **BLOCKER / HIGH / MEDIUM**: Tidak ada pada runtime aplikasi maupun hasil uji fungsional.
- **`[INFO]` Durasi Layar Splash di Perangkat Fisik**: Karena `AppDatabase` + `DemoSeeder` selesai dalam `< 150` ms pada Snapdragon 8s Gen 3 dan tidak ada penundaan buatan (`Future.delayed`), transisi dari frame cold launch ke `/login` terjadi di sela jeda `screencap` (`01_splash.png` menampilkan frame cold-launch awal). Render `SplashScreen` terverifikasi penuh melalui widget test otomatis.
- **`[INFO]` Status Background Download SDK 35**: Saat laporan ini disusun, instalasi resmi `platforms;android-35` masih berlangsung di background melalui `sdkmanager.bat`; evaluasi pembersihan override sementara pada `android/build.gradle.kts` menunggu instalasi tersebut selesai, sesuai arahan Head Software Engineer.
