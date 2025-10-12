-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--


SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Veritabanı: `tinyhouse_db`
--

DELIMITER $$
--
-- Yordamlar
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `add_reservation` (IN `p_renter_id` INT, IN `p_house_id` INT, IN `p_check_in` DATE, IN `p_check_out` DATE, IN `p_status` ENUM('pending','confirmed','canceled'), IN `p_payment_status` ENUM('paid','unpaid'))   BEGIN
    DECLARE houseStatus TINYINT;
    SELECT is_active INTO houseStatus FROM houses WHERE house_id = p_house_id;

    IF houseStatus <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ev pasif durumda, rezervasyon yapılamaz.';
    ELSE
        INSERT INTO reservations (renter_id, house_id, check_in, check_out, status, payment_status)
        VALUES (p_renter_id, p_house_id, p_check_in, p_check_out, p_status, p_payment_status);
    END IF;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `GetAdminDashboard` ()   BEGIN
    SELECT
        COUNT(*) AS total_reservations,
        SUM(CASE WHEN payment_status = 'paid' THEN 1 ELSE 0 END) AS paid_reservations,
        SUM(CASE WHEN payment_status = 'paid' THEN 100 ELSE 0 END) AS total_revenue
    FROM reservations;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `GetReservationsBetweenDates` (IN `start_date` DATE, IN `end_date` DATE)   BEGIN
    SELECT 
        r.reservation_id,
        h.title AS house_title,
        u.name AS renter_name,
        r.check_in,
        r.check_out,
        r.status
    FROM reservations r
    JOIN houses h ON r.house_id = h.house_id
    JOIN users u ON r.renter_id = u.user_id
    WHERE r.check_in >= start_date AND r.check_out <= end_date;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `GetReservationsByPaymentStatus` (IN `p_status` VARCHAR(20))   BEGIN
    SELECT 
        r.*, h.title AS house_title
    FROM reservations r
    JOIN houses h ON r.house_id = h.house_id
    WHERE r.payment_status = p_status;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `GetReservationsByUser` (IN `uid` INT)   BEGIN
    SELECT
        r.*, h.title AS house_title
    FROM reservations r
    JOIN houses h ON r.house_id = h.house_id
    WHERE r.renter_id = uid;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `GetUserReservations` (IN `input_user_id` INT)   BEGIN
    SELECT 
        r.reservation_id,
        h.title AS house_title,
        r.check_in,
        r.check_out,
        r.status,
        r.payment_status
    FROM reservations r
    JOIN houses h ON r.house_id = h.house_id
    WHERE r.renter_id = input_user_id;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_get_active_reservations_by_date_range` (IN `p_house_id` INT, IN `p_start_date` DATE, IN `p_end_date` DATE)   BEGIN
    SELECT r.reservation_id, u.name, u.surname, r.check_in, r.check_out, r.status, r.payment_status
    FROM reservations r
    JOIN users u ON r.renter_id = u.user_id
    WHERE r.house_id = p_house_id
      AND r.status = 'confirmed'
      AND (
          (r.check_in BETWEEN p_start_date AND p_end_date)
          OR (r.check_out BETWEEN p_start_date AND p_end_date)
          OR (p_start_date BETWEEN r.check_in AND r.check_out)
          OR (p_end_date BETWEEN r.check_in AND r.check_out)
      );
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_get_user_reservations_summary` (IN `p_user_id` INT)   BEGIN
    SELECT r.reservation_id, h.title AS house_title, r.check_in, r.check_out, r.status, r.payment_status, p.amount, p.payment_date
    FROM reservations r
    JOIN houses h ON r.house_id = h.house_id
    LEFT JOIN payments p ON r.reservation_id = p.reservation_id
    WHERE r.renter_id = p_user_id
    ORDER BY r.check_in DESC;
END$$

--
-- İşlevler
--
CREATE DEFINER=`root`@`localhost` FUNCTION `CalculateReservationDays` (`checkIn` DATE, `checkOut` DATE) RETURNS INT(11) DETERMINISTIC BEGIN
    RETURN DATEDIFF(checkOut, checkIn);
END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `fn_is_house_active` (`p_house_id` INT) RETURNS TINYINT(4) DETERMINISTIC BEGIN
    DECLARE active_status TINYINT;

    SELECT is_active INTO active_status FROM houses WHERE house_id = p_house_id;

    IF active_status IS NULL THEN
        RETURN 0; -- ev yoksa pasif say
    END IF;

    RETURN active_status;
