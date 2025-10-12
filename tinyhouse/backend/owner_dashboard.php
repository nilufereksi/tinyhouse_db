<?php
session_start();
require 'db.php';

if ($_SESSION['role'] !== 'owner') {
    header("Location: login.php");
    exit;
}

$user_id = $_SESSION['user_id'];

// Ev ekleme işlemi
if ($_SERVER["REQUEST_METHOD"] === "POST") {
    $title = $_POST['title'];
    $desc = $_POST['desc'];
    $price = $_POST['price'];
    $loc = $_POST['loc'];

    $stmt = $pdo->prepare("INSERT INTO houses (owner_id, title, description, price, location) VALUES (?, ?, ?, ?, ?)");
    $stmt->execute([$user_id, $title, $desc, $price, $loc]);
}

// Kendi evlerini al
$stmt = $pdo->prepare("SELECT * FROM houses WHERE owner_id = ?");
$stmt->execute([$user_id]);
$houses = $stmt->fetchAll();

// Gelen rezervasyonlar
$stmt2 = $pdo->prepare("
    SELECT r.*, u.name, h.title FROM reservations r
    JOIN users u ON r.renter_id = u.user_id
    JOIN houses h ON r.house_id = h.house_id
    WHERE h.owner_id = ?
    ORDER BY r.created_at DESC
");
$stmt2->execute([$user_id]);
$incoming = $stmt2->fetchAll();

// Tamamlanan ve iptal edilen rezervasyonlar
$stmt3 = $pdo->prepare("
    SELECT r.*, u.name, h.title FROM reservations r
    JOIN users u ON r.renter_id = u.user_id
    JOIN houses h ON r.house_id = h.house_id
    WHERE h.owner_id = ? AND r.status IN ('confirmed', 'canceled')
    ORDER BY r.updated_at DESC
");
$stmt3->execute([$user_id]);
$history = $stmt3->fetchAll();

// Yorumları çek
$stmt4 = $pdo->prepare("
    SELECT c.comment_text, c.rating, h.title, u.name
    FROM comments c
    JOIN reservations r ON c.reservation_id = r.reservation_id
    JOIN houses h ON r.house_id = h.house_id
    JOIN users u ON r.renter_id = u.user_id

    WHERE h.owner_id = ?
    ORDER BY c.created_at DESC
");
$stmt4->execute([$user_id]);
$yorumlar = $stmt4->fetchAll();

// Grafik verisi
$stmtChart = $pdo->prepare("
    SELECT DATE(r.check_in) AS tarih, COUNT(*) AS rezervasyon_sayisi, SUM(p.amount) AS gelir
    FROM reservations r
    LEFT JOIN payments p ON r.reservation_id = p.reservation_id
    WHERE r.house_id IN (SELECT house_id FROM houses WHERE owner_id = ?)
    GROUP BY DATE(r.check_in)
");
$stmtChart->execute([$user_id]);
$chartData = $stmtChart->fetchAll();
?>

<!DOCTYPE html>
<html>
<head>
    <link rel="stylesheet" href="style.css">
    <title>Owner Panel</title>
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
</head>
<body>
<h2>Ev Ekle</h2>
<form method="post">
    <input name="title" placeholder="Başlık" required><br>
    <textarea name="desc" placeholder="Açıklama" required></textarea><br>
    <input type="number" name="price" placeholder="Fiyat" required><br>
    <input name="loc" placeholder="Lokasyon" required><br>
    <button type="submit">Evi Ekle</button>
</form>

<h2>Evlerim</h2>
<ul>
<?php foreach ($houses as $h): ?>
    <li><?= $h['title'] ?> - <?= $h['location'] ?> - <?= $h['price'] ?> ₺</li>
<?php endforeach; ?>
</ul>

<h2>Gelen Rezervasyonlar</h2>
<ul>
<?php foreach ($incoming as $r): ?>
    <li>
        <?= $r['name'] ?> - <?= $r['title'] ?> |
        <?= $r['check_in'] ?> - <?= $r['check_out'] ?> |
        <?= $r['status'] ?>
        <?php if ($r['status'] === 'pending'): ?>
            <a href="approve_reservation.php?id=<?= $r['reservation_id'] ?>">[Onayla]</a>
        <?php endif; ?>
    </li>
<?php endforeach; ?>
</ul>

<h2>Tamamlanan / İptal Edilen Rezervasyonlar</h2>
<ul>
<?php foreach ($history as $r): ?>
    <li><?= $r['name'] ?> - <?= $r['title'] ?> | <?= $r['check_in'] ?> - <?= $r['check_out'] ?> | <?= $r['status'] ?></li>
<?php endforeach; ?>
</ul>

<h2>Yorumlar</h2>
<ul>
<?php foreach ($yorumlar as $y): ?>
    <li><strong><?= $y['title'] ?></strong> - <?= $y['comment_text'] ?> (<?= $y['rating'] ?>/5) - <?= $y['name'] ?></li>
<?php endforeach; ?>
</ul>

<h2>Gelir Grafiği</h2>
<canvas id="gelirChart" width="600" height="300"></canvas>
<script>
const ctx = document.getElementById('gelirChart').getContext('2d');
const chartData = {
    labels: <?= json_encode(array_column($chartData, 'tarih')) ?>,
    datasets: [{
        label: 'Toplam Gelir (TL)',
        data: <?= json_encode(array_map('floatval', array_column($chartData, 'gelir'))) ?>,
        backgroundColor: 'rgba(75, 192, 192, 0.6)',
        borderColor: 'rgba(75, 192, 192, 1)',
        borderWidth: 1
    }]
};
new Chart(ctx, {
    type: 'bar',
    data: chartData
});
</script>

<a href="logout.php">Çıkış</a>
</body>
</html>
