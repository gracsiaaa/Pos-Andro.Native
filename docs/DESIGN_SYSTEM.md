# Sistem Desain (`DESIGN_SYSTEM.md`)

Dokumen ini menetapkan spesifikasi visual dan komponen antarmuka untuk **POS (`pos_andro`)**.

> **Catatan Referensi Visual**: Arah visual diambil **hanya untuk tampilan** dari tangkapan layar mobile login pada halaman 1 dan 5 `KasirFLow.pdf` serta berkas PNG ekstraksi aslinya di `D:\Code\PosAndro\Referensi-Login-POS.png`. Pada Task `005.1`, `Referensi-Login-POS.png` berhasil diinspeksi secara visual langsung oleh model (sementara pembacaan langsung berkas `KasirFLow.pdf` tetap tidak didukung model). Seluruh teks, nama aplikasi/merek, fitur autentikasi, alur bisnis, dan klaim di dalam referensi gambar tersebut **diabaikan**; nama aplikasi tetap `POS` dan aturan autentikasi mengikuti `DEC-016`.

## 1. Arah Visual Umum

- **Gaya**: *Soft minimalism* yang bersih, modern, dan ringan di mata untuk penggunaan kasir harian.
- **Latar & Permukaan**: Latar belakang *light lavender* (`#FAF8FF`) dengan kartu konten utama berwarna putih bersih (`#FFFFFF`).
- **Kontrol Utama**: Warna *indigo* (`#4F46E5`) sebagai aksen primer tombol utama, teks/ikon tab aktif, highlight judul merek/aplikasi, serta checkbox/tautan aksi.
- **Geometri & Elevasi**: Berdasarkan inspeksi `Referensi-Login-POS.png`, kartu form utama menggunakan radius membulat besar (`20 dp`) dengan bayangan sangat lembut (*subtle drop shadow*), switcher tab menggunakan wadah pil (`#EAEDFF`) dengan pil aktif putih (`#FFFFFF`), serta kotak input menggunakan isian `#F2F3FF` tanpa border tebal.
- **Ikonografi**: Ikon bergaya *rounded outline* bawaan Material Icons (`Icons.*_rounded` / `Icons.*_outlined`) di dalam field, tombol, dan kontainer ikon atas (`#EAEDFF` ber-aksen titik status `#6DF5E1` di sudut kanan bawah).
- **Aksen Informasi**: Warna *turquoise* (`#6DF5E1`) pada lencana ikon membulat di atas kartu banner lembut (`#DEF7F9`), serta pil status tipis (`#EAEDFF`) di bagian bawah layar.
- **Prioritas Tata Letak**: *Smartphone-first* (orientasi portrait), hierarki visual jelas dari header terpusat -> tab/kontrol -> kartu aksi utama -> banner informasi -> status ringkas, jarak lega, dan tahan terhadap layar kecil.

## 2. Palet Warna Resmi

### 2.1 Palet Utama (Disetujui)
| Token | Kode Hex | Penggunaan Utama |
| --- | --- | --- |
| `primary` | `#4F46E5` | Tombol aksi utama, item navigasi aktif, border fokus, indikator utama |
| `primaryDark` | `#3525CD` | Status *pressed*, aksen kontras tinggi di atas latar terang |
| `background` | `#FAF8FF` | Latar belakang utama `Scaffold` |
| `surface` | `#FFFFFF` | Permukaan kartu (`Card`), dialog, bottom sheet, app bar |
| `inputBackground` | `#F2F3FF` | Latar belakang kolom input dan pencarian |
| `secondarySurface` | `#EAEDFF` | Latar chip tidak aktif, kontainer ikon lembut, highlight sekunder |
| `infoBackground` | `#DEF7F9` | Latar banner informasi dan lencana info |
| `turquoiseAccent` | `#6DF5E1` | Aksen grafis/indikator informasi berpasangan dengan `infoBackground` |

### 2.2 Warna Tambahan (Disusulkan untuk Konsistensi Semantik)
| Token | Kode Hex | Penggunaan Utama |
| --- | --- | --- |
| `textPrimary` | `#151A30` | Judul halaman, nama produk, nominal total, teks utama |
| `textSecondary` | `#6B7280` | Label, subjudul, metadata waktu, teks pendukung |
| `success` | `#059669` | Status transaksi selesai, stok aman, kas masuk |
| `warning` | `#D97706` | Peringatan stok menipis (*low stock*) |
| `error` | `#DC2626` | Validasi gagal, stok habis, transaksi void, kas keluar/hapus |
| `border` | `#E5E7F2` | Garis tepi kartu, divider, border kolom input default |

