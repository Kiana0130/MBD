-- Active: 1797765041311@@127.0.0.1@3306@novelku
USE novelku;
SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;
DELIMITER $$

-- ================================================================
-- LOOKUP PROCEDURES : Membantu User/Klien Mencari ID lewat VIEW
-- ================================================================

-- 1. Cari ID User berdasarkan Email dari View_User
DROP PROCEDURE IF EXISTS Get_User_ID_By_Email$$
CREATE PROCEDURE Get_User_ID_By_Email(
    IN p_email VARCHAR(200)
)
BEGIN
    SELECT User_ID
    FROM View_User
    WHERE Email = p_email
    LIMIT 1;
END$$

call Get_User_ID_By_Email("ariel@gmail.com");

-- 2. Cari ID Novel berdasarkan Judul dari View Katalog Novel Aktif
DROP PROCEDURE IF EXISTS Get_Novel_ID_By_Judul$$
CREATE PROCEDURE Get_Novel_ID_By_Judul(
    IN p_judul VARCHAR(200)
)
BEGIN
    SELECT Novel_ID
    FROM View_Informasi_Novel
    WHERE Judul = p_judul
    LIMIT 1;
END$$

call Get_Novel_ID_By_Judul("I Was Caught up in a Hero Summoning, but That World Is at Peace");

-- 2b. Detail Novel berdasarkan ID dari View Katalog Novel Aktif
DROP PROCEDURE IF EXISTS Detail_Novel$$
CREATE PROCEDURE Detail_Novel(
    IN p_novel_id INT
)
BEGIN
    SELECT Novel_ID, Judul, Penulis, Genre, Sinopsis, Progress_Status,
           Total_Chapter, Rata_Rata_Rating, Total_Ulasan, Update_at
    FROM View_Informasi_Novel
    WHERE Novel_ID = p_novel_id;
END$$

call Detail_Novel(1);

-- 3. Cari ID Chapter berdasarkan Novel ID dan Nomor Chapter dari View
DROP PROCEDURE IF EXISTS Get_Chapter_ID$$
CREATE PROCEDURE Get_Chapter_ID(
    IN p_novel_id INT,
    IN p_nomor_chapter INT
)
BEGIN
    SELECT Chapter_ID
    FROM View_Chapter_Aktif
    WHERE Novel_ID = p_novel_id AND Nomor_Chapter = p_nomor_chapter
    LIMIT 1;
END$$

call Get_Chapter_ID(1, 2);

-- 4. Profil user berdasarkan Email dari View_User
DROP PROCEDURE IF EXISTS Get_User_Profil_By_Email$$
CREATE PROCEDURE Get_User_Profil_By_Email(
    IN p_email VARCHAR(200)
)
BEGIN
    SELECT User_ID, Nama, Email, role, Create_at, Total_Novel, Total_Reading_List
    FROM View_User
    WHERE Email = p_email
    LIMIT 1;
END$$

call Get_User_Profil_By_Email("ariel@gmail.com");

-- 4b. Profil user berdasarkan ID dari View_User (dipakai token JWT)
DROP PROCEDURE IF EXISTS Get_User_Profil_By_ID$$
CREATE PROCEDURE Get_User_Profil_By_ID(
    IN p_user_id INT
)
BEGIN
    SELECT User_ID, Nama, Email, role, Create_at, Total_Novel, Total_Reading_List
    FROM View_User
    WHERE User_ID = p_user_id
    LIMIT 1;
END$$

call Get_User_Profil_By_ID(3);

-- ================================================================
-- AKUN : Register, Login
-- ================================================================

