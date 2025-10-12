<?php
$conn = new mysqli("localhost", "root", "", "tinyhouse_db");

if ($conn->connect_error) {
    die("Bağlantı hatası: " . $conn->connect_error);
}
echo "Veritabanına başarıyla bağlandı!";
?>