## 3. Tipografi

- **Keluarga Font Aktif**: `Plus Jakarta Sans` (`fontFamily: 'PlusJakartaSans'`) — sudah dibundel secara lokal di `assets/fonts/` (`PlusJakartaSans-Regular.ttf` `400`, `PlusJakartaSans-Medium.ttf` `500`, `PlusJakartaSans-SemiBold.ttf` `600`, `PlusJakartaSans-Bold.ttf` `700`, disertai berkas lisensi `assets/fonts/OFL.txt` dari repositori resmi `tokotype/PlusJakartaSans`) dan didaftarkan di `pubspec.yaml` untuk penggunaan 100% offline tanpa `google_fonts` maupun unduhan runtime.

### Skala Tipografi
| Role | Ukuran (`sp`) | Ketebalan (*Weight*) | Contoh Penggunaan |
| --- | --- | --- | --- |
| `Display` | `28` | `Bold` (`w700`) | Judul layar login / angka metrik besar |
| `Page title` | `24` | `Bold` (`w700`) | Judul utama tiap halaman |
| `Section title` | `18` | `SemiBold` (`w600`) | Tajuk bagian pada dashboard & laporan |
| `Card title` | `16` | `SemiBold` (`w600`) | Nama kartu metrik, judul dialog, item transaksi |
| `Body` | `14` | `Regular` (`w400`) | Paragraf, deskripsi, detail item |
| `Button` | `15` | `SemiBold` (`w600`) | Label pada tombol primer dan sekunder |
| `Caption` | `12` | `Medium` (`w500`) | Timestamp, SKU, label badge, helper text |
| `Product price` | `16` | `Bold` (`w700`) | Harga jual pada kartu katalog POS & daftar produk |
| `Payment total` | `26` | `Bold` (`w700`) | Grand total di keranjang, checkout, dan struk |

## 4. Token Desain, Skala Spasi & Dimensi Komponen

Seluruh token diimplementasikan secara terpusat dan imutabel pada `lib/core/theme/`:
- `app_colors.dart` (`AppColors`)
- `app_typography.dart` (`AppTypography`)
- `app_spacing.dart` (`AppSpacing`)
- `app_radius.dart` (`AppRadius`)
- `app_dimensions.dart` (`AppDimensions`)
- `app_shadows.dart` (`AppShadows`)
- `app_theme.dart` (`AppTheme.lightTheme` — Material 3 tema terang dengan `surfaceTintColor: Colors.transparent`)

### Skala Spasi (`AppSpacing`)
`4`, `8`, `12`, `16`, `20`, `24`, `32`, `40`, `48` (dalam `dp`).

### Dimensi & Radius (`AppRadius` / `AppDimensions`)
| Elemen | Nilai (`dp`) |
| --- | --- |
| Primary button radius | `14` |
| Secondary button radius | `12` |
| Input radius | `14` |
| Product card radius | `16` |
| Dashboard card radius | `18` |
| Bottom sheet top radius | `24` |
| Dialog radius | `20` |
| Screen horizontal padding | `16` s.d. `20` |
| Primary button minimum height | `52` |
| Input preferred height | `52` s.d. `56` |

## 5. Spesifikasi Komponen UI Reusable

Seluruh 13 komponen berikut telah diimplementasikan pada `lib/core/widgets/` (Task `006`) dalam bentuk widget generik yang terpisah dari model bisnis:

