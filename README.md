# KopiNara POS — Sistem Point of Sale & Manajemen Inventaris Kafe

Proyek **UAS Sistem Basis Data (SIF625202)** — Studi Kasus **SBD-05 (Point of Sale & Manajemen Restoran/Kafe)**.  
Aplikasi web berbasis **Python (Flask)** dan **MySQL** yang mengintegrasikan transaksi kasir (_Point of Sale_), manajemen antrean pesanan, pemotongan/pengembalian stok bahan baku otomatis berbasis resep (_Bill of Materials_), serta laporan analitik agregasi untuk pemilik kafe (_Owner_).

---

## Fitur Utama & Arsitektur Basis Data

- **Skema Relasional Ternormalisasi (8 Tabel – 3NF):** `pengguna`, `kategori`, `produk`, `bahan_baku`, `resep` (relasi M:N produk–bahan), `transaksi`, `detail_transaksi`, dan `log_stok`.
- **Integritas & Constraint Ketat:** Penerapan `PRIMARY KEY`, `FOREIGN KEY` (`ON DELETE RESTRICT` / `CASCADE`), `UNIQUE`, `NOT NULL`, `CHECK`, dan presisi `DECIMAL(12,4)` untuk takaran bahan baku.
- **Fitur Lanjutan DBMS:**
  - **4 View:** `v_laporan_penjualan`, `v_detail_penjualan`, `v_performa_produk`, dan `v_stok_bahan`.
  - **3 Trigger Otomatis:** Pemotongan stok bahan baku saat item terjual, validasi kecukupan stok resep sebelum transaksi diproses, dan pengembalian stok otomatis saat pesanan berstatus `Diproses` dibatalkan.
  - **Stored Procedure & Function:** `sp_rekap_omset_periode` untuk rekapitulasi penjualan berkala dan `fn_porsi_tersedia` untuk menghitung estimasi porsi siap jual berdasarkan stok bahan baku terkini.
- **Keamanan & Transaksi ACID:** Seluruh kueri SQL menggunakan _Prepared Statement_ (`%s`), _password hashing_ `PBKDF2-SHA256`, pembatasan hak akses berbasis peran (`Kasir` vs `Owner`), serta kontrol transaksi `COMMIT` dan `ROLLBACK`.

---

## Struktur Direktori

```text
sistem_basis_data_kopinara/
├── database/
│   ├── kopinara_db.sql               # Skema lengkap + trigger + view + SP/func + data sampel
│   ├── kopinara_db_demo_kosong.sql   # Skema + data master tanpa riwayat transaksi
│   └── query_demo.sql                # Kueri skenario pengujian & live demo SQL
├── docs/                             # Dokumen Laporan Teknis & Salindia Presentasi
├── templates/                        # 9 antarmuka HTML (Kasir & Owner)
├── .env.example                      # Contoh konfigurasi environment database
├── app.py                            # Backend utama Flask
├── db.py                             # Modul koneksi & helper Prepared Statement
├── requirements.txt                  # Dependensi Python
└── README.md                         # Panduan instalasi & penggunaan
```
