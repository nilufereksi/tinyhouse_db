<?php
session_start();
require 'db.php';

if ($_SESSION['role'] !== 'renter') {
    header("Location: login.php");
    exit;
}

$stmt = $pdo->query("SELECT * FROM houses WHERE is_active = 1");
$houses = $stmt->fetchAll();
?>

<!DOCTYPE html>
<html>
<head>
    <title>Kiralanabilir Evler</title>
    <link rel="stylesheet" href="style.css">
</head>
<body>
<h2>Aktif Evler</h2>

<?php foreach ($houses as $h): ?>
    <div class="box">
        <h3><?= $h['title'] ?> - <?= $h['price'] ?> ₺</h3>
        <p><?= $h['description'] ?></p>
        <p>Lokasyon: <?= $h['location'] ?></p>
        <a href="house_detail.php?id=<?= $h['house_id'] ?>">Detay & Rezervasyon</a>
    </div>
<?php endforeach; ?>

<a href="renter_dashboard.php">Panele Dön</a>
</body>
</html>
