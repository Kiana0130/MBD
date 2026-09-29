-- create view view_name as 
-- select column1, column2, ....ADD
-- from table_name
-- where condition;

DROP VIEW IF EXISTS View_Informasi_Novel;

CREATE VIEW View_Informasi_Novel AS
SELECT
    n.id AS Novel_ID,
    n.Judul,
    u.Nama AS Penulis,
    n.Genre,
    n.Status,
    n.Progress_Status,
    COUNT(DISTINCT c.id) AS Total_Chapter,
    COALESCE(AVG(r.Rating), 0.00) AS Rata_Rata_Rating,
    COUNT(DISTINCT r.id) AS Total_Ulasan,
    n.Create_at,
    n.Update_at
FROM novel n
JOIN user u
    ON n.penulis_id = u.id
LEFT JOIN chapter c
    ON n.id = c.Novel_id
LEFT JOIN rating_ulasan r
    ON n.id = r.Novel_id
GROUP BY
    n.id,
    n.Judul,
    u.Nama,
    n.Genre,
    n.Status,
    n.Progress_Status,
    n.Create_at,
    n.Update_at;


CREATE VIEW View_Informasi_Novel_ AS
SELECT
    id AS Novel_ID,
    Judul,
    Genre,
    Status,
    Progress_Status,
    Create_at,
    Update_at
FROM novel 
WHERE Status = 'Disetujui';

SELECT * FROM View_Informasi_Novel;
SELECT * FROM View_Informasi_Novel_;