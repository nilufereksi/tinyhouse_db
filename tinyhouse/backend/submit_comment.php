<?php
session_start();
require 'db.php';

if ($_SESSION['role'] !== 'renter') {
    header("Location: login.php");
    exit;
}

$user_id = $_SESSION['user_id'];
$house_id = $_POST['house_id'] ?? null;
$reservation_id = $_POST['reservation_id'] ?? null;
$comment_text = $_POST['comment_text'] ?? null;
$rating = $_POST['rating'] ?? null;

// Zorunlu alanlar kontrolü
if (!$comment_text || !$rating || !$house_id) {
    echo "<p style='color:red;'>Eksik bilgi gönderildi.</p>";
    exit;
}

// Sadece geçerli bir reservation_id varsa kontrol yap
if (is_numeric($reservation_id)) {
    $check = $pdo->prepare("SELECT * FROM reservations WHERE reservation_id = ? AND renter_id = ?");
    $check->execute([$reservation_id, $user_id]);
    if ($check->rowCount() === 0) {
        echo "<p style='color:red;'>Yetkisiz yorum denemesi.</p>";
        exit;
    }
} else {
    $reservation_id = null; // Boşsa NULL olarak gönder
}

// Yorum kaydı
$stmt = $pdo->prepare("INSERT INTO comments (reservation_id, user_id, house_id, comment_text, rating, created_at)
                       VALUES (?, ?, ?, ?, ?, NOW())");
$stmt->execute([
    $reservation_id,
    $user_id,
    $house_id,
    $comment_text,
    $rating
]);

header("Location: house_detail.php?id=$house_id");
exit;

