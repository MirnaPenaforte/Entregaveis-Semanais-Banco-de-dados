-- Bonus Semana 15: prova que a FK de venda.id_cliente rejeita cliente inexistente.
-- A excecao esperada e capturada; nenhuma linha de teste deve permanecer.
DO $$
DECLARE
    fk_rejeitada BOOLEAN := FALSE;
BEGIN
    BEGIN
        INSERT INTO public.venda (id_venda, id_cliente, criada_em, status)
        VALUES (9999, 999999, now(), 'confirmada');
    EXCEPTION
        WHEN foreign_key_violation THEN
            fk_rejeitada := TRUE;
    END;

    IF NOT fk_rejeitada THEN
        RAISE EXCEPTION 'Falha no teste: venda com cliente inexistente foi aceita';
    END IF;

    RAISE NOTICE 'Teste aprovado: FK rejeitou id_cliente inexistente';
END
$$;
