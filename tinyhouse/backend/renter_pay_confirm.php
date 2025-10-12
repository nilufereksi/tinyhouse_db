<?php
session_start();
require 'db.php';

if ($_SESSION['role'] !== 'renter') {
    header("Location: login.php");
    exit;
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $reservation_id = $_POST['reservation_id'];
    $amount = $_POST['amount'];
    $method = $_POST['payment_method'];

    $stmt = $pdo->prepare("INSERT INTO payments (reservation_id, amount, payment_method, payment_status)
                           VALUES (?, ?, ?, 'success')");
    $stmt->execute([$reservation_id, $amount, $method]);

    // Trigger otomatik olarak payment_status='paid' güncelleyecek

    echo "<p>✅ Ödeme başarılı. <a href='renter_dashboard.php'>Geri dön</a></p>";
}
?>
