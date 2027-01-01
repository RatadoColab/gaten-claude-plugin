-- Referência: domains/database/SKILL.md — Seção Controle de Acesso no SGBD
-- Quando usar: configuração de permissões mínimas para usuários de banco

-- Usuário de aplicação com privilégios mínimos (PostgreSQL)
-- A senha em CREATE ROLE ... PASSWORD vai em texto claro ao servidor e pode
-- parar no histórico do cliente e no log: crie sem senha e defina com
-- \password app_user no psql (ou createuser, que envia a senha cifrada)
CREATE ROLE app_user WITH LOGIN;
GRANT CONNECT ON DATABASE meu_banco TO app_user;
GRANT USAGE ON SCHEMA public TO app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO app_user;
-- Para sequences (auto-increment):
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO app_user;

-- Usuário somente leitura para relatórios/BI
CREATE ROLE readonly_user WITH LOGIN;
GRANT CONNECT ON DATABASE meu_banco TO readonly_user;
GRANT USAGE ON SCHEMA public TO readonly_user;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO readonly_user;

-- GRANT ... ON ALL TABLES só vale para as tabelas que já existem.
-- Para as que as migrations criarem depois, defina privilégios padrão
-- para o role que é dono delas (aqui, migration_owner):
ALTER DEFAULT PRIVILEGES FOR ROLE migration_owner IN SCHEMA public
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO app_user;
ALTER DEFAULT PRIVILEGES FOR ROLE migration_owner IN SCHEMA public
    GRANT USAGE, SELECT ON SEQUENCES TO app_user;
ALTER DEFAULT PRIVILEGES FOR ROLE migration_owner IN SCHEMA public
    GRANT SELECT ON TABLES TO readonly_user;
