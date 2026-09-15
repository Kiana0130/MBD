create table user (
	id int primary key auto_increment, 
	Nama varchar (100),
	Email varchar (200) unique,
	Password varchar (255),
	role enum ('Penulis', 'Pembaca', 'Admin'),
	Create_at datetime default CURRENT_TIMESTAMP()
);

create table novel (
	id int primary key auto_increment,
	penulis_id int,
	approved_by int,
	Judul varchar (100),
	Sinopsis text,
	Genre varchar (50), 
	Status enum ('Pending', 'Disetujui', 'Ditolak', 'Dihapus') DEFAULT 'Pending',
	Progress_Status enum ('On-going', 'Hiatus', 'Tamat', 'Drop'),
	Create_at datetime default  CURRENT_TIMESTAMP(),
	Update_at datetime default CURRENT_TIMESTAMP() on update current_timestamp(),
	foreign key (penulis_id) references user(id),
	foreign key (approved_by) references user(id)
);

create table chapter (
	id int primary key auto_increment,
	Novel_id int,
	Nomor_Chapter int,
	Judul varchar (100),
	Isi text,
	Create_at datetime default CURRENT_TIMESTAMP(),
	Update_at datetime default CURRENT_TIMESTAMP() on update current_timestamp(),
	foreign key (Novel_id) references novel(id)
);

create table reading_list (
	id int primary key auto_increment,
	Pembaca_id int,
	Novel_id int,
	Last_chapter int,
	Status enum ('Dibaca', 'Selesai baca'),
	foreign key (Pembaca_id) references user (id),
	foreign key (Novel_id) references novel(id),
	foreign key (Last_chapter) references chapter(id)
);

create table rating_ulasan (
	id int primary key auto_increment,
	Pembaca_id int,
	Novel_id int,
	Rating int,
	Ulasan text,
	Create_at datetime default CURRENT_TIMESTAMP(),
	foreign key (Pembaca_id) references user (id),
	foreign key (Novel_id) references novel(id)
);


INSERT INTO user (Nama, Email, Password, role) VALUES 
('Kiana', 'admin@novelku.com', 'admin123', 'Admin'),
('Tere Liye', 'tereliye@penulis.com', 'penulis123', 'Penulis'),
('Raditya Dika', 'radit@penulis.com', 'penulis123', 'Penulis'),
('Ariel', 'Ariel@gmail.com', 'pembaca123', 'Pembaca'),
('Ferdi', 'ferdi@gmail.com', 'pembaca123', 'Pembaca');

INSERT INTO novel (penulis_id, approved_by, Judul, Sinopsis, Genre, Status, Progress_Status) VALUES 
(2, 1, 'I Was Caught up in a Hero Summoning, but That World Is at Peace', 'Cerita tentang my bini guweh.', 'Isekai', 'Disetujui', 'On-going'),
(3, NULL, 'One Piece', 'Cerita tentang mencari harta karun yang entah ada di mana.', 'Komedi', 'Pending', 'Hiatus');

INSERT INTO chapter (Novel_id, Nomor_Chapter, Judul, Isi) VALUES 
(1, 1, 'isis remnant (My bini guweh)', 'Chapter dibuka dengan menampilkan my bini guweh terseyum.........'),
(1, 2, 'Shallow Vernal (My bini guweh again)', 'Chapter dibuka dengan menampilkan my bini guweh sedang melamun.........'),
(2, 1, 'Lokasi One Piece', 'Chapter dibuka dengan kakek kakek berkumis bulan itu meneriakkan bahwa one piece itu nyata.....');

INSERT INTO reading_list (Pembaca_id, Novel_id, Last_chapter, Status) VALUES 
(4, 1, 2, 'Dibaca'),
(5, 1, 2, 'Selesai baca');

INSERT INTO rating_ulasan (Pembaca_id, Novel_id, Rating, Ulasan) VALUES 
(4, 1, 5, 'Ceritanya bagus karena ada my bini guweh!'),
(5, 1, 4, 'Bagus, tapi kurang menampilkan my bini guweh.');


CREATE PROCEDURE Tambah_Novel_Baru(
	IN p_penulis_id INT,
	IN p_judul VARCHAR(100),
	IN p_sinopsis TEXT,
	IN p_genre VARCHAR(50)
)
BEGIN
	INSERT INTO novel (penulis_id, Judul, Sinopsis, Genre, Status, Progress_Status) 
	VALUES (p_penulis_id, p_judul, p_sinopsis, p_genre, 'Pending', 'On-going');
end
CALL Tambah_Novel_Baru(2, 'Pulang', 'Kisah tentang perjalanan menemukan tujuan hidup.', 'Aksi');


create function Total_Chapter(id_Novel int) returns int reads sql data
begin 
	declare jumlah int;
	select count(*) into jumlah from chapter
	where Novel_id = id_Novel;
	return jumlah;
end
SELECT Judul, Total_Chapter(id) AS Total_Chapter_Saat_Ini FROM novel;

create procedure persetujuan_admin (
	in P_admin_id int,
	in P_novel_id int
)
begin
	update novel
	set status = 'Disetujui',
		approved_by = p_admin_id
	where id = p_novel_id;
end
CALL persetujuan_admin(1, 2);
SELECT * FROM novel WHERE id = 2;
SELECT * FROM novel WHERE status = 'Disetujui';
SELECT * FROM novel WHERE Status = 'Pending';