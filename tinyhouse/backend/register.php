<?php
session_start();
require 'db.php';

if ($_SERVER["REQUEST_METHOD"] === "POST") {
    $name = $_POST['name'];
    $surname = $_POST['surname'];
    $email = $_POST['email'];
    $password = $_POST['password'];
    $role = $_POST['role'];

    // email zaten kayıtlı mı?
    $check = $pdo->prepare("SELECT * FROM users WHERE email = ?");
    $check->execute([$email]);

    if ($check->rowCount() > 0) {
        $error = "Bu e-posta zaten kayıtlı.";
    } else {
        $stmt = $pdo->prepare("INSERT INTO users (name, surname, email, password, role, is_active) VALUES (?, ?, ?, ?, ?, 1)");
        $stmt->execute([$name, $surname, $email, $password, $role]);
        $success = "Kayıt başarılı. Giriş yapabilirsiniz.";
    }
}
?>

<!DOCTYPE html>
<html>
<head>
    <title>Kayıt Ol</title>
    <link rel="stylesheet" href="style.css">
</head>
<body>
    <h2>Kayıt Ol</h2>
    <?php if (!empty($error)) echo "<p style='color:red;'>$error</p>"; ?>
    <?php if (!empty($success)) echo "<p style='color:green;'>$success</p>"; ?>

    <form method="post">
        <input type="text" name="name" placeholder="Ad" required><br>
        <input type="text" name="surname" placeholder="Soyad" required><br>
        <input type="email" name="email" placeholder="E-posta" required><br>
        <input type="password" name="password" placeholder="Şifre" required><br>
        <select name="role" required>
            <option value="">Rol Seçin</option>
            <option value="renter">Kiracı</option>
            <option value="owner">Ev Sahibi</option>
        </select><br>
        <button type="submit">Kayıt Ol</button>
    </form>

    <p><a href="login.php">Zaten hesabın var mı? Giriş yap</a></p>
</body>
</html>
