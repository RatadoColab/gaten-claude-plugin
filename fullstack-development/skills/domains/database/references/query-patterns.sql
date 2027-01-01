-- Referência: domains/database/SKILL.md — Seção Queries
-- Quando usar: boas práticas de escrita de queries SQL

-- =============================================================
-- PREPARED STATEMENTS (exemplos em PHP/PDO)
-- =============================================================

-- Errado: concatenação direta do input do usuário (vulnerável a SQL injection)
-- $query = "SELECT * FROM users WHERE email = '" . $email . "'";

-- Correto: parâmetro preparado — o driver separa código de dado
-- $stmt = $pdo->prepare("SELECT id, name FROM users WHERE email = ?");
-- $stmt->execute([$email]);

-- =============================================================
-- PAGINAÇÃO: OFFSET vs CURSOR (keyset pagination)
-- =============================================================

-- OFFSET degrada linearmente conforme o offset cresce
-- Evitar em tabelas grandes:
SELECT id, customer_id, status FROM orders ORDER BY id LIMIT 20 OFFSET 10000;

-- Cursor/keyset pagination: performance constante independente da página
-- O cliente guarda o último id visto e passa na próxima requisição
SELECT id, customer_id, status FROM orders WHERE id > :last_seen_id ORDER BY id LIMIT 20;

-- Ordenação por coluna não única: acrescente um desempate único (id)
-- e um índice na mesma ordem: (created_at, id)
-- PostgreSQL usa a comparação de row values no acesso ao índice:
SELECT id, customer_id, created_at FROM orders
WHERE (created_at, id) > (:last_created_at, :last_id)
ORDER BY created_at, id
LIMIT 20;

-- MySQL não usa row values como predicado de acesso ao índice;
-- forma expandida, com a primeira condição indexável sozinha:
SELECT id, customer_id, created_at FROM orders
WHERE created_at >= :last_created_at
  AND NOT (created_at = :last_created_at AND id <= :last_id)
ORDER BY created_at, id
LIMIT 20;

-- =============================================================
-- FUNÇÕES EM COLUNAS INDEXADAS — impede uso do índice
-- =============================================================

-- Errado: DATE() envolve a coluna, tornando o índice em date_creation inutilizável
-- WHERE DATE(date_creation) = '2025-01-01'

-- Correto: comparação por intervalo preserva o uso do índice B-Tree
SELECT id, status FROM orders
WHERE date_creation >= '2025-01-01' AND date_creation < '2025-01-02';
