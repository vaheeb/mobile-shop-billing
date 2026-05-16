<?php
// ONE-TIME SETUP SCRIPT v3 — Adds new columns for debt account linking & recurring due time.
// Run once, then delete this file.
require_once 'config.php';
validateApiKey();

$db = getDB();

$queries = [
    // Add account_id to debts (for tracking which account money was lent from / borrowed into)
    "ALTER TABLE debts ADD COLUMN account_id VARCHAR(50) NULL AFTER is_paid",

    // Add due_time_minutes to recurring_transactions (optional time-of-day, stored as minutes since midnight)
    "ALTER TABLE recurring_transactions ADD COLUMN due_time_minutes INT NULL AFTER created_at",
];

$results = [];
foreach ($queries as $sql) {
    try {
        $db->exec($sql);
        $results[] = ['sql' => $sql, 'status' => 'success'];
    } catch (PDOException $e) {
        // "Duplicate column name" means it already exists — that's fine
        if (strpos($e->getMessage(), 'Duplicate column') !== false) {
            $results[] = ['sql' => $sql, 'status' => 'already_exists'];
        } else {
            $results[] = ['sql' => $sql, 'status' => 'error', 'message' => $e->getMessage()];
        }
    }
}

echo json_encode(['success' => true, 'results' => $results], JSON_PRETTY_PRINT);
