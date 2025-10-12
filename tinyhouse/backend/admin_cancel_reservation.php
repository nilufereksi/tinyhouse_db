<?php
require 'db.php';
session_start();

if ($_SESSION['role'] !== 'admin') {
    header("Location: login.php");
    exit;
}

if (isset($_GET['id'])) {
    $id = $_GET['id'];
    $stmt = $pdo->prepare("UPDATE reservations SET status = 'canceled' WHERE reservation_id = ?");
    $stmt->execute([$id]);
}

header("Location: admin_dashboard.php");
exit;
?>
