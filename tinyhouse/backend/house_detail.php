<?php
session_start();
require 'db.php';

if ($_SESSION['role'] !== 'renter') {
    header("Location: login.php");
    exit;
}

$house_id = $_GET['id'] ?? 0;

$stmt = $pdo->prepare("SELECT * FROM houses WHERE house_id = ?");
$stmt->execute([$house_id]);
$house = $stmt->fetch();

if (!$house) {
    die("Ev bulunamadı.");
}

// Rezervasyon yapılırsa:
if ($_SERVER["REQUEST_METHOD"] === "POST") {
    $checkin = $_POST['check_in'];
    $checkout = $_POST['check_out'];
    $renter_id = $_SESSION['user_id'];

    $stmt = $pdo->prepare("INSERT INTO reservations (renter_id, house_id, check_in, check_out, status, payment_status) VALUES (?, ?, ?, ?, 'pending', 'unpaid')");
    $stmt->execute([$renter_id, $house_id, $checkin, $checkout]);

    echo "<p style='color:green;'>Rezervasyon talebiniz alındı.</p>";
}
?>

<!DOCTYPE html>
<html>
<head>
    <link rel="stylesheet" href="style.css">
    <title><?= $house['title'] ?></title></head>
<body>
<h2><?= $house['title'] ?> - <?= $house['price'] ?> ₺</h2>
<p><?= $house['description'] ?></p>
<p>Lokasyon: <?= $house['location'] ?></p>

<h3>Rezervasyon Yap</h3>
<form method="post">
    Giriş Tarihi: <input type="date" name="check_in" required><br>
    Çıkış Tarihi: <input type="date" name="check_out" required><br>
    <button type="submit">Rezervasyon Yap</button>
</form>

<h4>Yorum Yap</h4>
<form method="post" action="submit_comment.php">
    <input type="hidden" name="reservation_id" value="<?= $r['reservation_id'] ?>">
    <input type="hidden" name="house_id" value="<?= $house_id ?>">
    
    <textarea name="comment_text" placeholder="Yorumunuz" required></textarea><br>
    
    <label>Puan:</label>
    <select name="rating" required>
        <option value="5">5 - Harika</option>
        <option value="4">4 - İyi</option>
        <option value="3">3 - Orta</option>
        <option value="2">2 - Kötü</option>
        <option value="1">1 - Berbat</option>
    </select><br>

    <button type="submit">Gönder</button>
</form>

<h5>Yorumlar</h5>
<?php
$stmt = $pdo->prepare("
    SELECT c.*, u.name FROM comments c
    JOIN users u ON c.user_id = u.user_id
    WHERE c.house_id = ?
    ORDER BY c.created_at DESC
");
$stmt->execute([$house['house_id']]);
$yorumlar = $stmt->fetchAll();

foreach ($yorumlar as $y) {
    echo "<div class='box'><strong>{$y['name']}:</strong> ⭐ {$y['rating']}<br>{$y['comment_text']}</div>";
}
?>



<a href="house_list.php">← Geri Dön</a>
</body>
</html>
