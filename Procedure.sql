DELIMITER //

DROP PROCEDURE IF EXISTS Tambah_Novel_Baru//

CREATE PROCEDURE Tambah_Novel_Baru(
    IN p_penulis_id INT,
    IN p_judul VARCHAR(100),
    IN p_sinopsis TEXT,
    IN p_genre VARCHAR(50)
)
BEGIN
    INSERT INTO novel (penulis_id, Judul, Sinopsis, Genre, Status, Progress_Status) 
    VALUES (p_penulis_id, p_judul, p_sinopsis, p_genre, 'Pending', 'On-going');
END//

drop PROCEDURE if EXISTS Tolak_Novel//
create procedure Tolak_Novel(
     
)
BEGIN

END//

drop Procedure if EXISTS Edit_Novel//
create procedure Edit_Novel(
     
) 
begin

END//

drop PROCEDURE if EXISTS Hapus_Novel//
create procedure Hapus_Novel(
     
)
begin

END//

DROP PROCEDURE IF EXISTS persetujuan_admin//

CREATE PROCEDURE persetujuan_admin (
    IN p_admin_id INT,
    IN p_novel_id INT
)
BEGIN
    UPDATE novel
    SET status = 'Disetujui',
        approved_by = p_admin_id
    WHERE id = p_novel_id;
END//
call persetujuan_admin(1, 4);

DROP PROCEDURE IF EXISTS Cek_Kategori_Novel//

CREATE PROCEDURE Cek_Kategori_Novel(
    IN p_novel_id INT
)
BEGIN
    DECLARE v_judul VARCHAR(100);
    DECLARE v_avg_rating DECIMAL(3,2);
    DECLARE v_kategori VARCHAR(20);

    SELECT Judul INTO v_judul FROM novel WHERE id = p_novel_id;
    SET v_avg_rating = Get_Rata_Rating(p_novel_id);

    IF v_avg_rating >= 4.50 THEN
        SET v_kategori = 'Popular / Best-Seller';
    ELSEIF v_avg_rating >= 3.00 THEN
        SET v_kategori = 'Standard';
    ELSE
        SET v_kategori = 'Need Improvement';
    END IF;

    SELECT p_novel_id AS Novel_ID, v_judul AS Judul_Novel,
           v_avg_rating AS Rata_Rata_Rating, v_kategori AS Status_Kategori;
END//

DELIMITER ;

CALL Tambah_Novel_Baru(2, 'Pulang', 'Kisah tentang perjalanan menemukan tujuan hidup.', 'Aksi');
CALL persetujuan_admin(1, 2);
CALL Cek_Kategori_Novel(1);
CALL Cek_Kategori_Novel(2);