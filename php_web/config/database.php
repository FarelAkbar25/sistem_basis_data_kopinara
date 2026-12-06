<?php

$host     = "localhost";
$port     = "3306";
$db_name  = "db_kopinara";
$username = "root";
$password = ""; // Kosongkan jika memakai default XAMPP/Laragon

$dsn = "mysql:host=$host;port=$port;dbname=$db_name;charset=utf8mb4";

$options = [
    PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
    PDO::ATTR_EMULATE_PREPARES   => false,
];

try {
    $pdo = new PDO($dsn, $username, $password, $options);
} catch (PDOException $e) {
    die("Koneksi database Kopinara (PHP) gagal: " . $e->getMessage());
}
