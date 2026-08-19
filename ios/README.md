# Painel Financeiro — App iOS

App iOS nativo (Swift + SwiftUI) do Painel Financeiro, usando o mesmo
Supabase (Postgres + Auth + RLS + PostgREST) do app web.

> **Escopo atual:** este é o Spec 1 — fundação, networking e autenticação
> (login, cadastro e criação do household). Dashboard, transações, cartões
> e dívidas ainda não existem; a tela principal é um placeholder.

## Pré-requisitos

- Xcode 26 ou superior (iOS 17+ como deployment target, Swift 6 com
  concorrência estrita)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`

## Setup

O `.xcodeproj` **não** é versionado — ele é gerado pelo XcodeGen a partir de
`project.yml`. O `Config/Secrets.xcconfig` também não é versionado, e o
XcodeGen falha sem ele (`Invalid config file Config/Secrets.xcconfig`).
Então, a partir da raiz do repositório:

```bash
cd ios
cp Config/Secrets.xcconfig.example Config/Secrets.xcconfig
# edite Config/Secrets.xcconfig (veja abaixo)
xcodegen generate
```

Preencha `Config/Secrets.xcconfig` com os dados do seu projeto Supabase
(painel do Supabase > Project Settings > API). Atenção ao escape da URL:
arquivos `.xcconfig` tratam `//` como início de comentário, então
`https://` precisa do truque `$()` para não ser truncado:

```
SUPABASE_URL = https:/$()/SEU-PROJETO.supabase.co
SUPABASE_ANON_KEY = sua-anon-key
```

Sem o `$()`, a URL vira literalmente `https:` e o app aborta na
inicialização com a mensagem `SUPABASE_URL ausente/inválida`.

A `anon key` é pública por design (a proteção real é a RLS, mesmo modelo do
app web). A chave `service_role` nunca entra no app.

## Build e testes

Abrir no Xcode:

```bash
open PainelFinanceiro.xcodeproj
```

Ou pela linha de comando, a partir da raiz do repositório:

```bash
xcodebuild build -project ios/PainelFinanceiro.xcodeproj \
  -scheme PainelFinanceiro \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'

xcodebuild test -project ios/PainelFinanceiro.xcodeproj \
  -scheme PainelFinanceiro \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

Sempre que adicionar, remover ou renomear arquivos em
`PainelFinanceiro/` ou `PainelFinanceiroTests/`, rode `xcodegen generate`
de novo antes de buildar.

## Documentação

- Spec: `docs/superpowers/specs/2026-08-18-ios-foundation-networking-auth-design.md`
- Plano de implementação: `docs/superpowers/plans/2026-08-18-ios-foundation-networking-auth.md`
