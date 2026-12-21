# Aturan Bisnis (`BUSINESS_RULES.md`)

Dokumen ini mendefinisikan aturan bisnis aplikasi **POS (`pos_andro`)** berdasarkan bukti kode sumber referensi Laravel (`D:\Code\pos`) serta **Keputusan Rekayasa Mobile** tambahan untuk menjamin konsistensi eksekusi offline di SQLite.

## 1. Aturan Autentikasi & Pengguna (`AUTH-BR`)

### `AUTH-BR-001` — Pengguna Nonaktif Tidak Boleh Mengakses Fitur Terproteksi
- **Deskripsi**: Pengguna dengan `is_active = false` (`0`) wajib ditolak saat login dan tidak boleh mempertahankan akses ke fitur terproteksi.
- **Bukti Sumber**: `D:\Code\pos\app\Http\Middleware\ActiveUserMiddleware.php` (`handle()`, baris 17–28).
- **Perilaku Mobile**: Pemeriksaan `is_active == 1` dijalankan saat login, saat startup sesi lokal, serta di guard navigasi dan service sensitif.
- **Validasi Diharapkan**: Menolak autentikasi/operasi dan mengarahkan kembali ke `/login` dengan pesan *"Akun Anda telah dinonaktifkan."*
- **Skenario Uji Terkait**: Skenario 8 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `AUTH-BR-002` — Perlindungan Akun Sendiri & Integritas Historis User
- **Deskripsi**: Admin tidak boleh menonaktifkan atau menghapus akunnya sendiri; pengguna yang sudah memiliki riwayat transaksi tidak boleh dihapus permanen (cukup dinonaktifkan).
- **Bukti Sumber**: `D:\Code\pos\app\Http\Controllers\Admin\UserController.php` (`toggleActive()` baris 60–62; `destroy()` baris 70–76).
- **Perilaku Mobile**: Menolak toggle nonaktif/hapus pada `currentUser.id == targetUser.id`, dan menolak hapus jika `transactions` mereferensikan `user_id`.
- **Validasi Diharapkan**: Mengembalikan galat validasi bisnis dan menjaga data pengguna tetap ada.
- **Skenario Uji Terkait**: Skenario 8 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `AUTH-BR-003` — Validasi Sesi *Remember Device* & *Demo Quick-Fill* (`DEC-016`)
- **Deskripsi**: Fitur *demo account quick-fill* hanya mengisi identitas akun demo pada form login dan **tidak boleh** melewati pemeriksaan `is_active` atau otorisasi peran; sesi *remember device* yang tersimpan wajib divalidasi ulang terhadap status akun terkini di SQLite saat aplikasi dimulai atau mengakses rute terproteksi.
- **Bukti Sumber**: Adaptasi offline disetujui pada `DEC-016` ([DECISIONS.md](DECISIONS.md)).
- **Perilaku Mobile**: Startup (`AUTH-001`) memeriksa `userId` tersimpan terhadap tabel `users` (`is_active == 1`); jika user sudah dinonaktifkan atau dihapus, sesi dibersihkan dan diarahkan ke `/login`. *Quick-fill* mengisi akun `owner@pos.test`, `admin@pos.test`, atau `cashier@pos.test` dan tetap melewati proses autentikasi serta cek status aktif.
- **Validasi Diharapkan**: Sesi tersimpan untuk akun `is_active = 0` ditolak otomatis; *quick-fill* akun nonaktif ditolak login.
- **Skenario Uji Terkait**: Skenario 8 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

## 2. Aturan Katalog, Keranjang, & Checkout POS (`POS-BR`)

### `POS-BR-001` — Katalog POS Hanya Menampilkan Produk Aktif & Tersedia
- **Deskripsi**: Hanya produk aktif (`is_active = true`) dengan stok lebih dari nol (`stock > 0`) yang ditampilkan di katalog POS.
- **Bukti Sumber**: `D:\Code\pos\app\Http\Controllers\Cashier\TransactionController.php` (`index()`, baris 23: `Product::where('is_active', true)->where('stock', '>', 0)->get()`).
- **Perilaku Mobile**: Kueri katalog POS memfilter `is_active = 1 AND stock > 0`.
- **Validasi Diharapkan**: Produk nonaktif atau berstok `0` tidak muncul untuk ditambahkan ke keranjang POS.
- **Skenario Uji Terkait**: Skenario 2 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `POS-BR-002` — Pencarian Produk Mendukung Nama, SKU, dan Barcode
- **Deskripsi**: Pencarian di katalog POS mencocokkan nama produk, SKU, dan barcode secara berbasis teks (case-insensitive).
- **Bukti Sumber**: `D:\Code\pos\resources\views\cashier\pos\index.blade.php` (`filteredProducts` baris 365–373; `handleBarcodeScan` baris 424–440).
- **Perilaku Mobile**: Input pencarian teks memfilter `name`, `sku`, dan `barcode`; saat submit (*Enter*/cari) dengan kecocokan persis `barcode` atau `sku` (atau hasil tunggal berstok > 0), produk dapat langsung ditambahkan ke keranjang.
- **Validasi Diharapkan**: Pencarian tanpa kata kunci menampilkan seluruh produk POS aktif; tidak bergantung pada kamera perangkat.
- **Skenario Uji Terkait**: Uji Widget & POS di [TESTING_STRATEGY.md](TESTING_STRATEGY.md).

