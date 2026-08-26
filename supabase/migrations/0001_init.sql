-- ============================================================================
-- Painel Financeiro — schema inicial
-- Cole este arquivo inteiro no SQL Editor do Supabase e rode uma vez.
-- Modelo multi-tenant por "household" (agregado familiar), preparado para
-- múltiplas famílias no futuro.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Extensões
-- ----------------------------------------------------------------------------
create extension if not exists "pgcrypto";

-- ----------------------------------------------------------------------------
-- households
-- ----------------------------------------------------------------------------
create table if not exists households (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_at timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- household_members
-- ----------------------------------------------------------------------------
create table if not exists household_members (
  household_id uuid not null references households (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  role text not null default 'member' check (role in ('owner', 'member')),
  created_at timestamptz not null default now(),
  primary key (household_id, user_id)
);

create index if not exists household_members_user_id_idx on household_members (user_id);

-- ----------------------------------------------------------------------------
-- transactions
-- ----------------------------------------------------------------------------
create table if not exists transactions (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references households (id) on delete cascade,
  date date not null,
  description text not null,
  category text not null,
  payment_method text not null,
  type text not null check (type in ('Fixo', 'Variável')),
  value numeric(12, 2) not null default 0,
  paid boolean not null default false,
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now()
);

create index if not exists transactions_household_date_idx on transactions (household_id, date);

-- ----------------------------------------------------------------------------
-- fixed_costs (custos fixos recorrentes)
-- ----------------------------------------------------------------------------
create table if not exists fixed_costs (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references households (id) on delete cascade,
  name text not null,
  category text not null,
  value numeric(12, 2) not null default 0,
  due_day smallint not null check (due_day between 1 and 31),
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists fixed_costs_household_idx on fixed_costs (household_id);

-- ----------------------------------------------------------------------------
-- cards (cartões de crédito)
-- ----------------------------------------------------------------------------
create table if not exists cards (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references households (id) on delete cascade,
  name text not null,
  credit_limit numeric(12, 2) not null default 0,
  invoice numeric(12, 2) not null default 0,
  due_day smallint check (due_day between 1 and 31),
  created_at timestamptz not null default now()
);

create index if not exists cards_household_idx on cards (household_id);

-- ----------------------------------------------------------------------------
-- debts (dívidas)
-- ----------------------------------------------------------------------------
create table if not exists debts (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references households (id) on delete cascade,
  creditor text not null,
  original_value numeric(12, 2) not null default 0,
  current_value numeric(12, 2) not null default 0,
  installments smallint not null default 0,
  installment_value numeric(12, 2) not null default 0,
  due_date date,
  status text not null default 'Em dia'
    check (status in ('Em dia', 'Atrasada', 'Negativado SPC/Serasa', 'Negociando', 'Quitada')),
  priority text not null default 'Média' check (priority in ('Alta', 'Média', 'Baixa')),
  created_at timestamptz not null default now()
);

create index if not exists debts_household_idx on debts (household_id);

-- ----------------------------------------------------------------------------
-- monthly_income (renda declarada por mês)
-- ----------------------------------------------------------------------------
create table if not exists monthly_income (
  household_id uuid not null references households (id) on delete cascade,
  month text not null, -- formato 'YYYY-MM'
  income numeric(12, 2) not null default 0,
  primary key (household_id, month)
);

-- ============================================================================
-- RLS
-- ============================================================================
alter table households enable row level security;
alter table household_members enable row level security;
alter table transactions enable row level security;
alter table fixed_costs enable row level security;
alter table cards enable row level security;
alter table debts enable row level security;
alter table monthly_income enable row level security;

-- Função auxiliar (security definer) para evitar recursão de RLS ao checar
-- se o usuário logado pertence a um household.
create or replace function is_household_member(target_household_id uuid)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1
    from household_members hm
    where hm.household_id = target_household_id
      and hm.user_id = auth.uid()
  );
$$;

create or replace function is_household_owner(target_household_id uuid)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1
    from household_members hm
    where hm.household_id = target_household_id
      and hm.user_id = auth.uid()
      and hm.role = 'owner'
  );
$$;

-- ----------------------------------------------------------------------------
-- households: membros podem ler; qualquer usuário autenticado pode criar
-- (fluxo de primeiro login cria o household automaticamente).
-- ----------------------------------------------------------------------------
create policy "households: membros podem ler"
  on households for select
  using (is_household_member(id));

create policy "households: autenticado pode criar"
  on households for insert
  with check (auth.uid() is not null);

create policy "households: dono pode atualizar"
  on households for update
  using (is_household_owner(id));

-- ----------------------------------------------------------------------------
-- household_members: membros podem ver os demais membros do mesmo household.
-- Inserção: o próprio usuário se adicionando (bootstrap do primeiro household)
-- ou o dono convidando alguém.
-- ----------------------------------------------------------------------------
create policy "household_members: membros podem ler"
  on household_members for select
  using (is_household_member(household_id));

create policy "household_members: dono convida ou usuário se junta"
  on household_members for insert
  with check (
    user_id = auth.uid()
    or is_household_owner(household_id)
  );

create policy "household_members: dono remove membros"
  on household_members for delete
  using (is_household_owner(household_id));

-- ----------------------------------------------------------------------------
-- transactions
-- ----------------------------------------------------------------------------
create policy "transactions: membros leem"
  on transactions for select
  using (is_household_member(household_id));

create policy "transactions: membros inserem"
  on transactions for insert
  with check (is_household_member(household_id));

create policy "transactions: membros atualizam"
  on transactions for update
  using (is_household_member(household_id));

create policy "transactions: membros excluem"
  on transactions for delete
  using (is_household_member(household_id));

-- ----------------------------------------------------------------------------
-- fixed_costs
-- ----------------------------------------------------------------------------
create policy "fixed_costs: membros leem"
  on fixed_costs for select
  using (is_household_member(household_id));

create policy "fixed_costs: membros inserem"
  on fixed_costs for insert
  with check (is_household_member(household_id));

create policy "fixed_costs: membros atualizam"
  on fixed_costs for update
  using (is_household_member(household_id));

create policy "fixed_costs: membros excluem"
  on fixed_costs for delete
  using (is_household_member(household_id));

-- ----------------------------------------------------------------------------
-- cards
-- ----------------------------------------------------------------------------
create policy "cards: membros leem"
  on cards for select
  using (is_household_member(household_id));

create policy "cards: membros inserem"
  on cards for insert
  with check (is_household_member(household_id));

create policy "cards: membros atualizam"
  on cards for update
  using (is_household_member(household_id));

create policy "cards: membros excluem"
  on cards for delete
  using (is_household_member(household_id));

-- ----------------------------------------------------------------------------
-- debts
-- ----------------------------------------------------------------------------
create policy "debts: membros leem"
  on debts for select
  using (is_household_member(household_id));

create policy "debts: membros inserem"
  on debts for insert
  with check (is_household_member(household_id));

create policy "debts: membros atualizam"
  on debts for update
  using (is_household_member(household_id));

create policy "debts: membros excluem"
  on debts for delete
  using (is_household_member(household_id));

-- ----------------------------------------------------------------------------
-- monthly_income
-- ----------------------------------------------------------------------------
create policy "monthly_income: membros leem"
  on monthly_income for select
  using (is_household_member(household_id));

create policy "monthly_income: membros inserem"
  on monthly_income for insert
  with check (is_household_member(household_id));

create policy "monthly_income: membros atualizam"
  on monthly_income for update
  using (is_household_member(household_id));

create policy "monthly_income: membros excluem"
  on monthly_income for delete
  using (is_household_member(household_id));
