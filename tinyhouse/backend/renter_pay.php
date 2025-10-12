<?php
require 'db.php';
session_start();

if ($_SESSION['role'] !== 'renter') {
    header('Location: login.php');
    exit;
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $reservation_id = $_POST['reservation_id'];
    $confirm = isset($_POST['confirm']) ? true : false;

    if (!$confirm) {
        // Onay sayfası
        ?>
        <!DOCTYPE html>
        <html>
        <head>
            <title>Ödeme Onayı</title>
            <link rel="stylesheet" href="style.css">
            <style>
                .pay-box {
                    max-width: 500px;
                    margin: 50px auto;
                    padding: 20px;
                    border: 1px solid #ccc;
                    border-radius: 10px;
                    background: #f9f9f9;
                    text-align: center;
                }
            </style>
        </head>
        <body>
        <div class="pay-box">
            <h2>Ödeme Onayı</h2>
            <p><strong>Toplam:</strong> 1000 TL</p>
            <form method="post" action="renter_pay.php">
                <input type="hidden" name="reservation_id" value="<?= htmlspecialchars($reservation_id) ?>">
                <input type="hidden" name="confirm" value="1">
                <input type="submit" value="Ödemeyi Yap">
            </form>
        </div>
        </body>
        </html>
        <?php
        exit;
    } else {
        // Ödeme işlemi
        $amount = 1000;
        try {
            $stmt = $pdo->prepare("INSERT INTO payments (reservation_id, amount, payment_date, payment_method, payment_status)
                                   VALUES (?, ?, NOW(), 'credit_card', 'success')");
            $stmt->execute([$reservation_id, $amount]);

            // Rezervasyonu güncelle (varsa)
            @$pdo->prepare("UPDATE reservations SET payment_status = 'paid' WHERE reservation_id = ?")
                ->execute([$reservation_id]);
        } catch (PDOException $e) {
            // Gerekirse hata loglanabilir
        }
        ?>
        <!DOCTYPE html>
        <html>
        <head>
            <title>Ödeme Başarılı</title>
            <link rel="stylesheet" href="style.css">
            <style>
                .success-box {
                    max-width: 500px;
                    margin: 50px auto;
                    padding: 20px;
                    border: 1px solid #6a6;
                    border-radius: 10px;
                    background: #eaffea;
                    text-align: center;
                }
            </style>
        </head>
        <body>
        <div class="success-box">
            <h2>✅ Ödeme Başarılı!</h2>
            <p>Rezervasyon ödemesi başarıyla tamamlandı.</p>
            <a href="renter_dashboard.php">Rezervasyonlara Dön</a>
        </div>
        </body>
        </html>
        <?php
        exit;
    }
}
