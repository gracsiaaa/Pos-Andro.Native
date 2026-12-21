# Log Keputusan Teknis (`DECISIONS.md`)

Dokumen ini mencatat keputusan arsitektur, teknologi, dan adaptasi bisnis pada proyek **POS (`pos_andro`)**.

Status keputusan dibagi menjadi:
- **Approved**: Telah disetujui dan menjadi acuan tetap.
- **Proposed**: Diusulkan oleh tim rekayasa berdasarkan analisis teknis; dapat dipakai sebagai rancangan sambil menunggu konfirmasi final.
- **Pending**: Membutuhkan konfirmasi eksplisit dari Head Software Engineer / Product Owner sebelum diimplementasikan.

---

### DEC-001 — Aplikasi Flutter Khusus Android (*Android-Only*)
- **Konteks**: Proyek ditujukan untuk demonstrasi akademik pada perangkat smartphone Android fisik dengan ruang disk dan waktu pengembangan yang terfokus.
- **Pendekatan Terpilih**: Menginisialisasi dan memelihara target platform `android` saja tanpa folder `ios`, `windows`, `linux`, `macos`, atau `web`.
- **Justifikasi**: Memangkas kompleksitas build, pengujian platform, dan ukuran proyek.
- **Konsekuensi**: Pengujian berjalan melalui `flutter test` (VM) serta build/run pada Android.
- **Status**: `Approved`
- **Task Terkait**: `001`, `004`

### DEC-002 — Database SQLite Lokal Independen (`sqflite`)
- **Konteks**: Aplikasi harus beroperasi penuh secara offline tanpa ketergantungan pada MySQL, Laravel, atau internet.
- **Pendekatan Terpilih**: Menggunakan database relasional lokal SQLite melalui paket `sqflite`.
- **Justifikasi**: SQLite mendukung transaksi atomik ACID, foreign keys, agregasi laporan SQL, dan penyimpanan persisten langsung di perangkat Android.
- **Konsekuensi**: Tipe `DECIMAL` MySQL dikonversi ke `INTEGER` rupiah dan `lockForUpdate()` diganti dengan koordinasi transaksi tunggal SQLite.
- **Status**: `Approved`
- **Task Terkait**: `001`, `007`

### DEC-003 — Laravel (`D:\Code\pos`) sebagai Referensi Fungsional Read-Only
- **Konteks**: Sudah tersedia aplikasi POS berbasis Laravel + MySQL di `D:\Code\pos`.
- **Pendekatan Terpilih**: Menjadikan `D:\Code\pos` sebagai sumber bukti aturan bisnis secara read-only tanpa integrasi runtime atau perubahan file apa pun.
- **Justifikasi**: Menjaga konsistensi perilaku bisnis sekaligus memastikan aplikasi Android benar-benar mandiri.
- **Konsekuensi**: Seluruh aturan bisnis dan skema diimplementasikan ulang secara native di Dart/SQLite.
- **Status**: `Approved`
- **Task Terkait**: `000`, `005`

### DEC-004 — `KasirFLow.pdf` sebagai Referensi Visual Saja
- **Konteks**: Dokumen `KasirFLow.pdf` berisi tampilan desain sekaligus teks/alur produk lain.
- **Pendekatan Terpilih**: Mengambil gaya visual (soft minimalism, palet lavender-indigo, kartu putih membulat) dari halaman 1 dan 5 saja; mengabaikan seluruh nama produk, teks fitur, dan alur bisnis di dalam PDF.
- **Justifikasi**: Mencegah konflik persyaratan bisnis dengan sumber kebenaran Laravel dan spesifikasi tugas.
- **Konsekuensi**: Nama aplikasi tetap `POS` dan alur bisnis mengikuti [BUSINESS_RULES.md](BUSINESS_RULES.md).
- **Status**: `Approved`
- **Task Terkait**: `002`, `005`

