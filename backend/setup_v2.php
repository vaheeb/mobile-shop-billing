<?php
// ONE-TIME SETUP SCRIPT v2 — Adds recurring_transactions table. Delete after running!
require_once 'config.php';
validateApiKey();

$db = getDB();

$queries = [
    "CREATE TABLE IF NOT EXISTS recurring_transactions (
        id VARCHAR(50) NOT NULL,
        email VARCHAR(255) NOT NULL,
        workspace_id VARCHAR(50) NOT NULL,
        name VARCHAR(255) NOT NULL,
        amount DOUBLE NOT NULL,
        type VARCHAR(20) NOT NULL,
        category_id VARCHAR(50) NOT NULL,
        account_id VARCHAR(50) NOT NULL,
        frequency VARCHAR(20) NOT NULL,
        custom_days INT NULL,
        next_due_date DATETIME NOT NULL,
        end_date DATETIME NULL,
        is_active TINYINT(1) DEFAULT 1,
        mode VARCHAR(10) DEFAULT 'smart',
        note TEXT NULL,
        created_at DATETIME NOT NULL,
        due_time_minutes INT NULL,
        PRIMARY KEY (id, email, workspace_id),
        INDEX idx_email_ws (email, workspace_id)
    )",
];

$results = [];
foreach ($queries as $sql) {
    try {
        $db->exec($sql);
        preg_match('/CREATE TABLE IF NOT EXISTS (\w+)/', $sql, $m);
        $results[] = ['table' => $m[1], 'status' => 'created'];
    } catch (PDOException $e) {
        preg_match('/CREATE TABLE IF NOT EXISTS (\w+)/', $sql, $m);
        $results[] = ['table' => $m[1] ?? 'unknown', 'status' => 'error', 'message' => $e->getMessage()];
    }
}

echo json_encode(['success' => true, 'tables' => $results], JSON_PRETTY_PRINT);
