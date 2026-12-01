-- Indices adicionais para consultas frequentes do ERP.
-- PKs e restricoes UNIQUE ja criam seus indices automaticamente.
CREATE INDEX IF NOT EXISTS idx_venda_data_status
    ON public.venda (criada_em DESC, status);

CREATE INDEX IF NOT EXISTS idx_pagamento_fatura_data
    ON public.pagamento (id_fatura, recebido_em DESC);

CREATE INDEX IF NOT EXISTS idx_item_venda_venda
    ON public.item_venda (id_venda);