### `POS-BR-003` — Kuantitas Keranjang Harus Bilangan Bulat Positif
- **Deskripsi**: Setiap item transaksi wajib memiliki kuantitas integer `>= 1`.
- **Bukti Sumber**: `D:\Code\pos\app\Http\Controllers\Cashier\TransactionController.php` (`store()`, baris 32: `'items.*.quantity' => 'required|integer|min:1'`) & `StockService.php` (baris 18–20).
- **Perilaku Mobile**: Penambahan/pengubahan kuantitas menolak nilai `<= 0` atau non-integer.
- **Validasi Diharapkan**: Tombol `-` berhenti/menghapus item dengan aman; lapisan service menolak `quantity <= 0`.
- **Skenario Uji Terkait**: Skenario 1 & 2 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `POS-BR-004` — Checkout Wajib Memvalidasi Ketersediaan Stok Terkini
- **Deskripsi**: Sebelum mencatat penjualan, checkout memvalidasi bahwa stok produk saat ini mencukupi untuk kuantitas yang dibeli.
- **Bukti Sumber**: `D:\Code\pos\app\Services\TransactionService.php` (`processTransaction()`, baris 63–65) & `StockService.php` (`decrementStock()`, baris 25–27).
- **Perilaku Mobile**: Di dalam transaksi SQLite, `product.stock` dibaca ulang dari database; jika `stock < quantity`, transaksi dibatalkan (rollback).
- **Validasi Diharapkan**: Menolak checkout dengan pesan stok tidak mencukupi tanpa menulis transaksi/mutasi/kas.
- **Skenario Uji Terkait**: Skenario 2 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `POS-BR-005` — Snapshot Nama & Harga Historis pada Detail Transaksi
- **Deskripsi**: Detail transaksi wajib menyimpan `product_name`, `unit_price` (`selling_price` saat transaksi), dan `purchase_price` saat transaksi terjadi.
- **Bukti Sumber**: `D:\Code\pos\app\Services\TransactionService.php` (`processTransaction()`, baris 72–81).
- **Perilaku Mobile**: Perubahan `name`, `selling_price`, atau `purchase_price` di tabel `products` setelah transaksi selesai tidak boleh memengaruhi data historis `transaction_details`.
- **Validasi Diharapkan**: Struk lama dan laporan laba historis selalu membaca dari `transaction_details`.
- **Skenario Uji Terkait**: Skenario 9 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `POS-BR-006` — Rumus Subtotal Item
- **Deskripsi**: Subtotal tiap item dihitung sebagai `(harga jual satuan * kuantitas) - diskon item`.
- **Bukti Sumber**: `D:\Code\pos\app\Services\TransactionService.php` (baris 67–68: `$itemSubtotal = ($product->selling_price * $qty) - $itemDiscount;`).
- **Perilaku Mobile**: Dihitung dengan aritmetika integer rupiah.
- **Validasi Diharapkan**: `itemDiscount >= 0` dan `itemDiscount <= unitPrice * quantity`.
- **Skenario Uji Terkait**: Skenario 1 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `POS-BR-007` — Rumus Subtotal Transaksi
- **Deskripsi**: Subtotal transaksi merupakan penjumlahan seluruh `subtotal` item di dalam transaksi.
- **Bukti Sumber**: `D:\Code\pos\app\Services\TransactionService.php` (baris 70: `$subtotal += $itemSubtotal;`).
- **Perilaku Mobile**: `subtotal = sum(item.subtotal)` dalam bilangan bulat rupiah.
- **Validasi Diharapkan**: Konsisten antara `transactions.subtotal` dan jumlah `transaction_details.subtotal`.
- **Skenario Uji Terkait**: Skenario 1 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `POS-BR-008` — Rumus Total Transaksi
- **Deskripsi**: Total tagihan transaksi dihitung sebagai `subtotal - diskon transaksi + pajak`.
- **Bukti Sumber**: `D:\Code\pos\app\Services\TransactionService.php` (baris 93: `$total = $subtotal - $discount + $tax;`).
- **Perilaku Mobile (`DEC-017`: `Approved`)**: Layanan `transaction_service.dart` dan skema SQLite tetap mempertahankan dukungan `item discount`, `transaction discount`, dan `tax` dengan nilai default `0`, sementara **antarmuka POS mobile awal tidak mengekspos kontrol input diskon dan pajak yang dapat diedit**. Selain itu, **checkout mobile awal mewajibkan total akhir transaksi lebih besar dari nol (`total > 0`)**.
- **Validasi Diharapkan**: `discount >= 0`, `discount <= subtotal`, `tax >= 0`, `total > 0` pada checkout mobile awal (`discount = 0`, `tax = 0` dari UI awal).
- **Skenario Uji Terkait**: Skenario 1 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `POS-BR-009` — Rumus Kembalian & Penolakan Kurang Bayar
- **Deskripsi**: Kembalian sama dengan `paid_amount - total`. Pembayaran kurang dari total (`paid_amount < total`) wajib ditolak untuk semua metode pembayaran.
- **Bukti Sumber**: `D:\Code\pos\app\Services\TransactionService.php` (baris 94–99).
- **Perilaku Mobile**: Menghitung `changeAmount = paidAmount - total`; menolak jika `< 0`.
- **Validasi Diharapkan**: Pesan error jelas dan tombol checkout tidak memproses transaksi kurang bayar.
- **Skenario Uji Terkait**: Skenario 1 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `POS-BR-010` — Aturan Pembayaran Tunai vs Non-Tunai
- **Deskripsi**: Pembayaran `cash` boleh menghasilkan kembalian (`paid_amount >= total`, `change_amount = paid_amount - total`). Pembayaran non-tunai wajib berjumlah pas (`paid_amount == total`, `change_amount = 0`).
- **Bukti Sumber**: `D:\Code\pos\app\Services\TransactionService.php` (baris 101–110).
- **Perilaku Mobile**: Untuk `debit` dan `qris`, `paidAmount` dikunci otomatis sama dengan `total` dan menolak jika `paidAmount != total`.
- **Validasi Diharapkan**: `changeAmount == 0` untuk non-tunai.
- **Skenario Uji Terkait**: Skenario 1 & 3 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `POS-BR-011` — Metode Pembayaran Mobile Default vs Kapabilitas Backend `credit`
- **Deskripsi**: UI POS mobile awal hanya menampilkan tiga metode pembayaran: `cash`, `debit`, dan `qris`.
- **Bukti Sumber**: `D:\Code\pos\resources\views\cashier\pos\index.blade.php` (baris 194–212 hanya menampilkan Tunai, Debit, QRIS); `D:\Code\pos\app\Http\Controllers\Cashier\TransactionController.php` (baris 35 menerima `cash,debit,credit,qris`).
- **Perilaku Mobile (`DEC-014` & `DEC-017`: `Approved`)**: UI Checkout mobile hanya menampilkan `cash`, `debit`, dan `qris`. Metode `qris` dan `debit` dicatat sebagai metode pembayaran saja (*recorded payment methods only*) tanpa integrasi payment gateway eksternal. Nilai `credit` berada **di luar cakupan UI mobile awal**.
- **Validasi Diharapkan**: Checkout UI memvalidasi metode termasuk dalam `['cash', 'debit', 'qris']`.
- **Skenario Uji Terkait**: Skenario 1 & 3 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `POS-BR-012` — Keunikan & Format Nomor Invoice Harian
- **Deskripsi**: Nomor invoice wajib unik secara global dan mengikuti format harian `INV-yyyyMMdd-0001` (4 digit berurutan per hari).
- **Bukti Sumber**: `D:\Code\pos\app\Services\TransactionService.php` (`generateInvoiceNumber()`, baris 164–180) & migrasi `transactions.invoice_number` (`unique`).
- **Perilaku Mobile**: Mengambil nomor urut tertinggi untuk prefix `INV-yyyyMMdd-` pada hari tersebut di dalam transaksi SQLite, lalu menambah `1` (pad 4 digit), mulai dari `0001` setiap pergantian tanggal.
- **Validasi Diharapkan**: Constraint `UNIQUE` pada `transactions.invoice_number`.
- **Skenario Uji Terkait**: Skenario 1 & 6 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

