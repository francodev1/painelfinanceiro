# iOS App — Spec 1: Fundação, Networking e Autenticação

Data: 2026-08-18
Status: aprovado para virar plano de implementação

## Contexto do produto

O Painel Financeiro hoje é um PWA (Next.js 14 + Supabase) de controle
financeiro familiar. A decisão de produto é transformá-lo num app iOS
comercial nativo (Swift + SwiftUI), mantendo o Supabase (Postgres + Auth
+ RLS + PostgREST) como backend único — sem reescrever backend para
facilitar o app, só adaptações estritamente necessárias.

Este documento é o primeiro de uma série de specs sequenciais (ver
"Roadmap" abaixo). Cada spec é desenhado, aprovado e implementado antes
do próximo ser desenhado em detalhe — decisões de fases futuras (billing,
segurança avançada, App Store) não são travadas aqui, só antecipadas o
suficiente para não conflitar com a fundação.

### Diagnóstico do sistema atual (auditoria)

- **Sem API REST própria**: não existe `app/api/*` nem servidor
  customizado. O frontend fala direto com o Supabase via
  `@supabase/supabase-js` / `@supabase/ssr` (Server Components e client
  components). O "backend" é o Supabase (Postgres + GoTrue Auth +
  PostgREST + RLS).
- **Autorização via RLS**, isolada por `household_id` através da tabela
  `household_members` (funções `security definer`
  `is_household_member` / `is_household_owner` evitam recursão de
  policy). Nunca por `user_id` direto nas tabelas de dado.
- **Login único e compartilhado por família** hoje (um e-mail/senha por
  household, sem cadastro self-service — conta criada manualmente via
  `curl`). Tabelas: `households`, `household_members`, `transactions`,
  `fixed_costs`, `cards`, `debts`, `monthly_income`,
  `household_invites` (existe no schema, nunca exercitada pelo web).
- **Toda lógica de negócio é client-side** em TypeScript (somas,
  agregações por categoria, evolução mensal, geração de lançamentos a
  partir de custos fixos). Não há views/functions/triggers no Postgres.
- **Sem** pagamentos, notificações, storage de arquivos, edge functions,
  cron jobs ou testes automatizados hoje.

### Decisão de produto: contas individuais

Diferente do modelo web atual (login compartilhado por família), o app
iOS nasce com **conta individual por usuário** — decisão necessária
porque StoreKit 2 vincula assinatura a um Apple ID/comprador, e a Apple
exige exclusão de conta self-service por usuário. O schema já suporta
isso sem migração: um usuário pode ser dono (`owner`) do próprio
household. Compartilhar um household com outras pessoas passa a usar
convites (`household_invites`, já existente no schema, nunca usada pelo
web) — implementado no Spec 4, não neste.

O modelo de monetização (Spec 6) será: Free funcional de verdade
(lançamentos, cartões, dívidas, dashboard básico, 1 household sem
convite) e Pro desbloqueando household compartilhado (convites),
relatórios avançados e exportação. Não é decidido em detalhe aqui — só
registrado para não conflitar com o modelo de conta.

### Roadmap de specs

```
Spec 1 (este documento) — Fundação + Networking + Auth
Spec 2 — Design System + Navegação
Spec 3 — Dashboard + Transações
Spec 4 — Household/Contas (convites) + Cartões + Dívidas + Custos Fixos
Spec 5 — Segurança (Face ID, proteção de tela, session expiration)
Spec 6 — Assinaturas (StoreKit 2, paywall, entitlement via Edge Function)
Spec 7 — Observabilidade + Polish
Spec 8 — TestFlight + App Store
```

### Classificação de reuso do backend (relevante para este spec)

| Recurso | Classificação | Motivo |
|---|---|---|
| Schema Postgres + RLS | Reutilizável sem alteração | RLS não distingue client web/mobile. |
| Auth (GoTrue) | Reutilizável sem alteração | `supabase-swift` fala com o mesmo endpoint `/auth/v1`. |
| Cadastro self-service (`signUp`) | Reutilizável sem alteração | GoTrue já suporta; só nunca foi exposto na UI web. |
| Onboarding (criar household) | Reutilizável com pequena adaptação | Mesma lógica de `create-household-form.tsx`, portada para Swift. |

## Arquitetura deste spec

Projeto Xcode único (sem modularização em pacotes SPM locais — YAGNI até
o app crescer o suficiente para justificar). iOS mínimo: **17+**
(Observation framework, `@Observable`). Swift Concurrency (async/await)
em toda a camada de dados; sem Combine (o SDK usa internamente, mas não
vaza pra camada de app).