1. **`AppButton`** (`app_button.dart`): Mendukung `AppButtonVariant` (`primary`, `secondary`, `outline`, `danger`), tinggi minimal `52 dp`, radius `14 dp` (`primary`) / `12 dp` (varian lain), ikon opsional, `isFullWidth`, state `isLoading` (menjaga ukuran tombol tetap konstan dan memblokir interaksi ganda), serta state *disabled* yang jelas.
2. **`AppTextField`** (`app_text_field.dart`): Latar `#F2F3FF`, radius `14 dp`, tinggi minimal `52 dp`, border fokus `#4F46E5`, mendukung label eksternal + `trailingLabel` opsional, ikon prefix/suffix, `helperText`, validasi form yang mengembang natural, `readOnly`/`enabled`, serta `enablePasswordToggle` tunggal tanpa kontrol ganda.
3. **`AppCard`** (`app_card.dart`): Permukaan `#FFFFFF` (dapat dikonfigurasi), radius default `16 dp`, border tipis `#E5E7F2` opsional, bayangan halus opsional (`AppShadows.card`), padding default `16 dp`, serta aksi `onTap` opsional dengan ink ripple terklip rapi.
4. **`AppSearchField`** (`app_search_field.dart`): Input pencarian bergaya `#F2F3FF` dengan ikon cari, tombol *clear* cepat saat teks terisi (target sentuh >= `48 dp`), callback `onChanged`, `onSubmitted`, dan `onClear`, serta dukungan controller eksternal maupun internal.
5. **`AppBadge`** (`app_badge.dart`): Pil status membulat dengan `AppBadgeVariant` (`success`, `warning`, `error`, `information`, `neutral`) untuk status seperti `Aman`, `Menipis`, `Habis`, `Selesai`, `Dibatalkan`, `Aktif`, dan `Nonaktif`, selalu menggabungkan teks eksplisit dan ikon opsional di atas latar lembut.
6. **`AppDialog`** (`app_dialog.dart`): Dialog konfirmasi (`AppDialog.show` mengembalikan `Future<bool?>`) dengan radius `20 dp`, permukaan `#FFFFFF`, ikon opsional, dukungan varian destruktif (`isDestructive`), serta layout tombol responsif di dalam `SingleChildScrollView` untuk layar ringkas.
7. **`AppBottomSheet`** (`app_bottom_sheet.dart`): Lembar bawah (`AppBottomSheet.show<T>`) dengan `topRadius = 24 dp`, *drag handle*, judul & tombol tutup opsional, `SafeArea`, scroll konten, serta padding otomatis terhadap `MediaQuery.viewInsetsOf(context).bottom` saat keyboard muncul.
8. **`AppEmptyState`** (`app_empty_state.dart`): Ikon di dalam wadah `#EAEDFF`, judul singkat, deskripsi terpusat, dan tombol aksi sekunder opsional (`actionLabel`, `onAction`).
9. **`AppErrorState`** (`app_error_state.dart`): Tampilan kegagalan terstruktur dengan ikon error `#DC2626` di wadah `#FEF2F2`, pesan Bahasa Indonesia tanpa stack trace mentah, serta tombol coba lagi opsional (`onRetry`).
10. **`AppLoadingState`** (`app_loading_state.dart`): Indikator pemuatan terpusat berwarna indigo dengan teks deskriptif opsional dan `Semantics(liveRegion: true)`.
11. **`AppSnackbar`** (`app_snackbar.dart`): Notifikasi umpan balik singkat (`AppSnackbar.show`) dengan `AppSnackbarType` (`success`, `warning`, `error`, `information`) yang otomatis menutup snackbar aktif sebelumnya (`hideCurrentSnackBar`) agar tidak menumpuk.
12. **`AppSectionHeader`** (`app_section_header.dart`): Tajuk bagian (`18 sp SemiBold`) dengan `subtitle` opsional dan tombol aksi sekunder kanan (`actionLabel`, `onAction`) yang aman terhadap teks panjang.
13. **`AppSegmentedControl<T>`** (`app_segmented_control.dart`): Pemilih segmen berbentuk pil (`#EAEDFF` container, pil aktif `#FFFFFF` berbayang halus dan teks `#4F46E5`) yang mendukung 2 atau 3 `AppSegmentOption<T>` dengan ikon opsional, transisi halus, semantik terpilih, serta generik tanpa hardcode nama peran bisnis.

## 6. Panduan Visual per Layar

