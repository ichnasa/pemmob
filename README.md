# Aplikasi Lost & Found Kampus

> **Integrated Project — Pengembangan Aplikasi Android Berbasis Google ML Kit dan REST API**

## 1. Ringkasan Proyek
Aplikasi Android untuk pelaporan, pencarian, dan pencocokan barang hilang (*Lost*) serta barang temuan (*Found*) di lingkungan kampus.

- **Google ML Kit (`google_mlkit_text_recognition` + `google_mlkit_document_scanner`):** Memindai kartu/dokumen/barang berlabel (mis. KTM, KTP, buku) dan membaca teks secara *on-device*.
- **Pengolahan Hasil ML Kit:** Teks hasil OCR diekstrak (NIM, nama, kata kunci) untuk *auto-fill* formulir laporan, pembentukan indeks pencarian, proteksi privasi area sensitif (`boundingBox`), serta *auto-matching* laporan *Lost* & *Found*.
- **REST API & Database:** Backend CodeIgniter 4 (+ CORS) dan database relasional untuk CRUD laporan dan pencocokan data.

## 2. Alur Sistem
```text
Pengguna → Android App (Flutter + GetX) → Google ML Kit (Scanner & OCR)
         → Pengolahan Hasil (Ekstraksi NIM/Nama/Keywords)
         → REST API (Dio → CI4) → Database
```

## 3. Tech Stack (Sesuai Materi Kuliah)
- **Mobile:** Flutter (Android) — Pola **MVC + GetX**
- **ML Kit:** `google_mlkit_text_recognition`, `google_mlkit_document_scanner`
- **Networking:** `dio` + `ApiException` + `FutureBuilder`
- **Backend:** CodeIgniter 4 (REST API CRUD + Filter CORS)
- **Notifikasi & Background:** `flutter_local_notifications`, `workmanager`
- **Penyimpanan Lokal:** `shared_preferences` (sesi login)

## 4. Fitur Utama
- Login & sesi pengguna (`shared_preferences`)
- Pindai & OCR barang/kartu temuan dengan *auto-fill* hasil ekstraksi
- CRUD laporan *Lost* & *Found* (Buat, Lihat, Ubah status/isi, Hapus)
- Pencarian, filter kategori/status, dan *auto-matching* laporan
- Notifikasi lokal saat ditemukan kecocokan laporan
- Penanganan error jaringan (`ApiException` + tombol *Coba Lagi*)

## 5. Luaran Proyek
- [x] Aplikasi Android (`.apk`)
- [x] Source Code Aplikasi Android ([mobile/](mobile/))
- [x] Source Code Backend REST API CI4 ([backend/](backend/)) & Struktur Database ([DATABASE.md](docs/DATABASE.md))
- [x] Dokumentasi Endpoint API ([API_SPEC.md](docs/API_SPEC.md))
- [x] Dokumen Analisis Kebutuhan & Desain Sistem (`README.md`) & Roadmap ([ROADMAP.md](ROADMAP.md))
- [x] Laporan Pengujian Otomatis ([TESTING.md](docs/TESTING.md))
- [ ] Video Demo & Presentasi