### DEC-005 — Arsitektur Feature-First Pragmatis
- **Konteks**: Aplikasi memiliki 12+ area fungsional dengan kompleksitas bervariasi (dari halaman profil sederhana hingga modul transaksi POS atomik).
- **Pendekatan Terpilih**: Mengadopsi struktur `lib/core/` + `lib/features/<feature>/` dengan sublapisan `data/`, `domain/`, `presentation/` hanya bila kompleksitas membenarkan.
- **Justifikasi**: Memudahkan navigasi kode dan pemeliharaan tiap modul tanpa menghasilkan boilerplate lapisan kosong.
- **Konsekuensi**: Batas modul tetap terjaga tanpa ketergantungan sirkular.
- **Status**: `Approved`
- **Task Terkait**: `001`, `005`, `006`–`022`

### DEC-006 — Manajemen State Menggunakan Riverpod
- **Konteks**: Aplikasi membutuhkan manajemen state reaktif untuk keranjang POS, sesi user, filter laporan, dan injeksi service/repository.
- **Pendekatan Terpilih**: Menggunakan `flutter_riverpod` sebagai solusi state management standar.
- **Justifikasi**: Aman secara kompilasi, mudah diuji pada unit/widget test melalui provider overrides, dan memisahkan state dari widget.
- **Konsekuensi**: Ketergantungan pada `flutter_riverpod` akan ditambahkan pada task implementasi sesuai jadwal.
- **Status**: `Approved`
- **Task Terkait**: `001`, `008`–`022`

### DEC-007 — Navigasi Menggunakan GoRouter
- **Konteks**: Aplikasi memerlukan routing berbasis peran (*role-based redirect*), proteksi rute aktif, serta navigasi terstruktur antar modul.
- **Pendekatan Terpilih**: Menggunakan `go_router`.
- **Justifikasi**: Mendukung deklarasi rute terpusat, redirect berbasis auth/role, dan navigasi parameter (seperti detail produk/transaksi).
- **Konsekuensi**: Guard rute tetap harus dilengkapi dengan validasi otorisasi di level service.
- **Status**: `Approved`
- **Task Terkait**: `001`, `010`

### DEC-008 — Representasi Uang Bilangan Bulat Rupiah (`INTEGER`)
- **Konteks**: Laravel menggunakan `decimal(15, 2)` di MySQL, sedangkan mata uang operasional adalah Rupiah Indonesia (`IDR`) tanpa pecahan sen di kasir.
- **Pendekatan Terpilih**: Menyimpan dan menghitung seluruh nilai uang (`purchase_price`, `selling_price`, `subtotal`, `discount`, `tax`, `total`, `paid_amount`, `change_amount`, `amount`) sebagai `int` / SQLite `INTEGER`.
- **Justifikasi**: Menghilangkan risiko galat pembulatan floating-point (`double`) pada perhitungan uang dan laporan laba.
- **Konsekuensi**: Pembagian (seperti rata-rata pendapatan harian atau persentase margin) hanya menghasilkan `double` pada lapisan presentasi/metrik turunan, bukan pada penyimpanan transaksi.
- **Status**: `Approved`
- **Task Terkait**: `005`, `007`, `008`

### DEC-009 — Data Demo Lokal & Fitur Reset Data Demo
- **Konteks**: Aplikasi digunakan untuk demonstrasi akademik offline sehingga harus langsung memiliki data realistis saat pertama kali dibuka.
- **Pendekatan Terpilih**: Menyediakan seeder otomatis pada startup awal (3 role, 3 akun demo, 8 kategori, 5 supplier, 50 produk, 100 transaksi historis selama 30 hari terakhir beserta detail, mutasi stok, dan kas yang konsisten) serta tombol reset data demo bagi Admin.
- **Justifikasi**: Memastikan dashboard, laporan penjualan/laba, dan skenario stok habis/menipis langsung dapat didemonstrasikan dan diulang secara bersih.
- **Konsekuensi**: Proses reset wajib meminta konfirmasi eksplisit dan berjalan atomik dalam satu transaksi database.
- **Status**: `Approved`
- **Task Terkait**: `007`, `022`

### DEC-010 — Struk Digital di Layar sebagai Pengganti Print Browser
- **Konteks**: Laravel menyediakan fungsi `window.print()` untuk mencetak struk dari browser desktop, sementara printer Bluetooth thermal berada di luar cakupan proyek mobile ini.
- **Pendekatan Terpilih**: Menampilkan struk transaksi digital interaktif setelah checkout berhasil dan dari detail riwayat transaksi.
- **Justifikasi**: Memenuhi kebutuhan verifikasi struk saat demo smartphone tanpa perangkat keras printer eksternal.
- **Konsekuensi**: Tidak ada integrasi Bluetooth/ESC-POS dalam cakupan saat ini.
- **Status**: `Approved`
- **Task Terkait**: `005`, `014`

