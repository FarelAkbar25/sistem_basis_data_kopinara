# KopiNara POS — Sistem Point of Sale & Manajemen Inventaris Kafe

Proyek Ujian Akhir Semester (UAS) Mata Kuliah **Sistem Basis Data (SIF625202)** — Program Studi S1 Sistem Informasi, Jurusan Ilmu Komputer, Fakultas Matematika dan Ilmu Pengetahuan Alam, Universitas Lampung (Studi Kasus **SBD-05**).

Aplikasi web berbasis **Python (Flask)** dan **MySQL** yang mengintegrasikan transaksi kasir (*Point of Sale*), pengelolaan antrean pesanan, pencetakan struk, pemotongan/pengembalian stok bahan baku otomatis berbasis resep, serta dashboard dan laporan analitik agregasi untuk pemilik kafe (*Owner*).

---

## Fitur Utama & Arsitektur Basis Data

* **Skema Relasional Ternormalisasi (8 Tabel – 3NF):** `pengguna`, `kategori`, `produk`, `bahan_baku`, `resep` (tabel asosiatif relasi M:N antara `produk` dan `bahan_baku`), `transaksi`, `detail_transaksi`, dan `perubahan_stok` (audit log stok dengan aturan *exclusive FK* antara `id_produk` dan `id_bahan`).
* **Integritas & Constraint Ketat:** Penerapan `PRIMARY KEY`, `FOREIGN KEY` (`ON UPDATE CASCADE`, serta `ON DELETE RESTRICT` atau `CASCADE` sesuai relasi), `UNIQUE`, `NOT NULL`, `CHECK`, dan presisi desimal (`DECIMAL(12,4)` / `DECIMAL(10,4)`) untuk takaran bahan baku.
* **4 Database Views:** `v_laporan_penjualan`, `v_detail_penjualan` (gabungan 5 tabel), `v_performa_produk` (gabungan 4 tabel), dan `v_stok_bahan` (gabungan 3 tabel).
* **3 Trigger Otomatis:**
  * `trg_before_insert_perubahan_stok` untuk validasi *exclusive FK* (`id_produk` atau `id_bahan` harus terisi tepat salah satu).
  * `trg_after_insert_detail` untuk memeriksa kecukupan bahan baku (`SIGNAL SQLSTATE '45000'` jika kurang), mengurangi kuota produk dan stok bahan baku sesuai resep, serta mencatat riwayat ke `perubahan_stok`.
  * `trg_after_update_transaksi_batal` untuk mengembalikan kuota produk dan stok bahan baku serta mencatat riwayat saat pesanan diubah menjadi `Dibatalkan`.
* **Stored Procedure & Function:** `sp_rekap_omset_periode` untuk rekapitulasi omset periode dan `fn_porsi_tersedia` untuk menghitung estimasi porsi siap jual dari stok bahan baku.
* **Metode Pembayaran:** Mendukung `Tunai` (dengan kalkulasi kembalian dan nominal cepat) serta metode non-tunai (`QRIS`, `Kartu Debit/Kredit`, `Transfer / E-Wallet`) dengan modal konfirmasi sebelum transaksi disimpan.
* **Keamanan & Transaksi ACID:** Menggunakan *Parameterized Query* (`%s`), *password hashing* `PBKDF2-SHA256`, pembatasan akses peran (`kasir` dan `owner`), serta transaksi `COMMIT` dan `ROLLBACK`.

---

## Struktur Direktori Proyek

