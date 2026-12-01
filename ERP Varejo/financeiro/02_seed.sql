-- Dados sinteticos para demonstracao. Execute uma vez em banco vazio.
BEGIN;

INSERT INTO public.cliente (id_cliente, nome, email) VALUES
(1, 'Ana Souza', 'ana.souza@example.test'),
(2, 'Bruno Lima', 'bruno.lima@example.test'),
(3, 'Carla Reis', 'carla.reis@example.test'),
(4, 'Diego Alves', 'diego.alves@example.test'),
(5, 'Eva Costa', 'eva.costa@example.test');

INSERT INTO public.conta_financeira (id_conta, nome, moeda, saldo) VALUES
(1, 'Caixa Loja Centro', 'BRL', 10000.00),
(2, 'Caixa Loja Norte', 'BRL', 8000.00),
(3, 'Conta Digital', 'BRL', 12500.00),
(4, 'Conta de Liquidacao', 'BRL', 6000.00),
(5, 'Caixa Loja Sul', 'BRL', 4500.00);

INSERT INTO public.venda (id_venda, id_cliente, criada_em, status) VALUES
(1, 1, '2026-11-01T10:00:00-03:00', 'confirmada'),
(2, 2, '2026-11-02T11:30:00-03:00', 'confirmada'),
(3, 3, '2026-11-03T12:15:00-03:00', 'confirmada'),
(4, 4, '2026-11-04T14:20:00-03:00', 'confirmada'),
(5, 5, '2026-11-05T16:45:00-03:00', 'confirmada');

-- produto_sku aponta para o catalogo no MongoDB; nao e uma FK PostgreSQL.
INSERT INTO public.item_venda (id_item, id_venda, produto_sku, quantidade, preco_unitario) VALUES
(1, 1, 'ELE-001', 1, 1999.90),
(2, 1, 'VEST-001', 2, 79.90),
(3, 2, 'ELE-002', 1, 349.90),
(4, 2, 'CASA-001', 1, 499.00),
(5, 3, 'VEST-002', 1, 189.90),
(6, 3, 'VEST-001', 1, 79.90),
(7, 4, 'ELE-001', 1, 1999.90),
(8, 4, 'ELE-002', 1, 349.90),
(9, 5, 'CASA-001', 2, 499.00),
(10, 5, 'VEST-002', 1, 189.90);

INSERT INTO public.fatura (id_fatura, id_venda, emitida_em, status) VALUES
(1, 1, '2026-11-01', 'paga'),
(2, 2, '2026-11-02', 'paga'),
(3, 3, '2026-11-03', 'parcial'),
(4, 4, '2026-11-04', 'emitida'),
(5, 5, '2026-11-05', 'paga');

INSERT INTO public.pagamento (id_pagamento, id_fatura, id_conta, recebido_em, valor, status) VALUES
(1, 1, 1, '2026-11-01T10:05:00-03:00', 2159.70, 'confirmado'),
(2, 2, 2, '2026-11-02T11:40:00-03:00', 848.90, 'confirmado'),
(3, 3, 3, '2026-11-03T12:30:00-03:00', 100.00, 'confirmado'),
(4, 4, 4, '2026-11-04T14:30:00-03:00', 100.00, 'pendente'),
(5, 5, 5, '2026-11-05T16:55:00-03:00', 1187.90, 'confirmado');

-- Alinha sequencias identity com os IDs de demonstracao inseridos explicitamente.
SELECT setval(pg_get_serial_sequence('public.cliente', 'id_cliente'), (SELECT MAX(id_cliente) FROM public.cliente), true);
SELECT setval(pg_get_serial_sequence('public.conta_financeira', 'id_conta'), (SELECT MAX(id_conta) FROM public.conta_financeira), true);
SELECT setval(pg_get_serial_sequence('public.venda', 'id_venda'), (SELECT MAX(id_venda) FROM public.venda), true);
SELECT setval(pg_get_serial_sequence('public.item_venda', 'id_item'), (SELECT MAX(id_item) FROM public.item_venda), true);
SELECT setval(pg_get_serial_sequence('public.fatura', 'id_fatura'), (SELECT MAX(id_fatura) FROM public.fatura), true);
SELECT setval(pg_get_serial_sequence('public.pagamento', 'id_pagamento'), (SELECT MAX(id_pagamento) FROM public.pagamento), true);

COMMIT;

-- Semana 13: total faturado calculado a partir dos itens, sem duplicar valor derivado.
SELECT COALESCE(SUM(iv.quantidade * iv.preco_unitario), 0)::NUMERIC(14,2) AS total_faturado
FROM public.fatura AS f
JOIN public.venda AS v ON v.id_venda = f.id_venda
JOIN public.item_venda AS iv ON iv.id_venda = v.id_venda
WHERE f.status <> 'cancelada'
  AND v.status = 'confirmada';