### DEC-011 — Operasi Offline Penuh Tanpa Layanan Eksternal
- **Konteks**: Aplikasi ditargetkan untuk demonstrasi lokal tanpa ketergantungan server, hosting, atau koneksi internet.
- **Pendekatan Terpilih**: Mengecualikan REST API, MySQL, Firebase, sinkronisasi cloud, payment gateway, printer Bluetooth, kamera scanner, biometrik, email, dan SMS dari cakupan implementasi.
- **Justifikasi**: Menjamin aplikasi berjalan andal di mana saja pada smartphone fisik.
- **Konsekuensi**: Pencarian barcode dan SKU tetap berfungsi melalui input teks; fitur email Laravel tidak diaktifkan.
- **Status**: `Approved`
- **Task Terkait**: `000`, `005`

### DEC-012 — Isolasi Cache Pengembangan di Drive `D:`
- **Konteks**: Ruang kosong drive sistem (`C:`) terbatas (~`6.2 GiB` awal, ~`5.62 GiB` pasca-build debug pertama), sementara drive `D:` memiliki kapasitas lebih lega.
- **Pendekatan Terpilih**: Mengarahkan `GRADLE_USER_HOME` ke `D:\DevCache\Gradle` dan `PUB_CACHE` ke `D:\DevCache\Pub` melalui skrip dot-sourcing per-sesi `scripts\dev_env.ps1` tanpa mengubah variabel sistem permanen (`setx` dilarang).
- **Justifikasi**: Mencegah kegagalan build akibat kehabisan ruang disk pada drive `C:` dan menjaga kebersihan konfigurasi global Windows.
- **Konsekuensi**: Setiap sesi terminal baru harus menjalankan `. .\scripts\dev_env.ps1` sebelum perintah Flutter/Dart/Gradle.
- **Status**: `Approved`
- **Task Terkait**: `003`, `004`

### DEC-013 — Mempertahankan Konfigurasi Java 25 (`D:\Android\jbr`) & Gradle `9.3.1`
- **Konteks**: Template Flutter `3.47.1` menghasilkan Gradle `9.3.1` dan AGP `9.1.0`; daemon Gradle yang dipicu Flutter berjalan dengan Java `25` (`D:\Android\jbr`).
- **Pendekatan Terpilih**: Mempertahankan konfigurasi Java dan Gradle bawaan Flutter karena Gradle `9.3.1` mendukung Java 25 (`>= 9.1.0`) dan build APK debug berhasil tanpa error.
- **Justifikasi**: Menghindari perubahan versi toolchain atau override lokal yang tidak diperlukan.
- **Konsekuensi**: Peringatan runtime Java 25 `native-access` di log Gradle bersifat informasional dan non-fatal.
- **Status**: `Approved`
- **Task Terkait**: `004`

### DEC-014 — Dukungan Metode Pembayaran UI Mobile (`cash`, `debit`, `qris`)
- **Konteks**: `TransactionController::store` di Laravel menerima `cash,debit,credit,qris`, namun tampilan POS Laravel (`cashier/pos/index.blade.php`) hanya menampilkan tombol `Tunai`, `Debit`, dan `QRIS`.
- **Pendekatan Terpilih**: UI mobile mengekspos `cash`, `debit`, dan `qris` secara default; `credit` berada di luar cakupan UI mobile awal. `qris` dan `debit` dicatat sebagai metode pembayaran saja tanpa payment gateway eksternal (selaras dengan `DEC-017`).
- **Justifikasi**: Menjaga antarmuka smartphone tetap ringkas, offline, dan selaras dengan UI POS referensi.
- **Konsekuensi**: Nilai enum/konstanta di lapisan model/service dan constraint SQLite tetap mengenali `credit` untuk kompatibilitas skema, sementara UI Checkout hanya menyediakan `cash`, `debit`, dan `qris`.
- **Status**: `Approved`
- **Task Terkait**: `005`, `005.1`, `014`

