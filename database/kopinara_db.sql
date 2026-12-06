-- ============================================================================
-- DATABASE : kopinara_db (Final UAS - 8 Tabel 3NF)
-- PROYEK   : Perancangan Basis Data Penjualan dan Manajemen Inventaris
--            pada UMKM Coffee Shop (KopiNara POS) - Studi Kasus SBD-05
-- DBMS     : MySQL 8.0+ / MariaDB 10.4+ (Laragon)
-- VARIAN   : DENGAN DATA TRANSAKSI CONTOH (Default)
-- ============================================================================

DROP DATABASE IF EXISTS kopinara_db;
CREATE DATABASE kopinara_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE kopinara_db;

-- 1. PENGGUNA (Hak Akses: Owner & Kasir)
CREATE TABLE pengguna (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(100) NOT NULL,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,          -- Hash PBKDF2-SHA256 (werkzeug)
    role ENUM('owner','kasir') NOT NULL DEFAULT 'kasir',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 2. KATEGORI MENU
CREATE TABLE kategori (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama_kategori VARCHAR(100) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- 3. PRODUK / MENU (Soft delete via is_active)
CREATE TABLE produk (
    id INT AUTO_INCREMENT PRIMARY KEY,
    id_kategori INT NOT NULL,
    nama_produk VARCHAR(100) NOT NULL UNIQUE,
    harga DECIMAL(12,2) NOT NULL CHECK (harga >= 1000 AND harga <= 10000000),
    stok_kuota INT NOT NULL DEFAULT 0 CHECK (stok_kuota >= 0 AND stok_kuota <= 2000),
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    CONSTRAINT fk_produk_kategori FOREIGN KEY (id_kategori)
        REFERENCES kategori(id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 4. BAHAN BAKU GUDANG (Presisi 4 desimal untuk takaran resep)
CREATE TABLE bahan_baku (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama_bahan VARCHAR(100) NOT NULL UNIQUE,
    satuan VARCHAR(20) NOT NULL,
    stok_gudang DECIMAL(12,4) NOT NULL DEFAULT 0 CHECK (stok_gudang >= 0 AND stok_gudang <= 100000),
    stok_minimum DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (stok_minimum >= 0 AND stok_minimum <= 50000)
) ENGINE=InnoDB;

-- 5. RESEP (Tabel Asosiatif pengurai relasi M:N produk <-> bahan_baku)
CREATE TABLE resep (
    id_produk INT NOT NULL,
    id_bahan INT NOT NULL,
    jumlah_pakai DECIMAL(10,4) NOT NULL CHECK (jumlah_pakai > 0 AND jumlah_pakai <= 1000),
    PRIMARY KEY (id_produk, id_bahan),
    CONSTRAINT fk_resep_produk FOREIGN KEY (id_produk)
        REFERENCES produk(id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_resep_bahan FOREIGN KEY (id_bahan)
        REFERENCES bahan_baku(id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 6. TRANSAKSI (Header Penjualan)
CREATE TABLE transaksi (
    id INT AUTO_INCREMENT PRIMARY KEY,
    kode_trx VARCHAR(30) NOT NULL UNIQUE,
    id_kasir INT NOT NULL,
    tipe_pesanan ENUM('Dine-In','Takeaway') NOT NULL DEFAULT 'Dine-In',
    total_bayar DECIMAL(12,2) NOT NULL CHECK (total_bayar >= 0),
    uang_diterima DECIMAL(12,2) NOT NULL CHECK (uang_diterima >= 0),
    kembalian DECIMAL(12,2) NOT NULL DEFAULT 0 CHECK (kembalian >= 0),
    status_pesanan ENUM('Diproses','Siap Disajikan','Selesai','Dibatalkan') NOT NULL DEFAULT 'Diproses',
    tanggal_trx DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_trx_kasir FOREIGN KEY (id_kasir)
        REFERENCES pengguna(id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 7. DETAIL TRANSAKSI (harga_satuan menyimpan snapshot harga saat transaksi)
CREATE TABLE detail_transaksi (
    id INT AUTO_INCREMENT PRIMARY KEY,
    id_transaksi INT NOT NULL,
    id_produk INT NOT NULL,
    qty INT NOT NULL CHECK (qty > 0 AND qty <= 100),
    harga_satuan DECIMAL(12,2) NOT NULL CHECK (harga_satuan >= 0),
    catatan VARCHAR(255) DEFAULT '-',
    subtotal DECIMAL(12,2) NOT NULL CHECK (subtotal >= 0),
    CONSTRAINT uq_detail_trx_produk UNIQUE (id_transaksi, id_produk),
    CONSTRAINT fk_detail_trx FOREIGN KEY (id_transaksi)
        REFERENCES transaksi(id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_detail_produk FOREIGN KEY (id_produk)
        REFERENCES produk(id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 8. PERUBAHAN STOK / AUDIT LOG (Exclusive Arc: tepat salah satu FK terisi)
CREATE TABLE perubahan_stok (
    id INT AUTO_INCREMENT PRIMARY KEY,
    id_produk INT NULL,
    id_bahan INT NULL,
    jenis_perubahan ENUM('masuk','keluar','penyesuaian') NOT NULL,
    jumlah DECIMAL(12,4) NOT NULL CHECK (jumlah > 0 AND jumlah <= 100000),
    keterangan VARCHAR(255) NOT NULL,
    waktu DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_ps_produk FOREIGN KEY (id_produk)
        REFERENCES produk(id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_ps_bahan FOREIGN KEY (id_bahan)
        REFERENCES bahan_baku(id) ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

