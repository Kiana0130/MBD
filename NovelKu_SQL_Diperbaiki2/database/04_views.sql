USE novelku;

-- 1. Daftar novel yang sudah disetujui + info chapter dan rating
DROP VIEW IF EXISTS View_Informasi_Novel;

CREATE VIEW View_Informasi_Novel AS
SELECT
    n.id AS Novel_ID,
    n.Judul,
    u.Nama AS Penulis,
    n.Genre,
    n.Sinopsis,
    n.Progress_Status,
    Total_Chapter(n.id)   AS Total_Chapter,
    Get_Rata_Rating(n.id) AS Rata_Rata_Rating,
    Total_Ulasan(n.id)    AS Total_Ulasan,
    n.Update_at
FROM novel n
JOIN user u ON n.penulis_id = u.id
WHERE n.Status = 'Disetujui';

-- 2. Novel yang menunggu persetujuan (untuk Admin: setujui / tolak novel)
DROP VIEW IF EXISTS View_Novel_Pending;

CREATE VIEW View_Novel_Pending AS
SELECT
    n.id AS Novel_ID,
    n.Judul,
    u.Nama AS Penulis,
    n.Genre,
    n.Create_at
FROM novel n
JOIN user u ON n.penulis_id = u.id
WHERE n.Status = 'Pending';

-- 3. Reading list milik pembaca
DROP VIEW IF EXISTS View_Reading_List;

CREATE VIEW View_Reading_List AS
SELECT
    rl.Pembaca_id,
    u.Nama AS Pembaca,
    n.id   AS Novel_ID,
    n.Judul,
    rl.Status AS Status_Bacaan,
    n.Status AS Status_Novel,
    n.Progress_Status,
    rl.Last_chapter,
    c.Nomor_Chapter AS Nomor_Chapter_Terakhir,
    Total_Chapter(n.id) AS Total_Chapter
FROM reading_list rl
JOIN user  u ON rl.Pembaca_id = u.id
JOIN novel n ON rl.Novel_id   = n.id
LEFT JOIN chapter c ON c.id = rl.Last_chapter AND c.Novel_id = rl.Novel_id
WHERE rl.Is_deleted = 0;

-- 4. Rating dan ulasan tiap novel
DROP VIEW IF EXISTS View_Ulasan_Novel;
CREATE VIEW View_Ulasan_Novel AS
SELECT
    r.id AS Ulasan_ID,
    r.Pembaca_id,
    r.Novel_id AS Novel_ID,
    n.Judul,
    u.Nama AS Pembaca,
    r.Rating,
    r.Ulasan,
    r.Create_at
FROM rating_ulasan r
JOIN user  u ON r.Pembaca_id = u.id
JOIN novel n ON r.Novel_id   = n.id
WHERE n.Status = 'Disetujui';

-- 5. Data pengguna (tanpa password) untuk validasi role & profil
DROP VIEW IF EXISTS View_User;

CREATE VIEW View_User AS
SELECT
    u.id AS User_ID,
    u.Nama,
    u.Email,
    u.role,
    u.Create_at,
    (SELECT COUNT(*) FROM novel n
      WHERE n.penulis_id = u.id AND n.Status <> 'Dihapus') AS Total_Novel,
    (SELECT COUNT(*) FROM reading_list rl
      WHERE rl.Pembaca_id = u.id AND rl.Is_deleted = 0) AS Total_Reading_List
FROM user u;

select * from View_User;

-- 6. Kredensial login (khusus dipanggil procedure Login)
DROP VIEW IF EXISTS View_User_Auth;

CREATE VIEW View_User_Auth AS
SELECT
    u.id AS User_ID,
    u.Email,
    u.Password
FROM user u;

-- 7. Novel milik penulis (semua status kecuali Dihapus)
DROP VIEW IF EXISTS View_Novel_Penulis;

CREATE VIEW View_Novel_Penulis AS
SELECT
    n.penulis_id,
    n.id AS Novel_ID,
    n.Judul,
    n.Status,
    n.Progress_Status,
    Total_Chapter(n.id) AS Total_Chapter