## 3. Aturan Stok (`STOCK-BR`)

### `STOCK-BR-001` — Penjualan Mengurangi Stok & Mencatat Mutasi Keluar
- **Deskripsi**: Setiap penjualan yang berhasil mengurangi `products.stock` sejumlah `quantity` dan membuat baris `stock_movements` bertipe `out` (`reference_type = 'transaction'`, `reference_id = transaction.id`).
- **Bukti Sumber**: `D:\Code\pos\app\Services\TransactionService.php` (baris 83–90) & `StockService.php` (`decrementStock()`, baris 16–46).
- **Perilaku Mobile**: Dijalankan di dalam transaksi database checkout yang sama menggunakan executor `txn`.
- **Validasi Diharapkan**: `stock_after = stock_before - quantity` dan `stock_after >= 0`.
- **Skenario Uji Terkait**: Skenario 1 & 3 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `STOCK-BR-002` — Pembatalan (*Void*) Mengembalikan Stok & Mencatat Mutasi Retur
- **Deskripsi**: Void transaksi mengembalikan stok tiap item ke `products.stock` dan mencatat `stock_movements` bertipe `return` (`reference_type = 'void_transaction'`, `reference_id = transaction.id`).
- **Bukti Sumber**: `D:\Code\pos\app\Services\TransactionService.php` (`voidTransaction()`, baris 138–149) & `StockService.php` (`incrementStock()`, baris 51–76).
- **Perilaku Mobile**: Dijalankan di dalam transaksi database void menggunakan executor `txn`.
- **Validasi Diharapkan**: `stock_after = stock_before + detail.quantity`.
- **Skenario Uji Terkait**: Skenario 4 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `STOCK-BR-003` — Penyesuaian Stok Manual
- **Deskripsi**: Penyesuaian stok menetapkan target `newStock >= 0` yang berbeda dari `stockBefore`; selisih positif dicatat sebagai `in` dan selisih negatif dicatat sebagai `adjustment` (`reference_type = 'manual_adjustment'`).
- **Bukti Sumber**: `D:\Code\pos\app\Services\StockService.php` (`adjustStock()`, baris 81–112) & `ProductController.php` (`updateStock()`, baris 111–135).
- **Perilaku Mobile**: Pembaruan stok tidak mengubah harga/info produk langsung, dan tidak mengizinkan `newStock < 0` atau `newStock == stockBefore`.
- **Validasi Diharapkan**: Tervalidasi di form & `stock_service.dart` dalam transaksi SQLite.
- **Skenario Uji Terkait**: Uji Repository/Service Stok di [TESTING_STRATEGY.md](TESTING_STRATEGY.md).

