<?php
require_once 'config.php';
validateApiKey();

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    http_response_code(405);
    echo json_encode(['error' => 'Method not allowed']);
    exit;
}

$input = json_decode(file_get_contents('php://input'), true);
if (!$input) {
    http_response_code(400);
    echo json_encode(['error' => 'Invalid JSON']);
    exit;
}

$email = $input['email'] ?? '';
$name = $input['name'] ?? '';
$workspaces = $input['workspaces'] ?? [];
$data = $input['data'] ?? [];

if (empty($email) || empty($workspaces)) {
    http_response_code(400);
    echo json_encode(['error' => 'Email and workspaces are required']);
    exit;
}

$db = getDB();

// Count backups today (for info only — no limit enforced)
$stmt = $db->prepare('SELECT COUNT(*) as count FROM backup_log WHERE email = ? AND backup_date = CURDATE()');
$stmt->execute([$email]);
$backupsToday = (int)$stmt->fetch()['count'];

try {
    $db->beginTransaction();

    // Upsert user
    $stmt = $db->prepare('INSERT INTO users (email, name, last_backup_at) VALUES (?, ?, NOW()) ON DUPLICATE KEY UPDATE name = VALUES(name), last_backup_at = NOW()');
    $stmt->execute([$email, $name]);

    // Delete existing workspace data for this user
    $db->prepare('DELETE FROM workspaces WHERE email = ?')->execute([$email]);
    $db->prepare('DELETE FROM categories WHERE email = ?')->execute([$email]);
    $db->prepare('DELETE FROM accounts WHERE email = ?')->execute([$email]);
    $db->prepare('DELETE FROM transactions WHERE email = ?')->execute([$email]);
    $db->prepare('DELETE FROM budgets WHERE email = ?')->execute([$email]);
    $db->prepare('DELETE FROM debts WHERE email = ?')->execute([$email]);
    $db->prepare('DELETE FROM recurring_transactions WHERE email = ?')->execute([$email]);

    // Insert workspaces
    $wsStmt = $db->prepare('INSERT INTO workspaces (id, email, name, is_default, created_at) VALUES (?, ?, ?, ?, ?)');
    foreach ($workspaces as $ws) {
        $wsStmt->execute([$ws['id'], $email, $ws['name'], $ws['is_default'], $ws['created_at']]);
    }

    // Insert data per workspace
    foreach ($data as $wsId => $wsData) {
        // Categories
        if (!empty($wsData['categories'])) {
            $stmt = $db->prepare('INSERT INTO categories (id, email, workspace_id, name, type, icon_code, icon_family, is_default) VALUES (?, ?, ?, ?, ?, ?, ?, ?)');
            foreach ($wsData['categories'] as $row) {
                $stmt->execute([$row['id'], $email, $wsId, $row['name'], $row['type'], $row['icon_code'], $row['icon_family'], $row['is_default']]);
            }
        }

        // Accounts
        if (!empty($wsData['accounts'])) {
            $stmt = $db->prepare('INSERT INTO accounts (id, email, workspace_id, name, type, balance, credit_limit, statement_day, due_day) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)');
            foreach ($wsData['accounts'] as $row) {
                $stmt->execute([$row['id'], $email, $wsId, $row['name'], $row['type'], $row['balance'], $row['credit_limit'], $row['statement_day'], $row['due_day']]);
            }
        }

        // Transactions
        if (!empty($wsData['transactions'])) {
            $stmt = $db->prepare('INSERT INTO transactions (id, email, workspace_id, amount, type, category_id, account_id, to_account_id, date, note) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)');
            foreach ($wsData['transactions'] as $row) {
                $stmt->execute([$row['id'], $email, $wsId, $row['amount'], $row['type'], $row['category_id'], $row['account_id'], $row['to_account_id'], $row['date'], $row['note']]);
            }
        }

        // Budgets
        if (!empty($wsData['budgets'])) {
            $stmt = $db->prepare('INSERT INTO budgets (id, email, workspace_id, category_id, limit_amount, month) VALUES (?, ?, ?, ?, ?, ?)');
            foreach ($wsData['budgets'] as $row) {
                $stmt->execute([$row['id'], $email, $wsId, $row['category_id'], $row['limit_amount'], $row['month']]);
            }
        }

        // Debts
        if (!empty($wsData['debts'])) {
            $stmt = $db->prepare('INSERT INTO debts (id, email, workspace_id, person_name, amount, type, date, is_paid, account_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)');
            foreach ($wsData['debts'] as $row) {
                $stmt->execute([$row['id'], $email, $wsId, $row['person_name'], $row['amount'], $row['type'], $row['date'], $row['is_paid'], $row['account_id'] ?? null]);
            }
        }

        // Recurring Transactions
        if (!empty($wsData['recurring'])) {
            $stmt = $db->prepare('INSERT INTO recurring_transactions (id, email, workspace_id, name, amount, type, category_id, account_id, frequency, custom_days, next_due_date, end_date, is_active, mode, note, created_at, due_time_minutes) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)');
            foreach ($wsData['recurring'] as $row) {
                $stmt->execute([$row['id'], $email, $wsId, $row['name'], $row['amount'], $row['type'], $row['category_id'], $row['account_id'], $row['frequency'], $row['custom_days'], $row['next_due_date'], $row['end_date'], $row['is_active'], $row['mode'], $row['note'], $row['created_at'], $row['due_time_minutes'] ?? null]);
            }
        }
    }

    // Log the backup
    $db->prepare('INSERT INTO backup_log (email, backup_date) VALUES (?, CURDATE())')->execute([$email]);

    $db->commit();

    $remaining = DAILY_BACKUP_LIMIT - ($backupsToday + 1);
    echo json_encode([
        'success' => true,
        'message' => 'Backup completed successfully',
        'backups_today' => $backupsToday + 1,
        'remaining_today' => $remaining,
    ]);

} catch (Exception $e) {
    $db->rollBack();
    http_response_code(500);
    echo json_encode(['error' => 'Backup failed: ' . $e->getMessage()]);
}
