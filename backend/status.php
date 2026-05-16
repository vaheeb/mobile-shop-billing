<?php
require_once 'config.php';
validateApiKey();

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    http_response_code(405);
    echo json_encode(['error' => 'Method not allowed']);
    exit;
}

$email = $_GET['email'] ?? '';
if (empty($email)) {
    http_response_code(400);
    echo json_encode(['error' => 'Email is required']);
    exit;
}

$db = getDB();

// Count backups today
$stmt = $db->prepare('SELECT COUNT(*) as count FROM backup_log WHERE email = ? AND backup_date = CURDATE()');
$stmt->execute([$email]);
$row = $stmt->fetch();
$backupsToday = (int)$row['count'];

// Get last backup time
$stmt = $db->prepare('SELECT last_backup_at FROM users WHERE email = ?');
$stmt->execute([$email]);
$user = $stmt->fetch();

echo json_encode([
    'backups_today' => $backupsToday,
    'limit' => DAILY_BACKUP_LIMIT,
    'last_backup_at' => $user ? $user['last_backup_at'] : null,
]);