## 4. Aturan Kas (`CASH-BR`)

### `CASH-BR-001` — Penjualan Tunai Mencatat Kas Masuk Sebesar Total Tagihan
- **Deskripsi**: Penjualan dengan metode `cash` membuat catatan `cash_transactions` bertipe `in` sebesar `transaction.total` (nominal hak toko, bukan `paid_amount` sebelum kembalian) dengan `reference_type = 'sale'`.
- **Bukti Sumber**: `D:\Code\pos\app\Services\TransactionService.php` (baris 112–120).
- **Perilaku Mobile**: Hanya `cash` yang menulis baris `cash_transactions` pada checkout; nominal sebesar `total`.
- **Validasi Diharapkan**: `amount > 0` dan sama dengan `transaction.total`.
- **Skenario Uji Terkait**: Skenario 1 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `CASH-BR-002` — Penjualan Non-Tunai Tidak Mencatat Kas Fisik Masuk
- **Deskripsi**: Penjualan dengan metode non-tunai (`debit`, `qris`, maupun `credit`) tidak membuat baris `cash_transactions`.
- **Bukti Sumber**: `D:\Code\pos\app\Services\TransactionService.php` (baris 112: `if ($paymentMethod === 'cash')`).
- **Perilaku Mobile**: Checkout `debit` / `qris` tidak menyentuh tabel `cash_transactions`.
- **Validasi Diharapkan**: Jumlah baris `cash_transactions` tetap tidak bertambah untuk non-tunai.
- **Skenario Uji Terkait**: Skenario 3 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `CASH-BR-003` — Void Transaksi Tunai Mencatat Kas Keluar Pembalik
- **Deskripsi**: Pembatalan transaksi berbayar `cash` wajib membuat catatan `cash_transactions` bertipe `out` sebesar `transaction.total` (`reference_type = 'void_sale'`, `reference_id = transaction.id`). Transaksi non-tunai yang di-void tidak membuat catatan kas keluar fisik.
- **Bukti Sumber**: `D:\Code\pos\app\Services\TransactionService.php` (baris 152–160).
- **Perilaku Mobile**: Menjaga efek kas bersih menjadi `0` untuk transaksi tunai yang dibatalkan.
- **Validasi Diharapkan**: Saldo kas turun sebesar `transaction.total` setelah void tunai.
- **Skenario Uji Terkait**: Skenario 4 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `CASH-BR-004` — Transaksi yang Sudah Void Tidak Dapat Di-Void Ulang
- **Deskripsi**: Transaksi dengan status `voided` tidak boleh dibatalkan untuk kedua kalinya.
- **Bukti Sumber**: `D:\Code\pos\app\Services\TransactionService.php` (baris 131–133) & `admin/transactions/index.blade.php` (baris 63).
- **Perilaku Mobile**: Tombol void disembunyikan untuk status `voided` dan `transaction_service.dart` menolak status selain `completed` di dalam transaksi DB.
- **Validasi Diharapkan**: Melempar exception bisnis; stok & kas tidak berubah ganda.
- **Skenario Uji Terkait**: Skenario 5 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

