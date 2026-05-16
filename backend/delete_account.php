<?php
// DELETE ACCOUNT — Removes all user data from the database permanently.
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
if (empty($email)) {
    http_response_code(400);
    echo json_encode(['error' => 'Email is required']);
    exit;
}

$db = getDB();

try {
    $db->beginTransaction();

    // Delete all user data from every table
    $db->prepare('DELETE FROM recurring_transactions WHERE email = ?')->execute([$email]);
    $db->prepare('DELETE FROM debts WHERE email = ?')->execute([$email]);
    $db->prepare('DELETE FROM budgets WHERE email = ?')->execute([$email]);
    $db->prepare('DELETE FROM transactions WHERE email = ?')->execute([$email]);
    $db->prepare('DELETE FROM accounts WHERE email = ?')->execute([$email]);
    $db->prepare('DELETE FROM categories WHERE email = ?')->execute([$email]);
    $db->prepare('DELETE FROM workspaces WHERE email = ?')->execute([$email]);
    $db->prepare('DELETE FROM backup_log WHERE email = ?')->execute([$email]);
    $db->prepare('DELETE FROM users WHERE email = ?')->execute([$email]);

    $db->commit();

    echo json_encode(['success' => true, 'message' => 'Account and all data deleted permanently']);

} catch (Exception $e) {
    $db->rollBack();
    http_response_code(500);
    echo json_encode(['error' => 'Delete failed: ' . $e->getMessage()]);
}
