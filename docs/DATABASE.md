# Desain Database — Aplikasi Lost & Found Kampus

Database relasional (MySQL / MariaDB) untuk menyimpan data pengguna, laporan barang hilang/temuan beserta hasil pengolahan Google ML Kit, dan riwayat klaim barang.

---

## 1. Entity Relationship (Ringkas)

```mermaid
erDiagram
    USERS ||--o{ REPORTS : "membuat"
    USERS ||--o{ CLAIMS : "mengajukan"
    REPORTS ||--o{ CLAIMS : "diklaim pada"

    USERS {
        int id PK
        varchar nim UK
        varchar name
        varchar email UK
        varchar password_hash
        varchar phone
        enum role
        datetime created_at
        datetime updated_at
    }

    REPORTS {
        int id PK
        int user_id FK
        enum report_type
        varchar title
        enum category
        text description
        varchar location
        datetime event_date
        varchar image_url
        text ocr_raw_text
        varchar extracted_nim
        varchar extracted_owner_name
        text keywords
        enum status
        datetime created_at
        datetime updated_at
    }

    CLAIMS {
        int id PK
        int report_id FK
        int claimer_id FK
        text proof_description
        enum status
        int verified_by FK
        datetime created_at
        datetime updated_at
    }
```

---

## 2. Struktur Tabel (SQL DDL)

### 2.1 Tabel `users`
Menyimpan akun mahasiswa/civitas dan petugas/admin.

```sql
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nim VARCHAR(30) NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    phone VARCHAR(20) NULL,
    role ENUM('mahasiswa', 'admin') NOT NULL DEFAULT 'mahasiswa',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);
```

### 2.2 Tabel `reports`
Menyimpan laporan *Lost* dan *Found*, termasuk hasil mentah OCR dan hasil olahan ML Kit (`extracted_nim`, `extracted_owner_name`, `keywords`) untuk kebutuhan pencarian dan *auto-matching*.

```sql
CREATE TABLE reports (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    report_type ENUM('lost', 'found') NOT NULL,
    title VARCHAR(150) NOT NULL,
    category ENUM('identitas', 'elektronik', 'buku_dokumen', 'aksesoris', 'lainnya') NOT NULL DEFAULT 'lainnya',
    description TEXT NULL,
    location VARCHAR(150) NOT NULL,
    event_date DATETIME NOT NULL,
    image_url VARCHAR(255) NULL,
    ocr_raw_text TEXT NULL,
    extracted_nim VARCHAR(30) NULL,
    extracted_owner_name VARCHAR(100) NULL,
    keywords TEXT NULL,
    status ENUM('open', 'matched', 'claimed', 'closed') NOT NULL DEFAULT 'open',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_reports_type_status (report_type, status),
    INDEX idx_reports_nim (extracted_nim),
    CONSTRAINT fk_reports_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
```

### 2.3 Tabel `claims`
Menyimpan pengajuan klaim barang oleh pemilik beserta status verifikasinya.

```sql
CREATE TABLE claims (
    id INT AUTO_INCREMENT PRIMARY KEY,
    report_id INT NOT NULL,
    claimer_id INT NOT NULL,
    proof_description TEXT NOT NULL,
    status ENUM('pending', 'approved', 'rejected') NOT NULL DEFAULT 'pending',
    verified_by INT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_claims_report FOREIGN KEY (report_id) REFERENCES reports(id) ON DELETE CASCADE,
    CONSTRAINT fk_claims_claimer FOREIGN KEY (claimer_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_claims_verifier FOREIGN KEY (verified_by) REFERENCES users(id) ON DELETE SET NULL
);
```
