# ERP de Varejo — Semanas 13 a 16

Projeto integrado de banco de dados para um ERP de varejo. O ponto de partida é o diagrama de classes UML já existente em [`erp_varejo_uml (1).pdf`](./erp_varejo_uml%20(1).pdf); este README e o DER abaixo documentam uma proposta ajustada para os entregáveis das Semanas 13–16. O modelo e os dados de teste são acadêmicos e não afirmam representar regras fiscais reais.

**Repositório:** <https://github.com/MirnaPenaforte/Entregaveis-Semanais-Banco-de-dados/tree/master/ERP%20Varejo>

## Equipe e escopo

A equipe abaixo foi transcrita do diagrama UML existente; confirme se todos continuam no grupo e se sete integrantes atendem ao mínimo/máximo definido pelo professor:

- Sarah Rebeca Lima Cunha
- Ana Paula de Oliveira
- Pedro Lucas Muniz Gomes
- Mirna Penaforte
- Felipe Fecury
- Yuri Ribeiro
- Lavinia Ogawa

**Limite de integrantes informado pelo professor:** `[a confirmar]`.

**Tema:** ERP para varejo com catálogo e estoque, carrinho/vendas e operações financeiras. O trabalho cobre cadastro de clientes, catálogo, composição de vendas, emissão de faturas, pagamentos e consulta de informações. Não implementa regras tributárias específicas; essas regras dependem da legislação e dos requisitos do negócio.

### Requisitos funcionais

1. Cadastrar clientes e manter e-mail único.
2. Consultar produtos e suas especificações, que variam por categoria.
3. Manter carrinhos temporários, adicionando, consultando e removendo itens.
4. Finalizar vendas, registrar itens e emitir faturas relacionadas.
5. Registrar pagamentos vinculados a faturas e contas financeiras.
6. Consultar vendas, faturas, pagamentos e saldo de contas para relatórios operacionais.

### Requisitos não funcionais

1. **Integridade financeira:** vendas, faturas e pagamentos precisam respeitar chaves, restrições e transações ACID. A meta de disponibilidade/recuperação do serviço é `[a definir]`.
2. **Baixa latência no carrinho:** leituras e alterações do carrinho devem ser rápidas usando Redis; o alvo quantitativo (por exemplo, P95) é `[a definir com o grupo/professor]`.
3. **Menor privilégio:** usuários de análise consultam dados, mas não podem alterá-los ou excluí-los.

## Semana 13 — Arquitetura de dados e contextos delimitados

| Contexto | SGBD | Limite/responsabilidade | Justificativa |
|---|---|---|---|
| Vendas — carrinho ativo | Redis | Carrinhos temporários por usuário/sessão; hash de SKU para quantidade e TTL. Redis não é a fonte durável do pedido. | Estrutura Hash permite atualizar um item sem regravar um JSON inteiro; memória e TTL favorecem operações rápidas e limpeza de carrinhos abandonados. |
| Estoque e catálogo | MongoDB | Documento por SKU com dados comuns e `especificacoes` variáveis por categoria, além de quantidade disponível. | Documento representa o produto junto de seus atributos; smartphone, roupa e móvel não precisam compartilhar o mesmo conjunto de especificações. |
| Financeiro e vendas confirmadas | PostgreSQL | Clientes, vendas, itens, faturas, pagamentos e contas. | Relações, FKs, restrições e transações ACID ajudam a preservar integridade de valores e registros financeiros. |

**Entidades centrais:** Cliente, Produto, Venda, ItemVenda e Fatura. `Pagamento` e `ContaFinanceira` são estruturas de apoio às operações do contexto financeiro. O `produto_sku` em `ItemVenda` referencia o SKU do documento MongoDB; como está em outro banco, essa referência é validada pela aplicação/evento, não por uma FK SQL.

### Integração assíncrona proposta

1. O checkout lê o carrinho Redis e consulta o preço/estoque do produto no contexto MongoDB.
2. O serviço grava uma `Venda` com status `pendente` e seus itens no PostgreSQL; o evento `VendaSolicitada` é publicado após o commit. A outbox é uma opção para não perder a mensagem entre o commit e a publicação.
3. O consumidor de Estoque reserva/baixa cada SKU no MongoDB com operação condicional e idempotente; publica `EstoqueReservado` ou `VendaRejeitada`.
4. Só após `EstoqueReservado` o contexto Financeiro confirma a venda e cria a fatura/lançamentos em uma transação PostgreSQL. `VendaConfirmada` pode então avisar outros consumidores.
5. Se não houver estoque, a venda pendente é cancelada; se uma etapa posterior falhar, os serviços executam compensação. Retentativas não podem baixar estoque ou cobrar duas vezes. O carrinho Redis é invalidado depois da confirmação persistida.

