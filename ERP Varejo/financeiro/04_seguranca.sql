-- Executar como proprietario/superusuario no banco erp_varejo.
-- Os roles sao LOGIN, sem senha versionada neste repositorio.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'erp_varejo_admin') THEN
        CREATE ROLE erp_varejo_admin LOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'erp_varejo_analista') THEN
        CREATE ROLE erp_varejo_analista LOGIN;
    END IF;
END
$$;

GRANT CONNECT ON DATABASE erp_varejo TO erp_varejo_admin, erp_varejo_analista;
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO erp_varejo_admin, erp_varejo_analista;

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM erp_varejo_admin, erp_varejo_analista;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO erp_varejo_admin;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO erp_varejo_admin;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO erp_varejo_analista;

-- Teste: a tentativa de DELETE deve ser negada para o analista.
-- O bloco captura a negacao esperada, imprime NOTICE e nao apaga a linha.
SET ROLE erp_varejo_analista;
DO $$
DECLARE
    delete_negado BOOLEAN := FALSE;
BEGIN
    BEGIN
        DELETE FROM public.cliente WHERE id_cliente = 1;
    EXCEPTION
        WHEN insufficient_privilege THEN
            delete_negado := TRUE;
    END;

    IF NOT delete_negado THEN
        RAISE EXCEPTION 'Falha no teste: o analista conseguiu excluir um cliente';
    END IF;

    RAISE NOTICE 'Teste aprovado: DELETE negado para erp_varejo_analista';
END
$$;
RESET ROLE;
