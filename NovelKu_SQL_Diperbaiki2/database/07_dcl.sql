-- ============================================================================
-- DCL (Data Control Language) - Hak Akses Role Database novelku
-- Model: Least Privilege (hanya EXECUTE untuk Stored Procedure)
-- Jalankan file ini menggunakan user root / administrator MySQL.
-- Catatan: host '%' dipakai agar koneksi dari host Docker (port mapping 3306)
-- tetap diizinkan. Untuk produksi, batasi ke host tertentu.
-- ============================================================================

USE novelku;

-- 1. Buat User Khusus Aplikasi (bukan root)
CREATE USER IF NOT EXISTS 'Ferdi'@'%' IDENTIFIED BY 'Akmal123';
ALTER USER 'Ferdi'@'%' IDENTIFIED BY 'Akmal123';

-- 2. Berikan Hak Akses EXECUTE pada seluruh Stored Procedure novelku
GRANT EXECUTE ON PROCEDURE novelku.Get_User_ID_By_Email TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Get_Novel_ID_By_Judul TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Get_Chapter_ID TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Get_User_Profil_By_Email TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Get_User_Profil_By_ID TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Detail_Novel TO 'Ferdi'@'%';

-- Akun
GRANT EXECUTE ON PROCEDURE novelku.Register TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Login TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Logout TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Is_Token_Revoked TO 'Ferdi'@'%';

-- Katalog & chapter (baca)
GRANT EXECUTE ON PROCEDURE novelku.Cari_Novel TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Daftar_Novel TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Baca_Chapter TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Daftar_Chapter TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Lihat_Ulasan_Novel TO 'Ferdi'@'%';

-- Reading list & ulasan
GRANT EXECUTE ON PROCEDURE novelku.Tambah_Reading_List TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Lihat_Reading_List TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Ubah_Status_Bacaan TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Update_Progres_Bacaan TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Hapus_Reading_List TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Beri_Rating_Ulasan TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Ubah_Rating_Ulasan TO 'Ferdi'@'%';

-- Penulis: novel & chapter
GRANT EXECUTE ON PROCEDURE novelku.Upload_Novel TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Edit_Novel TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Hapus_Novel TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Upload_Chapter TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Edit_Chapter TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Hapus_Chapter TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Novel_Saya TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Chapter_Saya TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Daftar_Novel_Sampah TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Restore_Novel TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Daftar_Chapter_Sampah TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Restore_Chapter TO 'Ferdi'@'%';

-- Admin
GRANT EXECUTE ON PROCEDURE novelku.Daftar_Novel_Pending TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Setujui_Novel TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Tolak_Novel TO 'Ferdi'@'%';
GRANT EXECUTE ON PROCEDURE novelku.Tarik_Novel TO 'Ferdi'@'%';
grant execute on procedure novelku.Hapus_User to 'Ferdi'@'%';

FLUSH PRIVILEGES;

-- 3. Periksa hak akses (hasil tidak boleh menunjukkan ALL PRIVILEGES atau akses SELECT ke tabel)
SHOW GRANTS FOR 'Ferdi'@'%';
