DELIMITER //

DROP FUNCTION IF EXISTS Total_Chapter//

CREATE FUNCTION Total_Chapter(id_Novel INT) 
RETURNS INT 
READS SQL DATA
BEGIN 
    DECLARE jumlah INT;
    SELECT COUNT(*) INTO jumlah FROM chapter
    WHERE Novel_id = id_Novel;
    RETURN jumlah;
END//

DROP FUNCTION IF EXISTS Get_Rata_Rating//

CREATE FUNCTION Get_Rata_Rating(p_novel_id INT) 
RETURNS DECIMAL(3,2)
READS SQL DATA
BEGIN
    DECLARE v_avg DECIMAL(3,2);
    SELECT IFNULL(AVG(Rating), 0.00) INTO v_avg 
    FROM rating_ulasan 
    WHERE Novel_id = p_novel_id;
    RETURN v_avg;
END//

DELIMITER ;

SELECT Judul, Total_Chapter(id) AS Total_Chapter_Saat_Ini, 
       Get_Rata_Rating(id) AS Rata_Rating 
FROM novel;