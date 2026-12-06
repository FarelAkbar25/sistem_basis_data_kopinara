-- ============================================================================
-- SKRIP PENGUJIAN & LIVE DEMO BASIS DATA - KOPINARA POS (SBD-05)
-- ============================================================================
USE kopinara_db;

-- ----------------------------------------------------------------------------
-- 1. VERIFIKASI JUMLAH DATA SAMPEL (SYARAT MINIMAL 15-20 BARIS PER TABEL)
-- ----------------------------------------------------------------------------
SELECT 'pengguna' AS nama_tabel, COUNT(*) AS jumlah_baris FROM pengguna
UNION ALL SELECT 'kategori', COUNT(*) FROM kategori
UNION ALL SELECT 'produk', COUNT(*) FROM produk
UNION ALL SELECT 'bahan_baku', COUNT(*) FROM bahan_baku
UNION ALL SELECT 'resep', COUNT(*) FROM resep
UNION ALL SELECT 'transaksi', COUNT(*) FROM transaksi
UNION ALL SELECT 'detail_transaksi', COUNT(*) FROM detail_transaksi
UNION ALL SELECT 'log_stok', COUNT(*) FROM log_stok;

-- ----------------------------------------------------------------------------
-- 2. PENGUJIAN 4 VIEW (JOIN MULTI-TABEL & AGREGASI)
-- ----------------------------------------------------------------------------
-- a. Rekap laporan penjualan per transaksi
SELECT * FROM v_laporan_penjualan ORDER BY waktu_transaksi DESC LIMIT 10;

-- b. Rincian item terjual gabungan 5 tabel (transaksi, detail, produk, kategori, pengguna)
SELECT * FROM v_detail_penjualan LIMIT 10;

-- c. Analisis performa & omset per produk
SELECT * FROM v_performa_produk ORDER BY total_terjual DESC;

-- d. Pemantauan status ketersediaan stok bahan baku
SELECT * FROM v_stok_bahan;

-- ----------------------------------------------------------------------------
-- 3. PENGUJIAN STORED PROCEDURE & STORED FUNCTION
-- ----------------------------------------------------------------------------
-- a. Memanggil Stored Procedure rekap omset pada rentang tanggal tertentu
CALL sp_rekap_omset_periode('2026-01-01', '2026-12-31');

-- b. Memanggil Stored Function kalkulasi porsi maksimal yang bisa dibuat dari stok resep
SELECT
    p.id,
    p.nama_produk,
    fn_porsi_tersedia(p.id) AS estimasi_porsi_tersedia
FROM produk p
ORDER BY p.id ASC;

-- ----------------------------------------------------------------------------
-- 4. PENGUJIAN TRIGGER OTOMATIS & ACID TRANSACTION (COMMIT / ROLLBACK)
-- ----------------------------------------------------------------------------
-- a. Cek stok bahan baku sebelum transaksi uji coba
SELECT id, nama_bahan, stok, satuan FROM bahan_baku WHERE id IN (1, 2, 3);

-- b. Simulasi transaksi berhasil (memicu trg_after_insert_detail -> stok berkurang)
START TRANSACTION;

INSERT INTO transaksi (kode_transaksi, id_kasir, nama_pelanggan, metode_pembayaran, total_harga, bayar, kembalian, status_pesanan)
VALUES ('TRX-DEMO-001', 2, 'Pelanggan Demo', 'QRIS', 28000, 28000, 0, 'Diproses');

SET @id_trx_demo = LAST_INSERT_ID();

INSERT INTO detail_transaksi (id_transaksi, id_produk, jumlah, harga_satuan, subtotal)
VALUES (@id_trx_demo, 1, 1, 28000, 28000);

COMMIT;

-- Verifikasi perubahan stok & catatan audit log_stok otomatis
SELECT id, nama_bahan, stok, satuan FROM bahan_baku WHERE id IN (1, 2, 3);
SELECT * FROM log_stok ORDER BY id DESC LIMIT 5;

-- c. Simulasi pembatalan transaksi (memicu trg_after_update_transaksi_batal -> stok kembali)
UPDATE transaksi
SET status_pesanan = 'Dibatalkan'
WHERE kode_transaksi = 'TRX-DEMO-001';

-- Verifikasi stok bahan baku kembali seperti semula
SELECT id, nama_bahan, stok, satuan FROM bahan_baku WHERE id IN (1, 2, 3);
SELECT * FROM log_stok ORDER BY id DESC LIMIT 5;

-- d. Simulasi ACID ROLLBACK ketika terjadi pelanggaran constraint / stok tidak mencukupi
START TRANSACTION;

INSERT INTO transaksi (kode_transaksi, id_kasir, nama_pelanggan, metode_pembayaran, total_harga, bayar, kembalian, status_pesanan)
VALUES ('TRX-DEMO-FAIL', 2, 'Pelanggan Gagal', 'Tunai', 2800000, 2800000, 0, 'Diproses');

-- Contoh skenario gagal karena pemesanan melebihi stok bahan baku (misal 999 porsi)
-- Trigger akan melempar SIGNAL SQLSTATE '45000' sehingga seluruh transaksi di-ROLLBACK
INSERT INTO detail_transaksi (id_transaksi, id_produk, jumlah, harga_satuan, subtotal)
VALUES (LAST_INSERT_ID(), 1, 999, 28000, 27972000);

ROLLBACK;
