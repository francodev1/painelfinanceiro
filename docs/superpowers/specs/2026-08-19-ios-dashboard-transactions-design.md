# iOS App — Spec 3: Dashboard e Transações

Data: 2026-08-19
Status: aprovado para virar plano de implementação

## Contexto

Specs 1 e 2 estão implementados nesta branch: auth real contra o Supabase,
design system e navegação em `TabView` com 5 abas placeholder. Este é o
Spec 3 do roadmap: a primeira tela com dado real, cobrindo as abas "Visão
Geral" (Dashboard) e "Lançamentos" (Transações), espelhando
`app/(app)/page.tsx` + `visao-geral-client.tsx` e
`app/(app)/lancamentos/page.tsx` + `lancamentos-client.tsx` do webapp.

Cartões e Dívidas ainda não têm CRUD no app (isso é Spec 4), mas o
Dashboard já precisa somar `cards.invoice` e `debts.current_value` — as
tabelas já existem no Supabase compartilhado, então o Dashboard lê essas
duas tabelas somente para agregação (sem tela de gestão), exatamente como
o webapp já faz hoje.

## Decisões de modelagem

- **`date` como `String` ("YYYY-MM-DD"), não `Date`.** O webapp já trata
  datas como string pura (`t.date.slice(8,10)`), sem fuso horário
  envolvido — usar `Date`/`DateFormatter` no Swift introduziria conversão
  de fuso desnecessária para um campo que é puramente "dia do calendário".
  Espelha o comportamento existente em vez de "corrigir" algo que não
  está quebrado.
- **`value` como `Double`.** O webapp já trata valores monetários como
  `number` do JS sem problema em escala pessoal/familiar; `Decimal`
  adicionaria complexidade sem ganho real aqui.
- **Filtro por mês via `gte`/`lt` no PostgREST**, mesma estratégia do
  webapp (`date >= "{mes}-01"` e `date < "{próximo mês}-01"`).
- **Agregação (soma por categoria, evolução de 6 meses) fica client-side**
  em uma função pura Swift, não em view/function do Postgres — mantém
  paridade com o webapp (que também agrega no client) e evita mexer no
  backend sem necessidade real, conforme a regra crítica do projeto.

## Escopo

### Dashboard ("Visão Geral")
- Renda do mês (editável, `monthly_income` upsert), gastos do mês, faturas
  de cartão, total em dívidas — 4 stat cards.
- Saldo do mês (renda − gastos) — indicador simples (não a gauge radial
  customizada do web; barra de progresso nativa é suficiente para esta
  fase, sem inventar um componente de visualização só por completude).
- Gráfico de pizza (Swift Charts) — gastos por categoria do mês.
- Gráfico de barras (Swift Charts) — evolução dos últimos 6 meses.
- Troca de mês via `MonthSwitcher` compartilhado com Lançamentos.

### Lançamentos ("Transações")
- Lista do mês, mais recentes primeiro.
- Criar (sheet com formulário: data, descrição, categoria, forma de
  pagamento, tipo, valor).
- Editar (mesmo formulário, pré-preenchido, ao tocar num lançamento) —
  o webapp não tem edição hoje; adicionar aqui porque o briefing original
  do produto pede "editar" explicitamente e o custo é baixo (reusar o
  mesmo formulário de criação).
- Excluir (swipe action, HIG-nativo, em vez do botão de lixeira sempre
  visível do web).
- Marcar como pago (tap no indicador, como no web).
- Buscar por descrição + filtrar por categoria (o web não tem busca; é
  um pedido explícito do briefing original — "pesquisar" — e o custo é
  baixo: filtro client-side sobre a lista já carregada do mês, sem
  necessidade de nova query).
- A aba "Adicionar" (sheet interceptada pelo `AddTabRouter` desde o
  Spec 2) passa a abrir o mesmo formulário de criar lançamento, em vez do
  `PlaceholderScreen` — fecha o loop do "+" que o Spec 2 deixou pendente.

### Categorias/formas de pagamento/tipo
Constantes espelhadas de `lib/constants.ts` (não viram tabela — mesma
decisão registrada no Spec 1):
```
CATEGORIES = ["Moradia", "Alimentação", "Transporte", "Saúde", "Educação",
  "Lazer", "Cartão de Crédito", "Dívidas/Empréstimos", "Assinaturas",
  "Cuidado Pessoal", "Filhos/Pets", "Outros"]
PAYMENTS = ["Dinheiro", "Pix", "Débito", "Crédito", "Boleto", "Transferência"]
TYPES = ["Fixo", "Variável"]
```
A paleta de 12 cores por categoria (`CAT_COLORS`, adiada no Spec 2) entra
aqui, já que o gráfico de pizza é o primeiro consumidor real.

## Arquitetura

```
ios/PainelFinanceiro/
├── Models/
│   └── Transaction.swift          (Codable, mirrors transactions table)
├── Core/DesignSystem/
│   └── CategoryColors.swift        (CAT_COLORS, adiado do Spec 2)
├── Features/
│   ├── Dashboard/
│   │   ├── DashboardRepositoring.swift   (protocol + Live impl, PostgREST)
│   │   ├── DashboardAggregator.swift     (função pura: transações → agregados)
│   │   ├── DashboardViewModel.swift
│   │   └── DashboardView.swift
│   └── Transactions/
│       ├── TransactionRepositoring.swift (protocol + Live impl, CRUD)
│       ├── TransactionsViewModel.swift
│       ├── TransactionsView.swift
│       └── TransactionFormView.swift     (criar/editar, reusado pela sheet do "+")
└── App/
    ├── MonthSwitcher.swift        (compartilhado Dashboard/Transações)
    └── (Modifica) MainTabView.swift — abas Dashboard/Transações/Adicionar
      passam a renderizar as telas reais em vez de PlaceholderScreen
```

## Fora de escopo (adiado)

- Cartões, Dívidas, Custos Fixos (CRUD) — Spec 4. Dashboard só lê os
  totais dessas tabelas, não gerencia.
- Gauge radial customizada de saldo — versão simplificada por agora.
- Qualquer filtro além de busca por descrição + categoria (sem filtro por
  forma de pagamento/tipo/intervalo de datas nesta fase).
- Contas/Perfil — mantém `PlaceholderScreen`.
