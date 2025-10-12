<?php
session_start();
require 'db.php';

if ($_SESSION['role'] !== 'admin') {
    header("Location: login.php");
    exit;
}

$id = $_GET['id'] ?? 0;
$status = basename($_SERVER['PHP_SELF']) === 'deactivate_user.php' ? 0 : 1;

$stmt = $pdo->prepare("UPDATE users SET is_active = ? WHERE user_id = ?");
$stmt->execute([$status, $id]);

header("Location: admin_dashboard.php");
exit;
