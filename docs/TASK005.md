# PosAndro • Pengujian Task 005

21 Desember 2026 • Aplikasi Android versi 1.0.0+1

## Perubahan pada proyek yang diterima

- Keranjang menggunakan satu area gulir dengan daftar yang dibangun sesuai kebutuhan. Pada lebar 320 dp, ringkasan tidak lagi menutup tombol kuantitas.
- Saat kembali dari QRIS atau debit ke tunai, kasir perlu mengisi nominal tunai. Saat halaman dibuka ulang, nominal dan catatan mengikuti status pembayaran yang tersimpan di keranjang.
- Checkout memeriksa ulang harga yang ditampilkan. Bila harga berbeda dari database, kasir mendapat petunjuk memperbarui item. Pembayaran ditolak sebelum penulisan transaksi.
- Nomor faktur harian diurutkan berdasarkan panjang lalu nilai sehingga urutan tetap berlanjut dari 9999 ke 10000 dan 10001.
- Reset demo memeriksa status dan peran Admin terkini di dalam transaksi SQLite. Aplikasi menghapus sesi yang diingat dan kembali ke halaman masuk agar akun lama tidak menggunakan ID yang dipakai ulang.
- Tes navigasi menunggu data SQLite pada setiap layar. Tes Kasir memeriksa alamat hasil pengalihan dan layar tujuan. Tidak ada tes lama yang dilewati.
- Wrapper memakai distribusi biner Gradle 9.3.1 dengan SHA-256 resmi. Skrip Windows mengarahkan berkas sementara build ke D. Skrip asli dev_env.ps1 dan materi referensi asli tetap utuh.

## Cakupan aturan bisnis

Pemetaan ini mengelompokkan 37 aturan di BUSINESS_RULES.md. Satu pengujian dapat memeriksa beberapa aturan. Pemetaan tidak menjamin setiap kemungkinan input, perubahan waktu, atau kondisi perangkat sudah disimulasikan.

| Kelompok | Perilaku yang diperiksa | Berkas uji utama |
| --- | --- | --- |
| AUTH 001–003 | Login, akun nonaktif, sesi tersimpan dan perlindungan akun sendiri | auth_and_dashboard_widget_test.dart, business_services_test.dart |
| POS 001–005 | Katalog, pencarian, kuantitas, stok, harga dan data historis | business_services_test.dart, pos_and_inventory_widget_test.dart |
| POS 006–012 | Perhitungan rupiah, diskon, pembayaran, kembalian dan nomor faktur | business_services_test.dart, core_utils_test.dart |
| STOCK 001–003 | Mutasi penjualan, pemulihan stok saat void dan penyesuaian manual | business_services_test.dart |
| CASH 001–004 | Penerimaan kas, transaksi nontunai dan pembalikan hanya sekali | business_services_test.dart |
| REPORT 001–003 | Pengecualian transaksi void, metrik database dan laba historis | business_services_test.dart |
| MOB 001–005 | Batas nominal, diskon, validitas keranjang, produk dan ketersediaan stok | core_utils_test.dart, business_services_test.dart |
| MOB 006–008 | Kirim ganda, void berulang, kegagalan saat menulis kas, pemulihan dan reset | pos_and_inventory_widget_test.dart, business_services_test.dart, database_and_seeder_test.dart |
| MOB 009–012 | Riwayat, referensi produk, Admin terakhir dan pembatasan akses | business_services_test.dart, task004_and_task005_widget_test.dart |

## Verifikasi lanjutan di HP

Gunakan perangkat uji yang terpisah dari data operasional. Pastikan transaksi tunai tetap tersimpan setelah aplikasi ditutup dan dibuka kembali. Coba debit dan QRIS tanpa perubahan kas fisik. Cocokkan jumlah unit serta kas sebelum dan sesudah void. Periksa keyboard, ukuran huruf besar, navigasi kembali, dan waktu pembukaan daftar pada volume data yang mewakili pemakaian sebenarnya. Reset hanya bila data uji boleh dihapus.

## Catatan build dan pengujian

