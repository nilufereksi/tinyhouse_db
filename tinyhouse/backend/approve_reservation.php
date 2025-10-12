<?php
session_start();
require 'db.php';

if ($_SESSION['role'] !== 'owner') {
    header("Location: login.php");
    exit;
}

$res_id = $_GET['id'] ?? 0;

$stmt = $pdo->prepare("UPDATE reservations SET status = 'confirmed' WHERE reservation_id = ?");
$stmt->execute([$res_id]);

header("Location: owner_dashboard.php");
exit;
