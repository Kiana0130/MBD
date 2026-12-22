CREATE DATABASE IF NOT EXISTS novelku;
USE novelku;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS revoked_token;
DROP TABLE IF EXISTS rating_ulasan;
DROP TABLE IF EXISTS reading_list;
DROP TABLE IF EXISTS chapter;
DROP TABLE IF EXISTS novel;
DROP TABLE IF EXISTS user;
SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE user (
	id int primary key auto_increment, 
	Nama varchar (100),
	Email varchar (200) unique,
	Password varchar (255),
	role enum ('Penulis', 'Pembaca', 'Admin'),
	Create_at datetime default CURRENT_TIMESTAMP()
);


CREATE TABLE novel (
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

CREATE TABLE chapter (
	id int primary key auto_increment,
	Novel_id int,
	Nomor_Chapter int,
	Judul varchar (100),
	Isi text,
	Is_deleted tinyint(1) not null default 0,
	Create_at datetime default CURRENT_TIMESTAMP(),
	Update_at datetime default CURRENT_TIMESTAMP() on update current_timestamp(),
	UNIQUE (Novel_id, Nomor_Chapter),
	foreign key (Novel_id) references novel(id)
);

CREATE TABLE reading_list (
	id int primary key auto_increment,
	Pembaca_id int,
	Novel_id int,
	Last_chapter int,
	Status enum ('Dibaca', 'Selesai baca'),
	Is_deleted tinyint(1) not null default 0,
	UNIQUE (Pembaca_id, Novel_id),
	foreign key (Pembaca_id) references user (id),
	foreign key (Novel_id) references novel(id),
	foreign key (Last_chapter) references chapter(id) ON DELETE SET NULL
);

CREATE TABLE rating_ulasan (
	id int primary key auto_increment,
	Pembaca_id int,
	Novel_id int,
	Rating int,
	Ulasan text,
	Create_at datetime default CURRENT_TIMESTAMP(),
	UNIQUE (Pembaca_id, Novel_id),
	foreign key (Pembaca_id) references user (id),
	foreign key (Novel_id) references novel(id),
	CONSTRAINT chk_rating CHECK (Rating BETWEEN 1 AND 5)
);



-- Token yang sudah logout (blacklist). Diisi procedure Logout, dibaca Is_Token_Revoked.
CREATE TABLE revoked_token (
	id int primary key auto_increment,
	JTI varchar(64) not null unique,
	User_id int not null,
	Revoked_at datetime default CURRENT_TIMESTAMP(),
	Expired_at datetime not null,
	foreign key (User_id) references user(id)
);



-- Password seed menggunakan SHA2 agar cocok dengan procedure Login.
INSERT INTO user (Nama, Email, Password, role) VALUES
('Kiana', 'admin@novelku.com', SHA2('admin123', 256), 'Admin'),
('Tere Liye', 'tereliye@penulis.com', SHA2('penulis123', 256), 'Penulis'),
('Raditya Dika', 'radit@penulis.com', SHA2('penulis123', 256), 'Penulis'),
('Ariel', 'ariel@gmail.com', SHA2('pembaca123', 256), 'Pembaca'),
('Ferdi', 'ferdi@gmail.com', SHA2('pembaca123', 256), 'Pembaca');

INSERT INTO novel (penulis_id, approved_by, Judul, Sinopsis, Genre, Status, Progress_Status) VALUES
(2, 1, 'I Was Caught up in a Hero Summoning, but That World Is at Peace', 'Cerita tentang my bini guweh.', 'Isekai', 'Disetujui', 'On-going'),
(3, NULL, 'One Piece', 'Cerita tentang mencari harta karun yang entah ada di mana.', 'Komedi', 'Pending', 'Hiatus');

INSERT INTO chapter (Novel_id, Nomor_Chapter, Judul, Isi) VALUES
(1, 1, 'isis remnant (My bini guweh)', 'Chapter dibuka dengan menampilkan my bini guweh tersenyum.'),
(1, 2, 'Shallow Vernal (My bini guweh again)', 'Chapter dibuka dengan menampilkan my bini guweh sedang melamun.'),
(2, 1, 'Lokasi One Piece', 'Chapter dibuka dengan kakek berkumis meneriakkan bahwa One Piece itu nyata.');

-- Hanya novel yang sudah disetujui yang boleh masuk reading list / diberi rating.
INSERT INTO reading_list (Pembaca_id, Novel_id, Last_chapter, Status) VALUES
(4, 1, 2, 'Dibaca');

INSERT INTO rating_ulasan (Pembaca_id, Novel_id, Rating, Ulasan) VALUES
(4, 1, 5, 'Ceritanya bagus.'),
(5, 1, 4, 'Ceritanya menarik.');

