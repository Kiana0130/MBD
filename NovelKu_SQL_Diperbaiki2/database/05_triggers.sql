USE novelku;
SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;
DELIMITER $$

-- ============================================================================
-- TRIGGER KHUSUS PENGHAPUSAN (SOFT DELETE) - BUKAN VALIDASI
-- Semua pengecekan/validasi ada di STORED PROCEDURE (bukan di trigger).
-- Trigger di sini hanya untuk "parent punya child": saat parent dihapus,
-- trigger yang menghapus/menandai child-nya (procedure tidak memakai perintah hapus langsung).
-- ============================================================================

-- Bersihkan trigger validasi lama jika masih ada
DROP TRIGGER IF EXISTS Before_Insert_Novel$$
DROP TRIGGER IF EXISTS Before_Update_Novel$$
DROP TRIGGER IF EXISTS Before_Insert_Reading_List$$
DROP TRIGGER IF EXISTS Before_Update_Reading_List$$
DROP TRIGGER IF EXISTS Before_Insert_Rating$$
DROP TRIGGER IF EXISTS Before_Update_Rating$$
DROP TRIGGER IF EXISTS Before_Insert_Chapter$$
DROP TRIGGER IF EXISTS Before_Update_Chapter$$

-- 1. PARENT = novel, CHILD = chapter (+ reading_list.Last_chapter)
--    Saat novel ditandai Dihapus (Hapus_Novel penulis / Tarik_Novel admin),
--    semua chapter novel itu ikut di-soft delete dan penanda bacaan pembaca dibersihkan.
DROP TRIGGER IF EXISTS After_Update_Novel_SoftDelete_Child$$
CREATE TRIGGER After_Update_Novel_SoftDelete_Child
AFTER UPDATE ON novel FOR EACH ROW
BEGIN
    IF NEW.Status = 'Dihapus' AND OLD.Status <> 'Dihapus' THEN
        -- child: chapter milik novel
        UPDATE chapter
        SET Is_deleted = 1
        WHERE Novel_id = NEW.id AND Is_deleted = 0;

        -- child: reading_list yang menunjuk chapter novel tersebut
        UPDATE reading_list
        SET Last_chapter = NULL
        WHERE Last_chapter IN (SELECT id FROM chapter WHERE Novel_id = NEW.id);
    END IF;
END$$

-- 2. PARENT = chapter, CHILD = reading_list.Last_chapter
--    Saat chapter di-soft delete (Hapus_Chapter), penanda chapter terakhir
--    pada reading list pembaca dikosongkan (pengganti FK ON DELETE SET NULL).
DROP TRIGGER IF EXISTS After_Update_Chapter_SoftDelete_Child$$
CREATE TRIGGER After_Update_Chapter_SoftDelete_Child
AFTER UPDATE ON chapter FOR EACH ROW
BEGIN
    IF NEW.Is_deleted = 1 AND OLD.Is_deleted = 0 THEN
        UPDATE reading_list
        SET Last_chapter = NULL
        WHERE Last_chapter = NEW.id;
    END IF;
END$$3

DELIMITER ;
