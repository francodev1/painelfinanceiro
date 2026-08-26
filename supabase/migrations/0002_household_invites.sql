-- ============================================================================
-- Painel Financeiro — convites de household
-- Cole no SQL Editor do Supabase e rode depois do 0001_init.sql.
--
-- Permite que o dono do household convide alguém por e-mail antes dessa
-- pessoa ter conta: ao logar pela primeira vez com o magic link, o app
-- verifica se existe um convite pendente para o e-mail autenticado e junta
-- a pessoa automaticamente ao household correto.
-- ============================================================================

create table if not exists household_invites (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references households (id) on delete cascade,
  email text not null,
  invited_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now(),
  unique (household_id, email)
);

create index if not exists household_invites_email_idx on household_invites (lower(email));

alter table household_invites enable row level security;

-- Membros do household veem os convites pendentes dele;
-- a pessoa convidada vê o próprio convite pelo e-mail do token JWT.
create policy "household_invites: membros ou convidado leem"
  on household_invites for select
  using (
    is_household_member(household_id)
    or lower(email) = lower(auth.jwt() ->> 'email')
  );

-- Só o dono do household pode convidar.
create policy "household_invites: dono convida"
  on household_invites for insert
  with check (is_household_owner(household_id));

-- O dono pode cancelar um convite; a pessoa convidada pode "consumir"
-- (apagar) o próprio convite ao entrar no household.
create policy "household_invites: dono cancela ou convidado consome"
  on household_invites for delete
  using (
    is_household_owner(household_id)
    or lower(email) = lower(auth.jwt() ->> 'email')
  );
