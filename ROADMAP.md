# Development Roadmap — Aplikasi Lost & Found Kampus

Roadmap ini disusun berurutan dari perancangan, backend, aplikasi Android (Flutter + ML Kit), hingga pengujian dan luaran akhir sesuai pedoman proyek.

---

## Fase 1: Desain Sistem, Database & Kontrak API
- [x] Finalisasi alur layar (*Login*, *Home Lost & Found*, *Form Lapor + Scan ML Kit*, *Detail & Klaim*).
- [x] Desain struktur tabel database (`users`, `items`/`reports`, `claims`).
- [x] Dokumentasi kontrak endpoint REST API (Auth, CRUD `reports`, Search/Filter, Auto-Match, Claim).

## Fase 2: Backend REST API (CodeIgniter 4)
- [x] Inisialisasi proyek CI4, konfigurasi koneksi database, dan buat *Migration* + *Model*.
- [x] Implementasi filter **CORS** (`App/Filters/Cors.php` & `App/Config/Cors.php`) untuk preflight & header.
- [x] Implementasi endpoint Auth & CRUD laporan (`GET`, `POST`, `PUT`, `DELETE`) termasuk upload foto barang.
- [x] Implementasi logika **auto-matching** (mencocokkan `extracted_nim` / `keywords` laporan *Found* dengan *Lost* aktif).
- [x] Uji seluruh endpoint dan format response JSON (`success`, `message`, `data`, `errors`) menggunakan Postman/Thunder Client.

## Fase 3: Setup Proyek Flutter & Fondasi MVC GetX
- [x] Buat proyek Flutter dan pasang dependensi (`get`, `dio`, `google_mlkit_text_recognition`, `google_mlkit_document_scanner`, `shared_preferences`, `flutter_local_notifications`, `workmanager`, `cached_network_image`, `intl`).
- [x] Siapkan `config/env.json` (`--dart-define-from-file`), `AndroidManifest.xml` (izin `INTERNET`, notifikasi, alarm, wake lock), dan `proguard-rules.pro` untuk R8.
- [x] Bangun struktur folder MVC GetX (`models`, `services`, `controllers`, `bindings`, `routes`, `views`).
- [x] Implementasi `ApiService` (`dio` + `LogInterceptor`) dan `ApiException` untuk pemetaan error jaringan/HTTP.
- [x] Implementasi `AuthController` + `shared_preferences` untuk sesi login persisten.

## Fase 4: Google ML Kit & Pengolahan Hasil
- [x] Implementasi abstraksi `ScannerService` (`MlKitScannerService`) dan `OcrService` (`MlKitOcrService`).
- [x] Implementasi modul **pengolahan hasil OCR (`OcrParser`)**: ekstraksi NIM, nama pemilik, dan kata kunci penting menggunakan Regex/heuristik.
- [x] Integrasi ke form laporan: *auto-fill* hasil ekstraksi, penyuntingan teks manual, serta overlay/penandaan area sensitif berbasis `boundingBox` (`CustomPainter`).

## Fase 5: Integrasi CRUD, Pencarian & Notifikasi
- [x] Halaman daftar *Lost & Found* menggunakan `FutureBuilder` (4 state: *loading*, *error* + *Coba Lagi*, *empty*, *data*) dan `RefreshIndicator`.
- [x] Implementasi Create, Update (ubah status/klaim), dan Delete laporan ke REST API.
- [x] Implementasi pencarian, filter kategori/status, dan penampil kandidat *auto-match*.
- [x] Integrasi `flutter_local_notifications` & `workmanager` untuk notifikasi lokal saat ada kecocokan laporan.

## Fase 6: Pengujian & Finalisasi Luaran
- [x] Tulis unit & widget test (`flutter test`) menggunakan `FakeScanner` & `FakeOcr` untuk menguji `OcrParser` dan controller.
- [x] Uji skenario error jaringan (offline, timeout, `400`, `401`, `404`, `500`) di aplikasi.
- [x] Uji *end-to-end* di emulator/perangkat Android ber-Google Play dan build APK release (`--obfuscate --split-debug-info`).
- [ ] Lengkapi video demo dan slide presentasi, lalu finalisasi commit di Git.