FROM novel n
WHERE n.Status <> 'Dihapus';

-- 8. Chapter beserta pemilik novelnya
DROP VIEW IF EXISTS View_Chapter_Penulis;

CREATE VIEW View_Chapter_Penulis AS
SELECT
    n.penulis_id,
    c.Novel_id AS Novel_ID,
    c.id AS Chapter_ID,
    c.Nomor_Chapter,
    c.Judul
FROM chapter c
JOIN novel n ON n.id = c.Novel_id
WHERE n.Status <> 'Dihapus' AND c.Is_deleted = 0;

-- 9. Bacaan pembaca (ringkas)
DROP VIEW IF EXISTS View_Bacaan_Pembaca;

CREATE VIEW View_Bacaan_Pembaca AS
SELECT
    rl.Pembaca_id,
    n.id AS Novel_ID,
    n.Judul,
    rl.Status AS Status_Bacaan,
    n.Status AS Status_Novel
FROM reading_list rl
JOIN novel n ON n.id = rl.Novel_id
WHERE rl.Is_deleted = 0;

-- 10. Chapter aktif dari novel yang sudah disetujui (untuk pembaca)
DROP VIEW IF EXISTS View_Chapter_Aktif;

CREATE VIEW View_Chapter_Aktif AS
SELECT
    c.id AS Chapter_ID,
    c.Novel_id AS Novel_ID,
    n.Judul AS Judul_Novel,
    c.Nomor_Chapter,
    c.Judul AS Judul_Chapter,
    c.Isi,
    c.Create_at
FROM chapter c
JOIN novel n ON n.id = c.Novel_id
WHERE n.Status = 'Disetujui' AND c.Is_deleted = 0;

select * from View_Chapter_Aktif;

-- 12. Token yang sudah di-logout (blacklist JWT) untuk procedure Is_Token_Revoked
DROP VIEW IF EXISTS View_Revoked_Token;

CREATE VIEW View_Revoked_Token AS
SELECT
    rt.id AS Revoked_ID,
    rt.JTI,
    rt.User_id AS User_ID,
    u.Nama,
    rt.Revoked_at,
    rt.Expired_at
FROM revoked_token rt
JOIN user u ON u.id = rt.User_id;

-- 11. Semua novel untuk admin (termasuk yang Ditolak/Dihapus)
DROP VIEW IF EXISTS View_Novel_Admin;

CREATE VIEW View_Novel_Admin AS
SELECT
    n.id AS Novel_ID,
    n.Judul,
    u.Nama AS Penulis,
    n.Genre,
    n.Status,
    n.Progress_Status,
    n.approved_by,
    n.Create_at,
    n.Update_at
FROM novel n
JOIN user u ON n.penulis_id = u.id;

-- 13. Tempat sampah novel (soft delete: Status = 'Dihapus') milik penulis
DROP VIEW IF EXISTS View_Novel_Sampah;

CREATE VIEW View_Novel_Sampah AS
SELECT
    n.id AS Novel_ID,
    n.penulis_id,
    u.Nama AS Penulis,
    n.Judul,
    n.Genre,
    n.Sinopsis,
    n.Progress_Status,
    (SELECT COUNT(*) FROM chapter c
      WHERE c.Novel_id = n.id AND c.Is_deleted = 1) AS Total_Chapter_Terhapus,
    n.Update_at
FROM novel n
JOIN user u ON n.penulis_id = u.id
WHERE n.Status = 'Dihapus';

-- 14. Tempat sampah chapter (soft delete: Is_deleted = 1) milik penulis
DROP VIEW IF EXISTS View_Chapter_Sampah;

CREATE VIEW View_Chapter_Sampah AS
SELECT
    c.id AS Chapter_ID,
    c.Novel_id AS Novel_ID,
    n.Judul AS Judul_Novel,
    n.penulis_id,
    c.Nomor_Chapter,
    c.Judul,
    c.Update_at
FROM chapter c
JOIN novel n ON n.id = c.Novel_id
WHERE c.Is_deleted = 1;