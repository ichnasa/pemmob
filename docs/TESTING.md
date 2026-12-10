# Laporan Pengujian Aplikasi — Lost & Found Kampus

## 1. Pengujian Backend REST API (CodeIgniter 4)
Pengujian dilakukan terhadap server lokal CI4 (`php -S 127.0.0.1:8089 -t public`) dengan skenario end-to-end:

| No | Skenario Uji | Endpoint | Status HTTP | Hasil |
| :--- | :--- | :--- | :---: | :--- |
| 1 | Registrasi akun mahasiswa | `POST /api/auth/register` | `201` | Lulus (`token` dikembalikan) |
| 2 | Membuat laporan barang hilang (*Lost*) | `POST /api/reports` | `201` | Lulus (`id=1`) |
| 3 | Membuat laporan barang temuan (*Found*) dengan data hasil OCR (`extracted_nim`) | `POST /api/reports` | `201` | Lulus (`matched_candidates_count=1`, `status=matched`) |
| 4 | Mengambil kandidat *auto-match* | `GET /api/reports/{id}/matches` | `200` | Lulus (`count=1`, `match_score=120`) |
| 5 | Mengajukan klaim barang | `POST /api/reports/{id}/claims` | `201` | Lulus |
| 6 | Menyetujui klaim & verifikasi status laporan | `PUT /api/claims/{id}` → `GET /api/reports/{id}` | `200` | Lulus (`status=claimed`) |
| 7 | Menghapus laporan | `DELETE /api/reports/{id}` | `200` | Lulus |

---

## 2. Pengujian Otomatis Aplikasi Flutter (`flutter test` & `flutter analyze`)
Pengujian unit dan widget dijalankan pada `mobile/test/app_test.dart` dan `mobile/test/widget_test.dart` menggunakan implementasi tiruan (`FakeScanner`, `FakeOcr`, `FakeReportService`):

| No | Kasus Uji | Target | Hasil |
| :--- | :--- | :--- | :--- |
| 1 | Ekstraksi NIM, nama pemilik, kategori `identitas`, saran judul, keywords, dan deteksi blok sensitif (NIK/Alamat) | `OcrParser.parse()` | Lulus |
| 2 | Deteksi kategori `buku_dokumen` untuk teks tanpa NIM | `OcrParser.parse()` | Lulus |
| 3 | Pemetaan `DioException` (`receiveTimeout`, `connectionError`, `badResponse 404`) | `ApiException.fromDio()` | Lulus |
| 4 | *Auto-fill* form laporan saat `FakeScanner` & `FakeOcr` mengembalikan hasil | `ReportFormController.scanAndProcess()` | Lulus |
| 5 | Form tetap bersih saat pemindaian dibatalkan (`FakeScanner(null)`) | `ReportFormController.scanAndProcess()` | Lulus |
| 6 | `FutureBuilder` menampilkan state kosong dan state error dengan tombol **Coba Lagi** | `HomeView` | Lulus |
| 7 | Halaman login awal tampil dengan benar | `LostAndFoundApp` | Lulus |

---

## 3. Cara Menjalankan Pengujian Ulang

### Backend (CI4)
```bash
cd backend
php spark migrate
php spark serve
```

### Mobile (Flutter)
```bash
cd mobile
flutter analyze
flutter test
flutter run --dart-define-from-file=config/env.json
```

### Build APK Release (Obfuscated)
```bash
cd mobile
flutter build apk --release --obfuscate --split-debug-info=build/debug-info --dart-define-from-file=config/env.json
```