A comunicação é eventualmente consistente entre contextos; a venda financeira não deve ser considerada confirmada antes do commit. O broker, a política de reserva e os tempos máximos de atualização são decisões pendentes, não capacidades já implementadas.

**CAP e consistência:** durante uma partição de rede, sistemas distribuídos não conseguem garantir ao mesmo tempo consistência e disponibilidade em todos os nós. Para lançamentos financeiros, a proposta prioriza consistência e pode recusar/aguardar a operação se não confirmar o estado; o carrinho pode tolerar uma atualização temporária pendente no cache. A baixa de estoque, mesmo assíncrona, deve ser condicional/idempotente para não vender quantidade inexistente. Não se classifica Redis ou MongoDB isoladamente como uma garantia automática de disponibilidade ou consistência.

## Semana 14 — Decisão tecnológica

**Escolha: persistência híbrida (polyglot persistence).** PostgreSQL atende relações e transações; MongoDB atende o catálogo com especificações variáveis; Redis atende o estado temporário do carrinho. A escolha é baseada nos padrões de acesso e consistência: não se usa Redis como banco durável de faturas, nem se força todos os atributos de produtos diferentes em um único esquema relacional.

A decisão tem custos: replicação de dados entre contextos, eventos, idempotência, observabilidade e operação de três SGBDs. Para um sistema pequeno, um único PostgreSQL poderia ser operacionalmente mais simples; a proposta híbrida é justificada pelo objetivo didático de separar dados com necessidades diferentes, não é uma recomendação universal.

## Semana 15 — Modelo relacional e normalização

O diagrama SVG mostra as tabelas PostgreSQL, cardinalidades e a referência externa ao catálogo MongoDB: [`diagramas/der_financeiro.svg`](./diagramas/der_financeiro.svg).

- **1FN:** cada coluna contém um valor atômico; itens da venda ficam em linhas próprias de `item_venda`, não em listas dentro de `venda`.
- **2FN:** os atributos de cada tabela dependem da chave primária completa; as linhas dos itens são separadas das informações da venda e do produto.
- **3FN:** nome/e-mail do cliente não são repetidos em `venda`; nome e especificações do produto continuam no MongoDB e são referenciados pelo SKU; total da venda não é armazenado como valor derivado, podendo ser calculado por `SUM(quantidade * preco_unitario)`.

**Exemplo desnormalizado e anomalias:** uma tabela única com `venda_id`, `cliente_nome`, `cliente_email`, `produto_nome`, `produto_specs`, `quantidade` e `preco_unitario` repetiria os dados do cliente e do produto em cada item. Alterar um e-mail exigiria atualizar várias linhas; inserir um cliente sem venda seria difícil; excluir a última venda poderia apagar a única cópia de dados do cliente. Separar Cliente, Venda, ItemVenda e Produto elimina essa redundância e reduz anomalias.

O script `financeiro/01_schema.sql` cria PKs/FKs, `NOT NULL`, `UNIQUE` e `CHECK`; `financeiro/02_seed.sql` insere dados relacionados para validar as FKs.

## Semana 16 — Implementação física

### Estrutura

- `financeiro/00_criar_banco.sql` — cria `erp_varejo` (execução via `psql`).
- `financeiro/01_schema.sql` — DDL PostgreSQL.
- `financeiro/02_seed.sql` — cinco ou mais registros por tabela principal e consulta `SUM` do total faturado a partir dos itens.
- `financeiro/03_indices.sql` — índices em consultas frequentes.
- `financeiro/04_seguranca.sql` — usuários/roles e teste da permissão de DELETE.
- `financeiro/05_transacoes.sql` — transferência atômica, COMMIT, ROLLBACK e falha por saldo insuficiente.
- `financeiro/06_testes_integridade.sql` — bônus: rejeição de uma venda com FK inexistente.
- `estoque/01_catalogo_mongodb.js` — coleção de produtos com atributos específicos por categoria e validação de esquema.
- `vendas/01_carrinho.redis` — comandos do carrinho Hash, TTL e invalidação.

