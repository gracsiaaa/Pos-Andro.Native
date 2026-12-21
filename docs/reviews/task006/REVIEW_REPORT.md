# Laporan Validasi Perangkat Fisik & Tinjauan Visual — Task 006.1

- **Proyek**: `POS` (`pos_andro`, `com.posandro.pos_andro`)
- **Tugas**: `TASK 006.1 — Physical Device Validation & Visual Review Evidence`
- **Status**: `TASK 006 — AWAITING ARCHITECT VISUAL REVIEW`

## 1. Informasi Perangkat & Lingkungan

### 1.1 Perangkat Android Fisik
| Atribut | Nilai Aktual |
| --- | --- |
| Pabrikan / Nama Pemasaran | Xiaomi / POCO F6 |
| Model (`ro.product.model`) | `24069PC21G` (`peridot_global`) |
| Device ID (ADB) | `[REDACTED]` (1 perangkat fisik terotorisasi) |
| Versi Android | Android `16` (API `36`) |
| Resolusi Fisik | `1220 x 2712` px |
| Densitas Layar | `480` dpi (~`406.7 x 904` logical dp pada konfigurasi layar perangkat) |
| Backend Rendering | Impeller (Vulkan) |

### 1.2 Lingkungan Pengembangan
- **Cache Isolasi**: `. .\scripts\dev_env.ps1` (`GRADLE_USER_HOME=D:\DevCache\Gradle`, `PUB_CACHE=D:\DevCache\Pub`)
- **Flutter SDK**: `3.47.1` (channel `stable`)
- **Dart SDK**: `3.13.1`
- **Perintah Peluncuran Pratinjau**: `flutter run -d <DEVICE_ID> --dart-define=DESIGN_PREVIEW=true`

## 2. Hasil Automated Validation

| Pemeriksaan | Perintah | Exit Code | Hasil | Keterangan |
| --- | --- | --- | --- | --- |
| Format Check | `dart format --output=none --set-exit-if-changed lib test` | `0` | `PASS` | `26` file diperiksa, `0` perubahan |
| Static Analysis | `flutter analyze` | `0` | `PASS` | `No issues found!` |
| Widget & Responsive Tests | `flutter test` | `0` | `PASS` | `26/26` test lulus (`0` gagal), mencakup viewport `320`–`430` dp dan `textScale` `1.0`, `1.3`, `1.5` |

## 3. Checklist Validasi Visual & Interaksi

| No. | Item Validasi | Status | Bukti / Catatan |
| --- | --- | --- | --- |
| 1 | Konsistensi warna & tipografi `Plus Jakarta Sans` | `PASS` | Terverifikasi pada `01_tampilan.png`, `01b_tampilan_tokens.png`, `01c_tampilan_typo_badges.png` (bobot `400`, `500`, `600`, `700` dan 14 token palet tampil akurat) |
| 2 | Spacing, padding, radius, shadow, & alignment | `PASS` | Kartu form radius `20`, input `#F2F3FF` radius `14`, bayangan lembut tanpa surface tint berlebih |
| 3 | Keterbacaan teks & kontras warna | `PASS` | Teks `#151A30` / `#6B7280` di atas `#FFFFFF` / `#FAF8FF`, kontras banner `#DEF7F9` + `#0F766E` terbaca jelas |
| 4 | `AppButton` normal, disabled, & loading | `PASS` | Terlihat pada `02_komponen.png` (primer, sekunder, outline, bahaya, nonaktif, dan loading spinner dengan tinggi konstan) |
| 5 | `AppTextField` & toggle visibilitas kata sandi | `PASS` | Input & fokus terlihat pada `01_tampilan.png`, `02b_komponen_inputs.png`, `06_keyboard.png`; toggle visibilitas terverifikasi pada widget test |
| 6 | `AppSearchField` & clear action | `PASS` | Terlihat pada `02b_komponen_inputs.png`; input teks `"Indomie"` via ADB tidak memunculkan error; aksi tombol clear (`X`) terverifikasi pada widget test |
| 7 | Form validation | `PASS` | Terverifikasi pada `07_validation_error.png` (pesan `"Kolom ini wajib diisi untuk contoh validasi."` tampil utuh di bawah border merah `#DC2626`) |
| 8 | `AppCard` & `AppBadge` | `PASS` | Terverifikasi pada `01c_tampilan_typo_badges.png` dan `02c_komponen_cards.png` (7 lencana status + kartu standar, interaktif, dan contoh `Indomie Goreng` `Rp3.500`) |
| 9 | `AppSegmentedControl` | `PASS` | Terverifikasi pada `01_tampilan.png`, `02_komponen.png`, `02c_komponen_cards.png`, `03_interaksi.png` (3 opsi & 2 opsi, pil putih aktif, transisi mulus) |
| 10 | `AppDialog` | `PASS` | Terverifikasi pada `04_dialog.png` dan pembaruan teks hasil `"Dialog konfirmasi dibatalkan."` pada `05_bottom_sheet.png` |
| 11 | `AppBottomSheet` | `PASS` | Terverifikasi pada `05_bottom_sheet.png` (drag handle, radius atas `24`, tombol tutup, input `Catatan Tambahan`, tombol `Simpan Catatan` aman dari gesture bar) |
| 12 | `AppSnackbar` | `PASS` | Terverifikasi pada `08_snackbar.png` (snackbar sukses hijau melayang bersih di atas navigation bar) |
| 13 | Empty, loading, & error states | `PASS` | Terverifikasi pada `09_loading_state.png` dan `10_empty_error_state.png` |
| 14 | Scroll behavior | `PASS` | Scroll vertikal pada ketiga tab berjalan mulus hingga akhir konten (`01b`, `01c`, `02b`, `02c`, `09`, `10`) |
| 15 | Keyboard interaction & keyboard overlap | `PASS` | Terverifikasi pada `06_keyboard.png` (input `Email Contoh` terfokus dengan teks `"hb"` di atas keyboard lunak tanpa overflow atau tertutup) |
| 16 | SafeArea & system navigation bar | `PASS` | Header bebas dari status bar/poni atas; snackbar, bottom sheet, dan konten bawah aman dari gesture navigation bar bawah |
| 17 | `RenderFlex` overflow, clipping, & layout exception | `PASS` | Tidak ada overflow visual pada seluruh 14 screenshot dan `0` exception/overflow pada `adb logcat -s flutter` |