### DEC-015 — Matriks Otorisasi Mobile Final (*Approved Mobile Adaptation*)
- **Konteks**: Ditemukan inkonsistensi di kode Laravel antara `routes/web.php`, `TransactionPolicy.php`, `ProductPolicy.php`, dan `sidebar.blade.php` (didokumentasikan sebagai referensi historis di [FEATURE_MATRIX.md](FEATURE_MATRIX.md)).
- **Pendekatan Terpilih**: Menetapkan matriks otorisasi mobile final yang telah disetujui (*approved mobile adaptation*):
  - **`Owner`**: Login, Dashboard, POS, Cart, Checkout, Digital Receipt, Product Management, Category Management, Supplier Management, Stock Management, Stock Movement History, All Transaction History, Personal Transaction History, Cash Management, Sales Reports, Profit Reports, dan Personal Profile. **Tidak diizinkan**: Void transaksi, Manage users, Reset demonstration data. Destinasi default pasca-login: `/dashboard`.
  - **`Admin`**: Seluruh kapabilitas operasional `Owner` ditambah Void transaksi, Manage users, dan Reset demonstration data. Destinasi default pasca-login: `/pos`.
  - **`Cashier`**: Login, POS product catalog, Product search, Cart, Checkout, Digital Receipt, Personal transaction history saja, dan Personal Profile. **Tidak diizinkan**: fitur administratif, riwayat transaksi pengguna lain, melihat harga beli (`purchase_price`), Profit Reports, Sales Reports, maupun Cash Management. Destinasi default pasca-login: `/pos`.
  - **Penegakan Berlapis**: Otorisasi wajib ditegakkan baik pada navigasi/UI (`GoRouter` & presentation) maupun operasi service bisnis yang relevan (`MOB-BR-012`).
- **Justifikasi**: Menutup celah kontradiksi Laravel (mis. sidebar kasir yang mengarah ke rute admin 403, serta akses kas Owner yang hilang di sidebar padahal diizinkan di rute) dengan pemisahan peran yang jelas untuk operasional mobile.
- **Konsekuensi**: Menjadi acuan wajib implementasi Task `008`–`022`; inkonsistensi Laravel tetap disimpan di [FEATURE_MATRIX.md](FEATURE_MATRIX.md) sebagai referensi historis.
- **Status**: `Approved`
- **Task Terkait**: `005`, `005.1`, `008`, `010`–`022`

### DEC-016 — Autentikasi Offline Independen, Akun Demo, & Integritas Admin Terakhir
- **Konteks**: Laravel Breeze memiliki rute `register` publik, `forgot-password` / `reset-password` via email, `verify-email`, dan hapus akun sendiri (`profile.destroy`). Fitur berbasis email tersebut tidak dapat berjalan secara offline.
- **Pendekatan Terpilih**:
  1. **Kapabilitas Autentikasi Offline yang Didukung**:
     - Login berbasis email dan kata sandi lokal (`users.password_hash`, tanpa plaintext).
     - Logout.
     - *Remember device* (ingat sesi perangkat).
     - *Demo account quick-fill* pada layar login.
     - Edit profil dan ubah kata sandi pengguna aktif.
     - Aktivasi dan penonaktifan user serta pembuatan akun user baru oleh `Admin`.
  2. **Kapabilitas yang Dikecualikan (*Excluded*)**:
     - Registrasi publik mandiri, verifikasi email, lupa kata sandi berbasis email, reset kata sandi berbasis email, hapus akun sendiri (*self-service account deletion*), login biometrik, dan layanan autentikasi eksternal.
  3. **Identitas Akun Demo Terencana (Hanya untuk Demonstrasi)**:
     - `Owner`: `owner@pos.test`
     - `Admin`: `admin@pos.test`
     - `Cashier`: `cashier@pos.test`
     - *(Kata sandi tidak pernah disimpan dalam plaintext dan kredensial aktual tidak dibuat pada tahap dokumentasi ini).*
  4. **Aturan Keamanan & Integritas Data Mobile**:
     - Pemilihan akun *quick-fill* demo tidak boleh mem-bypass pemeriksaan status aktif (`is_active`) maupun otorisasi peran (`AUTH-BR-003`).
     - Sesi *remember device* yang tersimpan wajib divalidasi ulang terhadap status akun terkini di database (`AUTH-BR-003`).
     - Menjaga jalur pemulihan administrator aktif (*active administrator recovery path*): **Admin aktif terakhir tidak boleh dihapus atau dinonaktifkan tanpa keberadaan minimal satu akun Admin aktif lainnya** (*keputusan integritas data mobile tambahan*, `MOB-BR-011`).
