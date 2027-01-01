-- Referência: domains/database/SKILL.md — Seção Transações e Deadlocks
-- Quando usar: padrões de transação segura e prevenção de deadlocks

-- =============================================================
-- TRANSAÇÃO COM ROLLBACK EXPLÍCITO (exemplo em PHP/PDO)
-- =============================================================
--
-- $pdo->beginTransaction();
-- try {
--     $pdo->exec("UPDATE accounts SET balance = balance - 100 WHERE id = 1");
--     $pdo->exec("UPDATE accounts SET balance = balance + 100 WHERE id = 2");
--     $pdo->commit();
-- } catch (Exception $e) {
--     $pdo->rollBack();
--     throw $e;
-- }

-- Regras:
-- - Nunca faça chamadas HTTP, e-mail ou I/O dentro de transação aberta
-- - Mantenha transações curtas; lock prolongado degrada concorrência
-- - Trate rollback explicitamente — não deixe transações pendentes

-- =============================================================
-- PREVENÇÃO DE DEADLOCK — ordem consistente de aquisição de locks
-- =============================================================

-- Sempre adquirir locks na mesma ordem (menor id primeiro)
-- para evitar deadlock circular entre transações concorrentes
BEGIN;
SELECT * FROM accounts WHERE id = 1 FOR UPDATE; -- menor id primeiro
SELECT * FROM accounts WHERE id = 2 FOR UPDATE;
-- operações seguras aqui
COMMIT;

-- Em PostgreSQL, deadlocks são detectados automaticamente
-- e uma das transações é abortada com erro 40P01.
-- A aplicação deve capturar esse erro e retentar a operação.

-- =============================================================
-- FALHA DE SERIALIZAÇÃO — REPEATABLE READ e SERIALIZABLE (PostgreSQL)
-- =============================================================

-- Nesses níveis, o PostgreSQL pode abortar a transação com
-- SQLSTATE 40001 (could not serialize access). Retentar a transação
-- inteira desde o BEGIN, não só o comando que falhou:
BEGIN ISOLATION LEVEL SERIALIZABLE;
SELECT SUM(balance) FROM accounts WHERE customer_id = 42;
UPDATE accounts SET balance = balance - 100 WHERE id = 1;
COMMIT;
-- Na aplicação: capturar 40001 (e 40P01, deadlock), aguardar um
-- intervalo curto e repetir o bloco completo, com limite de tentativas.
