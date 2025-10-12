<?php
session_start();
require 'db.php';

if ($_SESSION['role'] !== 'admin') {
    header("Location: login.php");
    exit;
}

// Kullanıcı arama
$search = $_GET['q'] ?? '';
$userQuery = "SELECT * FROM users";
if (!empty($search)) {
    $userQuery .= " WHERE name LIKE :search OR surname LIKE :search OR email LIKE :search";
    $stmt = $pdo->prepare($userQuery);
    $stmt->execute(['search' => "%$search%"]);
} else {
    $stmt = $pdo->query($userQuery);
}
$users = $stmt->fetchAll();

// Ödemeler
$payments = $pdo->query("SELECT p.*, r.renter_id, h.title 
    FROM payments p
    JOIN reservations r ON p.reservation_id = r.reservation_id
    JOIN houses h ON r.house_id = h.house_id
    ORDER BY p.payment_date DESC")->fetchAll();

$total = $pdo->query("SELECT SUM(amount) FROM payments WHERE payment_status = 'success'")->fetchColumn();

// Rezervasyon istatistikleri
$resStats = $pdo->query("
    SELECT 
        COUNT(*) AS total_res,
        SUM(payment_status = 'paid') AS paid_count,
        SUM(payment_status = 'unpaid') AS unpaid_count,
        SUM(CASE WHEN payment_status = 'paid' THEN 100 ELSE 0 END) AS revenue
    FROM reservations
")->fetch();

// Popüler evler
$popularHouses = $pdo->query("
    SELECT h.title, COUNT(*) AS res_count 
    FROM reservations r 
    JOIN houses h ON r.house_id = h.house_id 
    GROUP BY r.house_id 
    ORDER BY res_count DESC 
    LIMIT 5
")->fetchAll();

// Tüm rezervasyonlar (iptal için)
$reservations = $pdo->query("
    SELECT r.*, u.name AS renter_name, h.title AS house_title
    FROM reservations r
    JOIN users u ON r.renter_id = u.user_id
    JOIN houses h ON r.house_id = h.house_id
    ORDER BY r.created_at DESC
")->fetchAll();
?>
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8">
    <title>Admin Panel</title>
    <link rel="stylesheet" href="style.css">
</head>
<body>
<h2>💳 Ödeme Geçmişi</h2>
<p><strong>Toplam Gelir:</strong> <?= $total ?> TL</p>

<table border="1">
<tr><th>Ev</th><th>Kullanıcı (renter_id)</th><th>Tutar</th><th>Yöntem</th><th>Durum</th><th>Tarih</th></tr>
<?php foreach ($payments as $p): ?>
<tr>
    <td><?= htmlspecialchars($p['title']) ?></td>
    <td><?= $p['renter_id'] ?></td>
    <td><?= $p['amount'] ?> TL</td>
    <td><?= $p['payment_method'] ?></td>
    <td><?= $p['payment_status'] ?></td>
    <td><?= $p['payment_date'] ?></td>
</tr>
<?php endforeach; ?>
</table>

<h2>👥 Kullanıcılar</h2>
<form method="get">
    <input type="text" name="q" placeholder="İsim/E-posta ara" value="<?= htmlspecialchars($search) ?>">
    <button type="submit">Ara</button>
</form>

<ul>
<?php foreach ($users as $u): ?>
    <li>
        <?= $u['name'] ?> <?= $u['surname'] ?> (<?= $u['role'] ?>)
        <?php if ($u['is_active']): ?>
            <a href="deactivate_user.php?id=<?= $u['user_id'] ?>">[Pasifleştir]</a>
        <?php else: ?>
            <a href="activate_user.php?id=<?= $u['user_id'] ?>">[Aktifleştir]</a>
        <?php endif; ?>
    </li>
<?php endforeach; ?>
</ul>

<h3>📊 Sistem Özeti</h3>
<ul>
    <li>Toplam Rezervasyon: <?= $resStats['total_res'] ?></li>
    <li>Ödenmiş Rezervasyon: <?= $resStats['paid_count'] ?></li>
    <li>Bekleyen Ödeme: <?= $resStats['unpaid_count'] ?></li>
    <li>Tahmini Toplam Gelir: <?= $resStats['revenue'] ?> ₺</li>
</ul>

<h3>🏆 Popüler Evler</h3>
<ul>
<?php foreach ($popularHouses as $h): ?>
    <li><?= $h['title'] ?> - <?= $h['res_count'] ?> rezervasyon</li>
<?php endforeach; ?>
</ul>

<h3>📢 Bildirimler</h3>
<ul>
    <li><strong><?= count($users) ?></strong> aktif kullanıcı var.</li>
    <li><strong><?= count($payments) ?></strong> ödeme kaydı yapıldı.</li>
    <li><strong><?= $resStats['unpaid_count'] ?></strong> adet ödenmemiş rezervasyon bekliyor.</li>
</ul>

<h3>📅 Tüm Rezervasyonlar (İptal Et)</h3>
<table border="1">
<tr><th>Ev</th><th>Kullanıcı</th><th>Giriş</th><th>Çıkış</th><th>Durum</th><th>İşlem</th></tr>
<?php foreach ($reservations as $r): ?>
<tr>
    <td><?= htmlspecialchars($r['house_title']) ?></td>
    <td><?= htmlspecialchars($r['renter_name']) ?></td>
    <td><?= $r['check_in'] ?></td>
    <td><?= $r['check_out'] ?></td>
    <td><?= $r['status'] ?></td>
    <td>
        <?php if ($r['status'] !== 'canceled'): ?>
            <a href="admin_cancel_reservation.php?id=<?= $r['reservation_id'] ?>" onclick="return confirm('İptal edilsin mi?')">[İptal Et]</a>
        <?php else: ?>
            İptal Edildi
        <?php endif; ?>
    </td>
</tr>
<?php endforeach; ?>
</table>

<a href="logout.php">Çıkış</a>
</body>
</html>
