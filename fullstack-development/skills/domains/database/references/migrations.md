# Migrations — Regras, Zero Downtime e Operações de Alto Risco

Detalhamento de migrations. Resumo no `SKILL.md`.

## Regras fundamentais

- Toda alteração de schema via migration versionada — nunca via SQL manual no banco de produção.
- Cada migration deve ter `up` (aplicar) e `down` (reverter).
- Migrations de schema e migrations de dados ficam em arquivos separados.
- Teste a migration em staging com volume de dados equivalente ao de produção — uma operação que leva milissegundos em 1.000 linhas pode travar por minutos em 100 milhões.

## Zero downtime: padrão Expand-Contract

Para alterações que seriam breaking changes em produção, use o padrão **Expand-Contract** (também chamado de Parallel Change):

**Fase 1 — Expand:** adicione a nova estrutura sem remover a antiga.
```sql
-- Migration 1: adiciona coluna nova, mantém a antiga
ALTER TABLE users ADD COLUMN full_name VARCHAR(200);
```

**Fase 2 — Migrate:** o código da aplicação escreve em ambas as colunas; backfill dos dados históricos.
```sql
-- Migration 2: preenche dados existentes
UPDATE users SET full_name = CONCAT(first_name, ' ', last_name);
```

**Fase 3 — Contract:** após o deploy completo, remova a estrutura antiga.
```sql
-- Migration 3: remove colunas antigas (deploy separado)
ALTER TABLE users DROP COLUMN first_name, DROP COLUMN last_name;
```

## Operações de alto risco

- **Lock de DDL:** no PostgreSQL, `ALTER TABLE` pega `ACCESS EXCLUSIVE` salvo onde a documentação indica outro nível. Rode a migration com `lock_timeout` na sessão (não no `postgresql.conf`, que afetaria todas as sessões), para a instrução abortar em vez de esperar o lock indefinidamente, e retente:
  ```sql
  SET lock_timeout = '5s';
  ALTER TABLE users ADD COLUMN full_name VARCHAR(200);
  ```
- **`ADD COLUMN` com `DEFAULT`:** no PostgreSQL, um `DEFAULT` não volátil (constante, `now()`) fica nos metadados e não reescreve a tabela; no MySQL 8.4, `ADD COLUMN` usa `ALGORITHM=INSTANT` por padrão.
- **`NOT NULL` em tabela grande:** `SET NOT NULL` varre a tabela inteira sob `ACCESS EXCLUSIVE`, a menos que uma constraint `CHECK` válida já prove que não há `NULL`. Sequência no PostgreSQL:
  ```sql
  ALTER TABLE users ADD CONSTRAINT users_full_name_nn CHECK (full_name IS NOT NULL) NOT VALID;
  ALTER TABLE users VALIDATE CONSTRAINT users_full_name_nn;  -- SHARE UPDATE EXCLUSIVE: leituras e escritas seguem
  ALTER TABLE users ALTER COLUMN full_name SET NOT NULL;      -- pula a varredura
  ALTER TABLE users DROP CONSTRAINT users_full_name_nn;
  ```
  No PostgreSQL 18+, `ALTER TABLE` também aceita `NOT VALID` na própria constraint `NOT NULL`. No MySQL, `MODIFY COLUMN ... NOT NULL, ALGORITHM=INPLACE, LOCK=NONE` reconstrói a tabela no lugar com DML concorrente (exige `sql_mode` estrito e falha se houver `NULL`).
- **`ADD CONSTRAINT`** (FK, `CHECK`) varre a tabela para validar; no PostgreSQL, use `ADD CONSTRAINT ... NOT VALID` e depois `VALIDATE CONSTRAINT`, que só pega `SHARE UPDATE EXCLUSIVE` (mais `ROW SHARE` na tabela referenciada, se for FK) e não bloqueia leituras nem escritas.
- **Índices:** o `CREATE INDEX` comum do PostgreSQL bloqueia escritas (não leituras) até terminar. Use `CREATE INDEX CONCURRENTLY`, que não roda dentro de bloco de transação — a migration precisa desligar a transação automática da ferramenta. Se falhar, sobra um índice `INVALID` (ignorado nas consultas, mas com custo em writes): remova e recrie, ou use `REINDEX INDEX CONCURRENTLY`. No MySQL/InnoDB, criar índice secundário já é feito no lugar com DML concorrente.
- `DROP COLUMN` / `DROP TABLE` são irreversíveis — mantenha um backup de ponto no tempo antes de executar.
- Renomear colunas ou tabelas é uma breaking change — use o padrão Expand-Contract.