## 5. Aturan Dashboard & Pelaporan (`REPORT-BR`)

### `REPORT-BR-001` — Transaksi Void Dikecualikan dari Perhitungan Penjualan Selesai
- **Deskripsi**: Seluruh metrik penjualan, jumlah transaksi berhasil, grafik, laporan penjualan, dan laporan keuntungan hanya menghitung transaksi berstatus `completed`.
- **Bukti Sumber**: `D:\Code\pos\app\Services\ReportService.php` (`where('status', TransactionStatus::COMPLETED)`, baris 21, 25, 29, 43, 80, 99, 128, 141, 170, 188).
- **Perilaku Mobile**: Klausa SQL wajib menyertakan `status = 'completed'`; riwayat transaksi tetap menyimpan catatan `voided`.
- **Validasi Diharapkan**: Setelah void, total penjualan & laba turun kembali, sedangkan record historis tetap terlihat di daftar riwayat.
- **Skenario Uji Terkait**: Skenario 4 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `REPORT-BR-002` — Metrik Dashboard & Laporan Berasal dari Data Tersimpan
- **Deskripsi**: Nilai penjualan, laba kotor, stok menipis (`is_active = 1 AND stock <= min_stock`), dan saldo kas pada dashboard serta laporan harus dihitung dari data transaksi nyata di database, bukan angka statis.
- **Bukti Sumber**: `D:\Code\pos\app\Services\ReportService.php` (`getDashboardMetrics()`, `getSalesChart()`, `getSalesReport()`, `getProfitReport()`).
- **Perilaku Mobile**: Semua KPI dihitung melalui query agregasi `ReportService` terhadap SQLite.
- **Validasi Diharapkan**: Data seeder maupun transaksi baru langsung tercermin akurat di dashboard dan laporan.
- **Skenario Uji Terkait**: Skenario 1, 4, 7 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

### `REPORT-BR-003` — Laporan Keuntungan Menggunakan Harga Beli & Jual Historis
- **Deskripsi**: Perhitungan pendapatan item, HPP/COGS (`purchase_price * quantity`), dan laba kotor (`subtotal - (purchase_price * quantity)`) wajib menggunakan kolom historis (`purchase_price` dan `unit_price`/`subtotal`) di `transaction_details`, bukan harga terbaru di tabel `products`.
- **Bukti Sumber**: `D:\Code\pos\app\Services\ReportService.php` (baris 30, 96, 172–173, 193–195).
- **Perilaku Mobile**: Query profit report wajib mempertahankan harga beli dan harga jual historis dengan melakukan agregasi langsung pada `transaction_details.subtotal`, `transaction_details.unit_price`, `transaction_details.purchase_price`, dan `transaction_details.quantity`.
- **Validasi Diharapkan**: Mengubah `products.purchase_price` atau `products.selling_price` tidak mengubah angka laporan transaksi terdahulu.
- **Skenario Uji Terkait**: Skenario 9 ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

## 6. Aturan Konsistensi Mobile Tambahan (*Keputusan Rekayasa Mobile*) (`MOB-BR`)

Aturan di bagian ini adalah **Keputusan Rekayasa Mobile** untuk memperkuat integritas eksekusi offline di Android/SQLite:

