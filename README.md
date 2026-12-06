# KopiNara POS – Sistem Point of Sale & Manajemen Inventaris Kafe

Proyek Ujian Akhir Semester (UAS) Mata Kuliah **Sistem Basis Data (SIF625202)** – Program Studi S1 Sistem Informasi, Universitas Lampung (Studi Kasus **SBD-05**).

## Fitur Utama & Arsitektur Basis Data
- **8 Tabel Relasional (3NF):** `pengguna`, `kategori`, `produk`, `bahan_baku`, `resep` (tabel asosiatif M:N), `transaksi`, `detail_transaksi`, dan `perubahan_stok` (audit log).
- **4 Database Views:** `v_laporan_penjualan`, `v_detail_penjualan` (5 tabel), `v_performa_produk` (4 tabel), dan `v_stok_bahan` (3 tabel).
- **3 Triggers:** Validasi exclusive FK pada `perubahan_stok`, pemotongan kuota & stok bahan baku otomatis via `resep` saat penjualan (`SIGNAL SQLSTATE '45000'` jika bahan kurang), serta pengembalian stok otomatis saat pembatalan.
- **Stored Procedure & Function:** `sp_rekap_omset_periode` dan `fn_porsi_tersedia`.
- **Keamanan & ACID:** Parameterized Query (`%s`), password hash `PBKDF2-SHA256`, serta `COMMIT`/`ROLLBACK` atomik pada transaksi kasir.

## Cara Menjalankan Proyek di Komputer Lokal

1. **Siapkan Database MySQL (Laragon / XAMPP):**
   - Jalankan layanan **MySQL** (port `3306`).
   - Buka **HeidiSQL** atau **phpMyAdmin**, lalu impor file `database/kopinara_db.sql`.
2. **Konfigurasi Environment (Opsional):**
   - Salin `.env.example` menjadi `.env` jika username/password MySQL berbeda dari default (`root` tanpa password).
3. **Instal Dependensi & Jalankan Aplikasi:**
   ```bash
   python -m venv venv
   venv\Scripts\activate
   pip install -r requirements.txt
   python app.py