### Ordem de execução

Os exemplos são para ambientes locais de teste, sem credenciais incluídas. Execute os comandos a partir da raiz do repositório. Use um administrador PostgreSQL para criar o banco e aplicar schema, seed, índices e permissões; depois execute a demonstração transacional. Defina senhas localmente, fora do Git, antes de permitir login real das roles.

```bash
psql -U postgres -d postgres -f "ERP Varejo/financeiro/00_criar_banco.sql"
psql -U postgres -d erp_varejo -f "ERP Varejo/financeiro/01_schema.sql"
psql -U postgres -d erp_varejo -f "ERP Varejo/financeiro/02_seed.sql"
psql -U postgres -d erp_varejo -f "ERP Varejo/financeiro/03_indices.sql"
psql -U postgres -d erp_varejo -f "ERP Varejo/financeiro/04_seguranca.sql"
psql -U postgres -d erp_varejo -f "ERP Varejo/financeiro/05_transacoes.sql"
psql -U postgres -d erp_varejo -f "ERP Varejo/financeiro/06_testes_integridade.sql"

mongosh "mongodb://localhost:27017/erp_estoque" < "ERP Varejo/estoque/01_catalogo_mongodb.js"
redis-cli < "ERP Varejo/vendas/01_carrinho.redis"
```

As roles `erp_varejo_admin` e `erp_varejo_analista` são criadas sem senha no script para não versionar credenciais. O admin recebe SELECT/INSERT/UPDATE/DELETE; o analista recebe apenas SELECT. O teste usa `SET ROLE` e captura a negação esperada de DELETE. Para conexão real por login, defina senhas locais com `\password` no `psql`.

O script de transferência usa `BEGIN`/`COMMIT`, demonstra `ROLLBACK` e testa o caso em que a conta de origem não tem saldo suficiente; nesse caso, a função gera erro e nenhuma alteração deve persistir.

## Reflexão: persistência poliglota

**Polyglot persistence** é usar mais de um tipo de banco em um sistema, escolhendo cada um segundo o formato dos dados e o padrão de acesso. Um ERP pode usar PostgreSQL para relações e transações financeiras, MongoDB para documentos de catálogo heterogêneos e Redis para dados temporários de alta frequência. Usar o banco adequado evita forçar estruturas incompatíveis, mas aumenta o custo de integração, consistência distribuída, monitoramento e operação.

## Verificação executada

Os scripts foram exercitados em containers temporários, sem volumes persistentes:

- **PostgreSQL 16.16:** DDL e seed executados; contagens: 5 clientes, 5 contas, 5 vendas, 10 itens, 5 faturas e 5 pagamentos. A consulta `SUM` dos itens não cancelados retornou R$ 6.816,10. Foram criados três índices. A role admin tem DELETE, enquanto `erp_varejo_analista` tem SELECT e não tem DELETE; o teste da tentativa de exclusão foi negado como esperado. A transferência válida de R$ 50,00 foi confirmada; a transferência de R$ 25,00 de teste foi revertida; a tentativa acima do saldo foi bloqueada e o teste informou sucesso. O teste de FK rejeitou cliente inexistente. Saldos finais de teste: conta 1 = R$ 9.950,00 e conta 2 = R$ 8.050,00.
- **MongoDB 8.0.38:** cinco produtos inseridos com especificações diferentes por categoria e índice único de SKU. A validação rejeitou um produto de teste com preço negativo, mantendo cinco documentos.
- **Redis 7.4.12:** arquivo executado; o Hash foi lido/atualizado, `EXPIRE` definiu 86400 segundos e a sequência simulou checkout; `EXISTS` retornou 0 após `DEL`.
- O arquivo SVG do DER foi validado como XML bem-formado.

Esses resultados são de demonstração com dados fictícios em containers descartáveis; não representam produção.

## Limites e itens a confirmar

- A quantidade mínima/máxima de integrantes é `[a confirmar com o professor]`; a equipe no PDF UML anterior deve ser confirmada antes da submissão.
- Limiares de desempenho, disponibilidade e recuperação não foram fornecidos; permanecem `[a definir]`.
- Regras tributárias, segurança de pagamento e escolha do message broker exigem requisitos reais e não foram inventadas.
