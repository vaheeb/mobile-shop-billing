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

// Check if user exists
$stmt = $db->prepare('SELECT email, name FROM users WHERE email = ?');
$stmt->execute([$email]);
$user = $stmt->fetch();

if (!$user) {
    echo json_encode(['exists' => false]);
    exit;
}

// Get workspaces
$stmt = $db->prepare('SELECT id, name, is_default, created_at FROM workspaces WHERE email = ? ORDER BY created_at');
$stmt->execute([$email]);
$workspaces = $stmt->fetchAll();

if (empty($workspaces)) {
    echo json_encode(['exists' => false]);
    exit;
}

// Format workspaces
$wsResult = [];
foreach ($workspaces as $ws) {
    $wsResult[] = [
        'id' => $ws['id'],
        'name' => $ws['name'],
        'is_default' => (int)$ws['is_default'],
        'created_at' => $ws['created_at'],
    ];
}

// Get data per workspace
$data = [];
foreach ($workspaces as $ws) {
    $wsId = $ws['id'];

    // Categories
    $stmt = $db->prepare('SELECT id, name, type, icon_code, icon_family, is_default FROM categories WHERE email = ? AND workspace_id = ?');
    $stmt->execute([$email, $wsId]);
    $categories = [];
    foreach ($stmt->fetchAll() as $row) {
        $categories[] = [
            'id' => $row['id'],
            'name' => $row['name'],
            'type' => $row['type'],
            'icon_code' => (int)$row['icon_code'],
            'icon_family' => $row['icon_family'],
            'is_default' => (int)$row['is_default'],
        ];
    }

    // Accounts
    $stmt = $db->prepare('SELECT id, name, type, balance, credit_limit, statement_day, due_day FROM accounts WHERE email = ? AND workspace_id = ?');
    $stmt->execute([$email, $wsId]);
    $accounts = [];
    foreach ($stmt->fetchAll() as $row) {
        $accounts[] = [
            'id' => $row['id'],
            'name' => $row['name'],
            'type' => $row['type'],
            'balance' => (float)$row['balance'],
            'credit_limit' => $row['credit_limit'] !== null ? (float)$row['credit_limit'] : null,
            'statement_day' => $row['statement_day'] !== null ? (int)$row['statement_day'] : null,
            'due_day' => $row['due_day'] !== null ? (int)$row['due_day'] : null,
        ];
    }

    // Transactions
    $stmt = $db->prepare('SELECT id, amount, type, category_id, account_id, to_account_id, date, note FROM transactions WHERE email = ? AND workspace_id = ?');
    $stmt->execute([$email, $wsId]);
    $transactions = [];
    foreach ($stmt->fetchAll() as $row) {
        $transactions[] = [
            'id' => $row['id'],
            'amount' => (float)$row['amount'],
            'type' => $row['type'],
            'category_id' => $row['category_id'],
            'account_id' => $row['account_id'],
            'to_account_id' => $row['to_account_id'],
            'date' => $row['date'],
            'note' => $row['note'],
        ];
    }

    // Budgets
    $stmt = $db->prepare('SELECT id, category_id, limit_amount, month FROM budgets WHERE email = ? AND workspace_id = ?');
    $stmt->execute([$email, $wsId]);
    $budgets = [];
    foreach ($stmt->fetchAll() as $row) {
        $budgets[] = [
            'id' => $row['id'],
            'category_id' => $row['category_id'],
            'limit_amount' => (float)$row['limit_amount'],
            'month' => $row['month'],
        ];
    }

    // Debts
    $stmt = $db->prepare('SELECT id, person_name, amount, type, date, is_paid, account_id FROM debts WHERE email = ? AND workspace_id = ?');
    $stmt->execute([$email, $wsId]);
    $debts = [];
    foreach ($stmt->fetchAll() as $row) {
        $debts[] = [
            'id' => $row['id'],
            'person_name' => $row['person_name'],
            'amount' => (float)$row['amount'],
            'type' => $row['type'],
            'date' => $row['date'],
            'is_paid' => (int)$row['is_paid'],
            'account_id' => $row['account_id'],
        ];
    }

    // Recurring Transactions
    $stmt = $db->prepare('SELECT id, name, amount, type, category_id, account_id, frequency, custom_days, next_due_date, end_date, is_active, mode, note, created_at, due_time_minutes FROM recurring_transactions WHERE email = ? AND workspace_id = ?');
    $stmt->execute([$email, $wsId]);
    $recurring = [];
    foreach ($stmt->fetchAll() as $row) {
        $recurring[] = [
            'id' => $row['id'],
            'name' => $row['name'],
            'amount' => (float)$row['amount'],
            'type' => $row['type'],
            'category_id' => $row['category_id'],
            'account_id' => $row['account_id'],
            'frequency' => $row['frequency'],
            'custom_days' => $row['custom_days'] !== null ? (int)$row['custom_days'] : null,
            'next_due_date' => $row['next_due_date'],
            'end_date' => $row['end_date'],
            'is_active' => (int)$row['is_active'],
            'mode' => $row['mode'],
            'note' => $row['note'],
            'created_at' => $row['created_at'],
            'due_time_minutes' => $row['due_time_minutes'] !== null ? (int)$row['due_time_minutes'] : null,
        ];
    }

    $data[$wsId] = [
        'categories' => $categories,
        'accounts' => $accounts,
        'transactions' => $transactions,
        'budgets' => $budgets,
        'debts' => $debts,
        'recurring' => $recurring,
    ];
}

echo json_encode([
    'exists' => true,
    'workspaces' => $wsResult,
    'data' => $data,
]);