| Rule ID | Deskripsi | Perilaku & Validasi Mobile | Bukti/Status | Skenario Uji |
| --- | --- | --- | --- | --- |
| `MOB-BR-001` | Tolak nominal moneter negatif | Menolak harga beli, harga jual, diskon, pajak, pembayaran, dan kas `< 0` (`amount <= 0` untuk kas masuk/keluar) di form dan service. | Keputusan Rekayasa Mobile | Skenario 1, 2 |
| `MOB-BR-002` | Tolak diskon melebihi nilai eligible | `itemDiscount <= unitPrice * quantity`; `transactionDiscount <= subtotal`. | Keputusan Rekayasa Mobile | Unit Test Service |
| `MOB-BR-003` | Tolak transaksi kosong atau tidak valid | `items` tidak boleh kosong; `userId` harus aktif; `paymentMethod` harus valid. | Selaras `TransactionService:32` | Skenario 2 |
| `MOB-BR-004` | Revalidasi keaktifan produk saat checkout | Di dalam transaksi checkout, cek ulang `product.is_active == 1` selain `stock >= qty` (mengantisipasi produk dinonaktifkan sebelum tombol bayar ditekan). | Keputusan Rekayasa Mobile | Skenario 2 |
| `MOB-BR-005` | Jaga konsistensi stok pada checkout berulang | Pengurangan stok selalu membaca nilai terbaru di dalam transaksi `txn` tunggal, bukan mengandalkan `max_stock` dari state UI keranjang. | Keputusan Rekayasa Mobile | Skenario 2, 6 |
| `MOB-BR-006` | Cegah pengiriman checkout ganda (*double submit*) | Kunci tombol/notifier (`isProcessing = true`) selama proses checkout + dukung idempotensi state UI hingga selesai/gagal. | Selaras UI Laravel `isProcessing` + Keputusan Mobile | Skenario 6 |
| `MOB-BR-007` | Cegah operasi void ganda | Kunci tombol/aksi void saat diproses dan lakukan pengecekan ulang `status == 'completed'` di dalam transaksi SQLite `txn` sebelum update ke `voided`. | Keputusan Rekayasa Mobile | Skenario 5 |
| `MOB-BR-008` | Gunakan transaksi database atomik & rollback penuh | Checkout, void, penyesuaian stok, dan demo reset wajib menggunakan satu `db.transaction((txn) async { ... })`; setiap error melempar exception agar seluruh perubahan di-rollback otomatis. | Keputusan Rekayasa Mobile | Skenario 2, 4, 10 |
| `MOB-BR-009` | Lindungi catatan transaksi historis | Tidak ada fitur edit atau delete pada `transactions` dan `transaction_details`; pembatalan hanya melalui mekanisme `void`. | Selaras `TransactionPolicy:44-55` | Skenario 4, 9 |
| `MOB-BR-010` | Jangan menghapus diam-diam produk yang sudah bereferensi historis | Jika produk sudah ada di `transaction_details`, aksi hapus mengubah `is_active = 0` (soft-deactivate) dan mempertahankan baris produk serta riwayatnya. | Selaras `ProductController::destroy:97-100` | Skenario 9 |
| `MOB-BR-011` | Perlindungan Admin aktif terakhir (*Keputusan Integritas Data Mobile*) | Admin aktif terakhir tidak boleh dihapus, dinonaktifkan, atau diubah perannya (*role reassignment*) menjadi non-admin tanpa keberadaan minimal satu akun `admin` aktif lainnya untuk menjaga jalur pemulihan administrator offline. | Keputusan Integritas Data Mobile (`DEC-016` + catatan review Task `005`) | Skenario 8 |
| `MOB-BR-012` | Penegakan otorisasi berlapis di navigasi & layanan bisnis | Hak akses `Owner`, `Admin`, dan `Cashier` sesuai `DEC-015` wajib ditegakkan pada guard rute/UI maupun di service bisnis (`transaction`, `user`, `cash`, `report`, `demo`). | Keputusan Rekayasa Mobile (`DEC-015`) | Skenario 8 |

## 7. Diagram Alur Kompleks

### 7.1 Alur Checkout Atomik
```mermaid
flowchart TD
    A[Mulai Checkout] --> B{Keranjang terisi &\nisProcessing == false?}
    B -- Tidak --> Z[Tolak / Abaikan Tap Ganda]
    B -- Ya --> C[Kunci UI: isProcessing = true]
    C --> D[Validasi metode bayar & nominal >= 0]
    D --> E{Mulai db.transaction txn}
    E --> F[Loop tiap item: cek is_active=1 & stock >= qty]
    F -- Gagal --> R[Throw Exception -> Rollback Penuh]
    F -- Lolos --> G[Hitung subtotal item & total transaksi]
    G --> H{Cek paidAmount vs total}
    H -- Kurang bayar / non-cash tidak pas --> R
    H -- Valid --> I[Generate INV-yyyyMMdd-0001 unik]
    I --> J[Insert transactions & transaction_details]
    J --> K[Update stock & insert stock_movements OUT]
    K --> L{Metode == cash?}
    L -- Ya --> M[Insert cash_transactions IN sebesar total]
    L -- Tidak --> N[Commit Transaksi SQLite]
    M --> N
    N --> O[Kosongkan Keranjang & Tampilkan Struk Digital]
```

