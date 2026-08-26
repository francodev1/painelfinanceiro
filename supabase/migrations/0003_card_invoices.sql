-- ============================================================================
-- Painel Financeiro — faturas de cartão por mês
-- Cole no SQL Editor do Supabase e rode depois do 0002_household_invites.sql.
--
-- Antes, `cards.invoice` guardava um único valor de fatura compartilhado
-- entre todos os meses (por isso a fatura de um mês "vazava" para os outros).
-- Esta migration move o valor da fatura para uma tabela por mês, e migra o
-- valor atual de cada cartão para o mês corrente.
-- ============================================================================

create table if not exists card_invoices (
  card_id uuid not null references cards (id) on delete cascade,
  household_id uuid not null references households (id) on delete cascade,
  month text not null, -- formato 'YYYY-MM'
  invoice numeric(12, 2) not null default 0,
  primary key (card_id, month)
);

create index if not exists card_invoices_household_month_idx on card_invoices (household_id, month);

alter table card_invoices enable row level security;

create policy "card_invoices: membros leem"
  on card_invoices for select
  using (is_household_member(household_id));

create policy "card_invoices: membros inserem"
  on card_invoices for insert
  with check (is_household_member(household_id));

create policy "card_invoices: membros atualizam"
  on card_invoices for update
  using (is_household_member(household_id));

create policy "card_invoices: membros excluem"
  on card_invoices for delete
  using (is_household_member(household_id));

-- Migra o valor atual de cada cartão para o mês corrente, para não perder
-- o que já foi cadastrado.
insert into card_invoices (card_id, household_id, month, invoice)
select id, household_id, to_char(now(), 'YYYY-MM'), invoice
from cards
on conflict (card_id, month) do nothing;
