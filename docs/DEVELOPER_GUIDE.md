# Developer Guide — PosAndro

Panduan kerja harian untuk menjaga konsistensi implementasi dan meminimalkan regresi.

## 1. Sebelum mulai mengubah kode

1. Baca `AGENTS.md` dan `GEMINI.md`.
2. Periksa `docs/DEVELOPMENT_PROGRESS.md` untuk task aktif.
3. Baca dokumen domain yang relevan: `BUSINESS_RULES.md`, `DATABASE_SCHEMA.md`, `ARCHITECTURE.md`, dan/atau `DESIGN_SYSTEM.md`.
4. Pastikan working tree Git bersih atau pahami perubahan yang sudah ada:

```powershell
git status --short
```

Jangan menghapus atau menimpa perubahan lokal yang belum menjadi bagian task.

## 2. Pola arsitektur

Ikuti feature-first organization:
- `presentation/`: widget/screen, state notifier, dan interaksi UI.
- `domain/`: service, aturan bisnis, validasi, dan koordinasi proses.
- `data/`: repository, model, dan akses persistence.
- `core/`: komponen lintas fitur seperti database, router, theme, formatter, dan widget bersama.

Gunakan layer seperlunya; jangan membuat abstraksi hanya untuk menambah jumlah file.

## 3. Aturan implementasi penting

- Gunakan Riverpod untuk state/dependency sesuai pola yang telah ada.
- Gunakan GoRouter untuk navigasi; pertahankan route guard dan role enforcement.
- Query SQLite harus berada di repository/data layer.
- Aturan bisnis dan otorisasi harus diperiksa pada service/domain layer, bukan hanya menyembunyikan tombol UI.
- Operasi multi-langkah seperti checkout, void, dan reset data harus atomik dalam satu transaksi database.
- Teruskan executor transaksi (`txn`) ke operasi repository/service yang menjadi bagian dari transaksi; jangan membuka transaksi independen bersarang.
- Aktifkan foreign keys pada setiap koneksi database.
- Simpan nilai rupiah sebagai integer; jangan gunakan `double` untuk kalkulasi atau penyimpanan uang.
- Jangan menyimpan password plaintext.
- Validasi input pada batas UI dan service sebelum persistensi.

## 4. Pedoman UI

- Gunakan design tokens dari `lib/core/theme/`.
- Prioritaskan komponen reusable dari `lib/core/widgets/`.
- Pertahankan font lokal Plus Jakarta Sans.
- Uji layar pada lebar ponsel compact (sekitar 320–430 dp), text scaling, keyboard, SafeArea, serta state loading/empty/error.
- Hindari overflow dan warna/spacing hard-coded jika token yang sesuai sudah tersedia.

## 5. Siklus kerja yang disarankan

```text
Pahami requirement
      ↓
Baca aturan bisnis + schema + arsitektur
      ↓
Rancang perubahan kecil dan terukur
      ↓
Implementasi pada layer yang tepat
      ↓
Tambah/perbarui unit, integration, atau widget test
      ↓
Format → Analyze → Test
      ↓
Review diff dan dampak database
      ↓
Perbarui dokumentasi/progres bila task selesai
      ↓
Commit dengan pesan yang jelas
```

## 6. Perintah validasi

```powershell
dart format lib test
flutter analyze
flutter test -j 1
```

Untuk pemeriksaan release pada setup drive D::

```powershell
.\scripts\verify_release.ps1
```

Jangan menyatakan test lulus jika perintah belum dijalankan. Catat jumlah test dan output aktual; tandai validasi perangkat fisik yang belum dilakukan sebagai `PENDING`.

## 7. Database dan perubahan schema

Sebelum mengubah database:
1. Baca `DATABASE_SCHEMA.md` dan implementasi `lib/core/database/`.
2. Identifikasi dampak pada data yang sudah tersimpan.
3. Pertahankan foreign key dan constraint.
4. Rancang migrasi yang aman jika schema version berubah.
5. Tambahkan test untuk instalasi baru dan upgrade dari schema sebelumnya.
6. Perbarui dokumentasi schema dan keputusan teknis.

Jangan menghapus database pengguna sebagai jalan pintas untuk menyelesaikan bug.

## 8. Dependensi

Tambahkan package hanya jika kebutuhan task membenarkannya dan tidak bertentangan dengan keputusan proyek. Pertahankan `pubspec.lock`. Hindari dependency yang mengubah pendekatan offline-first tanpa persetujuan.

## 9. Git workflow

```powershell
git status
git diff
git diff --check
git add lib test docs
git diff --cached
git commit -m "Jelaskan perubahan secara spesifik"
```

Sesuaikan daftar `git add` dengan file yang memang ingin disertakan. Jangan commit:
- file `.env`, token, password, atau credential;
- signing key/keystore;
- database runtime berisi data pengguna;
- `android/local.properties`;
- hasil build dan cache;
- arsip review ZIP.

## 10. Dokumentasi dan keputusan

- Perubahan arsitektur/produk yang disepakati dicatat di `DECISIONS.md`.
- Perubahan aturan dicatat di `BUSINESS_RULES.md`.
- Perubahan schema dicatat di `DATABASE_SCHEMA.md`.
- Perubahan UI system dicatat di `DESIGN_SYSTEM.md`.
- Perbarui `DEVELOPMENT_PROGRESS.md` hanya berdasarkan pekerjaan dan bukti aktual.

## 11. Definition of Done

Sebuah perubahan siap direview jika:
- [ ] Requirement dan batasan task dipenuhi.
- [ ] Implementasi berada pada layer yang tepat.
- [ ] Validasi, otorisasi, dan error handling memadai.
- [ ] Test relevan ditambahkan/diperbarui.
- [ ] `dart format`, `flutter analyze`, dan `flutter test` dijalankan.
- [ ] Tidak ada file rahasia atau artefak build ikut ter-commit.
- [ ] Dokumentasi terkait diperbarui.
- [ ] Hasil validasi dilaporkan secara jujur.
