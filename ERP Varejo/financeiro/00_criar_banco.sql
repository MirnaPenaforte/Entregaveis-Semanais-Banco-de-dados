-- Executar UMA VEZ conectado ao banco postgres usando psql.
-- \\gexec cria erp_varejo somente se ainda nao existir.
SELECT format('CREATE DATABASE %I', 'erp_varejo')
WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = 'erp_varejo')
\gexec
