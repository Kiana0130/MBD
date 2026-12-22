-- Jalankan setelah 01_schema_seed.sql.
USE novelku;
SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;
DELIMITER $$

DROP FUNCTION IF EXISTS Get_Role$$

CREATE FUNCTION Get_Role(p_user_id INT)
RETURNS VARCHAR(20)
CHARACTER SET utf8mb4
COLLATE utf8mb4_0900_ai_ci
READS SQL DATA
BEGIN
    RETURN (SELECT role FROM user WHERE id = p_user_id);
END$$

DROP FUNCTION IF EXISTS Total_Chapter$$
CREATE FUNCTION Total_Chapter(p_novel_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    RETURN (SELECT COUNT(*) FROM chapter WHERE Novel_id = p_novel_id AND Is_deleted = 0);
END$$

DROP FUNCTION IF EXISTS Get_Rata_Rating$$
CREATE FUNCTION Get_Rata_Rating(p_novel_id INT)
RETURNS DECIMAL(3,2)
READS SQL DATA
BEGIN
    RETURN (SELECT IFNULL(AVG(Rating), 0) FROM rating_ulasan WHERE Novel_id = p_novel_id);
END$$

DROP FUNCTION IF EXISTS Total_Ulasan$$
CREATE FUNCTION Total_Ulasan(p_novel_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    RETURN (SELECT COUNT(*) FROM rating_ulasan WHERE Novel_id = p_novel_id);
END$$

DROP FUNCTION IF EXISTS Novel_Tersedia$$
CREATE FUNCTION Novel_Tersedia(p_novel_id INT)
RETURNS TINYINT
READS SQL DATA
BEGIN
    RETURN EXISTS (SELECT 1 FROM novel WHERE id = p_novel_id AND Status = 'Disetujui');
END$$

DROP FUNCTION IF EXISTS Chapter_Tersedia$$
CREATE FUNCTION Chapter_Tersedia(p_novel_id INT, p_nomor_chapter INT)
RETURNS TINYINT
READS SQL DATA
BEGIN
    RETURN EXISTS (SELECT 1 FROM chapter c JOIN novel n ON n.id = c.Novel_id 
    WHERE c.Novel_id = p_novel_id AND c.Nomor_Chapter = p_nomor_chapter
    AND c.Is_deleted = 0 AND n.Status = 'Disetujui');
END$$

DELIMITER ;

SELECT Get_Role(1) AS Role_Admin,
       Total_Chapter(1) AS Total_Chapter_Novel_1,
       Get_Rata_Rating(1) AS Rata_Rating_Novel_1,
       Total_Ulasan(1) AS Total_Ulasan_Novel_1;
