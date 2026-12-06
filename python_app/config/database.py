import mysql.connector
from mysql.connector import Error

DB_CONFIG = {
    "host": "localhost",
    "port": 3306,
    "user": "root",
    "password": "",          # Kosongkan jika memakai default XAMPP/Laragon
    "database": "db_kopinara"
}


def get_connection():
    """Membuka dan mengembalikan objek koneksi database MySQL."""
    try:
        conn = mysql.connector.connect(**DB_CONFIG)
        if conn.is_connected():
            return conn
    except Error as err:
        print(f"[DB ERROR] Gagal terhubung ke MySQL: {err}")
        return None


if __name__ == "__main__":
    # Pengujian mandiri koneksi database
    koneksi = get_connection()
    if koneksi:
        print("Berhasil terhubung ke database Kopinara (Python)!")
        koneksi.close()
