# Painel Financeiro

Controle financeiro familiar — Next.js 14 (App Router) + TypeScript + Tailwind + Supabase, com PWA (instalável no celular).

## Stack

- **Next.js 14** (App Router, TypeScript)
- **Tailwind CSS**
- **Supabase** (Postgres + Auth + RLS) via `@supabase/supabase-js` e `@supabase/ssr`
- **recharts** (gráficos — fixado em v2, veja nota abaixo)
- **motion** (animações)
- **lucide-react** (ícones)

## Como funciona o login

O app usa **um único login compartilhado** (e-mail + senha) — não é um login por pessoa. Isso significa que você e quem mais for usar o painel entram com as mesmas credenciais e veem os mesmos dados. Não há fluxo de "criar conta" na tela de login; a conta é criada uma vez (veja o passo 4 abaixo).

## Passo a passo para rodar do zero

### 1. Criar o projeto no Supabase

1. Crie uma conta/projeto em [supabase.com](https://supabase.com) (escolha uma região próxima, ex. São Paulo).
2. Em **Project Settings → API**, copie a **Project URL** e a **anon public key** — vai precisar delas no passo 3.

### 2. Rodar as migrations

No painel do Supabase, vá em **SQL Editor** e rode, **nessa ordem**, o conteúdo de cada arquivo:

1. `supabase/migrations/0001_init.sql` — cria as tabelas (`households`, `household_members`, `transactions`, `fixed_costs`, `cards`, `debts`, `monthly_income`) e as políticas de RLS.
2. `supabase/migrations/0002_household_invites.sql` — cria a tabela `household_invites` (mantida no schema para uma eventual expansão multi-família futura; não é usada pelo login compartilhado atual).

Confira em **Table Editor** que as tabelas apareceram e que RLS está habilitado em todas.

### 3. Configurar as variáveis de ambiente locais

Copie `.env.example` para `.env.local` e preencha com os dados do passo 1:

```bash
cp .env.example .env.local
```

```
NEXT_PUBLIC_SUPABASE_URL=https://SEU-PROJETO.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=sua-anon-key
```

### 4. Desativar confirmação de e-mail e criar a conta compartilhada

Como o login é único e compartilhado (não usa magic link), não precisa de nenhum provedor de e-mail:

1. No painel do Supabase, vá em **Authentication → Sign In / Providers** e desligue **Confirm email**.
2. Crie o usuário compartilhado direto pela API (rode este comando substituindo a URL, a anon key, o e-mail e a senha que você quiser usar):

   ```bash
   curl -X POST 'https://SEU-PROJETO.supabase.co/auth/v1/signup' \
     -H "apikey: SUA_ANON_KEY" \
     -H "Content-Type: application/json" \
     -d '{"email":"algum-email-valido@seudominio.com","password":"SUA_SENHA_AQUI"}'
   ```

   O "e-mail" não precisa ser um e-mail de verdade que receba mensagens — o Supabase só exige o formato. Nenhum e-mail é enviado nesse fluxo.
3. Guarde esse e-mail e senha — é o login do app pra todo mundo que for usar.

### 5. Instalar dependências e rodar localmente

```bash
npm install
npm run dev
```

Abra [http://localhost:3000](http://localhost:3000), entre com o e-mail/senha criados no passo 4. No primeiro login, o app vai pedir o nome da família (ex: "Família Franco") — isso cria o `household` automaticamente.

### 6. Deploy no Vercel

```bash
npm i -g vercel   # se ainda não tiver
vercel login
vercel link       # associa esta pasta a um projeto Vercel
```

Configure as env vars no projeto Vercel (mesmas do `.env.local`):

```bash
vercel env add NEXT_PUBLIC_SUPABASE_URL production
vercel env add NEXT_PUBLIC_SUPABASE_ANON_KEY production
# repita para preview/development se quiser testar em preview deploys
```

Depois é só:

```bash
vercel --prod
```

Não é necessário nenhum passo extra de configuração de URL de redirect no Supabase (isso só seria preciso se o app usasse magic link/OAuth).

## Estrutura do projeto

```
app/
  login/              tela de login (e-mail + senha)
  onboarding/          criação do household no primeiro login
  (app)/               grupo de rotas autenticadas — sidebar/bottom nav compartilhados
    page.tsx            Visão Geral
    lancamentos/         lançamentos do mês
    custos-fixos/         custos fixos recorrentes + gerar lançamentos do mês
    cartoes/              cartões de crédito
    dividas/              dívidas
lib/
  supabase/            clients (browser/server) + tipos do banco
  household.ts          helper para pegar o household do usuário logado
  constants.ts           paleta de cores, categorias, etc.
supabase/migrations/    SQL das migrations (colar manualmente no SQL Editor)
public/
  manifest.json         manifest do PWA
  sw.js                  service worker (cache de assets estáticos)
  icons/                  ícones do PWA (192, 512, maskable, apple-touch-icon)
```

## Notas técnicas

- **recharts está fixado em `^2.15.4`** (não v3) — a v3 tem uma regressão real onde `<Pie>` dentro de `<ResponsiveContainer>` não desenha nada. Não faça upgrade sem testar os gráficos primeiro.
- **RLS**: todas as tabelas de dados são isoladas por `household_id`, checado via `household_members` (nunca por `user_id` direto). Duas funções auxiliares (`is_household_member`, `is_household_owner`) evitam recursão de RLS.
- Ao inserir em `households`, o código gera o UUID no cliente e não usa `.select()` no insert — isso evita um efeito colateral do Postgres onde `RETURNING` numa linha recém-criada é bloqueado pela política de `SELECT` (que depende de já existir um `household_members` apontando pra ela).
