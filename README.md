# Prumo

App de finanças pessoais para o casal: junta contas e cartões de vários bancos
num só lugar, categoriza automaticamente e avisa quando um orçamento estoura.
Arquitetura e roadmap completos na spec original (sete sprints); este repo
contém o scaffold do **Sprint 0** com a estrutura de todos os domínios futuros
já no lugar.

```
backend/   Go monorepo — api, worker, cron, GraphQL, Postgres, River
app/       Flutter — iOS/Android
```

## Status

**Funciona de ponta a ponta:** login (Google via Firebase, ou "modo dev" sem
Firebase configurado) → API verifica o token → query `me` resolve o household
no Postgres com RLS. `connections` e `requestSync` também são reais (listam
conexões e enfileiram `sync.requested` no River). O resto do schema GraphQL
(`home`, `transactions`, `cards`, `budgets`, `categorize`, ...) está gerado e
tipado, mas os resolvers retornam "not implemented" — cada um tem um
`// TODO(sprint-N)` apontando pra spec.

Os 8 serviços lógicos (ingestion, fileparser, normalizer, categorizer,
budgets, insights, notifications, api) existem como pacotes Go com os jobs do
River registrados e um `Worker.Work` que só loga — a lógica de negócio de
cada um é o trabalho dos sprints 1–6.

## Backend

Stack: Go, chi, gqlgen (GraphQL), pgx (Postgres), River (fila de jobs no
próprio Postgres), goose (migrations), Firebase Admin (auth).

```bash
cd backend
cp .env.example .env            # ajuste se necessário
make dev-up                     # Postgres local via docker-compose
make migrate-up                 # schema da aplicação (goose)
make river-migrate-up           # tabelas internas do River
make run-api                    # :8080 — GraphQL em /graphql, playground em /
make run-worker                 # noutro terminal
```

Sem Firebase configurado, a API aceita `Authorization: Bearer <qualquer-email>`
(`AUTH_MODE=dev`) e trata esse valor como o uid/email do Firebase — isso é só
para rodar localmente antes do projeto Firebase existir; nunca usar em
produção. Para autenticar de verdade você precisa primeiro de um usuário na
tabela `users` (não há self-signup — é um app de duas pessoas):

```sql
insert into households (id, name) values ('...', 'Família');
insert into users (id, household_id, firebase_uid, email) values ('...', '<household_id>', 'seu-email@exemplo.com', 'seu-email@exemplo.com');
```

Regenerar o schema GraphQL depois de editar `internal/graph/schema.graphqls`:

```bash
make gqlgen
```

### Estrutura

```
cmd/api        HTTP + GraphQL, único serviço com domínio público
cmd/worker     consome os jobs do River (ingestion, normalizer, categorizer, ...)
cmd/cron       enfileira sync.requested 2x/dia (chamado pelo Railway Cron)
internal/
  config       variáveis de ambiente
  db           pool do Postgres + helper de Row Level Security por household
  auth         verificação do token Firebase (+ modo dev) e middleware HTTP
  jobs         args de todo evento do catálogo (sync.requested, transaction.*, ...)
  graph        schema.graphqls + resolvers (gqlgen)
  ingestion    client Pluggy + sync            — Sprint 1
  fileparser   OFX/CSV                         — Sprint 6
  normalizer   dedup, merchant, parcelas       — Sprint 1
  categorizer  regras → merchant → LLM         — Sprint 3
  budgets      budget_spend + alertas 80/100%  — Sprint 5
  insights     resumo do mês                   — (fora do MVP)
  notifications push via FCM                   — Sprint 5/6
migrations/    schema (goose) — households, users, connections, accounts,
               credit_cards, bills, transactions, categories, rules,
               budgets, budget_spend, com RLS por household_id
```

### Decisão pendente: fan-out de eventos com múltiplos consumidores

`transaction.categorized` e `bill.updated` têm mais de um consumidor na spec
(ex.: budgets *e* categorizer aprendendo regra), mas o River só permite um
`Worker` por `Kind()`. Hoje cada kind está ligado a **um** consumidor
"primário" (ver comentário em `internal/categorizer/worker.go`); implementar
o fan-out de verdade (um job por consumidor, inseridos juntos na mesma
transação, com kind qualificado por consumidor) é trabalho do Sprint 1/3.

## App (Flutter)

Stack: Flutter 3.13, Riverpod, go_router, graphql_flutter, Firebase
Auth/Messaging, fl_chart.

```bash
cd app
flutter pub get
flutter run --dart-define=API_URL=http://localhost:8080/graphql
```

Sem `flutterfire configure` rodado ainda, o app detecta a ausência do
Firebase e cai no "modo dev": a tela de login pede um e-mail qualquer, que é
enviado como bearer token (bate com `AUTH_MODE=dev` do backend acima). Depois
de rodar `flutterfire configure` (Sprint 0 do roadmap), o botão "Entrar com
Google" passa a aparecer automaticamente.

### Estrutura

```
lib/
  core/
    auth      sessão (Firebase ou dev) via Riverpod
    graphql   client GraphQL com o token da sessão atual
    router    go_router + shell com bottom nav
    theme     Material 3
  features/
    auth          login
    home          saldo/faturas/orçamento — hoje só mostra `me` + `health`
    transactions  feed — Sprint 2/3
    cards         faturas e parcelas — Sprint 4
    budgets       limites por categoria — Sprint 5
    connections   lista + botão de sync — já funcional (Sprint 1 traz dados reais)
```

## CI

`.github/workflows/ci.yml` roda `go build/vet/test` + migrations contra um
Postgres de serviço, e `flutter analyze/test`, em paralelo.

## Validado nesta sessão

`go build/vet`, `flutter analyze/test`, e o fluxo completo contra Postgres
real: `make dev-up` → `make migrate-up` → `make river-migrate-up` →
`make run-api`, com `me`/`connections` autenticados via `AUTH_MODE=dev`,
`requestSync` inserindo um job real no River e `make run-worker` consumindo
esse job. O app Flutter não foi validado num emulador/dispositivo nesta
sessão (só `flutter analyze` e `flutter test`); rode `flutter run` para
confirmar visualmente antes de seguir para o Sprint 1.