- **Justifikasi**: Jujur terhadap arsitektur offline, menjaga integritas referensial `transactions.user_id`, dan mencegah kondisi terkunci permanen tanpa Admin aktif.
- **Konsekuensi**: Menjadi spesifikasi final implementasi Task `007`, `009`, dan `021`.
- **Status**: `Approved`
- **Task Terkait**: `005`, `005.1`, `007`, `009`, `021`

### DEC-017 — Kontrol Diskon, Pajak, & Metode Pembayaran pada UI POS Mobile Awal
- **Konteks**: `TransactionService.php` mendukung `discount` per item, `discount` transaksi, dan `tax` transaksi, sedangkan UI POS Laravel (`cashier/pos/index.blade.php`) membiarkan nilai tersebut `0` dan hanya menampilkan pembayaran `Tunai`, `Debit`, dan `QRIS`.
- **Pendekatan Terpilih**:
  1. Mempertahankan dukungan data finansial Laravel (`item discount`, `transaction discount`, dan `tax`) di perhitungan service (`transaction_service.dart`) dan kolom tabel SQLite (`transactions`, `transaction_details`), dengan ketiga nilai tersebut **default `0`**.
  2. **Tidak mengekspos kontrol input diskon dan pajak yang dapat diedit pada antarmuka POS mobile awal**.
  3. Metode pembayaran yang ditampilkan di UI POS mobile awal hanya `cash`, `debit`, dan `qris`. Metode `credit` berada di luar cakupan UI mobile awal.
  4. `qris` dan `debit` berfungsi sebagai metode pembayaran tercatat (*recorded payment methods only*) tanpa integrasi payment gateway eksternal.
- **Justifikasi**: Menjaga kompatibilitas penuh dengan formula bisnis dan skema Laravel (`subtotal - discount + tax`) sekaligus menjaga kesederhanaan antarmuka kasir smartphone.
- **Konsekuensi**: Layar Cart/Checkout mobile awal tidak menampilkan input diskon/pajak; seluruh transaksi UI awal tercatat dengan `discount = 0` dan `tax = 0`.
- **Status**: `Approved`
- **Task Terkait**: `005`, `005.1`, `007`, `008`, `013`, `014`

### DEC-018 — Restrukturisasi Roadmap Lima Task Resmi & Pemetaan Legacy Task
- **Konteks**: Daftar tugas granular `000`–`024` memerlukan konsolidasi pelacakan eksekusi agar setiap fase arsitektural (fondasi, database/auth/dashboard, POS/inventori, laporan/keuangan/user, rilis akhir) terkelola dan direview secara utuh.
- **Pendekatan Terpilih**: Menetapkan **5 Task Utama Resmi** tanpa menambah task utama tambahan, sekaligus mempertahankan seluruh nomor tugas lama (`000`–`024`), 37 aturan bisnis, Feature ID, Decision ID, dan riwayat persetujuan sebelumnya:
  - `TASK 001` — Foundation, Architecture & Design System (Legacy `000–006`): `APPROVED`
  - `TASK 002` — Database, Business Logic, Authentication & Dashboard (Legacy `007–011`): `IN PROGRESS`
  - `TASK 003` — POS, Checkout & Inventory Management (Legacy `012–017`): `NOT STARTED`
  - `TASK 004` — Transactions, Finance, Reports & User Management (Legacy `018–021`): `NOT STARTED`
  - `TASK 005` — Integration Testing, Final Refinement & Release APK (Legacy `022–024`): `NOT STARTED`