### 7.2 Alur Pembatalan (*Void*) Transaksi
```mermaid
flowchart TD
    A[Admin Pilih Void Transaksi] --> B{Role == Admin?}
    B -- Tidak --> C[Tolak: Akses Ditolak]
    B -- Ya --> D[Dialog Konfirmasi Eksplisit]
    D -- Batal --> E[Tutup Dialog]
    D -- Konfirmasi --> F[Mulai db.transaction txn]
    F --> G[Baca ulang status transaksi di DB]
    G --> H{Status == completed?}
    H -- Tidak / Sudah voided --> I[Throw Exception -> Rollback]
    H -- Ya --> J[Update status = voided]
    J --> K[Loop details: tambah stok & catat stock_movements RETURN]
    K --> L{payment_method == cash?}
    L -- Ya --> M[Catat cash_transactions OUT sebesar total]
    L -- Tidak --> N[Commit Transaksi SQLite]
    M --> N
    N --> O[Perbarui Riwayat, Dashboard, & Laporan]
```

## 8. Matriks Keterlacakan Aturan Bisnis (*Business Rule Traceability*)

Seluruh **37 aturan bisnis** (`34` aturan awal Task `005` + `3` aturan baru hasil finalisasi Task `005.1`: `AUTH-BR-003`, `MOB-BR-011`, `MOB-BR-012`) dipetakan keterlacakannya ke fitur ([FEATURE_MATRIX.md](FEATURE_MATRIX.md)) dan/atau skenario uji ([TESTING_STRATEGY.md](TESTING_STRATEGY.md)).

> **Hasil Review Task 005 -> 005.1**: Pada Task `005`, 10 aturan (`POS-BR-008`, `POS-BR-009`, `POS-BR-010`, `POS-BR-011`, `REPORT-BR-003`, `MOB-BR-002`, `MOB-BR-003`, `MOB-BR-004`, `MOB-BR-005`, `MOB-BR-006`) belum muncul sebagai token ID tunggal di `FEATURE_MATRIX.md` karena sebelumnya disingkat menggunakan rentang (`POS-BR-004`–`012`, `REPORT-BR-001`–`003`, `MOB-BR-001`–`008`). Pada Task `005.1`, rentang tersebut telah diuraikan eksplisit dan seluruh aturan telah diklasifikasikan di bawah ini (`0` aturan tanpa keterlacakan).

