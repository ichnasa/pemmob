# Dokumentasi Endpoint REST API — Lost & Found Kampus

Base URL (Development): `http://localhost:8080/api`  
Format pertukaran data: **JSON** (`Accept: application/json`), dengan filter **CORS** aktif di CodeIgniter 4.

---

## 1. Format Standar Response

### Response Sukses
```json
{
  "success": true,
  "message": "Operasi berhasil",
  "data": {}
}
```

### Response Error (`400`, `401`, `403`, `404`, `500`)
```json
{
  "success": false,
  "message": "Validasi gagal",
  "errors": {
    "title": "Judul barang wajib diisi"
  }
}
```

---

## 2. Daftar Endpoint

### A. Autentikasi
| Method | Endpoint | Deskripsi | Auth |
| :--- | :--- | :--- | :--- |
| `POST` | `/auth/register` | Registrasi akun mahasiswa (`nim`, `name`, `email`, `password`, `phone`) | Publik |
| `POST` | `/auth/login` | Login dan mendapatkan token/data user (`email`, `password`) | Publik |
| `GET` | `/auth/me` | Mengambil profil user yang sedang login | Bearer Token |

---

### B. Laporan Lost & Found (CRUD)
| Method | Endpoint | Deskripsi | Auth |
| :--- | :--- | :--- | :--- |
| `GET` | `/reports` | Ambil daftar laporan (query opsional: `type=lost\|found`, `category`, `status`, `q`, `page`, `per_page`) | Publik |
| `GET` | `/reports/{id}` | Ambil detail laporan berdasarkan `id` | Publik |
| `POST` | `/reports` | Buat laporan baru (mendukung `multipart/form-data` untuk upload `image` + field hasil olahan ML Kit) | Bearer Token |
| `PUT` | `/reports/{id}` | Perbarui data atau status laporan (`open`, `matched`, `claimed`, `closed`) | Bearer Token (Pemilik/Admin) |
| `DELETE` | `/reports/{id}` | Hapus laporan berdasarkan `id` | Bearer Token (Pemilik/Admin) |

#### Contoh Request `POST /reports`
```json
{
  "report_type": "found",
  "title": "KTM Fakultas MIPA - Budi Santoso",
  "category": "identitas",
  "description": "Ditemukan di meja baca lantai 2 perpustakaan.",
  "location": "Perpustakaan Pusat Lt. 2",
  "event_date": "2026-12-10 14:30:00",
  "ocr_raw_text": "UNIVERSITAS LAMBUNG MANGKURAT\nNIM: 2311016210001\nNAMA: BUDI SANTOSO",
  "extracted_nim": "2311016210001",
  "extracted_owner_name": "BUDI SANTOSO",
  "keywords": "ktm,2311016210001,budi,santoso,mipa"
}
```

#### Contoh Response `POST /reports` (`201 Created`)
```json
{
  "success": true,
  "message": "Laporan berhasil dibuat",
  "data": {
    "id": 12,
    "report_type": "found",
    "title": "KTM Fakultas MIPA - Budi Santoso",
    "category": "identitas",
    "status": "open",
    "extracted_nim": "2311016210001",
    "matched_candidates_count": 1
  }
}
```

---

### C. Auto-Matching (Integrasi Hasil Olahan ML Kit)
| Method | Endpoint | Deskripsi | Auth |
| :--- | :--- | :--- | :--- |
| `GET` | `/reports/{id}/matches` | Mengambil daftar kandidat laporan berlawanan tipe (`lost` ↔ `found`) yang cocok berdasarkan `extracted_nim`, `extracted_owner_name`, atau irisan `keywords` | Publik |
| `GET` | `/matches/check` | Mengecek kecocokan baru untuk laporan *Lost* milik user (dipanggil oleh `workmanager` di background) | Bearer Token |

---

### D. Klaim Barang
| Method | Endpoint | Deskripsi | Auth |
| :--- | :--- | :--- | :--- |
| `POST` | `/reports/{id}/claims` | Mengajukan klaim barang dengan `proof_description` | Bearer Token |
| `GET` | `/reports/{id}/claims` | Melihat daftar pengajuan klaim pada suatu laporan | Bearer Token (Pemilik/Admin) |
| `PUT` | `/claims/{id}` | Menyetujui (`approved`) atau menolak (`rejected`) klaim; jika `approved`, status laporan otomatis menjadi `claimed` | Bearer Token (Pemilik/Admin) |
