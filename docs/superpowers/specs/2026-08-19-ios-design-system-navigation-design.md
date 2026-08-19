# iOS App — Spec 2: Design System e Navegação

Data: 2026-08-19
Status: aprovado para virar plano de implementação

## Contexto

Spec 1 (Fundação, Networking, Auth) está implementado nesta mesma branch:
login, cadastro e criação de household funcionam contra o Supabase real
via `supabase-swift`, com `SessionRouter` decidindo entre
Login/Onboarding/Main. Este documento é o Spec 2 do roadmap definido em
`docs/superpowers/specs/2026-08-18-ios-foundation-networking-auth-design.md`:
construir o design system (cores, tipografia, componentes base) e a
navegação principal do app (`TabView`), substituindo o `MainPlaceholderView`
por uma casca de navegação real. Nenhuma tela de funcionalidade
(dashboard, lançamentos, cartões, etc.) é construída aqui — isso é Spec 3
e Spec 4. As abas que ainda não têm conteúdo recebem uma tela placeholder
genérica.

## Decisão de identidade visual

Portar a paleta e tipografia já existentes no webapp
(`lib/constants.ts`) em vez de criar uma paleta nova:

| Token web | Valor | Papel |
|---|---|---|
| `INK` | `#16302B` | cor de marca / texto sobre fundo claro / botão primário |
| `PAPER` | `#F7F3EA` | fundo padrão |
| `PAPER_DIM` | `#EFE9DA` | fundo secundário (cards inativos) |
| `TEXT` | `#3A362C` | texto primário |
| `TEXT_DIM` | `#8A8371` | texto secundário |
| `LINE` | `#DDD4BE` | bordas/divisores |
| `OK` / `OK_BG` | `#4C7A5D` / `#E7EFE4` | positivo (saldo positivo, pago) |
| `ALERT` / `ALERT_BG` | `#C4432B` / `#F7E4DF` | negativo (dívida, atraso) |
| `GOLD` / `GOLD_BG` | `#B8862E` / `#F3E9D2` | destaque (faturas, avisos) |

`CAT_COLORS` (paleta de 12 cores para gráficos por categoria) fica fora
de escopo aqui — só é usada pelo dashboard/gráficos, que chegam no
Spec 3; adicionar agora seria antecipar sem necessidade (YAGNI).

Tipografia: Georgia (serif, títulos) e SF Mono via
`.system(design: .monospaced)` com `.monospacedDigit()` para números —
ambas nativas do iOS, sem precisar embutir arquivos de fonte.

**Dark Mode**: cada cor vira um Color Set no Asset Catalog com variante
"Any Appearance" (valores acima) e "Dark Appearance" (a definir por cor:
inversão do par ink/paper — fundo escuro derivado de `#0F241F`, já usado
como fundo escuro no campo de renda da Visão Geral web —, texto claro,
tons de OK/ALERT/GOLD ajustados para contraste). Construir dark mode
agora, junto com light, porque retrofitar depois é bem mais caro do que
declarar as duas variantes desde o início — SwiftUI/Asset Catalog torna
isso quase gratuito quando feito de saída.

## Arquitetura de navegação

`TabView` com 5 itens, cada um com sua própria `NavigationStack`:

```
Visão Geral | Lançamentos | Adicionar | Contas | Perfil
```

"Contas" agrupa o que os Specs 4 vão preencher (Cartões, Dívidas, Custos
Fixos) sob uma aba só, evitando estourar 5 abas do `TabView` (limite de
usabilidade do HIG) — decisão que também evita reestruturar a navegação
mais tarde.

**Aba "Adicionar" — tratamento especial**: em vez de navegar para uma
tela normal, intercepta a seleção da tab e abre uma sheet (padrão comum
em apps financeiros — o "+" nunca é realmente uma 6ª tela, é um atalho
para criar lançamento). Implementado como função pura testável, mesmo
padrão do `SessionRouter` do Spec 1:

```swift
enum TabSelection: Equatable { case dashboard, transactions, add, accounts, profile }

enum AddTabRouter {
    // Dado o valor atual da seleção e o novo valor que o usuário tocou,
    // decide a seleção real (nunca `.add`) e se deve abrir a sheet.
    static func handle(current: TabSelection, tapped: TabSelection) -> (selection: TabSelection, showAddSheet: Bool) {
        if tapped == .add { return (current, true) }
        return (tapped, false)
    }
}
```

Como o conteúdo real de "criar lançamento" é Spec 3, a sheet aberta por
`.add` mostra a mesma tela placeholder genérica das outras abas por
enquanto.

## Componentes base

- `PrimaryButtonStyle` (`ButtonStyle`): preenchido com `Color.ink`,
  texto `Color.paper`, cantos arredondados, haptic (`.impact(.light)`)
  no toque — porta o padrão visual dos botões do web
  (`background: INK, color: PAPER`).
- `CardContainer` (view modifier ou wrapper): fundo branco/`Color.paper`,
  borda `Color.line`, cantos arredondados — porta o padrão
  `rounded-xl border` repetido em todo componente do web.
- `PlaceholderScreen(title: String, systemImage: String)`: uma view
  genérica reaproveitada por todas as abas/sheet sem conteúdo ainda —
  evita 5 arquivos quase-duplicados.

## Arquivos

```
ios/PainelFinanceiro/
├── Resources/
│   └── Assets.xcassets/
│       └── Colors/  (Ink, Paper, PaperDim, TextPrimary, TextDim, Line,
│                      OK, OKBackground, Alert, AlertBackground, Gold,
│                      GoldBackground — 12 Color Sets, light+dark cada)
├── Core/
│   └── DesignSystem/
│       ├── Color+AppPalette.swift   (Color estáticas lendo os Color Sets)
│       ├── Font+AppTypography.swift (Font.appSerif(size:), .appMono(size:))
│       ├── PrimaryButtonStyle.swift
│       └── CardContainer.swift
├── App/
│   ├── MainTabView.swift        (TabView + 5 itens + sheet do "+")
│   ├── AddTabRouter.swift       (função pura)
│   └── PlaceholderScreen.swift
└── (Modifica) App/RootView.swift — `.main` passa a mostrar `MainTabView()`
    em vez de `MainPlaceholderView()`; `MainPlaceholderView.swift` é removido.
```

## Testes

`AddTabRouterTests`: cobre as combinações relevantes — tocar `.add` a
partir de cada aba mantém a seleção e abre a sheet; tocar qualquer outra
aba muda a seleção e não abre a sheet. Sem testes de UI para
`MainTabView`/componentes visuais nesta fase (mesma política do Spec 1:
verificação manual no simulador é suficiente para SwiftUI puro).

## Fora de escopo (adiado)

- Qualquer tela de funcionalidade real (dashboard, lançamentos, cartões,
  dívidas, custos fixos, perfil/assinatura) — Specs 3, 4, 6, 7.
- `CAT_COLORS` (paleta de gráficos) — Spec 3, quando Swift Charts entra.
- Swipe actions, context menus, animações refinadas — chegam junto com
  as telas reais que os motivam, não como exercício isolado aqui.
