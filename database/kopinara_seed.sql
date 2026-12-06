-- ============================================================================
-- SISTEM BASIS DATA KOPINARA (VERSI 5 - FINAL PRODUCTION SCHEMA)
-- Engine: MySQL / MariaDB (Laragon / HeidiSQL)
-- Fitur : 8 Tabel 3NF, Strict Constraints, Soft Delete, 1 Function,
--         5 Views, 4 Triggers (Audit, Immutability, Status Guard), 1 Procedure
-- ============================================================================

DROP DATABASE IF EXISTS db_kopinara_v5;
CREATE DATABASE db_kopinara_v5
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE db_kopinara_v5;

-- ============================================================================
-- 1. STRUKTUR TABEL UTAMA (8 TABEL - NORMALISASI 3NF)
-- ============================================================================

-- 1.1 Tabel Pengguna (Admin, Kasir, Barista)
CREATE TABLE pengguna (
    id_pengguna INT AUTO_INCREMENT PRIMARY KEY,
    nama_lengkap VARCHAR(100) NOT NULL,
    username VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role ENUM('admin', 'kasir', 'barista') NOT NULL DEFAULT 'kasir',
    status_aktif TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 1.2 Tabel Kategori Menu
CREATE TABLE kategori (
    id_kategori INT AUTO_INCREMENT PRIMARY KEY,
    nama_kategori VARCHAR(60) NOT NULL UNIQUE,
    deskripsi VARCHAR(255) NULL,
    is_deleted TINYINT(1) NOT NULL DEFAULT 0
) ENGINE=InnoDB;

-- 1.3 Tabel Produk / Menu
CREATE TABLE produk (
    id_produk INT AUTO_INCREMENT PRIMARY KEY,
    id_kategori INT NOT NULL,
    kode_produk VARCHAR(20) NOT NULL UNIQUE,
    nama_produk VARCHAR(100) NOT NULL,
    harga_jual DECIMAL(12,2) NOT NULL,
    stok_siap_jual INT NOT NULL DEFAULT 0,
    pakai_resep TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1 = Racikan bahan baku, 0 = Produk jadi/non-resep',
    status_aktif TINYINT(1) NOT NULL DEFAULT 1,
    is_deleted TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_produk_kategori FOREIGN KEY (id_kategori)
        REFERENCES kategori(id_kategori) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_produk_harga CHECK (harga_jual > 0),
    CONSTRAINT chk_produk_stok CHECK (stok_siap_jual >= 0)
) ENGINE=InnoDB;

-- 1.4 Tabel Bahan Baku (Dengan Soft Delete)
CREATE TABLE bahan_baku (
    id_bahan INT AUTO_INCREMENT PRIMARY KEY,
    kode_bahan VARCHAR(20) NOT NULL UNIQUE,
    nama_bahan VARCHAR(100) NOT NULL,
    satuan ENUM('gram', 'ml', 'pcs', 'sachet') NOT NULL,
    stok_saat_ini DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    stok_minimum DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    harga_satuan DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    is_deleted TINYINT(1) NOT NULL DEFAULT 0,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT chk_bahan_stok CHECK (stok_saat_ini >= 0),
    CONSTRAINT chk_bahan_min CHECK (stok_minimum >= 0),
    CONSTRAINT chk_bahan_harga CHECK (harga_satuan >= 0)
) ENGINE=InnoDB;

-- 1.5 Tabel Resep (Komposisi Bahan per Produk)
CREATE TABLE resep (
    id_resep INT AUTO_INCREMENT PRIMARY KEY,
    id_produk INT NOT NULL,
    id_bahan INT NOT NULL,
    takaran DECIMAL(10,2) NOT NULL,
    CONSTRAINT uq_resep_produk_bahan UNIQUE (id_produk, id_bahan),
    CONSTRAINT fk_resep_produk FOREIGN KEY (id_produk)
        REFERENCES produk(id_produk) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_resep_bahan FOREIGN KEY (id_bahan)
        REFERENCES bahan_baku(id_bahan) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_resep_takaran CHECK (takaran > 0)
) ENGINE=InnoDB;

-- 1.6 Tabel Transaksi (Pengetatan Constraint Pembayaran & Status)
CREATE TABLE transaksi (
    id_transaksi INT AUTO_INCREMENT PRIMARY KEY,
    kode_transaksi VARCHAR(30) NOT NULL UNIQUE,
    id_pengguna INT NOT NULL,
    tanggal_transaksi DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    nama_pelanggan VARCHAR(100) NOT NULL DEFAULT 'Pelanggan Umum',
    metode_pembayaran ENUM('tunai', 'qris', 'debit') NOT NULL DEFAULT 'tunai',
    total_harga DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    jumlah_bayar DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    kembalian DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    status_pesanan ENUM('diproses', 'selesai', 'dibatalkan') NOT NULL DEFAULT 'diproses',
    CONSTRAINT fk_transaksi_pengguna FOREIGN KEY (id_pengguna)
        REFERENCES pengguna(id_pengguna) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_trx_total CHECK (total_harga >= 0),
    CONSTRAINT chk_trx_bayar CHECK (
        status_pesanan = 'dibatalkan' OR jumlah_bayar >= total_harga
    ),
    CONSTRAINT chk_trx_kembalian CHECK (
        status_pesanan = 'dibatalkan' OR kembalian = (jumlah_bayar - total_harga)
    )
) ENGINE=InnoDB;

-- 1.7 Tabel Detail Transaksi (Immutable setelah masuk)
CREATE TABLE detail_transaksi (
    id_detail INT AUTO_INCREMENT PRIMARY KEY,
    id_transaksi INT NOT NULL,
    id_produk INT NOT NULL,
    jumlah INT NOT NULL,
    harga_satuan DECIMAL(12,2) NOT NULL,
    subtotal DECIMAL(12,2) NOT NULL,
    CONSTRAINT fk_detail_transaksi FOREIGN KEY (id_transaksi)
        REFERENCES transaksi(id_transaksi) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_detail_produk FOREIGN KEY (id_produk)
        REFERENCES produk(id_produk) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_detail_jumlah CHECK (jumlah > 0),
    CONSTRAINT chk_detail_harga CHECK (harga_satuan > 0),
    CONSTRAINT chk_detail_subtotal CHECK (subtotal = jumlah * harga_satuan)
) ENGINE=InnoDB;

-- 1.8 Tabel Perubahan Stok (Audit Trail Log)
CREATE TABLE perubahan_stok (
    id_perubahan INT AUTO_INCREMENT PRIMARY KEY,
    id_bahan INT NOT NULL,
    id_pengguna INT NOT NULL,
    jenis_perubahan ENUM('masuk', 'keluar', 'penyesuaian', 'penjualan', 'batal_penjualan') NOT NULL,
    jumlah_perubahan DECIMAL(12,2) NOT NULL COMMENT 'Positif untuk penambahan, negatif untuk pengurangan',
    stok_sebelum DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    stok_sesudah DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    keterangan VARCHAR(255) NULL,
    tanggal_perubahan TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_stok_bahan FOREIGN KEY (id_bahan)
        REFERENCES bahan_baku(id_bahan) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_stok_pengguna FOREIGN KEY (id_pengguna)
        REFERENCES pengguna(id_pengguna) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_stok_perubahan_nonzero CHECK (jumlah_perubahan <> 0)
) ENGINE=InnoDB;

-- ============================================================================
-- 2. FUNCTION DINAMIS
-- ============================================================================

DELIMITER //

CREATE FUNCTION fn_porsi_tersedia(p_id_produk INT)
RETURNS INT
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_pakai_resep TINYINT(1);
    DECLARE v_stok_siap INT;
    DECLARE v_is_deleted TINYINT(1);
    DECLARE v_status_aktif TINYINT(1);
    DECLARE v_porsi_bahan INT;

    SELECT pakai_resep, stok_siap_jual, is_deleted, status_aktif
    INTO v_pakai_resep, v_stok_siap, v_is_deleted, v_status_aktif
    FROM produk
    WHERE id_produk = p_id_produk;

    IF v_is_deleted = 1 OR v_status_aktif = 0 OR v_pakai_resep IS NULL THEN
        RETURN 0;
    END IF;

    IF v_pakai_resep = 0 THEN
        RETURN v_stok_siap;
    END IF;

    -- Hitung kapasitas porsi maksimal dari bahan baku aktif berdasarkan takaran resep
    SELECT COALESCE(MIN(FLOOR(b.stok_saat_ini / r.takaran)), 0)
    INTO v_porsi_bahan
    FROM resep r
    JOIN bahan_baku b ON r.id_bahan = b.id_bahan
    WHERE r.id_produk = p_id_produk
      AND b.is_deleted = 0;

    RETURN GREATEST(v_porsi_bahan, 0);
END //

DELIMITER ;

-- ============================================================================
-- 3. VIEWS PELAPORAN & SINKRONISASI KASIR (5 VIEWS)
-- ============================================================================

-- 3.1 View Laporan Penjualan Ringkas
CREATE VIEW v_laporan_penjualan AS
SELECT
    t.id_transaksi,
    t.kode_transaksi,
    t.tanggal_transaksi,
    t.nama_pelanggan,
    u.nama_lengkap AS nama_kasir,
    t.metode_pembayaran,
    t.total_harga,
    t.jumlah_bayar,
    t.kembalian,
    t.status_pesanan
FROM transaksi t
JOIN pengguna u ON t.id_pengguna = u.id_pengguna;

-- 3.2 View Detail Penjualan per Item
CREATE VIEW v_detail_penjualan AS
SELECT
    dt.id_detail,
    t.kode_transaksi,
    t.tanggal_transaksi,
    t.status_pesanan,
    k.nama_kategori,
    p.kode_produk,
    p.nama_produk,
    dt.jumlah,
    dt.harga_satuan,
    dt.subtotal
FROM detail_transaksi dt
JOIN transaksi t ON dt.id_transaksi = t.id_transaksi
JOIN produk p ON dt.id_produk = p.id_produk
JOIN kategori k ON p.id_kategori = k.id_kategori;

-- 3.3 View Performa Produk (Hanya Transaksi Selesai)
CREATE VIEW v_performa_produk AS
SELECT
    p.id_produk,
    p.kode_produk,
    p.nama_produk,
    k.nama_kategori,
    COALESCE(SUM(CASE WHEN t.status_pesanan = 'selesai' THEN dt.jumlah ELSE 0 END), 0) AS total_terjual,
    COALESCE(SUM(CASE WHEN t.status_pesanan = 'selesai' THEN dt.subtotal ELSE 0 END), 0.00) AS total_pendapatan
FROM produk p
JOIN kategori k ON p.id_kategori = k.id_kategori
LEFT JOIN detail_transaksi dt ON p.id_produk = dt.id_produk
LEFT JOIN transaksi t ON dt.id_transaksi = t.id_transaksi
WHERE p.is_deleted = 0
GROUP BY p.id_produk, p.kode_produk, p.nama_produk, k.nama_kategori;

-- 3.4 View Monitoring Stok Bahan Baku Aktif
CREATE VIEW v_stok_bahan AS
SELECT
    id_bahan,
    kode_bahan,
    nama_bahan,
    satuan,
    stok_saat_ini,
    stok_minimum,
    harga_satuan,
    CASE
        WHEN stok_saat_ini <= 0 THEN 'HABIS'
        WHEN stok_saat_ini <= stok_minimum THEN 'MENIPIS'
        ELSE 'AMAN'
    END AS status_stok,
    updated_at
FROM bahan_baku
WHERE is_deleted = 0;

-- 3.5 View Katalog Menu (Sinkronisasi Stok Dapur & Kapasitas Bahan untuk Kasir)
CREATE VIEW v_katalog_menu AS
SELECT
    p.id_produk,
    p.kode_produk,
    p.nama_produk,
    k.nama_kategori,
    p.harga_jual,
    p.pakai_resep,
    fn_porsi_tersedia(p.id_produk) AS porsi_tersedia,
    CASE
        WHEN fn_porsi_tersedia(p.id_produk) > 0 THEN 'TERSEDIA'
        ELSE 'HABIS'
    END AS status_ketersediaan
FROM produk p
JOIN kategori k ON p.id_kategori = k.id_kategori
WHERE p.is_deleted = 0
  AND p.status_aktif = 1
  AND k.is_deleted = 0;

-- ============================================================================
-- 4. TRIGGERS OTOMATISASI, AUDIT & INTEGRITAS BISNIS (4 TRIGGERS)
-- ============================================================================

DELIMITER //

-- 4.1 Trigger Audit & Sinkronisasi Stok Sebelum Insert Perubahan Stok
CREATE TRIGGER trg_before_insert_perubahan_stok
BEFORE INSERT ON perubahan_stok
FOR EACH ROW
BEGIN
    DECLARE v_stok_lama DECIMAL(12,2);
    DECLARE v_is_deleted TINYINT(1);

    SELECT stok_saat_ini, is_deleted
    INTO v_stok_lama, v_is_deleted
    FROM bahan_baku
    WHERE id_bahan = NEW.id_bahan
    FOR UPDATE;

    IF v_is_deleted = 1 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Gagal: Bahan baku sudah dinonaktifkan (soft deleted).';
    END IF;

    SET NEW.stok_sebelum = v_stok_lama;
    SET NEW.stok_sesudah = v_stok_lama + NEW.jumlah_perubahan;

    IF NEW.stok_sesudah < 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Gagal: Stok bahan baku tidak mencukupi untuk transaksi ini.';
    END IF;

    UPDATE bahan_baku
    SET stok_saat_ini = NEW.stok_sesudah
    WHERE id_bahan = NEW.id_bahan;
END //

-- 4.2 Trigger Potong Stok Otomatis Saat Item Masuk Detail Transaksi
CREATE TRIGGER trg_after_insert_detail
AFTER INSERT ON detail_transaksi
FOR EACH ROW
BEGIN
    DECLARE v_pakai_resep TINYINT(1);
    DECLARE v_id_pengguna INT;
    DECLARE v_kode_trx VARCHAR(30);
    DECLARE v_status VARCHAR(20);
    DECLARE v_stok_siap INT;

    SELECT id_pengguna, kode_transaksi, status_pesanan
    INTO v_id_pengguna, v_kode_trx, v_status
    FROM transaksi
    WHERE id_transaksi = NEW.id_transaksi;

    IF v_status = 'dibatalkan' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Gagal: Tidak dapat menambah item ke transaksi yang sudah dibatalkan.';
    END IF;

    SELECT pakai_resep, stok_siap_jual
    INTO v_pakai_resep, v_stok_siap
    FROM produk
    WHERE id_produk = NEW.id_produk;

    IF v_pakai_resep = 1 THEN
        -- Kurangi setiap bahan baku sesuai takaran resep * jumlah beli
        INSERT INTO perubahan_stok (id_bahan, id_pengguna, jenis_perubahan, jumlah_perubahan, keterangan)
        SELECT
            r.id_bahan,
            v_id_pengguna,
            'penjualan',
            -(r.takaran * NEW.jumlah),
            CONCAT('Penjualan ', v_kode_trx)
        FROM resep r
        WHERE r.id_produk = NEW.id_produk;
    ELSE
        IF v_stok_siap < NEW.jumlah THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Gagal: Stok siap jual produk tidak mencukupi.';
        END IF;

        UPDATE produk
        SET stok_siap_jual = stok_siap_jual - NEW.jumlah
        WHERE id_produk = NEW.id_produk;
    END IF;
END //

-- 4.3 Trigger Immutability pada Detail Transaksi (Mencegah Manipulasi Nota)
CREATE TRIGGER trg_before_update_detail
BEFORE UPDATE ON detail_transaksi
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Akses Ditolak: Detail transaksi bersifat immutable dan tidak dapat diubah.';
END //

-- 4.4 Trigger Proteksi Transisi Status & Restorasi Stok Saat Pembatalan
CREATE TRIGGER trg_after_update_transaksi_batal
AFTER UPDATE ON transaksi
FOR EACH ROW
BEGIN
    -- Cegah perubahan status mundur dari status final (selesai / dibatalkan)
    IF OLD.status_pesanan IN ('selesai', 'dibatalkan') AND NEW.status_pesanan <> OLD.status_pesanan THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Transisi status ditolak: Pesanan berstatus final tidak dapat diubah kembali.';
    END IF;

    -- Kembalikan stok otomatis jika pesanan dibatalkan dari status diproses
    IF OLD.status_pesanan = 'diproses' AND NEW.status_pesanan = 'dibatalkan' THEN
        -- Kembalikan bahan baku untuk produk berbasis resep
        INSERT INTO perubahan_stok (id_bahan, id_pengguna, jenis_perubahan, jumlah_perubahan, keterangan)
        SELECT
            r.id_bahan,
            NEW.id_pengguna,
            'batal_penjualan',
            (r.takaran * dt.jumlah),
            CONCAT('Restorasi pembatalan ', NEW.kode_transaksi)
        FROM detail_transaksi dt
        JOIN produk p ON dt.id_produk = p.id_produk
        JOIN resep r ON p.id_produk = r.id_produk
        WHERE dt.id_transaksi = NEW.id_transaksi
          AND p.pakai_resep = 1;

        -- Kembalikan stok siap jual untuk produk non-resep
        UPDATE produk p
        JOIN detail_transaksi dt ON p.id_produk = dt.id_produk
        SET p.stok_siap_jual = p.stok_siap_jual + dt.jumlah
        WHERE dt.id_transaksi = NEW.id_transaksi
          AND p.pakai_resep = 0;
    END IF;
END //

DELIMITER ;

-- ============================================================================
-- 5. STORED PROCEDURE REKAP OMSET PERIODE
-- ============================================================================

DELIMITER //

CREATE PROCEDURE sp_rekap_omset_periode(
    IN p_tanggal_mulai DATE,
    IN p_tanggal_selesai DATE
)
BEGIN
    SELECT
        p_tanggal_mulai AS periode_awal,
        p_tanggal_selesai AS periode_akhir,
        COUNT(id_transaksi) AS jumlah_transaksi_selesai,
        COALESCE(SUM(total_harga), 0.00) AS total_omset,
        COALESCE(AVG(total_harga), 0.00) AS rata_rata_transaksi
    FROM transaksi
    WHERE status_pesanan = 'selesai'
      AND DATE(tanggal_transaksi) BETWEEN p_tanggal_mulai AND p_tanggal_selesai;
END //

DELIMITER ;

-- ============================================================================
-- 6. DATA SEEDING AWAL (SAMPLE DATA VALID UNTUK PENGUJIAN)
-- ============================================================================

INSERT INTO pengguna (nama_lengkap, username, password_hash, role) VALUES
('Admin KopiNara', 'admin_nara', '$2y$10$examplehashadminkopinara12345', 'admin'),
('Rina Kasir', 'rina_kasir', '$2y$10$examplehashkasirkopinara12345', 'kasir'),
('Dimas Barista', 'dimas_barista', '$2y$10$examplehashbaristakopinara123', 'barista');

INSERT INTO kategori (nama_kategori, deskripsi) VALUES
('Espresso Based', 'Minuman kopi berbasis ekstraksi espresso'),
('Signature KopiNara', 'Menu kopi susu khas racikan KopiNara'),
('Non-Coffee', 'Minuman cokelat, matcha, dan teh'),
('Pastry & Snack', 'Makanan pendamping siap saji');

INSERT INTO bahan_baku (kode_bahan, nama_bahan, satuan, stok_saat_ini, stok_minimum, harga_satuan) VALUES
('BHN-001', 'Biji Kopi House Blend Arabica', 'gram', 5000.00, 1000.00, 250.00),
('BHN-002', 'Susu UHT Full Cream', 'ml', 10000.00, 2000.00, 18.00),
('BHN-003', 'Gula Aren Cair Organik', 'ml', 3000.00, 500.00, 35.00),
('BHN-004', 'Bubuk Matcha Ceremonial', 'gram', 1000.00, 200.00, 450.00),
('BHN-005', 'Es Batu Kristal', 'gram', 15000.00, 3000.00, 5.00);

INSERT INTO produk (id_kategori, kode_produk, nama_produk, harga_jual, stok_siap_jual, pakai_resep) VALUES
(2, 'PRD-001', 'Es Kopi Susu Gula Aren Nara', 22000.00, 0, 1),
(1, 'PRD-002', 'Iced Americano', 18000.00, 0, 1),
(3, 'PRD-003', 'Matcha Latte', 25000.00, 0, 1),
(4, 'PRD-004', 'Butter Croissant', 20000.00, 25, 0);

INSERT INTO resep (id_produk, id_bahan, takaran) VALUES
-- Es Kopi Susu Gula Aren Nara
(1, 1, 18.00),
(1, 2, 120.00),
(1, 3, 25.00),
(1, 5, 100.00),
-- Iced Americano
(2, 1, 18.00),
(2, 5, 120.00),
-- Matcha Latte
(3, 4, 10.00),
(3, 2, 150.00),
(3, 5, 100.00);

-- Contoh Transaksi Valid (Otomatis memicu pemotongan stok & audit log)
INSERT INTO transaksi (kode_transaksi, id_pengguna, nama_pelanggan, metode_pembayaran, total_harga, jumlah_bayar, kembalian, status_pesanan)
VALUES ('TRX-20261206-001', 2, 'Budi Santoso', 'qris', 64000.00, 64000.00, 0.00, 'selesai');

INSERT INTO detail_transaksi (id_transaksi, id_produk, jumlah, harga_satuan, subtotal) VALUES
(1, 1, 2, 22000.00, 44000.00),
(1, 4, 1, 20000.00, 20000.00);
