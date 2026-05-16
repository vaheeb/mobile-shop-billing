<?php
// ONE-TIME SETUP SCRIPT — Delete this file after running!
require_once 'config.php';
validateApiKey();

$db = getDB();

$queries = [
    "CREATE TABLE IF NOT EXISTS users (
        email VARCHAR(255) PRIMARY KEY,
        name VARCHAR(255),
        last_backup_at DATETIME,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
    )",
    "CREATE TABLE IF NOT EXISTS backup_log (
        id INT AUTO_INCREMENT PRIMARY KEY,
        email VARCHAR(255) NOT NULL,
        backup_date DATE NOT NULL,
        backed_up_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        INDEX idx_email_date (email, backup_date)
    )",
    "CREATE TABLE IF NOT EXISTS workspaces (
        id VARCHAR(50) NOT NULL,
        email VARCHAR(255) NOT NULL,
        name VARCHAR(255) NOT NULL,
        is_default TINYINT(1) DEFAULT 0,
        created_at DATETIME,
        PRIMARY KEY (id, email),
        INDEX idx_email (email)
    )",
    "CREATE TABLE IF NOT EXISTS categories (
        id VARCHAR(50) NOT NULL,
        email VARCHAR(255) NOT NULL,
        workspace_id VARCHAR(50) NOT NULL,
        name VARCHAR(255) NOT NULL,
        type VARCHAR(20) NOT NULL,
        icon_code INT NOT NULL,
        icon_family VARCHAR(50) DEFAULT 'MaterialIcons',
        is_default TINYINT(1) DEFAULT 0,
        PRIMARY KEY (id, email, workspace_id),
        INDEX idx_email_ws (email, workspace_id)
    )",
    "CREATE TABLE IF NOT EXISTS accounts (
        id VARCHAR(50) NOT NULL,
        email VARCHAR(255) NOT NULL,
        workspace_id VARCHAR(50) NOT NULL,
        name VARCHAR(255) NOT NULL,
        type VARCHAR(20) NOT NULL,
        balance DOUBLE DEFAULT 0,
        credit_limit DOUBLE NULL,
        statement_day INT NULL,
        due_day INT NULL,
        PRIMARY KEY (id, email, workspace_id),
        INDEX idx_email_ws (email, workspace_id)
    )",
    "CREATE TABLE IF NOT EXISTS transactions (
        id VARCHAR(50) NOT NULL,
        email VARCHAR(255) NOT NULL,
        workspace_id VARCHAR(50) NOT NULL,
        amount DOUBLE NOT NULL,
        type VARCHAR(20) NOT NULL,
        category_id VARCHAR(50) NOT NULL,
        account_id VARCHAR(50) NOT NULL,
        to_account_id VARCHAR(50) NULL,
        date DATETIME NOT NULL,
        note TEXT NULL,
        PRIMARY KEY (id, email, workspace_id),
        INDEX idx_email_ws (email, workspace_id)
    )",
    "CREATE TABLE IF NOT EXISTS budgets (
        id VARCHAR(50) NOT NULL,
        email VARCHAR(255) NOT NULL,
        workspace_id VARCHAR(50) NOT NULL,
        category_id VARCHAR(50) NOT NULL,
        limit_amount DOUBLE NOT NULL,
        month DATETIME NOT NULL,
        PRIMARY KEY (id, email, workspace_id),
        INDEX idx_email_ws (email, workspace_id)
    )",
    "CREATE TABLE IF NOT EXISTS debts (
        id VARCHAR(50) NOT NULL,
        email VARCHAR(255) NOT NULL,
        workspace_id VARCHAR(50) NOT NULL,
        person_name VARCHAR(255) NOT NULL,
        amount DOUBLE NOT NULL,
        type VARCHAR(20) NOT NULL,
        date DATETIME NOT NULL,
        is_paid TINYINT(1) DEFAULT 0,
        account_id VARCHAR(50) NULL,
        PRIMARY KEY (id, email, workspace_id),
        INDEX idx_email_ws (email, workspace_id)
    )",
];

$results = [];
foreach ($queries as $sql) {
    try {
        $db->exec($sql);
        // Extract table name
        preg_match('/CREATE TABLE IF NOT EXISTS (\w+)/', $sql, $m);
        $results[] = ['table' => $m[1], 'status' => 'created'];
    } catch (PDOException $e) {
        preg_match('/CREATE TABLE IF NOT EXISTS (\w+)/', $sql, $m);
        $results[] = ['table' => $m[1] ?? 'unknown', 'status' => 'error', 'message' => $e->getMessage()];
    }
}

echo json_encode(['success' => true, 'tables' => $results], JSON_PRETTY_PRINT);
