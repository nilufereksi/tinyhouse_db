<?php
require_once 'db.php';
$result = $conn->query("SELECT * FROM reservations");
echo "<h2>All Reservations</h2>";
while($row = $result->fetch_assoc()) {
    echo "Reservation ID: " . $row['reservation_id'] . "<br>";
}
?>