-- Gunakan database Kopinara (sesuaikan nama DB jika berbeda)
USE db_kopinara;

-- 1. Sesuaikan kolom role pada tabel users agar hanya menerima 'owner' dan 'kasir'
-- (Jika nama tabel di skrip awal adalah 'pengguna' atau 'karyawan', sesuaikan nama tabelnya)
ALTER TABLE users
MODIFY COLUMN role ENUM('owner', 'kasir') NOT NULL DEFAULT 'kasir';

-- 2. Pastikan kolom username bersifat unik untuk kebutuhan login
ALTER TABLE users
ADD UNIQUE INDEX idx_username_unique (username);

-- 3. Tambahkan akun uji coba default untuk Owner dan Kasir
-- Catatan: Untuk tahap awal pengembangan, pastikan panjang kolom password minimal VARCHAR(255)
ALTER TABLE users
MODIFY COLUMN password VARCHAR(255) NOT NULL;

INSERT INTO users (nama_lengkap, username, password, role)
VALUES 
    ('Owner Kopinara', 'owner_kopinara', 'owner123', 'owner'),
    ('Kasir Shift 1', 'kasir_kopinara', 'kasir123', 'kasir')
ON DUPLICATE KEY UPDATE 
    role = VALUES(role);
