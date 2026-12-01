-- Transferencia atomica entre contas financeiras; nenhum segredo no script.
CREATE OR REPLACE FUNCTION public.transferir_saldo(
    p_origem BIGINT,
    p_destino BIGINT,
    p_valor NUMERIC
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_saldo_origem NUMERIC(14,2);
BEGIN
    IF p_valor IS NULL OR p_valor <= 0 THEN
        RAISE EXCEPTION 'O valor da transferencia deve ser positivo'
            USING ERRCODE = '22023';
    END IF;

    IF p_origem = p_destino THEN
        RAISE EXCEPTION 'As contas de origem e destino devem ser diferentes'
            USING ERRCODE = '22023';
    END IF;

    SELECT saldo INTO v_saldo_origem
    FROM public.conta_financeira
    WHERE id_conta = p_origem
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Conta de origem inexistente'
            USING ERRCODE = 'P0002';
    END IF;

    IF v_saldo_origem < p_valor THEN
        RAISE EXCEPTION 'Saldo insuficiente na conta %', p_origem
            USING ERRCODE = 'P0001';
    END IF;

    UPDATE public.conta_financeira
    SET saldo = saldo - p_valor
    WHERE id_conta = p_origem;

    UPDATE public.conta_financeira
    SET saldo = saldo + p_valor
    WHERE id_conta = p_destino;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Conta de destino inexistente'
            USING ERRCODE = 'P0002';
    END IF;
END;
$$;

-- Operacao valida: BEGIN + chamada + COMMIT.
BEGIN;
SELECT public.transferir_saldo(1, 2, 50.00);
COMMIT;

-- Teste de rollback: a transferencia e executada, mas suas alteracoes sao desfeitas.
BEGIN;
SELECT public.transferir_saldo(1, 2, 25.00);
ROLLBACK;

-- Teste de saldo insuficiente. A excecao P0001 e esperada e capturada;
-- em seguida, o ROLLBACK garante que nenhuma alteracao do teste persista.
BEGIN;
DO $$
DECLARE
    falha_esperada BOOLEAN := FALSE;
BEGIN
    BEGIN
        PERFORM public.transferir_saldo(1, 2, 99999999.00);
    EXCEPTION
        WHEN SQLSTATE 'P0001' THEN
            falha_esperada := TRUE;
            RAISE NOTICE 'Teste aprovado: transferencia bloqueada por saldo insuficiente';
    END;

    IF NOT falha_esperada THEN
        RAISE EXCEPTION 'Falha no teste: saldo insuficiente nao foi detectado';
    END IF;
END
$$;
ROLLBACK;

-- Conferir os saldos finais; a primeira transferencia foi confirmada,
-- enquanto o teste de rollback e o teste de falha nao alteraram os saldos.
SELECT id_conta, nome, saldo
FROM public.conta_financeira
ORDER BY id_conta;
