# Contoh 
-- Create trigger
-- Nama_Trigger
-- (Before/After) (Insert/Update/Delete) on Nama_Tabel
-- for each row
-- begin
--  Trigger logic      
-- end;



DROP TRIGGER IF EXISTS Before_Insert_Rating//

CREATE TRIGGER Before_Insert_Rating
BEFORE INSERT ON rating_ulasan
FOR EACH ROW
BEGIN
    DECLARE v_role VARCHAR(20);
    DECLARE v_status VARCHAR(20);

    SELECT role
    INTO v_role
    FROM user
    WHERE id = NEW.Pembaca_id;

    SELECT Status
    INTO v_status
    FROM novel
    WHERE id = NEW.Novel_id;

    IF v_role <> 'Pembaca' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Hanya user dengan role Pembaca yang dapat memberikan rating';
    END IF;

    IF v_status <> 'Disetujui' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Novel belum disetujui oleh Admin';
    END IF;
END//

INSERT INTO rating_ulasan (Pembaca_id, Novel_id, Rating, Ulasan)
VALUES (4, 1, 5, 'Novelnya bagus!');

INSERT INTO rating_ulasan (Pembaca_id, Novel_id, rating, Ulasan)
VALUES (1, 1, 5, 'Novelnya bagus!');

SELECT * FROM rating_ulasan;