| Rule ID | Klasifikasi Utama | Feature ID Terkait | Skenario Uji / Verifikasi | Catatan Sinkronisasi |
| --- | --- | --- | --- | --- |
| `AUTH-BR-001` | Cross-cutting, Service-level | `AUTH-001`–`004`, `USER-001`, `PROFILE-001` | Skenario 8 | - |
| `AUTH-BR-002` | Feature-specific, Service-level | `USER-001`, `PROFILE-001` | Skenario 8 | - |
| `AUTH-BR-003` | Feature-specific, Service-level, Validation-level | `AUTH-001`, `AUTH-002`, `AUTH-003` | Skenario 8 | Baru (`DEC-016`) |
| `POS-BR-001` | Feature-specific | `POS-001` | Skenario 2, Widget POS | - |
| `POS-BR-002` | Feature-specific | `POS-002` | Widget POS & Pencarian | - |
| `POS-BR-003` | Feature-specific, Validation-level | `CART-001` | Skenario 1, 2 | - |
| `POS-BR-004` | Feature-specific, Service-level, Validation-level | `CHECKOUT-001` | Skenario 2 | - |
| `POS-BR-005` | Feature-specific, Database-level | `CHECKOUT-001`, `RECEIPT-001`, `TRX-001` | Skenario 9 | - |
| `POS-BR-006` | Feature-specific, Service-level | `CART-001`, `CHECKOUT-001` | Skenario 1, Unit Test | - |
| `POS-BR-007` | Feature-specific, Service-level | `CART-001`, `CHECKOUT-001` | Skenario 1, Unit Test | - |
| `POS-BR-008` | Feature-specific, Service-level | `CHECKOUT-001`, `RECEIPT-001` | Skenario 1, Unit Test | Sebelumnya di rentang `POS-BR-004–012`; sinkron `DEC-017` |
| `POS-BR-009` | Feature-specific, Validation-level | `CHECKOUT-001`, `RECEIPT-001` | Skenario 1, Unit Test | Sebelumnya di rentang `POS-BR-004–012` |
| `POS-BR-010` | Feature-specific, Validation-level | `CHECKOUT-001`, `RECEIPT-001` | Skenario 1, 3 | Sebelumnya di rentang `POS-BR-004–012` |
| `POS-BR-011` | Feature-specific, Validation-level | `CHECKOUT-001` | Skenario 1, 3 | Sebelumnya di rentang `POS-BR-004–012`; sinkron `DEC-017` |
| `POS-BR-012` | Feature-specific, Database-level | `CHECKOUT-001`, `RECEIPT-001` | Skenario 1, 6 | - |
| `STOCK-BR-001` | Service-level, Database-level | `CHECKOUT-001`, `STOCK-002` | Skenario 1, 3 | - |
| `STOCK-BR-002` | Service-level, Database-level | `TRX-002`, `STOCK-002` | Skenario 4 | - |
| `STOCK-BR-003` | Feature-specific, Service-level | `STOCK-001`, `STOCK-002` | Repo & Service Test Stok | - |
| `CASH-BR-001` | Service-level | `CHECKOUT-001`, `CASH-001` | Skenario 1 | - |
| `CASH-BR-002` | Service-level | `CHECKOUT-001`, `CASH-001` | Skenario 3 | - |
| `CASH-BR-003` | Service-level | `TRX-002`, `CASH-001` | Skenario 4 | - |
| `CASH-BR-004` | Service-level, Validation-level | `TRX-002` | Skenario 5 | - |
| `REPORT-BR-001` | Service-level | `DASH-001`–`003`, `REPORT-001`, `REPORT-002` | Skenario 4 | - |
| `REPORT-BR-002` | Service-level, Testing-related | `DASH-001`–`003`, `REPORT-001`, `REPORT-002` | Skenario 1, 4, 7 | - |
| `REPORT-BR-003` | Feature-specific, Service-level | `REPORT-002` | Skenario 9 | Sebelumnya di rentang `REPORT-BR-001–003` |
| `MOB-BR-001` | Cross-cutting, Validation-level | `CHECKOUT-001`, `PRODUCT-002`, `CASH-001` | Skenario 1, 2, Unit Test | - |
| `MOB-BR-002` | Validation-level, Service-level | `CART-001`, `CHECKOUT-001` | Unit Test Service | Sebelumnya di rentang `MOB-BR-001–008` |
| `MOB-BR-003` | Validation-level, Service-level | `CHECKOUT-001` | Skenario 2, Unit Test | Sebelumnya di rentang `MOB-BR-001–008` |
| `MOB-BR-004` | Service-level, Validation-level | `CHECKOUT-001` | Skenario 2, DB Integration | Sebelumnya di rentang `MOB-BR-001–008` |
| `MOB-BR-005` | Service-level, Database-level | `CHECKOUT-001` | Skenario 2, 6 | Sebelumnya di rentang `MOB-BR-001–008` |
| `MOB-BR-006` | Feature-specific, Testing-related | `CHECKOUT-001` | Skenario 6 | Sebelumnya di rentang `MOB-BR-001–008` |
| `MOB-BR-007` | Feature-specific, Service-level, Testing-related | `TRX-002` | Skenario 5 | - |
| `MOB-BR-008` | Cross-cutting, Database-level | `CHECKOUT-001`, `STOCK-001`, `TRX-002`, `DEMO-001` | Skenario 2, 4, 10 | - |
| `MOB-BR-009` | Database-level, Service-level | `TRX-001`, `TRX-002` | Skenario 4, 9 | - |
| `MOB-BR-010` | Feature-specific, Database-level | `PRODUCT-001`, `PRODUCT-003` | Skenario 9 | - |
| `MOB-BR-011` | Service-level, Database-level | `USER-001` | Skenario 8 | Baru (`DEC-016` integritas data) |
| `MOB-BR-012` | Cross-cutting, Service-level | `AUTH-004`, `DASH-*`, `PRODUCT-*`, `CAT-001`, `SUPPLIER-001`, `STOCK-*`, `TRX-*`, `CASH-001`, `REPORT-*`, `USER-001`, `DEMO-001` | Skenario 8 | Baru (`DEC-015` penegakan otorisasi) |
