# NovelKu — Manajemen Basis Data (MySQL 8) + REST API (FastAPI)

Sistem backend platform novel: pembaca menjelajah katalog, membaca chapter, mengelola reading list,
memberi rating/ulasan; penulis mengelola novel & chapter; admin menyetujui/menolak/menarik novel.

## Struktur folder

```
database/
  01_schema_seed.sql   -- drop/create tabel + seed data contoh
  02_functions.sql     -- UDF: Get_Role, Total_Chapter, Get_Rata_Rating, Total_Ulasan, Novel_Tersedia, Chapter_Tersedia
  04_views.sql         -- semua VIEW (termasuk View_Chapter_Aktif, View_Novel_Admin, View_User_Auth, View_Ulasan_Novel)
  03_procedures.sql    -- semua STORED PROCEDURE (lookup, akun, pembaca, penulis, admin)
  05_triggers.sql      -- trigger khusus SOFT DELETE parent->child (novel->chapter, chapter->reading_list.Last_chapter)
                       -- (validasi/pengecekan TIDAK lagi di trigger, semuanya di stored procedure)
  06_indexes.sql       -- index pendukung
  07_dcl.sql           -- user aplikasi 'Ferdi' + GRANT EXECUTE saja (least privilege)
main.py                -- entrypoint FastAPI: SEMUA route didaftarkan di sini (add_api_route) + GET /
auth.py                -- JWT HS256: create_access_token (sub, jti) + dependency get_current_token / get_current_user_id (Bearer), cek blacklist via CALL Is_Token_Revoked
db.py                  -- konfigurasi DB (.env) + helper: with_db, proc_one, proc_all, resolve_novel_id
schemas.py             -- model request body (Pydantic BaseModel) - tanpa email aktor
handlers/              -- FUNGSI polos tanpa dekorator route (seperti handlers/ di esport_api)
  akun.py              -- register, login, logout, profil
  katalog.py           -- katalog novel & chapter publik
  pembaca.py           -- reading list & rating/ulasan
  penulis.py           -- novel & chapter milik penulis
  admin.py             -- antrean pending, setujui, tolak, tarik
requirements.txt       -- dependensi Python
.env.example           -- contoh konfigurasi database + JWT_SECRET
```

## Urutan menjalankan SQL

Jalankan **berurutan** di MySQL (Database Client VS Code, DBeaver, phpMyAdmin, atau CLI):

1. `database/01_schema_seed.sql` *(DROP tabel lama + buat ulang + seed)*
2. `database/02_functions.sql`
3. `database/04_views.sql` *(VIEW harus dibuat sebelum PROCEDURE karena procedure memanggil VIEW)*
4. `database/03_procedures.sql`
5. `database/05_triggers.sql`
6. `database/06_indexes.sql`
7. `database/07_dcl.sql` *(membuat user `Ferdi` dan hak akses EXECUTE)*

> `01_schema_seed.sql` menghapus tabel yang ada di database `novelku`. Backup data lama bila perlu.
> Seed: novel #1 berstatus **Disetujui** (langsung tampil di katalog), novel #2 berstatus **Pending** (contoh antrean admin).

## Akun data contoh

Password disimpan sebagai SHA2-256 agar cocok dengan procedure `Login`.

| Role    | Email                 | Password   |
|---------|-----------------------|------------|
| Admin   | admin@novelku.com     | admin123   |
| Penulis | tereliye@penulis.com  | penulis123 |
| Penulis | radit@penulis.com     | penulis123 |
| Pembaca | ariel@gmail.com       | pembaca123 |
| Pembaca | ferdi@gmail.com       | pembaca123 |

## Pola keamanan (yang ditanyakan dosen)

- **User manusia / admin DB** memakai `root` hanya untuk menjalankan skrip DDL/DCL (VS Code Database Client).
- **Aplikasi (FastAPI)** memakai user `Ferdi` dari `.env`, yang **hanya punya `GRANT EXECUTE`** ke stored procedure.
  Tidak ada akses `SELECT`/`INSERT`/`UPDATE`/`DELETE` langsung ke tabel. Buktikan dengan:
  ```sql
  SHOW GRANTS FOR 'Ferdi'@'%';
  ```