END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `fn_user_active_reservation_count` (`p_user_id` INT) RETURNS INT(11) DETERMINISTIC BEGIN
    DECLARE total INT;

    SELECT COUNT(*) INTO total FROM reservations 
    WHERE renter_id = p_user_id AND status = 'confirmed';

    RETURN total;
END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `GetReservationDuration` (`res_id` INT) RETURNS INT(11) DETERMINISTIC BEGIN
    DECLARE duration INT;
    SELECT DATEDIFF(check_out, check_in) INTO duration
    FROM reservations WHERE reservation_id = res_id;
    RETURN duration;
END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `GetReservationTotal` (`res_id` INT) RETURNS DECIMAL(10,2) DETERMINISTIC BEGIN
    DECLARE total DECIMAL(10,2);
    DECLARE nights INT;
    DECLARE price DECIMAL(10,2);

    SELECT DATEDIFF(check_out, check_in), h.price
    INTO nights, price
    FROM reservations r
    JOIN houses h ON r.house_id = h.house_id
    WHERE r.reservation_id = res_id;

    SET total = nights * price;
    RETURN total;
END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `get_reservation_days` (`p_reservation_id` INT) RETURNS INT(11)  BEGIN
    DECLARE total_days INT;
    SELECT DATEDIFF(check_out, check_in) INTO total_days
    FROM reservations WHERE reservation_id = p_reservation_id;
    RETURN total_days;
END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `ReservationDays` (`check_in` DATE, `check_out` DATE) RETURNS INT(11) DETERMINISTIC BEGIN
    RETURN DATEDIFF(check_out, check_in);
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Görünüm yapısı durumu `active_houses`
-- (Asıl görünüm için aşağıya bakın)
--
CREATE TABLE `active_houses` (
`house_id` int(11)
,`owner_id` int(11)
,`title` varchar(100)
,`description` text
,`price` decimal(10,2)
,`location` varchar(255)
,`is_active` tinyint(1)
,`created_at` timestamp
);

-- --------------------------------------------------------

--
-- Görünüm yapısı durumu `admin_dashboard_view`
-- (Asıl görünüm için aşağıya bakın)
--
CREATE TABLE `admin_dashboard_view` (
`total_reservations` bigint(21)
,`paid_reservations` decimal(22,0)
,`total_revenue` decimal(24,0)
);

-- --------------------------------------------------------

--
-- Görünüm yapısı durumu `aktif_rezervasyonlar`
-- (Asıl görünüm için aşağıya bakın)
--
CREATE TABLE `aktif_rezervasyonlar` (
`reservation_id` int(11)
,`kiracı_adi` varchar(201)
,`ev_basligi` varchar(100)
,`check_in` date
,`check_out` date
,`status` enum('pending','confirmed','canceled')
,`payment_status` enum('paid','unpaid')
);

-- --------------------------------------------------------

--
-- Görünüm yapısı durumu `canceled_reservations_view`
-- (Asıl görünüm için aşağıya bakın)
--
CREATE TABLE `canceled_reservations_view` (
`reservation_id` int(11)
,`renter_id` int(11)
,`house_id` int(11)
,`house_title` varchar(100)
,`check_in` date
,`check_out` date
,`status` enum('pending','confirmed','canceled')
,`payment_status` enum('paid','unpaid')
);

-- --------------------------------------------------------

--
-- Tablo için tablo yapısı `comments`
--