```
PainelFinanceiro/
├── App/
│   ├── PainelFinanceiroApp.swift     @main, injeta AuthState no ambiente
│   └── RootView.swift                 decide Login vs Onboarding vs App principal
├── Core/
│   ├── Networking/
│   │   └── SupabaseClient.swift       singleton configurando o SupabaseClient (supabase-swift) com URL + anon key
│   ├── Auth/
│   │   ├── AuthService.swift          protocolo + implementação: signIn, signUp, signOut, stream de sessão
│   │   └── AuthState.swift            @Observable — usuário atual, isAuthenticated
│   └── DesignSystem/                   placeholder (conteúdo real no Spec 2)
├── Features/
│   ├── Auth/          LoginView + LoginViewModel, SignUpView + SignUpViewModel
│   └── Onboarding/    CreateHouseholdView + CreateHouseholdViewModel
├── Models/             Household, HouseholdMember (Codable, espelhando as linhas do Postgres)
└── Resources/
    └── Secrets.xcconfig (git-ignored) → Info.plist → SUPABASE_URL / SUPABASE_ANON_KEY
```

### Networking/Auth: SDK oficial `supabase-swift`

Decisão: usar o pacote oficial `supabase-community/supabase-swift`
(módulos `Auth` e `PostgREST`) via Swift Package Manager, em vez de
reimplementar networking com `URLSession` puro.

Motivo: é o client Swift oficial para o backend que estamos mantendo —
não é reescrever backend para facilitar o app, é usar o cliente
adequado para o backend que já existe. Reimplementar refresh de JWT e
storage de sessão via Keychain manualmente, num produto financeiro,
recria uma superfície de risco de segurança que o SDK oficial já
resolve e mantém. A orientação de preferir APIs nativas da Apple se
aplica quando elas são *suficientes*; `URLSession` sozinho não repõe
com a mesma segurança o que o SDK oferece (refresh automático de
token, storage seguro).

### Configuração e secrets

A *anon key* do Supabase não é um segredo tradicional — é pública por
design, a proteção real é a RLS (mesmo modelo do web, onde já é
`NEXT_PUBLIC_SUPABASE_ANON_KEY`). Ainda assim, não fica hardcoded: vai
em `Secrets.xcconfig` (git-ignored), injetado no `Info.plist`, lido via
`Bundle.main` em runtime — espelhando o `.env.local` do projeto web. A
chave `service_role` nunca entra no app, assim como hoje não existe em
nenhum lugar do frontend web.

### Fluxo de autenticação

```
LoginView/SignUpView → AuthService.signIn/signUp
  → supabase-swift Auth (GoTrue) → sessão salva no Keychain automaticamente
  → AuthState (@Observable) publica isAuthenticated
  → RootView troca pra Onboarding (sem household_members) ou pro app
  → requisições seguintes: token anexado e renovado automaticamente pelo SDK
  → signOut → limpa sessão do Keychain
```

`RootView` decide entre três estados (mesma lógica do middleware web,
portada para Swift): sem sessão → Login; sessão sem
`household_members` → Onboarding; sessão com household → app
principal (placeholder até o Spec 3).

### Escopo do Onboarding neste spec

Cadastro (`signUp`) + criar o próprio household — porta direta da
lógica de `create-household-form.tsx` para Swift (gera UUID no
cliente, insere em `households` sem `.select()` para não esbarrar na
policy de `SELECT`, depois insere em `household_members` com
`role: owner`).

**Fora de escopo neste spec**: aceitar convite via `household_invites`
— schema já existe, mas nunca foi exercitado pelo web; entra no Spec 4
junto com o resto de gestão de household compartilhado.

### Tratamento de erros

`AuthService` expõe erros tipados (credenciais inválidas, sem rede,
e-mail já cadastrado). ViewModels traduzem para mensagens em pt-BR,
mesmo padrão do mapeamento hoje existente em `login-form.tsx`
(`error.message === "Invalid login credentials"` → "E-mail ou senha
incorretos.").

### Testes

`AuthService` por trás de um protocolo (`AuthServicing`), permitindo
mock nas ViewModels de teste sem depender de rede. Sem testes de UI
neste spec — verificação manual do fluxo login/signup/onboarding/logout
no simulador é suficiente nesta fase.

## Fora de escopo (adiado para specs futuros)

- Design system, navegação principal (TabView), qualquer tela além de
  Login/SignUp/Onboarding — Spec 2/3.
- Aceitar convite de household — Spec 4.
- Face ID, proteção de captura de tela, expiração de sessão custom —
  Spec 5 (o refresh automático do SDK já cobre o básico de sessão
  válida; hardening adicional vem depois).
- Qualquer coisa de assinatura/StoreKit — Spec 6.
