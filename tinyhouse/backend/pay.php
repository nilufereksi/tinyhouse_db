<?php
session_start();
require 'db.php';

if ($_SESSION['role'] !== 'renter') {
    header("Location: login.php");
    exit;
}

$reservation_id = $_GET['id'] ?? 0;

// Ödeme "başarılı" kabul edilir
$stmt = $pdo->prepare("UPDATE reservations SET payment_status = 'paid' WHERE reservation_id = ?");
$stmt->execute([$reservation_id]);

header("Location: renter_dashboard.php");
exit;