CREATE TABLE `comments` (
  `comment_id` int(11) NOT NULL,
  `reservation_id` int(11) DEFAULT NULL,
  `user_id` int(11) NOT NULL,
  `house_id` int(11) NOT NULL,
  `rating` int(11) DEFAULT NULL CHECK (`rating` between 1 and 5),
  `comment_text` text DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Tablo döküm verisi `comments`
--

INSERT INTO `comments` (`comment_id`, `reservation_id`, `user_id`, `house_id`, `rating`, `comment_text`, `created_at`) VALUES
(1, 1, 3, 1, 5, 'Harika bir deneyimdi! Ev çok temizdi.', '2025-06-09 11:05:29'),
(2, 2, 3, 2, 4, 'Manzara mükemmeldi ama internet biraz yavaştı.', '2025-06-09 11:05:29'),
(4, NULL, 3, 2, 5, 'güzeldi', '2025-06-15 10:14:07'),
(5, NULL, 3, 5, 4, 'Aiecek çok sevdik şehirden uzakta tam kafa dinlemelik.', '2025-06-15 10:14:49');

-- --------------------------------------------------------

--
-- Görünüm yapısı durumu `confirmed_active_reservations`
-- (Asıl görünüm için aşağıya bakın)
--
CREATE TABLE `confirmed_active_reservations` (
`reservation_id` int(11)
,`renter_id` int(11)
,`house_id` int(11)
,`check_in` date
,`check_out` date
,`status` enum('pending','confirmed','canceled')
,`payment_status` enum('paid','unpaid')
,`created_at` timestamp
,`updated_at` timestamp
);

-- --------------------------------------------------------

--
-- Tablo için tablo yapısı `houses`
--

CREATE TABLE `houses` (
  `house_id` int(11) NOT NULL,
  `owner_id` int(11) NOT NULL,
  `title` varchar(100) DEFAULT NULL,
  `description` text DEFAULT NULL,
  `price` decimal(10,2) DEFAULT NULL,
  `location` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Tablo döküm verisi `houses`
--

INSERT INTO `houses` (`house_id`, `owner_id`, `title`, `description`, `price`, `location`, `is_active`, `created_at`) VALUES
(1, 2, 'Orman Evi', 'Doğa ile iç içe tiny house.', 800.00, 'Bolu', 0, '2025-06-09 10:50:19'),
(2, 2, 'Deniz Kıyısı Evi', 'Deniz manzaralı küçük ev.', 1200.00, 'İzmir', 1, '2025-06-09 10:50:19'),
(3, 1, 'Bungalov', 'Doğayla iç içe', 1000.00, 'Ankara', 1, '2025-06-09 12:10:13'),
(5, 1, 'Karavan', 'Karavan sevenlere', 200.00, 'İzmir', 1, '2025-06-09 12:21:10');

--
-- Tetikleyiciler `houses`
--
DELIMITER $$
CREATE TRIGGER `trg_cancel_reservations_when_house_inactive` AFTER UPDATE ON `houses` FOR EACH ROW BEGIN
    IF OLD.is_active = 1 AND NEW.is_active = 0 THEN
        UPDATE reservations
        SET status = 'canceled'
        WHERE house_id = NEW.house_id
          AND status = 'confirmed';
    END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Görünüm yapısı durumu `paid_reservations_view`
-- (Asıl görünüm için aşağıya bakın)
--
CREATE TABLE `paid_reservations_view` (
`reservation_id` int(11)
,`renter_id` int(11)
,`house_id` int(11)
,`house_title` varchar(100)
,`check_in` date
,`check_out` date
,`status` enum('pending','confirmed','canceled')
,`payment_status` enum('paid','unpaid')
);

-- --------------------------------------------------------

--
-- Tablo için tablo yapısı `payments`
--

CREATE TABLE `payments` (
  `payment_id` int(11) NOT NULL,
  `reservation_id` int(11) NOT NULL,
  `amount` decimal(10,2) NOT NULL,
  `payment_date` timestamp NOT NULL DEFAULT current_timestamp(),
  `payment_method` enum('credit_card','bank_transfer','paypal','cash') NOT NULL,
  `payment_status` enum('success','failed','pending') DEFAULT 'pending'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Tablo döküm verisi `payments`
--

INSERT INTO `payments` (`payment_id`, `reservation_id`, `amount`, `payment_date`, `payment_method`, `payment_status`) VALUES
(1, 1, 4000.00, '2025-06-09 10:50:40', 'credit_card', 'success'),
(2, 2, 4800.00, '2025-06-09 10:50:40', 'paypal', 'failed'),
(3, 8, 1000.00, '2025-06-15 09:45:59', 'credit_card', 'success'),
(4, 11, 1000.00, '2025-06-15 09:52:29', 'credit_card', 'success');

--
-- Tetikleyiciler `payments`
--
DELIMITER $$
CREATE TRIGGER `trg_after_payment_success` AFTER INSERT ON `payments` FOR EACH ROW BEGIN
    IF NEW.payment_status = 'success' THEN
        UPDATE reservations
        SET payment_status = 'paid'
        WHERE reservation_id = NEW.reservation_id;
    END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Tablo için tablo yapısı `reservations`
--

CREATE TABLE `reservations` (
  `reservation_id` int(11) NOT NULL,
  `renter_id` int(11) NOT NULL,
  `house_id` int(11) NOT NULL,
  `check_in` date NOT NULL,
  `check_out` date NOT NULL,
  `status` enum('pending','confirmed','canceled') DEFAULT 'pending',
  `payment_status` enum('paid','unpaid') DEFAULT 'unpaid',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Tablo döküm verisi `reservations`
--

INSERT INTO `reservations` (`reservation_id`, `renter_id`, `house_id`, `check_in`, `check_out`, `status`, `payment_status`, `created_at`, `updated_at`) VALUES
(1, 3, 1, '2025-06-15', '2025-06-20', 'canceled', 'paid', '2025-06-09 10:50:32', '2025-06-09 11:20:30'),
(2, 3, 2, '2025-07-01', '2025-07-05', 'confirmed', 'paid', '2025-06-09 10:50:32', '2025-06-15 09:31:15'),
(5, 3, 5, '2025-08-01', '2025-08-05', 'confirmed', 'paid', '2025-06-09 12:28:17', '2025-06-09 12:28:17'),
(6, 3, 3, '2025-06-20', '2025-06-27', 'pending', 'unpaid', '2025-06-15 09:29:58', '2025-06-15 09:29:58'),
(7, 3, 3, '2025-06-20', '2025-06-28', 'pending', 'unpaid', '2025-06-15 09:40:00', '2025-06-15 09:40:00'),
(8, 3, 2, '2025-06-26', '2025-06-27', 'confirmed', 'paid', '2025-06-15 09:42:16', '2025-06-15 09:45:59'),
(9, 3, 5, '2025-06-19', '2025-06-20', 'pending', 'unpaid', '2025-06-15 09:50:18', '2025-06-15 09:50:18'),
(10, 3, 3, '2025-06-27', '2025-06-28', 'pending', 'unpaid', '2025-06-15 09:50:33', '2025-06-15 09:50:33'),
(11, 3, 2, '2025-06-20', '2025-06-21', 'confirmed', 'paid', '2025-06-15 09:51:59', '2025-06-15 09:52:29'),
(12, 3, 2, '2025-06-20', '2025-06-21', 'pending', 'unpaid', '2025-06-15 09:54:31', '2025-06-15 09:54:31'),
(13, 3, 2, '2025-06-22', '2025-06-24', 'confirmed', 'unpaid', '2025-06-15 09:54:37', '2025-06-15 09:55:04'),
(14, 4, 3, '2025-06-20', '2025-06-22', 'pending', 'unpaid', '2025-06-15 11:04:15', '2025-06-15 11:04:15'),
(15, 4, 5, '2025-06-29', '2025-06-30', 'pending', 'unpaid', '2025-06-15 11:04:31', '2025-06-15 11:04:31');

--
-- Tetikleyiciler `reservations`
--
DELIMITER $$
CREATE TRIGGER `trg_before_insert_reservation` BEFORE INSERT ON `reservations` FOR EACH ROW BEGIN
    -- Örnek: Eğer payment_status boşsa 'unpaid' yap
    IF NEW.payment_status IS NULL THEN
        SET NEW.payment_status = 'unpaid';
    END IF;
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_check_dates` BEFORE INSERT ON `reservations` FOR EACH ROW BEGIN
    IF NEW.check_out <= NEW.check_in THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'check_out must be greater than check_in';
    END IF;
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_check_house_active_before_reservation` BEFORE INSERT ON `reservations` FOR EACH ROW BEGIN
    DECLARE houseStatus TINYINT;

    SELECT is_active INTO houseStatus FROM houses WHERE house_id = NEW.house_id;

    IF houseStatus <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ev pasif durumda, rezervasyon yapılamaz.';
    END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Tablo için tablo yapısı `users`
--

CREATE TABLE `users` (
  `user_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `surname` varchar(100) NOT NULL,
  `email` varchar(100) NOT NULL,
  `password` varchar(255) NOT NULL,
  `role` enum('admin','owner','renter') NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Tablo döküm verisi `users`
--

INSERT INTO `users` (`user_id`, `name`, `surname`, `email`, `password`, `role`, `is_active`) VALUES
(1, 'Ahmet', 'Yılmaz', 'ahmet@example.com', 'hashedpassword1', 'admin', 1),
(2, 'Mehmet', 'Kara', 'mehmet@example.com', 'hashedpassword2', 'owner', 1),
(3, 'Ayşe', 'Demir', 'ayse@example.com', 'hashedpassword3', 'renter', 1),
(4, 'Ela', 'Can', 'ela@example.com', 'hashedpassword4', 'renter', 1);

-- --------------------------------------------------------

--
-- Görünüm yapısı durumu `user_reservations_view`
-- (Asıl görünüm için aşağıya bakın)
--
CREATE TABLE `user_reservations_view` (
`reservation_id` int(11)
,`renter_id` int(11)
,`house_id` int(11)
,`house_title` varchar(100)
,`check_in` date
,`check_out` date
,`status` enum('pending','confirmed','canceled')
,`payment_status` enum('paid','unpaid')
);

-- --------------------------------------------------------

--
-- Görünüm yapısı `active_houses`
--
DROP TABLE IF EXISTS `active_houses`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `active_houses`  AS SELECT `houses`.`house_id` AS `house_id`, `houses`.`owner_id` AS `owner_id`, `houses`.`title` AS `title`, `houses`.`description` AS `description`, `houses`.`price` AS `price`, `houses`.`location` AS `location`, `houses`.`is_active` AS `is_active`, `houses`.`created_at` AS `created_at` FROM `houses` WHERE `houses`.`is_active` = 1 ;

-- --------------------------------------------------------

--
-- Görünüm yapısı `admin_dashboard_view`
--
DROP TABLE IF EXISTS `admin_dashboard_view`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `admin_dashboard_view`  AS SELECT count(0) AS `total_reservations`, sum(case when `reservations`.`payment_status` = 'paid' then 1 else 0 end) AS `paid_reservations`, sum(case when `reservations`.`payment_status` = 'paid' then 100 else 0 end) AS `total_revenue` FROM `reservations` ;

-- --------------------------------------------------------

--
-- Görünüm yapısı `aktif_rezervasyonlar`
--
DROP TABLE IF EXISTS `aktif_rezervasyonlar`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `aktif_rezervasyonlar`  AS SELECT `r`.`reservation_id` AS `reservation_id`, concat(`u`.`name`,' ',`u`.`surname`) AS `kiracı_adi`, `h`.`title` AS `ev_basligi`, `r`.`check_in` AS `check_in`, `r`.`check_out` AS `check_out`, `r`.`status` AS `status`, `r`.`payment_status` AS `payment_status` FROM ((`reservations` `r` join `users` `u` on(`r`.`renter_id` = `u`.`user_id`)) join `houses` `h` on(`r`.`house_id` = `h`.`house_id`)) WHERE `r`.`status` = 'confirmed' AND `r`.`payment_status` = 'paid' ;

-- --------------------------------------------------------

--
-- Görünüm yapısı `canceled_reservations_view`
--
DROP TABLE IF EXISTS `canceled_reservations_view`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `canceled_reservations_view`  AS SELECT `r`.`reservation_id` AS `reservation_id`, `r`.`renter_id` AS `renter_id`, `r`.`house_id` AS `house_id`, `h`.`title` AS `house_title`, `r`.`check_in` AS `check_in`, `r`.`check_out` AS `check_out`, `r`.`status` AS `status`, `r`.`payment_status` AS `payment_status` FROM (`reservations` `r` join `houses` `h` on(`r`.`house_id` = `h`.`house_id`)) WHERE `r`.`status` = 'canceled' ;

-- --------------------------------------------------------

--
-- Görünüm yapısı `confirmed_active_reservations`
--
DROP TABLE IF EXISTS `confirmed_active_reservations`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `confirmed_active_reservations`  AS SELECT `r`.`reservation_id` AS `reservation_id`, `r`.`renter_id` AS `renter_id`, `r`.`house_id` AS `house_id`, `r`.`check_in` AS `check_in`, `r`.`check_out` AS `check_out`, `r`.`status` AS `status`, `r`.`payment_status` AS `payment_status`, `r`.`created_at` AS `created_at`, `r`.`updated_at` AS `updated_at` FROM (`reservations` `r` join `houses` `h` on(`r`.`house_id` = `h`.`house_id`)) WHERE `r`.`status` = 'confirmed' AND `h`.`is_active` = 1 ;

-- --------------------------------------------------------

--
-- Görünüm yapısı `paid_reservations_view`
--
DROP TABLE IF EXISTS `paid_reservations_view`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `paid_reservations_view`  AS SELECT `r`.`reservation_id` AS `reservation_id`, `r`.`renter_id` AS `renter_id`, `r`.`house_id` AS `house_id`, `h`.`title` AS `house_title`, `r`.`check_in` AS `check_in`, `r`.`check_out` AS `check_out`, `r`.`status` AS `status`, `r`.`payment_status` AS `payment_status` FROM (`reservations` `r` join `houses` `h` on(`r`.`house_id` = `h`.`house_id`)) WHERE `r`.`payment_status` = 'paid' ;

-- --------------------------------------------------------

--
-- Görünüm yapısı `user_reservations_view`
--
DROP TABLE IF EXISTS `user_reservations_view`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `user_reservations_view`  AS SELECT `r`.`reservation_id` AS `reservation_id`, `r`.`renter_id` AS `renter_id`, `r`.`house_id` AS `house_id`, `h`.`title` AS `house_title`, `r`.`check_in` AS `check_in`, `r`.`check_out` AS `check_out`, `r`.`status` AS `status`, `r`.`payment_status` AS `payment_status` FROM (`reservations` `r` join `houses` `h` on(`r`.`house_id` = `h`.`house_id`)) ;

--
-- Dökümü yapılmış tablolar için indeksler
--

--
-- Tablo için indeksler `comments`
--
ALTER TABLE `comments`
  ADD PRIMARY KEY (`comment_id`),
  ADD KEY `reservation_id` (`reservation_id`),
  ADD KEY `user_id` (`user_id`),
  ADD KEY `house_id` (`house_id`);

--
-- Tablo için indeksler `houses`
--
ALTER TABLE `houses`
  ADD PRIMARY KEY (`house_id`),
  ADD KEY `owner_id` (`owner_id`);

--
-- Tablo için indeksler `payments`
--
ALTER TABLE `payments`
  ADD PRIMARY KEY (`payment_id`),
  ADD KEY `reservation_id` (`reservation_id`);

--
-- Tablo için indeksler `reservations`
--
ALTER TABLE `reservations`
  ADD PRIMARY KEY (`reservation_id`),
  ADD KEY `renter_id` (`renter_id`),
  ADD KEY `house_id` (`house_id`);

--
-- Tablo için indeksler `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`user_id`),
  ADD UNIQUE KEY `email` (`email`);

--
-- Dökümü yapılmış tablolar için AUTO_INCREMENT değeri
--

--
-- Tablo için AUTO_INCREMENT değeri `comments`
--
ALTER TABLE `comments`
  MODIFY `comment_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- Tablo için AUTO_INCREMENT değeri `houses`
--
ALTER TABLE `houses`
  MODIFY `house_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- Tablo için AUTO_INCREMENT değeri `payments`
--
ALTER TABLE `payments`
  MODIFY `payment_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- Tablo için AUTO_INCREMENT değeri `reservations`
--
ALTER TABLE `reservations`
  MODIFY `reservation_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=16;

--
-- Tablo için AUTO_INCREMENT değeri `users`
--
ALTER TABLE `users`
  MODIFY `user_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- Dökümü yapılmış tablolar için kısıtlamalar
--

--
-- Tablo kısıtlamaları `comments`
--
ALTER TABLE `comments`
  ADD CONSTRAINT `comments_ibfk_1` FOREIGN KEY (`reservation_id`) REFERENCES `reservations` (`reservation_id`),
  ADD CONSTRAINT `comments_ibfk_2` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`),
  ADD CONSTRAINT `comments_ibfk_3` FOREIGN KEY (`house_id`) REFERENCES `houses` (`house_id`);

--
-- Tablo kısıtlamaları `houses`
--
ALTER TABLE `houses`
  ADD CONSTRAINT `houses_ibfk_1` FOREIGN KEY (`owner_id`) REFERENCES `users` (`user_id`);

--
-- Tablo kısıtlamaları `payments`
--
ALTER TABLE `payments`
  ADD CONSTRAINT `payments_ibfk_1` FOREIGN KEY (`reservation_id`) REFERENCES `reservations` (`reservation_id`) ON DELETE CASCADE;

--
-- Tablo kısıtlamaları `reservations`
--
ALTER TABLE `reservations`
  ADD CONSTRAINT `reservations_ibfk_1` FOREIGN KEY (`renter_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE,
  ADD CONSTRAINT `reservations_ibfk_2` FOREIGN KEY (`house_id`) REFERENCES `houses` (`house_id`) ON DELETE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