Pengujian di Linux x64 memakai Flutter 3.47.1, Dart 3.13.1, OpenJDK 25.0.2, Gradle 9.3.1, AGP 9.1.0, SDK 36 dan SQLite FFI. Semua dependensi Dart menggunakan versi dan hash pada pubspec.lock bawaan. Pengujian memakai direktori sementara baru, terpisah dari database pengguna. Lingkungan build mengalokasikan heap Gradle hingga 2304 MiB dan menjalankan kompilasi Kotlin di proses Gradle. Skrip PowerShell Windows belum diuji di Windows.

| Perintah | Kode keluar | Hasil |
| --- | --- | --- |
| `flutter pub get --offline` | 0 | Dependensi dari cache terverifikasi |
| `dart format --output=none --set-exit-if-changed lib test` | 0 | 92 berkas, tidak ada perubahan |
| `flutter analyze --no-pub` | 0 | Tidak ada temuan |
| `flutter test --no-pub -j 1 -r expanded` | 0 | 50 lulus, 0 gagal |
| `flutter build apk --release --no-pub -v` | 0 | APK universal, build ulang 90,7 detik |
| `apksigner verify --verbose --print-certs` | 0 | Tanda tangan APK v2, sertifikat Android Debug |
| `zipalign -c -P 16 4` | 0 | Penjajaran ZIP lolos |
| `aapt dump badging` | 0 | API 24–target 36, arm64-v8a, armeabi-v7a, x86_64, tanpa izin INTERNET |

APK demo menggunakan kunci debug sesuai konfigurasi awal. Kunci ini berbeda dari kunci di komputer pengguna. APK ditujukan untuk demo dan pengujian lokal. SHA-256 berkas PosAndro-1.0.0-release.apk adalah `d88e5a4ccab1aa84103699ed7afe28f73d3b75cfc2218363230fd1ddfe31fdd9`.

ZIP memuat sumber, aset aplikasi, font, tes, konfigurasi dan dokumentasi. Lampiran historis berupa gambar ulasan, PDF referensi, arsip terdahulu, direktori hasil kompilasi, cache, lokasi SDK dan kunci penandatanganan tidak disertakan. Simpan arsip asli untuk referensi tersebut.

## Uji APK release tanpa jaringan

Android Emulator 10, API 29 x86_64, layar 320 × 640. ADB melaporkan `Active default network: none`. Instalasi melalui `adb install -r PosAndro-1.0.0-release.apk` berhasil. Pada peluncuran pertama, `am start -W` melewati batas waktu pada 12,9 detik. Log ActivityTaskManager kemudian mencatat MainActivity tampil pada 17,4 detik. Emulator tanpa akselerasi CPU juga sempat memberi peringatan System UI tidak merespons. Setelah memilih Wait, aplikasi tetap aktif. Angka ini tidak mewakili performa HP.

- [Layar masuk](task005/01-login.png) tampil setelah inisialisasi.
- [Katalog kasir](task005/02-katalog.png) terbuka setelah memilih Admin dan menekan Masuk. Produk RTG-005 terlihat dengan stok awal 33 dan harga Rp38.000.
- [Keranjang](task005/03-keranjang.png) berisi satu unit dengan total Rp38.000. [Halaman pembayaran](task005/04-pembayaran.png) menyediakan tunai, debit dan QRIS.
- Setelah memilih uang tunai Rp50.000, aplikasi menghitung [kembalian Rp12.000](task005/05-kembalian.png).
- [Struk digital INV-20261221-0008](task005/06-struk.png) berstatus Transaksi Selesai. [Detail struk](task005/07-detail.png) mengonfirmasi total Rp38.000, pembayaran tunai Rp50.000 dan kembalian Rp12.000.
- Setelah memilih Transaksi Baru, [stok produk RTG-005 menjadi 32](task005/08-stok.png), berkurang satu unit. Pengujian manual ini hanya mencakup alur tunai Admin pada emulator. Perangkat fisik, performa produksi, dan pemeriksaan manual seluruh peran masih tertunda.

[Log 50 pengujian otomatis](task005/hasil-tes.md)