## 4. Daftar Screenshot Evidence (`docs/reviews/task006/`)

Seluruh screenshot diambil langsung dari perangkat fisik POCO F6 menggunakan `adb exec-out / screencap -p` pada resolusi asli `1220 x 2712` px tanpa manipulasi:

| File | Ukuran | Deskripsi |
| --- | --- | --- |
| `01_tampilan.png` | `227.643` bytes | Header pratinjau, segmented control `Tampilan`, branding POS, dan kartu form login visual |
| `01b_tampilan_tokens.png` | `311.589` bytes | Scroll Tab `Tampilan`: banner informasi `#DEF7F9` dan 14 swatch palet warna resmi |
| `01c_tampilan_typo_badges.png` | `310.523` bytes | Scroll Tab `Tampilan`: 9 skala tipografi `Plus Jakarta Sans` dan 7 lencana status |
| `02_komponen.png` | `187.242` bytes | Tab `Komponen`: 6 varian/state `AppButton` (termasuk disabled & loading) |
| `02b_komponen_inputs.png` | `250.747` bytes | Scroll Tab `Komponen`: `AppTextField`, `AppSearchField`, error statis, dan tombol cek validasi |
| `02c_komponen_cards.png` | `289.826` bytes | Scroll Tab `Komponen`: `AppSegmentedControl` 2 opsi, `AppBadge`, `AppSectionHeader`, `AppCard`, dan kartu `Indomie Goreng` |
| `03_interaksi.png` | `218.384` bytes | Tab `Interaksi`: tombol trigger `AppDialog`, `AppBottomSheet`, dan `AppSnackbar` |
| `04_dialog.png` | `196.270` bytes | Modal `AppDialog` (`Konfirmasi Aksi`) terbuka di atas Tab `Interaksi` |
| `05_bottom_sheet.png` | `186.246` bytes | Modal `AppBottomSheet` (`Catatan Contoh`) dengan drag handle dan input |
| `06_keyboard.png` | `224.514` bytes | Keyboard lunak aktif saat mengetik `"hb"` pada `Email Contoh` di Tab `Komponen` |
| `07_validation_error.png` | `254.793` bytes | Hasil validasi form pada `Validasi Wajib Isi` setelah menekan `Periksa Validasi Form` |
| `08_snackbar.png` | `228.194` bytes | `AppSnackbar` sukses (`"Contoh perubahan berhasil disimpan."`) tampil di Tab `Interaksi` |
| `09_loading_state.png` | `168.092` bytes | Scroll Tab `Interaksi`: `AppLoadingState` (`Memuat data contoh...`) |
| `10_empty_error_state.png` | `182.098` bytes | Scroll Tab `Interaksi`: `AppEmptyState` (`Belum Ada Data`) dan `AppErrorState` (`Terjadi Kesalahan`) |

## 5. Temuan Bug & Observasi Berdasarkan Severity

- **BLOCKER**: Tidak ada.
- **HIGH / MEDIUM**: Tidak ada.
- **LOW / INFO**:
  1. `[INFO]` **Proses ADB / Otorisasi MIUI Pertama**: Pada percobaan pertama instalasi APK, perangkat sempat dalam kondisi terkunci dan `Install via USB` menolak pemasangan (`INSTALL_FAILED_USER_RESTRICTED`). Setelah layar dibuka dan izin `Install via USB` diaktifkan pengguna, `adb install` dan `flutter run` berhasil normal.
  2. `[INFO]` **Pemutusan USB Sementara**: Koneksi USB sempat terputus sesaat setelah pengambilan `06_keyboard.png` dan kembali tersambung stabil setelah kabel/port dipastikan ulang oleh pengguna; seluruh 14 screenshot valid berhasil dikumpulkan.
  3. `[INFO]` **Cakupan Interaksi Lanjutan**: Beberapa state sekunder (`Dialog Destruktif`, `Snackbar Peringatan/Error`, klik tombol `X` pada `AppSearchField`, dan pembukaan keyboard di dalam `AppBottomSheet`) belum diambil screenshot terpisahnya, namun perilaku fungsionalnya terverifikasi pada widget test otomatis (`26/26 PASS`).

## 6. Rekomendasi Perbaikan

- Tidak ada perubahan kode yang diperlukan untuk Task `006`; sistem desain dan pratinjau siap ditinjau secara visual oleh Software Architect sebelum membuka Task `007`.

## 7. Pemeriksaan yang Belum Dapat Dilakukan / Dilewati

- Tidak ada pemeriksaan wajib Task `006.1` yang dilewati. Seluruh validasi otomatis, peluncuran perangkat fisik dengan `--dart-define=DESIGN_PREVIEW=true`, inspeksi visual, pengecekan `logcat`, dan pengambilan 14 screenshot PNG asli telah dijalankan.
