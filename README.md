# Sistem Basis Data KopiNara (v5)

Repositori perancangan dan implementasi sistem basis data relasional untuk operasional kedai kopi **KopiNara**, mencakup manajemen menu, komposisi resep, kontrol stok bahan baku berbasis audit, serta pencatatan transaksi kasir.

## Fitur Utama Database (v5)

- **Normalisasi 3NF (8 Tabel Utama):** `pengguna`, `kategori`, `produk`, `bahan_baku`, `resep`, `transaksi`, `detail_transaksi`, dan `perubahan_stok`.
- **Validasi Pembayaran & Integritas Bisnis:** `CHECK` constraint menjamin nominal pembayaran minimal sama dengan total tagihan serta perhitungan kembalian yang akurat.
- **Otomatisasi Stok & Audit Trail:** Trigger memotong stok bahan baku sesuai takaran resep secara otomatis saat item transaksi masuk dan mencatat setiap mutasi ke `perubahan_stok`.
- **Proteksi Status & Immutability:** Detail transaksi bersifat _immutable_ setelah tercatat, dan status pesanan yang telah `selesai` atau `dibatalkan` terkunci dari perubahan mundur (disertai restorasi stok otomatis saat pembatalan).
- **Soft Delete & Sinkronisasi Katalog:** Penghapusan non-destruktif pada bahan baku (`is_deleted`) serta perhitungan porsi tersedia secara _real-time_ melalui fungsi `fn_porsi_tersedia` dan view `v_katalog_menu`.

## Struktur Skema Objek

| Kategori      | Nama Objek                                                                                                                    | Fungsi                                                                         |
| :------------ | :---------------------------------------------------------------------------------------------------------------------------- | :----------------------------------------------------------------------------- |
| **Function**  | `fn_porsi_tersedia`                                                                                                           | Menghitung kapasitas porsi maksimal berdasarkan stok bahan baku aktif          |
| **Views**     | `v_laporan_penjualan`, `v_detail_penjualan`, `v_performa_produk`, `v_stok_bahan`, `v_katalog_menu`                            | Pelaporan omset, performa menu, peringatan stok menipis, dan katalog kasir     |
| **Triggers**  | `trg_before_insert_perubahan_stok`, `trg_after_insert_detail`, `trg_before_update_detail`, `trg_after_update_transaksi_batal` | Sinkronisasi stok, pencatatan audit, penguncian nota, dan restorasi pembatalan |
| **Procedure** | `sp_rekap_omset_periode`                                                                                                      | Rekapitulasi total transaksi dan omset berdasarkan rentang tanggal             |

## Cara Menjalankan (Laragon / HeidiSQL)

1. Pastikan layanan **MySQL / MariaDB** pada Laragon sudah berjalan.
2. Buka **HeidiSQL** atau terminal MySQL, lalu jalankan skrip `database/kopinara_v5_seed.sql`.
3. Skrip akan membuat database `db_kopinara_v5` beserta seluruh tabel, _function_, _views_, _triggers_, _stored procedure_, dan data pengujian awal.
