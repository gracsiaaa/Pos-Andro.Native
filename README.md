# PosAndro

PosAndro adalah aplikasi demo kasir **Android** berbasis Flutter. Produk, stok, transaksi, dan sesi tersimpan secara lokal di perangkat menggunakan SQLite dan preferensi lokal. Aplikasi dapat digunakan secara offline setelah terpasang. Memindahkan kode melalui GitHub tidak ikut memindahkan database perangkat.

Aplikasi mencakup katalog kasir, keranjang, pembayaran, struk, kategori, pemasok, mutasi stok, riwayat penjualan, pembatalan transaksi, kas, laporan, dan pengelolaan pengguna. Akses bergantung pada peran Owner, Admin, atau Kasir. Debit dan QRIS hanya dicatat. Aplikasi tidak menghubungi bank atau memindahkan uang.

> Gunakan data uji. Akun demo tersedia di aplikasi. Menghapus aplikasi atau mereset data demo dapat menghilangkan transaksi lokal.

## Melihat isi kategori

1. Masuk dengan akun demo **Owner** atau **Admin**.
2. Buka menu **Kategori** untuk masuk ke halaman **Kategori Produk** dan ketuk kartu kategori atau tulisan **Lihat produk**. Ikon pensil dan tempat sampah tetap digunakan untuk mengubah dan menghapus kategori.
3. Cari berdasarkan nama, SKU, atau barcode. Daftar menampilkan harga jual, stok, dan status. Produk nonaktif dan stok habis ikut dihitung.
4. Tekan tombol kembali untuk memilih kategori lain. Pencarian ini terpisah dari filter halaman Produk dan katalog kasir.

## Menyiapkan laptop Windows baru

Gunakan PowerShell dari folder proyek yang berisi `pubspec.yaml`. Sediakan internet untuk mengunduh SDK dan dependensi pertama kali. Versi acuan berasal dari [catatan build proyek](docs/TASK005.md).

1. Pasang Git, Flutter SDK **3.47.1** (termasuk Dart **3.13.1**) dan JDK **25**. Tambahkan folder `bin` Flutter dan Java ke PATH. Atur `JAVA_HOME` ke folder JDK. Buka ulang PowerShell.
2. Pasang Android Studio. Di **SDK Manager**, instal Android SDK Platform 36, Build Tools 36.0.0, Platform Tools, Command-line Tools, NDK 28.2.13676358 dan CMake 4.1.2. Gunakan **Show Package Details** untuk memilih versi. Gradle 9.3.1 diunduh oleh wrapper proyek.
3. Klon repositori yang sudah berisi seluruh kode. Ganti URL contoh di bawah dengan URL GitHub sendiri. Jika sudah menyalin proyek lengkap, langsung masuk ke foldernya.

```powershell
git clone https://github.com/USERNAME/PosAndro.git PosAndro
cd PosAndro
```

4. Jika ada drive D yang dapat ditulis, jalankan perintah berikut di setiap sesi PowerShell baru. Skrip mengarahkan cache ke `D:\DevCache`.

```powershell
. .\scripts\dev_env.ps1
```

Jika laptop tidak punya drive D, gunakan dua pengaturan berikut sebagai pengganti skrip pada sesi tersebut. Jalankan perintah build manual di bawah karena skrip verifikasi memanggil ulang skrip drive D.

```powershell
$env:GRADLE_USER_HOME = Join-Path $env:LOCALAPPDATA 'PosAndro\Gradle'
$env:PUB_CACHE = Join-Path $env:LOCALAPPDATA 'PosAndro\Pub'
```

5. Periksa SDK, tinjau lisensi Android, lalu unduh dependensi.

```powershell
flutter --version
java -version
flutter config --jdk-dir "$env:JAVA_HOME"
flutter doctor --android-licenses
flutter doctor -v
flutter pub get
```

Jika Flutter tidak menemukan SDK Android, salin **Android SDK Location** dari SDK Manager lalu jalankan `flutter config --android-sdk "C:\lokasi\Android\Sdk"` dengan lokasi tersebut. Periksa kembali bagian Android toolchain dengan `flutter doctor -v`.

6. Nyalakan emulator Android melalui Device Manager atau hubungkan ponsel Android 7.0 ke atas dengan USB debugging aktif. Izinkan koneksi pada ponsel.

```powershell
flutter devices
flutter run
```

Jika ada beberapa perangkat, gunakan `flutter run -d ID_PERANGKAT` sesuai hasil `flutter devices`. Pilih akun demo dan tekan **Masuk**.

## Pengujian dan APK

```powershell
dart format lib test
flutter analyze
flutter test -j 1
flutter build apk --release
```

Pada laptop dengan drive D, `.\scripts\verify_release.ps1` menjalankan pemeriksaan format, analisis, tes dan build sekaligus. Hasil APK berada di `build/app/outputs/flutter-apk/app-release.apk`. Konfigurasi demo memakai kunci debug lokal. Siapkan kunci rilis sendiri sebelum distribusi publik. Jika tanda tangan berbeda di laptop baru, gunakan emulator atau perangkat uji terpisah agar data instalasi lama tetap utuh.

## Push pertama ke GitHub

Buat repositori GitHub kosong. Dari folder proyek lengkap, ganti URL contoh, lalu periksa berkas yang masuk ke staging sebelum commit.

```powershell
git init
git add .
git status --short
git diff --cached --stat
```

Pastikan `pubspec.lock`, aset font, kode, dan Gradle wrapper ikut tercatat. Periksa agar kunci, data pribadi, dump Java, dan konfigurasi lokal tidak ikut masuk. Aturan ignore hanya berlaku untuk file yang belum dilacak. Jika file lokal sudah dilacak, gunakan `git rm --cached -- "lokasi/file"` untuk mengeluarkannya dari indeks tanpa menghapus salinan di laptop.

```powershell
git commit -m "Tambahkan PosAndro dan daftar produk per kategori"
git branch -M main
git remote add origin https://github.com/USERNAME/PosAndro.git
git push -u origin main
```

Jika proyek sudah memiliki remote, periksa `git remote -v` dan lewati penambahan origin jika alamatnya sudah benar.
