<?php
session_start();
require 'db.php';

if ($_SESSION['role'] !== 'renter') {
    header("Location: login.php");
    exit;
}

if (isset($_GET['reservation']) && $_GET['reservation'] === 'success') {
    echo "<script>alert('Rezervasyon başarıyla oluşturuldu. Ödeme yapabilirsiniz.');</script>";
}

$user_id = $_SESSION['user_id'];

$stmt = $pdo->prepare("
    SELECT r.*, h.title 
    FROM reservations r
    JOIN houses h ON r.house_id = h.house_id
    WHERE r.renter_id = ?
    ORDER BY r.check_in DESC
");
$stmt->execute([$user_id]);
$rezervasyonlar = $stmt->fetchAll();
?>
<!DOCTYPE html>
<html>
<head>
    <title>Renter Dashboard</title>
    <link rel="stylesheet" href="style.css">
</head>
<body>

<h2>Merhaba, <?php echo $_SESSION['name']; ?>!</h2>
<h3>Rezervasyonlarım</h3>

<?php if (empty($rezervasyonlar)): ?>
    <p>Henüz rezervasyonunuz yok.</p>
<?php else: ?>
    <ul>
    <?php foreach ($rezervasyonlar as $r): ?>
        <li style="display: flex; justify-content: space-between; align-items: center; max-width: 700px;">
    <span>
        <?= htmlspecialchars($r['title']) ?> |
        <?= $r['check_in'] ?> - <?= $r['check_out'] ?> |
        Durum: <?= $r['status'] ?> |
        Ödeme: <?= $r['payment_status'] ?>
    </span>

    <?php
    $payment_status = strtolower($r['payment_status']);
    $reservation_status = strtolower($r['status']);
    if ($payment_status === 'unpaid' && $reservation_status === 'confirmed'): ?>
        <form method="post" action="renter_pay.php" style="margin-left: 15px;">
            <input type="hidden" name="reservation_id" value="<?= $r['reservation_id'] ?>">
            <button type="submit" class="pay-btn">Öde</button>
        </form>
    <?php endif; ?>
</li>


    <?php endforeach; ?>
    </ul>
<?php endif; ?>

<a href="house_list.php">Yeni Rezervasyon Yap</a><br>
<a href="logout.php">Çıkış</a>

</body>
</html>
