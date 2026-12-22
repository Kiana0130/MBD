-- Indeks tambahan nonredundan; indeks UNIQUE/FK yang sudah memimpin kolom tidak diulang.
USE novelku;
CREATE INDEX idx_novel_penulis ON novel (penulis_id);
CREATE INDEX idx_novel_approved_by ON novel (approved_by);
CREATE INDEX idx_reading_list_novel ON reading_list (Novel_id);
CREATE INDEX idx_rating_novel ON rating_ulasan (Novel_id);
-- Indeks UNIQUE (Novel_id, Nomor_Chapter) sudah melayani lookup per novel.
-- LIKE '%keyword%' pada Cari_Novel tetap tidak seek dengan indeks biasa.