```text
sistem_basis_data_kopinara/
├── database/
│   ├── kopinara_db.sql               # Skema lengkap + trigger + view + SP/func + data sampel
│   ├── kopinara_db_demo_kosong.sql   # Skema + data master tanpa riwayat transaksi
│   ├── migrasi_metode_pembayaran.sql # Skrip migrasi kolom metode_pembayaran (jika diperlukan)
│   └── query_demo.sql                # Kumpulan kueri pengujian & skenario live demo SQL
├── docs/                             # Dokumen laporan dan bahan pendukung
├── templates/                        # 9 antarmuka HTML (Kasir & Owner)
├── .env.example                      # Contoh konfigurasi environment database
├── .gitignore                        # Daftar file/folder yang diabaikan Git
├── app.py                            # Aplikasi utama Flask
├── cek_sinkron.py                    # Skrip pengecekan sinkronisasi aplikasi, template, dan SQL
├── db.py                             # Modul koneksi & helper kueri MySQL
├── requirements.txt                  # Daftar dependensi Python
└── README.md                         # Dokumentasi proyek & panduan menjalankan aplikasi
```

---

## Panduan Menjalankan Proyek dari Awal di VS Code

### 1. Siapkan MySQL (Laragon / XAMPP) & Impor Database
1. Buka **Laragon** (atau XAMPP) dan jalankan layanan **MySQL** (port `3306`).
2. Buka **HeidiSQL** atau **phpMyAdmin**, lalu impor file **`database/kopinara_db.sql`** (file ini akan membuat/mengatur database `kopinara_db` beserta tabel, *trigger*, *view*, *stored procedure/function*, dan data awal).
   * *Opsional:* Gunakan **`database/kopinara_db_demo_kosong.sql`** jika ingin memulai simulasi tanpa riwayat transaksi awal.

### 2. Buka Folder Proyek di VS Code
1. Ekstrak folder proyek (atau *clone* repository GitHub) ke direktori kerja lokal Anda, misalnya `C:\Users\<NamaUser>\Documents\sistem_basis_data_kopinara`.
2. Buka **Visual Studio Code**, pilih **File > Open Folder...**, lalu pilih folder `sistem_basis_data_kopinara`.
3. Buka terminal terintegrasi di VS Code dengan menekan **`Ctrl + `** (atau menu **Terminal > New Terminal**).

### 3. Konfigurasi `.env` (Opsional)
Secara *default*, koneksi menggunakan `host=127.0.0.1`, `port=3306`, `user=root`, `password` kosong, dan `database=kopinara_db`. Jika konfigurasi MySQL di komputer Anda berbeda:
1. Salin `.env.example` menjadi `.env`:
   ```bash
   # Windows (Command Prompt / PowerShell)
   copy .env.example .env

   # Linux / macOS
   cp .env.example .env
   ```
2. Sesuaikan nilai `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, dan `DB_NAME` di dalam `.env`.

### 4. Buat Virtual Environment, Instal Dependensi, & Jalankan `app.py`
Jalankan perintah berikut di terminal VS Code:

**Windows (PowerShell):**
```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
python app.py
```
*(Jika muncul pesan pembatasan eksekusi skrip di PowerShell, jalankan `Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned` terlebih dahulu, atau gunakan Command Prompt `cmd` dengan `.\.venv\Scripts\activate.bat`).*

**Linux / macOS:**
```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python app.py
```

### 5. Akses Aplikasi di Browser
Setelah server Flask berjalan, buka peramban dan akses:
* **URL Aplikasi:** `http://127.0.0.1:5000`

---

## Akun Uji (Login)

| Peran | Username | Password |
|---|---|---|
| **Owner** | `owner`, `owner2` | `owner123` |
| **Kasir** | `kasir1` … `kasir13` | `kasir123` |

*Catatan: Kata sandi disimpan dalam bentuk hash `PBKDF2-SHA256` di tabel `pengguna`.*

---

## Menjaga Sinkronisasi Aplikasi & Database

Setiap kali Anda mengubah `app.py`, berkas di folder `templates/`, atau berkas `.sql`, jalankan perintah berikut di terminal:

```bash
python cek_sinkron.py
```

Skrip ini memeriksa kesesuaian kolom `INSERT`, nama tabel/view pada `FROM`/`JOIN`, variabel serta atribut di template HTML, *endpoint* `url_for()`, dan konsistensi definisi `CREATE TABLE` antara `database/kopinara_db.sql` dan `database/kopinara_db_demo_kosong.sql`.