- **Justifikasi**: Mempercepat siklus pengiriman end-to-end per modul fungsional tanpa memutus keterlacakan terhadap dokumen spesifikasi awal.
- **Konsekuensi**: Pelacakan progres utama di `DEVELOPMENT_PROGRESS.md`, `AGENTS.md`, dan `GEMINI.md` memakai `TASK 001`–`TASK 005` dengan kolom pemetaan legacy `000`–`024`.
- **Status**: `Approved`
- **Task Terkait**: `TASK 001`–`TASK 005`

### DEC-019 — Kebijakan Lokasi & Pengecualian Arsip Review ZIP
- **Konteks**: Arsip review Task `001` (`005`, `006`, `006.1`) sebelumnya diletakkan di `D:\Code\`, sehingga perlu penyeragaman lokasi di dalam folder proyek serta daftar pengecualian ketat.
- **Pendekatan Terpilih**: Mulai `TASK 002`, seluruh arsip review ZIP wajib disimpan langsung di dalam `D:\Code\PosAndro\` (mis. `D:\Code\PosAndro\PosAndro-Task002-Review.zip`), dibangun dari daftar file sumber eksplisit tanpa menimpa ZIP lama, mengecualikan seluruh `*.zip`, `build/`, `.dart_tool/`, `.gradle/`, `.git/`, cache, `.apk`/`.aab`, `android/local.properties`, `key.properties`, keystore, `.env`, secrets, database runtime, dan PDF referensi, serta diverifikasi menggunakan `ZipFile.OpenRead`.
- **Justifikasi**: Menjaga kebersihan workspace induk `D:\Code\` dan memastikan arsip review aman, reprodusibel, dan bebas artefak sensitif/generated.
- **Konsekuensi**: Aturan ini didokumentasikan di `AGENTS.md` dan `GEMINI.md` untuk seluruh task berikutnya; arsip Task `001` di `D:\Code\` dibiarkan utuh sebagai bukti historis.
- **Status**: `Approved`
- **Task Terkait**: `TASK 002`–`TASK 005`

### DEC-020 — Idempotensi Checkout via Kolom Unik `checkout_key` pada `transactions`
- **Konteks**: `DATABASE_SCHEMA.md` mencatat perlunya evaluasi kolom `checkout_key` pada `transactions` untuk mencegah submit ganda/retry di level database (`MOB-BR-006`).
- **Pendekatan Terpilih**: Menambahkan kolom opsional `checkout_key TEXT UNIQUE` pada tabel `transactions` (diizinkan `NULL` pada data historis/seeder atau caller non-idempotent, namun ketika disertakan oleh alur checkout, SQLite menjamin keunikannya dan `TransactionService.processTransaction` memeriksa/menangkap duplikat `checkout_key` di dalam transaksi atomik sebelum menulis data ganda).
- **Justifikasi**: SQLite secara native mengizinkan banyak nilai `NULL` pada kolom `UNIQUE`, sehingga tidak memecah kompatibilitas data lama maupun test sederhana, sekaligus memberi perlindungan database-level penuh terhadap pengiriman checkout ganda.
- **Konsekuensi**: `DATABASE_SCHEMA.md` diperbarui dengan kolom `checkout_key TEXT UNIQUE` dan indeks uniknya.
- **Status**: `Approved`
- **Task Terkait**: `TASK 002` (Legacy `007`, `008`), `TASK 003` (Legacy `014`)

## Catatan penerapan DEC-012, DEC-013 dan DEC-016 • 21 Desember 2026

Gradle tetap pada 9.3.1. Distribusi bin disertai checksum untuk mengurangi unduhan pertama. Proyek menggunakan batas heap 2304 MiB dan kompilasi Kotlin di proses Gradle sesuai build Linux yang berhasil. Nilai bawaan satu pekerja dipertahankan untuk Windows. Build verifikasi Linux memakai enam pekerja melalui konfigurasi lokal. TEMP dan TMP pada skrip verifikasi mengikuti drive cache. Setelah reset demo, semua sesi yang diingat harus diakhiri karena nomor pengguna dapat digunakan kembali.

## Task 003 • Isi kategori produk

Detail kategori menggunakan ProductService.listProducts dengan ID kategori dan tanpa filter status agar hasil sesuai dengan hitungan kartu. Pencarian lokal hanya berlaku di halaman detail. Hak akses inventaris, aturan penghapusan kategori dan skema SQLite tetap sama.