- **Autentikasi JWT**: `POST /api/login` mengembalikan `access_token` (HS256, `sub` = `User_ID`,
  berlaku 1 jam / `expires_in: 3600`). Semua endpoint yang butuh identitas aktor
  (profil, reading-list, review, writer/*, admin/*) wajib header
  `Authorization: Bearer <token>`; tanpa/rusak/kedaluwarsa → **401**.
  Aktor diambil dari token (`sub`), **bukan** dari body/query.
- **Role tetap dicek di database (dua lapis)**:
  1. **Di API — RBAC dependency `require_role(role)`** (`auth.py`): role user diambil *terbaru* dari
     database lewat `CALL Get_User_Profil_By_ID(user_id)` (bukan dari claim JWT). Role tidak sesuai →
     **403** `{"detail":"Akses ditolak: endpoint ini hanya untuk role ..."}`. Dipakai di handler:
     `admin_only = require_role("Admin")`, `penulis_only = require_role("Penulis")`,
     `pembaca_only = require_role("Pembaca")`. Endpoint yang hanya butuh login (mis. profil) tetap
     memakai `get_current_user_id()`; logout memakai `get_current_token()`.
  2. **Di database**: procedure tetap memeriksa role lewat `View_User` sebagai lapisan pertahanan kedua.
- **Logout benar-benar mencabut token**: setiap token punya claim `jti` (unik). `POST /api/logout`
  memanggil procedure `Logout(jti, user_id, exp)` yang mencatat token ke tabel `revoked_token`
  (dibaca lewat `View_Revoked_Token`). Dependency `get_current_token` memanggil
  `Is_Token_Revoked(jti)` di setiap request; token yang sudah logout → **401 "Token sudah logout"**
  meski `exp` belum lewat. Token user lain / hasil login baru tidak terpengaruh.
- **Alur data ID**: user mengirim `judul_novel` (bukan ID angka), API memanggil procedure lookup
  (`Get_Novel_ID_By_Judul`) yang membaca dari VIEW (`View_Informasi_Novel`), lalu procedure bisnis.
- **Tidak ada kata `SELECT` di file Python mana pun (`main.py`, `handlers/*.py`, `db.py`)**: seluruh akses data memakai `CALL <procedure>`.
- **Semua pengecekan/validasi ada di STORED PROCEDURE** (role, status novel, duplikat, rating 1–5), bukan di trigger.
- **Penghapusan = SOFT DELETE** (kolom `Is_deleted` di `chapter` & `reading_list`, `Status='Dihapus'` di `novel`).
  Tidak ada perintah hapus langsung (`DELETE`) di procedure. Trigger hanya untuk "parent punya child":
  - `After_Update_Novel_SoftDelete_Child` → saat novel `Status='Dihapus'`, semua chapter-nya ditandai `Is_deleted=1`
    dan `reading_list.Last_chapter` milik chapter itu dikosongkan.
  - `After_Update_Chapter_SoftDelete_Child` → saat chapter di-soft delete, `reading_list.Last_chapter` dikosongkan.
  Semua view memfilter `Is_deleted = 0`.
- Semua procedure bisnis memakai `START TRANSACTION`, `COMMIT`, dan `EXIT HANDLER FOR SQLEXCEPTION` (`ROLLBACK` + `RESIGNAL`).
- Operasi tulis (`INSERT/UPDATE/DELETE`) dan baris lock (`SELECT ... FOR UPDATE`) memang harus menyentuh tabel;
  validasi/baca data memakai VIEW.

## Menjalankan REST API

1. Buat virtual environment dan install dependensi:
   ```bash
   python3 -m venv .venv
   source .venv/bin/activate
   pip install -r requirements.txt
   ```
2. Salin `.env.example` menjadi `.env`, lalu isi kredensial user aplikasi (hasil `07_dcl.sql`) dan `JWT_SECRET` (acak, minimal 32 byte):
   ```env
   DB_HOST=127.0.0.1
   DB_PORT=3306
   DB_NAME=novelku
   DB_USER=Ferdi
   DB_PASSWORD=Akmal123
   JWT_SECRET=<string acak >= 32 byte, mis. hasil: python3 -c "import secrets; print(secrets.token_hex(48))">
   ```
3. Jalankan server:
   ```bash
   uvicorn main:app --reload --port 8000
   ```
   Dokumentasi interaktif: `http://127.0.0.1:8000/docs`

**Cara pakai token di Postman:** login dulu → salin `access_token` → di request lain pilih tab
**Authorization** → type **Bearer Token** → tempel token. Tanpa token, endpoint terproteksi
mengembalikan `401 {"detail":"Token Bearer diperlukan"}`.

## Daftar Endpoint

> Kolom **Auth** = butuh `Authorization: Bearer <token>`.
> Aktor (pembaca / penulis / admin) selalu dari token, bukan dari body.

### Akun
| Method | Endpoint | Auth | Body / Query |
|---|---|---|---|
| `POST` | `/api/register` | - | `{"nama","email","password","role"}` (`role`: Penulis/Pembaca) |
| `POST` | `/api/login` | - | `{"email","password"}` → `access_token`, `token_type`, `expires_in`, `user` |
| `POST` | `/api/logout` | ✅ | - (cabut token yang sedang dipakai → token langsung tidak berlaku) |
| `GET` | `/api/users/profile` | ✅ | - (profil milik token) |

### Katalog & Chapter (publik)
| Method | Endpoint | Keterangan |
|---|---|---|
| `GET` | `/api/novels` | `?q=` opsional (cari judul/genre) |
| `GET` | `/api/novels/by-title/{judul}` | lookup ID via procedure + detail |
| `GET` | `/api/novels/{novel_id}` | detail novel |
| `GET` | `/api/novels/{novel_id}/chapters` | daftar chapter |
| `GET` | `/api/novels/{novel_id}/chapters/{nomor}` | baca isi chapter |
| `GET` | `/api/novels/{novel_id}/reviews` | daftar rating & ulasan |

### Pembaca (Auth ✅)
| Method | Endpoint | Body / Query |
|---|---|---|
| `POST` | `/api/reading-list` | body `{"judul_novel"}` / `{"novel_id"}` atau query `?judul_novel=` |
| `GET` | `/api/reading-list` | - |
| `PUT` | `/api/reading-list/status` | `{"judul_novel"` atau `"novel_id"`, `"status":"Dibaca"\|"Selesai baca"}` |
| `PUT` | `/api/reading-list/progress` | `{"judul_novel"` atau `"novel_id"`, `"nomor_chapter":2}` |
| `DELETE` | `/api/reading-list` | `?judul_novel=...` (atau `novel_id=`) — soft delete |
| `POST` | `/api/novels/{novel_id}/reviews` | `{"rating":1..5,"ulasan"}` |
| `PUT` | `/api/novels/{novel_id}/reviews` | `{"rating":1..5,"ulasan"}` — ubah ulasan sendiri |

### Penulis (Auth ✅)
| Method | Endpoint | Body / Query |
|---|---|---|
| `GET` | `/api/writer/novels` | - |
| `POST` | `/api/writer/novels` | `{"judul","sinopsis","genre","progress_status"}` |
| `PUT` | `/api/writer/novels/{novel_id}` | `{"judul","sinopsis","genre","progress_status"}` |
| `DELETE` | `/api/writer/novels/{novel_id}` | - |
| `GET` | `/api/writer/novels/{novel_id}/chapters` | - |
| `POST` | `/api/writer/novels/{novel_id}/chapters` | `{"nomor_chapter","judul","isi"}` |
| `PUT` | `/api/writer/chapters/{chapter_id}` | `{"judul","isi"}` |
| `DELETE` | `/api/writer/chapters/{chapter_id}` | - |
| `GET` | `/api/writer/novels/trash` | daftar novel terhapus (soft delete) milik penulis |
| `PATCH` | `/api/writer/novels/{novel_id}/restore` | pulihkan novel → status `Pending`, antre persetujuan Admin |
| `GET` | `/api/writer/novels/{novel_id}/chapters/trash` | daftar chapter terhapus pada novel milik penulis |
| `PATCH` | `/api/writer/chapters/{chapter_id}/restore` | pulihkan chapter (novel induk harus aktif dulu) |

> **Soft delete & restore:**
> -`DELETE /api/writer/novels/{id}` → status `Dihapus` (trigger ikut menandai semua chapter `Is_deleted=1`).
> - `PATCH .../restore` → novel kembali ke status **`Pending`** (antre ulang persetujuan Admin; `approved_by=NULL`). Chapter tetap terhapus, pulihkan satu per satu lewat `chapters/{chapter_id}/restore`, atau tambah ulang nomor chapter yang sama (otomatis mengaktifkan baris lama).
> - Restore chapter hanya boleh kalau novel induk tidak `Dihapus` (kalau masih di trash → 400 "Novel masih di tempat sampah, pulihkan novel terlebih dahulu").
> - PATCH per gambar referensi; endpoint update lain di proyek ini memakai `PUT` (kalau mau seragam, tinggal ganti `"PATCH"` → `"PUT"` di `main.py`).

### Admin (Auth ✅)
| Method | Endpoint | Body |
|---|---|---|
| `GET` | `/api/admin/novels/pending` | - |
| `POST` | `/api/admin/novels/{novel_id}/setujui` | - |
| `POST` | `/api/admin/novels/{novel_id}/tolak` | - |
| `POST` | `/api/admin/novels/{novel_id}/tarik` | - |

> `progress_status` novel: `On-going`, `Hiatus`, `Tamat`, `Drop`.
> Semua aksi tervalidasi role di procedure (Pembaca / Penulis / Admin) berdasarkan id aktor dari token.
> Tanpa/rusak token → **401**; token valid tapi role tidak berhak (mis. pembaca panggil `/api/admin/...`) → **403**.

## Contoh uji SQL langsung

```sql
CALL Login('ariel@gmail.com', 'pembaca123');
CALL Cari_Novel('Hero');
CALL Baca_Chapter(1, 1);
CALL Get_User_ID_By_Email('ariel@gmail.com');
CALL Get_Novel_ID_By_Judul('One Piece');
CALL Tambah_Reading_List(5, 2);
CALL Lihat_Reading_List(5);
CALL Update_Progres_Bacaan(5, 2, 1);
CALL Ubah_Status_Bacaan(5, 2, 'Selesai baca');
CALL Beri_Rating_Ulasan(5, 2, 4, 'Menarik');
CALL Upload_Novel(2, 'Judul Uji', 'Sinopsis uji', 'Drama', 'On-going');
CALL Daftar_Novel_Pending(1);
CALL Setujui_Novel(1, 2);

-- Logout / blacklist token
CALL Logout('jti-token-contoh', 4, DATE_ADD(NOW(), INTERVAL 1 HOUR));
CALL Is_Token_Revoked('jti-token-contoh');   -- 1 baris = token sudah dicabut
```