DROP PROCEDURE IF EXISTS Register$$
CREATE PROCEDURE Register(
    IN p_nama VARCHAR(100),
    IN p_email VARCHAR(200),
    IN p_password VARCHAR(255),
    IN p_role VARCHAR(20)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF p_nama IS NULL OR TRIM(p_nama) = '' OR p_email IS NULL OR TRIM(p_email) = ''
       OR p_password IS NULL OR p_password = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Nama, email, dan password wajib diisi';
    END IF;

    -- Admin tidak boleh mendaftar sendiri
    IF p_role IS NULL OR p_role NOT IN ('Penulis', 'Pembaca') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Role hanya boleh Penulis atau Pembaca';
    END IF;

    -- Pengecekan duplikasi email memanfaatkan View_User
    IF EXISTS (SELECT 1 FROM View_User WHERE Email = p_email) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Email sudah terdaftar';
    END IF;

    INSERT INTO user (Nama, Email, Password, role)
    VALUES (p_nama, p_email, SHA2(p_password, 256), p_role);

    SELECT LAST_INSERT_ID() AS User_ID, 'Register berhasil' AS Pesan;
    COMMIT;
END$$

call Register('Ariel', 'ariel@gmail.com', 'password123', 'Pembaca');

DROP PROCEDURE IF EXISTS Login$$
CREATE PROCEDURE Login(
    IN p_email VARCHAR(200),
    IN p_password VARCHAR(255)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Verifikasi kredensial lewat View_User_Auth
    IF NOT EXISTS (SELECT 1 FROM View_User_Auth
                   WHERE Email = p_email AND Password = SHA2(p_password, 256)) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Email atau password salah';
    END IF;

    -- Mengambil data user dari View_User
    SELECT User_ID, Nama, Email, role
    FROM View_User
    WHERE Email = p_email;
    COMMIT;
END$$

call login('ariel@gmail.com', 'pembaca123');

-- Logout
DROP PROCEDURE IF EXISTS Logout$$
CREATE PROCEDURE Logout(
    IN p_jti VARCHAR(64),
    IN p_user_id INT,
    IN p_expired_at DATETIME
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_user_id FOR UPDATE;

    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_user_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pengguna tidak ditemukan';
    END IF;

    IF p_jti IS NULL OR TRIM(p_jti) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Token tidak valid';
    END IF;

    -- Lewat View_Revoked_Token: kalau token sudah tercatat, tidak perlu insert lagi
    IF NOT EXISTS (SELECT 1 FROM View_Revoked_Token WHERE JTI = p_jti) THEN
        INSERT INTO revoked_token (JTI, User_id, Expired_at)
        VALUES (p_jti, p_user_id,
                COALESCE(p_expired_at, DATE_ADD(NOW(), INTERVAL 1 HOUR)));
    END IF;

    SELECT User_ID, Nama, 'Logout berhasil' AS Pesan
    FROM View_User
    WHERE User_ID = p_user_id;
    COMMIT;
END$$

call Logout('some-jti-value', 3, '2024-06-30 12:00:00');

-- Cek apakah token (JTI) sudah di-logout. Baris ada = sudah dicabut.
DROP PROCEDURE IF EXISTS Is_Token_Revoked$$
CREATE PROCEDURE Is_Token_Revoked(IN p_jti VARCHAR(64))
BEGIN
    SELECT JTI, User_ID, Revoked_at, Expired_at
    FROM View_Revoked_Token
    WHERE JTI = p_jti
    LIMIT 1;
END$$

call Is_Token_Revoked('some-jti-value');

-- ================================================================
-- PEMBACA : Cari novel, Daftar novel, Baca chapter
-- ================================================================

DROP PROCEDURE IF EXISTS Cari_Novel$$
CREATE PROCEDURE Cari_Novel(IN p_keyword VARCHAR(100))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT Novel_ID, Judul, Penulis, Genre, Sinopsis, Progress_Status,
           Total_Chapter, Rata_Rata_Rating, Total_Ulasan, Update_at
    FROM View_Informasi_Novel
    WHERE Judul LIKE CONCAT('%', p_keyword, '%')
       OR Genre LIKE CONCAT('%', p_keyword, '%')
    ORDER BY Novel_ID;
    COMMIT;
END$$

call Cari_Novel('I Was Caught up in a Hero Summoning, but That World Is at Peace');

DROP PROCEDURE IF EXISTS Daftar_Novel$$
CREATE PROCEDURE Daftar_Novel()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT Novel_ID, Judul, Penulis, Genre, Sinopsis, Progress_Status,
           Total_Chapter, Rata_Rata_Rating, Total_Ulasan, Update_at
    FROM View_Informasi_Novel
    ORDER BY Novel_ID;
    COMMIT;
END$$

call Daftar_Novel();

DROP PROCEDURE IF EXISTS Baca_Chapter$$
CREATE PROCEDURE Baca_Chapter(
    IN p_novel_id INT,
    IN p_nomor_chapter INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Validasi ketersediaan chapter aktif menggunakan View_Chapter_Aktif
    IF NOT EXISTS (SELECT 1 FROM View_Chapter_Aktif
                   WHERE Novel_ID = p_novel_id AND Nomor_Chapter = p_nomor_chapter) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Chapter tidak ditemukan atau novel belum disetujui';
    END IF;

    -- Mengambil isi bacaan dari View_Chapter_Aktif
    SELECT Chapter_ID, Judul_Novel, Nomor_Chapter, Judul_Chapter, Isi
    FROM View_Chapter_Aktif
    WHERE Novel_ID = p_novel_id AND Nomor_Chapter = p_nomor_chapter;
    COMMIT;
END$$

call Baca_Chapter (1, 2);

DROP PROCEDURE IF EXISTS Daftar_Chapter$$
CREATE PROCEDURE Daftar_Chapter(
    IN p_novel_id INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT Chapter_ID, Nomor_Chapter, Judul_Chapter AS Judul
    FROM View_Chapter_Aktif
    WHERE Novel_ID = p_novel_id
    ORDER BY Nomor_Chapter;
    COMMIT;
END$$

call Daftar_Chapter(1);

-- ================================================================
-- PEMBACA : Reading list, Rating & ulasan
-- ================================================================

DROP PROCEDURE IF EXISTS Tambah_Reading_List$$
CREATE PROCEDURE Tambah_Reading_List(
    IN p_pembaca_id INT,
    IN p_novel_id INT
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_pembaca_id FOR UPDATE;

    -- Validasi role pembaca menggunakan View_User
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_pembaca_id AND role = 'Pembaca') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Pembaca';
    END IF;

    SET v_lock = NULL;
    SELECT id INTO v_lock FROM novel WHERE id = p_novel_id FOR UPDATE;

    -- Validasi ketersediaan novel langsung lewat View_Informasi_Novel
    IF NOT EXISTS (SELECT 1 FROM View_Informasi_Novel WHERE Novel_ID = p_novel_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Novel tidak tersedia untuk pembaca';
    END IF;

    -- Validasi duplikasi reading list menggunakan View_Reading_List (hanya baris aktif)
    IF EXISTS (SELECT 1 FROM View_Reading_List
               WHERE Pembaca_id = p_pembaca_id AND Novel_ID = p_novel_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Novel sudah ada di reading list';
    END IF;

    -- Kalau dulu pernah dihapus (soft delete): aktifkan lagi barisnya (UNIQUE Pembaca_id+Novel_id)
    IF EXISTS (SELECT 1 FROM reading_list
               WHERE Pembaca_id = p_pembaca_id AND Novel_id = p_novel_id AND Is_deleted = 1) THEN
        UPDATE reading_list
        SET Is_deleted = 0, Status = 'Dibaca', Last_chapter = NULL
        WHERE Pembaca_id = p_pembaca_id AND Novel_id = p_novel_id;
    ELSE
        INSERT INTO reading_list (Pembaca_id, Novel_id, Status)
        VALUES (p_pembaca_id, p_novel_id, 'Dibaca');
    END IF;

    SELECT Novel_ID, Total_Chapter, Rata_Rata_Rating,
           'Novel ditambahkan ke reading list' AS Pesan
    FROM View_Informasi_Novel
    WHERE Novel_ID = p_novel_id;
    COMMIT;
END$$

call Tambah_Reading_List(5, 2);


DROP PROCEDURE IF EXISTS Lihat_Reading_List$$
CREATE PROCEDURE Lihat_Reading_List(IN p_pembaca_id INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_pembaca_id AND role = 'Pembaca') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Pembaca';
    END IF;

    SELECT Novel_ID, Judul, Status_Bacaan, Status_Novel, Nomor_Chapter_Terakhir, Total_Chapter
    FROM View_Reading_List
    WHERE Pembaca_id = p_pembaca_id;
END$$

call Lihat_Reading_List(4);
call Lihat_Reading_List(5);

DROP PROCEDURE IF EXISTS Ubah_Status_Bacaan$$
CREATE PROCEDURE Ubah_Status_Bacaan(
    IN p_pembaca_id INT,
    IN p_novel_id INT,
    IN p_status VARCHAR(20)
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_pembaca_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_pembaca_id AND role = 'Pembaca') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Pembaca';
    END IF;

    SET v_lock = NULL;
    SELECT id INTO v_lock FROM novel WHERE id = p_novel_id FOR UPDATE;

    IF NOT EXISTS (SELECT 1 FROM View_Informasi_Novel WHERE Novel_ID = p_novel_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Novel tidak tersedia untuk pembaca';
    END IF;

    IF p_status IS NULL OR p_status NOT IN ('Dibaca', 'Selesai baca') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Status harus Dibaca atau Selesai baca';
    END IF;

    -- Validasi keberadaan di reading list lewat View_Reading_List
    IF NOT EXISTS (SELECT 1 FROM View_Reading_List
                   WHERE Pembaca_id = p_pembaca_id AND Novel_ID = p_novel_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Novel tidak ada di reading list';
    END IF;

    UPDATE reading_list
    SET Status = p_status
    WHERE Pembaca_id = p_pembaca_id AND Novel_id = p_novel_id AND Is_deleted = 0;

    SELECT Novel_ID, Judul, Status_Bacaan
    FROM View_Reading_List
    WHERE Pembaca_id = p_pembaca_id AND Novel_ID = p_novel_id;
    COMMIT;
END$$

call Ubah_Status_Bacaan(4, 1, 'Dibaca');

DROP PROCEDURE IF EXISTS Update_Progres_Bacaan$$
CREATE PROCEDURE Update_Progres_Bacaan(
    IN p_pembaca_id INT,
    IN p_novel_id INT,
    IN p_nomor_chapter INT
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE v_chapter_id INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_pembaca_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_pembaca_id AND role = 'Pembaca') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Pembaca';
    END IF;

    SET v_lock = NULL;
    SELECT id INTO v_lock FROM novel WHERE id = p_novel_id FOR UPDATE;

    IF NOT EXISTS (SELECT 1 FROM View_Informasi_Novel WHERE Novel_ID = p_novel_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Novel tidak tersedia untuk pembaca';
    END IF;

    -- Validasi novel ada di reading list pembaca
    IF NOT EXISTS (SELECT 1 FROM View_Reading_List
                   WHERE Pembaca_id = p_pembaca_id AND Novel_ID = p_novel_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Novel tidak ada di reading list';
    END IF;

    -- Cari ID chapter dari View_Chapter_Aktif
    SELECT Chapter_ID INTO v_chapter_id
    FROM View_Chapter_Aktif
    WHERE Novel_ID = p_novel_id AND Nomor_Chapter = p_nomor_chapter
    LIMIT 1;

    IF v_chapter_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Chapter tidak ditemukan pada novel ini';
    END IF;

    UPDATE reading_list
    SET Last_chapter = v_chapter_id
    WHERE Pembaca_id = p_pembaca_id AND Novel_id = p_novel_id AND Is_deleted = 0;

    SELECT Novel_ID, Judul, Nomor_Chapter_Terakhir, Status_Bacaan, Total_Chapter
    FROM View_Reading_List
    WHERE Pembaca_id = p_pembaca_id AND Novel_ID = p_novel_id;
    COMMIT;
END$$

call Update_Progres_Bacaan(4, 1, 2);

DROP PROCEDURE IF EXISTS Hapus_Reading_List$$
CREATE PROCEDURE Hapus_Reading_List(
    IN p_pembaca_id INT,
    IN p_novel_id INT
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_pembaca_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_pembaca_id AND role = 'Pembaca') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Pembaca';
    END IF;

    SET v_lock = NULL;
    SELECT id INTO v_lock FROM novel WHERE id = p_novel_id FOR UPDATE;

    -- Validasi keberadaan di reading list lewat View_Reading_List
    IF NOT EXISTS (SELECT 1 FROM View_Reading_List
                   WHERE Pembaca_id = p_pembaca_id AND Novel_ID = p_novel_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Novel tidak ada di reading list';
    END IF;

    -- Soft delete: baris TIDAK dihapus (tanpa perintah hapus langsung), hanya ditandai Is_deleted
    UPDATE reading_list
    SET Is_deleted = 1
    WHERE Pembaca_id = p_pembaca_id AND Novel_id = p_novel_id AND Is_deleted = 0;

    SELECT 'Novel dihapus dari reading list' AS Pesan;
    COMMIT;
END$$

call Hapus_Reading_List(4, 2);

DROP PROCEDURE IF EXISTS Beri_Rating_Ulasan$$
CREATE PROCEDURE Beri_Rating_Ulasan(
    IN p_pembaca_id INT,
    IN p_novel_id INT,
    IN p_rating INT,
    IN p_ulasan TEXT
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_pembaca_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_pembaca_id AND role = 'Pembaca') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Pembaca';
    END IF;

    SET v_lock = NULL;
    SELECT id INTO v_lock FROM novel WHERE id = p_novel_id FOR UPDATE;

    -- Validasi ketersediaan novel lewat View_Informasi_Novel
    IF NOT EXISTS (SELECT 1 FROM View_Informasi_Novel WHERE Novel_ID = p_novel_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Novel tidak tersedia untuk pembaca';
    END IF;

    IF p_rating IS NULL OR p_rating < 1 OR p_rating > 5 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Rating harus bernilai 1 sampai 5';
    END IF;

    -- Cek apakah sudah pernah memberi rating lewat View_Ulasan_Novel
    IF EXISTS (SELECT 1 FROM View_Ulasan_Novel
               WHERE Pembaca_id = p_pembaca_id AND Novel_ID = p_novel_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Anda sudah memberi rating untuk novel ini';
    END IF;

    INSERT INTO rating_ulasan (Pembaca_id, Novel_id, Rating, Ulasan)
    VALUES (p_pembaca_id, p_novel_id, p_rating, p_ulasan);

    -- Tampilkan ringkasan novel terbaru dari View_Informasi_Novel
    SELECT Novel_ID, Rata_Rata_Rating, Total_Ulasan
    FROM View_Informasi_Novel
    WHERE Novel_ID = p_novel_id;
    COMMIT;
END$$

call Beri_Rating_Ulasan(4, 2, 5, 'Novel ini sangat menarik dan menginspirasi!');

-- Ubah rating & ulasan milik pembaca sendiri (1 pembaca = 1 ulasan per novel)
DROP PROCEDURE IF EXISTS Ubah_Rating_Ulasan$$
CREATE PROCEDURE Ubah_Rating_Ulasan(
    IN p_pembaca_id INT,
    IN p_novel_id INT,
    IN p_rating INT,
    IN p_ulasan TEXT
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_pembaca_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_pembaca_id AND role = 'Pembaca') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Pembaca';
    END IF;

    SET v_lock = NULL;
    SELECT id INTO v_lock FROM novel WHERE id = p_novel_id FOR UPDATE;

    IF NOT EXISTS (SELECT 1 FROM View_Informasi_Novel WHERE Novel_ID = p_novel_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Novel tidak tersedia untuk pembaca';
    END IF;

    IF p_rating IS NULL OR p_rating < 1 OR p_rating > 5 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Rating harus bernilai 1 sampai 5';
    END IF;

    -- Harus sudah pernah memberi rating (baris ulasan milik sendiri ada di view)
    IF NOT EXISTS (SELECT 1 FROM View_Ulasan_Novel
                   WHERE Pembaca_id = p_pembaca_id AND Novel_ID = p_novel_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Anda belum memberi rating untuk novel ini';
    END IF;

    UPDATE rating_ulasan
    SET Rating = p_rating, Ulasan = p_ulasan
    WHERE Pembaca_id = p_pembaca_id AND Novel_id = p_novel_id;

    SELECT Novel_ID, Rata_Rata_Rating, Total_Ulasan
    FROM View_Informasi_Novel
    WHERE Novel_ID = p_novel_id;
    COMMIT;
END$$

call Ubah_Rating_Ulasan(4, 2, 4, 'Rating diubah menjadi 4, tetap menarik!');

DROP PROCEDURE IF EXISTS Lihat_Ulasan_Novel$$
CREATE PROCEDURE Lihat_Ulasan_Novel(
    IN p_novel_id INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT Pembaca, Rating, Ulasan, Create_at
    FROM View_Ulasan_Novel
    WHERE Novel_ID = p_novel_id
    ORDER BY Create_at DESC;
    COMMIT;
END$$

call Lihat_Ulasan_Novel(2);

-- ================================================================
-- PENULIS : Novel (upload, edit, hapus)
-- ================================================================

DROP PROCEDURE IF EXISTS Upload_Novel$$
CREATE PROCEDURE Upload_Novel(
    IN p_penulis_id INT,
    IN p_judul VARCHAR(100),
    IN p_sinopsis TEXT,
    IN p_genre VARCHAR(50),
    IN p_progress_status VARCHAR(20)
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_penulis_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_penulis_id AND role = 'Penulis') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Penulis';
    END IF;

    IF p_progress_status IS NULL OR p_progress_status NOT IN ('On-going', 'Hiatus', 'Tamat', 'Drop') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Progress novel tidak valid';
    END IF;

    IF p_judul IS NULL OR TRIM(p_judul) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Judul novel wajib diisi';
    END IF;

    -- Status otomatis 'Pending' sampai disetujui Admin
    INSERT INTO novel (penulis_id, Judul, Sinopsis, Genre, Progress_Status)
    VALUES (p_penulis_id, TRIM(p_judul), p_sinopsis, p_genre, p_progress_status);

    SELECT LAST_INSERT_ID() AS Novel_ID,
           'Novel berhasil diupload, menunggu persetujuan Admin' AS Pesan;
    COMMIT;
END$$

call Upload_Novel(2, 'Naruto', 'Novel Hebat', 'Action', 'On-going');

DROP PROCEDURE IF EXISTS Edit_Novel$$
CREATE PROCEDURE Edit_Novel(
    IN p_penulis_id INT,
    IN p_novel_id INT,
    IN p_judul VARCHAR(100),
    IN p_sinopsis TEXT,
    IN p_genre VARCHAR(50),
    IN p_progress_status VARCHAR(20)
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_penulis_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_penulis_id AND role = 'Penulis') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Penulis';
    END IF;

    SET v_lock = NULL;
    SELECT id INTO v_lock FROM novel WHERE id = p_novel_id FOR UPDATE;

    -- Validasi kepemilikan novel lewat View_Novel_Penulis
    IF NOT EXISTS (SELECT 1 FROM View_Novel_Penulis
                   WHERE Novel_ID = p_novel_id AND penulis_id = p_penulis_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Novel tidak ditemukan atau bukan milik Anda';
    END IF;

    IF p_progress_status IS NULL OR p_progress_status NOT IN ('On-going', 'Hiatus', 'Tamat', 'Drop') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Progress novel tidak valid';
    END IF;

    IF p_judul IS NULL OR TRIM(p_judul) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Judul novel wajib diisi';
    END IF;

    UPDATE novel
    SET Judul = TRIM(p_judul),
        Sinopsis = p_sinopsis,
        Genre = p_genre,
        Progress_Status = p_progress_status,
        Status = 'Pending', approved_by = NULL
    WHERE id = p_novel_id;

    -- Mengembalikan data terkini dari View_Novel_Penulis
    SELECT Novel_ID, Judul, Status, Progress_Status, Total_Chapter
    FROM View_Novel_Penulis
    WHERE Novel_ID = p_novel_id;
    COMMIT;
END$$

call Edit_Novel(2, 3, 'Naruto Shippuden', 'Novel Hebat dan Seru', 'Action', 'On-going');

DROP PROCEDURE IF EXISTS Hapus_Novel$$
CREATE PROCEDURE Hapus_Novel(
    IN p_penulis_id INT,
    IN p_novel_id INT
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_penulis_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_penulis_id AND role = 'Penulis') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Penulis';
    END IF;

    SET v_lock = NULL;
    SELECT id INTO v_lock FROM novel WHERE id = p_novel_id FOR UPDATE;

    -- Validasi kepemilikan novel lewat View_Novel_Penulis
    IF NOT EXISTS (SELECT 1 FROM View_Novel_Penulis
                   WHERE Novel_ID = p_novel_id AND penulis_id = p_penulis_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Novel tidak ditemukan atau bukan milik Anda';
    END IF;

    UPDATE novel
    SET Status = 'Dihapus', approved_by = NULL
    WHERE id = p_novel_id;

    SELECT p_novel_id AS Novel_ID, 'Novel berhasil dihapus' AS Pesan;
    COMMIT;
END$$

call Hapus_Novel(2, 3);

-- ================================================================
-- PENULIS : Chapter (upload, edit, hapus)
-- ================================================================

DROP PROCEDURE IF EXISTS Upload_Chapter$$
CREATE PROCEDURE Upload_Chapter(
    IN p_penulis_id INT,
    IN p_novel_id INT,
    IN p_nomor_chapter INT,
    IN p_judul VARCHAR(100),
    IN p_isi TEXT
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE v_chapter_id INT DEFAULT NULL;
    DECLARE v_deleted_id INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_penulis_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_penulis_id AND role = 'Penulis') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Penulis';
    END IF;

    SET v_lock = NULL;
    SELECT id INTO v_lock FROM novel WHERE id = p_novel_id FOR UPDATE;

    -- Validasi novel adalah milik penulis lewat View_Novel_Penulis
    IF NOT EXISTS (SELECT 1 FROM View_Novel_Penulis
                   WHERE Novel_ID = p_novel_id AND penulis_id = p_penulis_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Novel tidak ditemukan atau bukan milik Anda';
    END IF;

    IF p_nomor_chapter IS NULL OR p_nomor_chapter <= 0
       OR p_judul IS NULL OR TRIM(p_judul) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Nomor dan judul chapter wajib diisi dengan benar';
    END IF;

    -- Validasi nomor chapter belum ada lewat View_Chapter_Penulis (hanya chapter aktif)
    IF EXISTS (SELECT 1 FROM View_Chapter_Penulis
               WHERE Novel_ID = p_novel_id AND Nomor_Chapter = p_nomor_chapter) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Nomor chapter sudah digunakan pada novel ini';
    END IF;

    -- Kalau nomor itu pernah di-soft delete: pakai baris lama (UNIQUE Novel_id+Nomor_Chapter), aktifkan lagi
    SELECT id INTO v_deleted_id
    FROM chapter
    WHERE Novel_id = p_novel_id AND Nomor_Chapter = p_nomor_chapter AND Is_deleted = 1
    LIMIT 1;

    IF v_deleted_id IS NOT NULL THEN
        UPDATE chapter
        SET Judul = TRIM(p_judul), Isi = p_isi, Is_deleted = 0
        WHERE id = v_deleted_id;
        SET v_chapter_id = v_deleted_id;
    ELSE
        INSERT INTO chapter (Novel_id, Nomor_Chapter, Judul, Isi)
        VALUES (p_novel_id, p_nomor_chapter, TRIM(p_judul), p_isi);
        SET v_chapter_id = LAST_INSERT_ID();
    END IF;

    SELECT v_chapter_id AS Chapter_ID,
           (SELECT Total_Chapter FROM View_Novel_Penulis WHERE Novel_ID = p_novel_id) AS Total_Chapter,
           'Chapter berhasil diupload' AS Pesan;
    COMMIT;
END$$

call Upload_Chapter(2, 3, 1, 'Namaku Uzumaki Naruto', 'Di desa Konoha, aku lahir sebagai ninja...');

DROP PROCEDURE IF EXISTS Edit_Chapter$$
CREATE PROCEDURE Edit_Chapter(
    IN p_penulis_id INT,
    IN p_chapter_id INT,
    IN p_judul VARCHAR(100),
    IN p_isi TEXT
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_penulis_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_penulis_id AND role = 'Penulis') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Penulis';
    END IF;

    SET v_lock = NULL;
    SELECT c.id INTO v_lock FROM chapter c JOIN novel n ON n.id = c.Novel_id
    WHERE c.id = p_chapter_id FOR UPDATE;

    -- Validasi kepemilikan chapter lewat View_Chapter_Penulis
    IF NOT EXISTS (SELECT 1 FROM View_Chapter_Penulis
                   WHERE Chapter_ID = p_chapter_id AND penulis_id = p_penulis_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Chapter tidak ditemukan atau bukan milik Anda';
    END IF;

    IF p_judul IS NULL OR TRIM(p_judul) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Judul chapter wajib diisi';
    END IF;

    UPDATE chapter
    SET Judul = TRIM(p_judul),
        Isi = p_isi
    WHERE id = p_chapter_id AND Is_deleted = 0;

    SELECT Chapter_ID, Novel_ID, Nomor_Chapter, Judul
    FROM View_Chapter_Penulis
    WHERE Chapter_ID = p_chapter_id;
    COMMIT;
END$$

call Edit_Chapter(2, 4, 'Namaku Uzumaki Naruto - Revisi', 'Di desa Konoha, aku lahir sebagai ninja yang hebat. Ayahkku adalah Hokage, dan aku ingin menjadi seperti dia...');

DROP PROCEDURE IF EXISTS Hapus_Chapter$$
CREATE PROCEDURE Hapus_Chapter(
    IN p_penulis_id INT,
    IN p_chapter_id INT
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE v_novel_id INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_penulis_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_penulis_id AND role = 'Penulis') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Penulis';
    END IF;

    SET v_lock = NULL;
    SELECT c.id INTO v_lock FROM chapter c JOIN novel n ON n.id = c.Novel_id
    WHERE c.id = p_chapter_id FOR UPDATE;

    -- Validasi kepemilikan chapter lewat View_Chapter_Penulis
    IF NOT EXISTS (SELECT 1 FROM View_Chapter_Penulis
                   WHERE Chapter_ID = p_chapter_id AND penulis_id = p_penulis_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Chapter tidak ditemukan atau bukan milik Anda';
    END IF;

    SELECT Novel_ID INTO v_novel_id FROM View_Chapter_Penulis WHERE Chapter_ID = p_chapter_id;

    -- Soft delete: tanpa perintah hapus langsung. Trigger After_Update_Chapter_SoftDelete_Child
    -- yang mengosongkan reading_list.Last_chapter milik pembaca (child).
    UPDATE chapter
    SET Is_deleted = 1
    WHERE id = p_chapter_id AND Is_deleted = 0;

    SELECT Novel_ID, Total_Chapter, 'Chapter berhasil dihapus' AS Pesan
    FROM View_Novel_Penulis
    WHERE Novel_ID = v_novel_id;
    COMMIT;
END$$

call Hapus_Chapter(2, 4);

-- ================================================================
-- ADMIN : Menyetujui, Menolak, dan Menarik novel
-- ================================================================

DROP PROCEDURE IF EXISTS Daftar_Novel_Pending$$
CREATE PROCEDURE Daftar_Novel_Pending(
    IN p_admin_id INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_admin_id AND role = 'Admin') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hanya Admin yang dapat melihat daftar novel pending';
    END IF;

    SELECT Novel_ID, Judul, Penulis, Genre, Create_at
    FROM View_Novel_Pending
    ORDER BY Create_at;
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS Setujui_Novel$$
CREATE PROCEDURE Setujui_Novel(
    IN p_admin_id INT,
    IN p_novel_id INT
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_admin_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_admin_id AND role = 'Admin') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hanya Admin yang dapat menyetujui novel';
    END IF;

    SET v_lock = NULL;
    SELECT id INTO v_lock FROM novel WHERE id = p_novel_id FOR UPDATE;

    -- Validasi novel pending lewat View_Novel_Pending
    IF NOT EXISTS (SELECT 1 FROM View_Novel_Pending WHERE Novel_ID = p_novel_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Novel tidak ditemukan atau tidak berstatus Pending';
    END IF;

    UPDATE novel
    SET Status = 'Disetujui', approved_by = p_admin_id
    WHERE id = p_novel_id;

    -- Tampilkan status terkini dari View_Informasi_Novel
    SELECT Novel_ID, Judul, Penulis, Genre, Sinopsis
    FROM View_Informasi_Novel
    WHERE Novel_ID = p_novel_id;
    COMMIT;
END$$

call Setujui_Novel(1, 3);

DROP PROCEDURE IF EXISTS Tolak_Novel$$
CREATE PROCEDURE Tolak_Novel(
    IN p_admin_id INT,
    IN p_novel_id INT
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_admin_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_admin_id AND role = 'Admin') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hanya Admin yang dapat menolak novel';
    END IF;

    SET v_lock = NULL;
    SELECT id INTO v_lock FROM novel WHERE id = p_novel_id FOR UPDATE;

    -- Validasi novel pending lewat View_Novel_Pending
    IF NOT EXISTS (SELECT 1 FROM View_Novel_Pending WHERE Novel_ID = p_novel_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Novel tidak ditemukan atau tidak berstatus Pending';
    END IF;

    UPDATE novel
    SET Status = 'Ditolak', approved_by = p_admin_id
    WHERE id = p_novel_id;

    -- Tampilkan status terkini dari View_Novel_Admin
    SELECT Novel_ID, Judul, Status
    FROM View_Novel_Admin
    WHERE Novel_ID = p_novel_id;
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS Tarik_Novel$$
CREATE PROCEDURE Tarik_Novel(IN p_admin_id INT, IN p_novel_id INT)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_admin_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_admin_id AND role = 'Admin') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hanya Admin yang dapat menarik novel';
    END IF;

    SELECT id INTO v_lock FROM novel WHERE id = p_novel_id FOR UPDATE;

    -- Validasi novel aktif yang ditarik harus ada di View_Informasi_Novel
    IF NOT EXISTS (SELECT 1 FROM View_Informasi_Novel WHERE Novel_ID = p_novel_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hanya novel Disetujui yang dapat ditarik';
    END IF;

    UPDATE novel
    SET Status = 'Dihapus', approved_by = NULL
    WHERE id = p_novel_id;

    SELECT p_novel_id AS Novel_ID, 'Novel ditarik Admin' AS Pesan;
    COMMIT;
END$$

-- ================================================================
-- PENULIS : Novel & Chapter Saya (Membaca dari VIEW)
-- ================================================================

DROP PROCEDURE IF EXISTS Novel_Saya$$
CREATE PROCEDURE Novel_Saya(IN p_penulis_id INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_penulis_id AND role = 'Penulis') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Penulis';
    END IF;

    SELECT Novel_ID, Judul, Status, Progress_Status, Total_Chapter
    FROM View_Novel_Penulis
    WHERE penulis_id = p_penulis_id;
END$$

DROP PROCEDURE IF EXISTS Chapter_Saya$$
CREATE PROCEDURE Chapter_Saya(IN p_penulis_id INT, IN p_novel_id INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_penulis_id AND role = 'Penulis') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Penulis';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM View_Novel_Penulis
                   WHERE Novel_ID = p_novel_id AND penulis_id = p_penulis_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Novel tidak ditemukan atau bukan milik Anda';
    END IF;

    SELECT Chapter_ID, Nomor_Chapter, Judul
    FROM View_Chapter_Penulis
    WHERE penulis_id = p_penulis_id AND Novel_ID = p_novel_id
    ORDER BY Nomor_Chapter;
END$$

CALL Chapter_Saya(2, 3);

call 

-- ================================================================
-- PENULIS : Tempat sampah (soft delete) & Restore
-- ================================================================

-- Daftar novel milik penulis yang berstatus Dihapus (dari View_Novel_Sampah)
DROP PROCEDURE IF EXISTS Daftar_Novel_Sampah$$
CREATE PROCEDURE Daftar_Novel_Sampah(IN p_penulis_id INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_penulis_id AND role = 'Penulis') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Penulis';
    END IF;

    SELECT Novel_ID, Judul, Genre, Progress_Status, Total_Chapter_Terhapus, Update_at
    FROM View_Novel_Sampah
    WHERE penulis_id = p_penulis_id
    ORDER BY Update_at DESC;
END$$

-- Pulihkan novel dari tempat sampah: Status Dihapus -> Pending (kembali antre persetujuan Admin)
DROP PROCEDURE IF EXISTS Restore_Novel$$
CREATE PROCEDURE Restore_Novel(
    IN p_penulis_id INT,
    IN p_novel_id INT
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_penulis_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_penulis_id AND role = 'Penulis') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Penulis';
    END IF;

    SET v_lock = NULL;
    SELECT id INTO v_lock FROM novel WHERE id = p_novel_id FOR UPDATE;

    -- Validasi novel ada di tempat sampah dan milik penulis lewat View_Novel_Sampah
    IF NOT EXISTS (SELECT 1 FROM View_Novel_Sampah
                   WHERE Novel_ID = p_novel_id AND penulis_id = p_penulis_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Novel tidak ada di tempat sampah atau bukan milik Anda';
    END IF;

    UPDATE novel
    SET Status = 'Pending', approved_by = NULL
    WHERE id = p_novel_id;

    SELECT Novel_ID, Judul, 'Novel dipulihkan dan menunggu persetujuan Admin' AS Pesan
    FROM View_Novel_Pending
    WHERE Novel_ID = p_novel_id;
    COMMIT;
END$$

call Restore_Novel(2, 3);

-- Daftar chapter terhapus (Is_deleted=1) milik novel penulis (dari View_Chapter_Sampah)
DROP PROCEDURE IF EXISTS Daftar_Chapter_Sampah$$
CREATE PROCEDURE Daftar_Chapter_Sampah(
    IN p_penulis_id INT,
    IN p_novel_id INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_penulis_id AND role = 'Penulis') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Penulis';
    END IF;

    -- Cek kepemilikan novel (termasuk novel yang sedang di tempat sampah)
    IF NOT EXISTS (SELECT 1 FROM novel
                   WHERE id = p_novel_id AND penulis_id = p_penulis_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Novel tidak ditemukan atau bukan milik Anda';
    END IF;

    SELECT Chapter_ID, Nomor_Chapter, Judul, Update_at
    FROM View_Chapter_Sampah
    WHERE penulis_id = p_penulis_id AND Novel_ID = p_novel_id
    ORDER BY Nomor_Chapter;
END$$

-- Pulihkan chapter dari tempat sampah: Is_deleted 1 -> 0
DROP PROCEDURE IF EXISTS Restore_Chapter$$
CREATE PROCEDURE Restore_Chapter(
    IN p_penulis_id INT,
    IN p_chapter_id INT
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE v_novel_id INT DEFAULT NULL;
    DECLARE v_nomor INT DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_penulis_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_penulis_id AND role = 'Penulis') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Penulis';
    END IF;

    -- Validasi chapter ada di tempat sampah dan milik penulis lewat View_Chapter_Sampah
    IF NOT EXISTS (SELECT 1 FROM View_Chapter_Sampah
                   WHERE Chapter_ID = p_chapter_id AND penulis_id = p_penulis_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Chapter tidak ada di tempat sampah atau bukan milik Anda';
    END IF;

    SELECT Novel_ID, Nomor_Chapter INTO v_novel_id, v_nomor
    FROM View_Chapter_Sampah
    WHERE Chapter_ID = p_chapter_id;

    SET v_lock = NULL;
    SELECT id INTO v_lock FROM novel WHERE id = v_novel_id FOR UPDATE;

    -- Novel induk harus aktif dulu (bukan Dihapus) lewat View_Novel_Penulis
    IF NOT EXISTS (SELECT 1 FROM View_Novel_Penulis
                   WHERE Novel_ID = v_novel_id AND penulis_id = p_penulis_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Novel masih di tempat sampah, pulihkan novel terlebih dahulu';
    END IF;

    -- Defensif: nomor chapter tidak boleh bentrok dengan chapter aktif
    IF EXISTS (SELECT 1 FROM View_Chapter_Penulis
               WHERE Novel_ID = v_novel_id AND Nomor_Chapter = v_nomor) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Nomor chapter sudah dipakai chapter aktif';
    END IF;

    UPDATE chapter
    SET Is_deleted = 0
    WHERE id = p_chapter_id AND Is_deleted = 1;

    SELECT Chapter_ID, Novel_ID, Nomor_Chapter, Judul, 'Chapter berhasil dipulihkan' AS Pesan
    FROM View_Chapter_Penulis
    WHERE Chapter_ID = p_chapter_id;
    COMMIT;
END$$



create procedure Hapus_Permanen_User(
    in p_admin_id int
)
begin id int default null;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_admin_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_admin_id AND role = 'Admin') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hanya Admin yang dapat menghapus permanen user';
    END IF;

    
    delete from user where status = 'Dihapus';

    SELECT 'Semua user yang berstatus Dihapus telah dihapus permanen' AS Pesan;
    COMMIT;
END$$


drop PROCEDURE IF EXISTS Hapus_User$$
CREATE PROCEDURE Hapus_User(
    IN p_admin_id INT,
    IN p_user_id INT
)
BEGIN
    DECLARE v_lock INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id INTO v_lock FROM user WHERE id = p_admin_id FOR UPDATE;
    IF NOT EXISTS (SELECT 1 FROM View_User WHERE User_ID = p_admin_id AND role = 'Admin') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aktor harus berperan Admin';
    END IF;

    delete from rating_ulasan where Pembaca_id = p_user_id;
    delete from reading_list where Pembaca_id = p_user_id;

    delete from user where id = p_user_id;

    SELECT 'User berhasil di hapus' AS Pesan;
    COMMIT;
END


call Restore_Chapter(2, 4);

DELIMITER ;



SHOW INDEX FROM novel;
SHOW INDEX FROM reading_list;