1. **Splash**: Latar `#FAF8FF`, kartu/ikon tengah `#4F46E5`, nama `POS`, indikator loading halus selama inisialisasi SQLite & cek sesi.
2. **Login**: Mengikuti gaya visual bersih `Referensi-Login-POS.png` — ikon aplikasi terpusat di dalam wadah persegi membulat `#EAEDFF` beraksen titik `#6DF5E1`, judul `Display` / `Page title` dengan aksen `#4F46E5`, kartu form putih (`#FFFFFF`, radius `20 dp`, bayangan halus) di dalam `SingleChildScrollView`, field email & kata sandi `AppTextField` (`#F2F3FF`, radius `14 dp`, label kiri + helper tag kanan, ikon *rounded outline* kiri/kanan), baris checkbox *Ingat perangkat ini*, tombol masuk penuh lebar `#4F46E5` (`52 dp`), tombol *demo quick-fill* bergaya sekunder (`#F2F3FF` / `#EAEDFF`), kartu info `#DEF7F9` opsional, dan pil status offline `#EAEDFF` di bawah. **Abaikan** seluruh fitur pada gambar referensi yang dikecualikan oleh `DEC-016` (tanpa login WhatsApp/HP, tanpa PIN outlet, tanpa tombol biometrik, tanpa tautan lupa kata sandi, dan tanpa teks merek luar).
3. **Dashboard**: Header sapaan & peran, grid kartu metrik 2 kolom responsif (Penjualan Hari Ini, Transaksi, Laba Kotor, Stok Menipis, Kas Hari Ini), grafik 7 hari dalam `AppCard`, daftar produk terlaris & transaksi terbaru.
4. **POS**: `AppSearchField` di atas (nama/SKU/barcode), deretan chip filter kategori horizontal, daftar/grid produk dengan `AppBadge` stok dan harga jual `16 sp Bold` (tanpa menampilkan `purchase_price`), serta bilah ringkasan keranjang melayang di bawah untuk akses cepat ke Cart.
5. **Cart**: Daftar item dalam `AppCard` dengan kontrol `- / qty / +` ramah sentuhan, validasi batas stok per item, tombol hapus item, ringkasan subtotal (tanpa kontrol edit diskon/pajak di UI awal per `DEC-017`), dan tombol lanjut ke Checkout.
6. **Checkout**: Ringkasan total `26 sp Bold` (`discount = 0`, `tax = 0` tanpa kontrol edit di UI awal per `DEC-017`), pilihan metode pembayaran (`Tunai`, `Debit`, `QRIS`) berbentuk kartu/segmen besar (tanpa `credit` dan tanpa payment gateway), kolom nominal bayar tunai + tombol cepat (`PAS`, `Rp 20.000`, `Rp 50.000`, `Rp 100.000`), tampilan kembalian dinamis, dan tombol proses pembayaran yang mencegah tap ganda.
7. **Receipt**: Kartu struk digital berlatar putih dengan badge sukses `#059669`, nomor invoice `INV-yyyyMMdd-0001`, waktu, kasir, rincian item, subtotal/diskon/pajak/total, metode bayar, kembalian, serta tombol kembali ke transaksi baru / riwayat.
8. **Products**: Pencarian & filter kategori/status, daftar kartu produk menampilkan nama, SKU, harga beli/jual, stok, dan status aktif; form tambah/ubah dengan validasi angka non-negatif.
9. **Inventory (Stock & History)**: Tab atau segmen antara penyesuaian stok cepat (`adjustStock`) dan riwayat mutasi stok (`in`, `out`, `adjustment`, `return`) dengan filter tipe & produk.
10. **Transactions**: Filter tanggal & status (`Semua`, `Selesai`, `Void`), daftar kartu transaksi dengan invoice & nominal kanan-rata; layar/sheet detail berisi rincian item dan tombol **Void** khusus Admin dengan dialog konfirmasi ganda.
11. **Reports**: Pemilih rentang tanggal cepat (Hari Ini, 7 Hari, 30 Hari, Kustom), ringkasan KPI Penjualan & Laba Kotor, rincian harian/per metode pembayaran, serta daftar profit per produk.
12. **Profile**: Informasi akun aktif (nama, email, peran), form ubah profil & kata sandi lokal, tombol Logout, serta akses khusus Admin untuk Manajemen User dan **Reset Data Demo** dengan dialog konfirmasi eksplisit.

## 7. Aksesibilitas & Ketahanan Responsif

- **Lebar Uji Wajib**: `320`, `360`, `390`, `412`, dan `430` dp.
- **Kontras Terbaca**: Teks utama `#151A30` di atas `#FFFFFF` / `#FAF8FF` dan teks putih di atas `#4F46E5` menjaga rasio kontras tinggi.
- **Target Sentuh**: Minimal `48x48 dp` untuk tombol ikon/stepper, dan tinggi minimal `52 dp` untuk tombol utama.
- **Skala Teks (*Text Scaling*)**: Mendukung `MediaQuery.textScalerOf(context)`; hindari `SizedBox` ber-tinggi tetap yang membungkus teks multi-baris agar teks tidak terpotong atau *overflow*.
- **Anti-Overflow Keyboard & SafeArea**: Seluruh form berada di dalam `SafeArea` dan `SingleChildScrollView` / `ListView` agar kemunculan keyboard lunak tidak memicu *RenderFlex overflow*.
- **Label & Makna Non-Warna**: Seluruh ikon aksi memiliki `tooltip`/`Semantics` yang jelas; status stok dan transaksi selalu disertai teks atau ikon selain warna.
