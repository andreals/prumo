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

**Backend — Sprint 0 e 1 funcionam de ponta a ponta:**
- Login (Google via Firebase, ou "modo dev" sem Firebase configurado) → API
  verifica o token → query `me` resolve o household no Postgres com RLS
  **de verdade** (ver "RLS" abaixo — isso exigiu uma correção depois do
  Sprint 0). `connections` e `requestSync` são reais.
- **Ingestão (Sprint 1):** cliente Go da Pluggy (auth, items, accounts,
  transactions paginadas) com testes sobre respostas gravadas
  (`internal/pluggy`); `ingestion.SyncWorker` consome `sync.requested`, busca
  contas/transações/fatura atual na Pluggy, grava tudo numa única transação
  Postgres e emite `transaction.raw_received` + `bill.updated`;
  `normalizer.Worker` limpa a descrição, resolve/cria merchant, deduplica
  (por `source_tx_id` ou, no caminho OFX/CSV sem id, por hash), detecta
  parcelas e faz upsert. Testado de ponta a ponta contra um Postgres real e
  um servidor Pluggy fake (`internal/ingestion/worker_integration_test.go`).
- O resto do schema GraphQL (`home`, `transactions`, `cards`, `budgets`,
  `categorize`, ...) está gerado e tipado, mas os resolvers retornam "not
  implemented" — cada um tem um `// TODO(sprint-N)` apontando pra spec.
  `fileparser`, `categorizer`, `budgets`, `insights`, `notifications` ainda
  são só stubs com `Worker.Work` que loga.

**App Flutter — as 5 telas do design handoff** (`app/docs/design-handoff/`),
incluindo os itens que o handoff deixou "em aberto" (Notificações, Filtros,
Importar OFX/CSV, "+ Nova categoria"), com tema claro/escuro e badges de
banco. Tudo roda contra repositórios fake com a mesma forma das queries
GraphQL — trocar para a API real é Sprint 2 (ver `app/lib/data/providers.dart`).

### RLS: correção de segurança do Sprint 0

O dono de uma tabela no Postgres **ignora RLS por padrão** — a role `prumo`
(que roda as migrations) era dona de todas as tabelas, então as policies de
`household_isolation` do Sprint 0 nunca estavam realmente ativas para ela.
`migrations/00002_app_role.sql` cria uma role separada, `prumo_app`, sem essa
isenção; `cmd/api` agora conecta com ela (`API_DATABASE_URL`), não com a
`DATABASE_URL` de dono usada por `cmd/worker`/`cmd/cron` (que legitimamente
precisam ver todos os households). `internal/db/rls_test.go` teria pego esse
bug — ele compara as duas roles diretamente e falha se a role errada vazar
dado entre households.

## Backend

Stack: Go, chi, gqlgen (GraphQL), pgx (Postgres), River (fila de jobs no
próprio Postgres), goose (migrations), Firebase Admin (auth).

```bash
cd backend
cp .env.example .env            # ajuste se necessário
make dev-up                     # Postgres local via docker-compose
make migrate-up                 # schema da aplicação + role prumo_app (goose)
make river-migrate-up           # tabelas internas do River
make run-api                    # :8080 — GraphQL em /graphql, playground em /
make run-worker                 # noutro terminal
```

`API_DATABASE_URL` (role `prumo_app`, criada por `make migrate-up`) é o que
`cmd/api` usa para RLS valer de verdade — ver "RLS" acima. `make run-api` já
passa isso por padrão; se você rodar `go run ./cmd/api` manualmente, exporte
as duas variáveis (veja `.env.example`).

Para sincronizar de verdade (Sprint 1) você precisa de credenciais da Pluggy
(`PLUGGY_CLIENT_ID`/`PLUGGY_CLIENT_SECRET`, sandbox em
https://dashboard.pluggy.ai) e de uma `ENCRYPTION_KEY` (`openssl rand -base64 32`)
— sem isso `cmd/worker` recusa subir. As shapes em `internal/pluggy/models.go`
são as melhores que eu lembrava da API pública da Pluggy, **não verificadas
contra uma conta real**; confira contra a doc viva antes de confiar nelas.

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
  crypto       AES-GCM — credenciais e payload bruto cifrados em repouso
  jobs         args de todo evento do catálogo (sync.requested, transaction.*, ...)
  graph        schema.graphqls + resolvers (gqlgen)
  pluggy       cliente HTTP da Pluggy (auth, items, accounts, transactions) — Sprint 1 ✓
  ingestion    sync real: Pluggy → accounts/credit_cards/bills + transaction.raw_received — Sprint 1 ✓
  normalizer   limpeza, merchant, dedup, upsert, parcelas            — Sprint 1 ✓
  fileparser   OFX/CSV                                               — Sprint 6
  categorizer  regras → merchant → LLM                               — Sprint 3
  budgets      budget_spend + alertas 80/100%                        — Sprint 5
  insights     resumo do mês                                         — (fora do MVP)
  notifications push via FCM                                         — Sprint 5/6
migrations/    schema (goose) — households, users, connections, accounts
               (+ source_account_id p/ upsert da Pluggy), credit_cards, bills,
               transactions, categories, rules, budgets, budget_spend, RLS
               por household_id + a role prumo_app que a faz valer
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

As 5 telas do handoff (`app/docs/design-handoff/SPEC.md`) estão todas
implementadas, incluindo os itens que o handoff marcou como "em aberto"
(Notificações, Filtros, Importar OFX/CSV, "+ Nova categoria no orçamento") —
tudo contra repositórios **fake** com a mesma forma das queries GraphQL reais
(`app/lib/data/providers.dart`), mais um toggle de tema claro/escuro e badges
de banco (cor de marca + sigla, não logos de terceiros) na aba Cartões.

### Estrutura

```
lib/
  core/
    auth      sessão (Firebase ou dev) via Riverpod
    graphql   client GraphQL com o token da sessão atual
    router    go_router + shell com bottom nav (Conexões/Notificações fora dela)
    theme     tokens do SPEC.md + AppColors.darkModeNotifier (toggle de tema)
    widgets   componentes do design system (AppCard, FilterPill, ...)
  data/
    models         shape das queries GraphQL (Home, Transações, Cartão, Orçamento, Conexões)
    repositories    um Fake*Repository por tela — trocar por GraphQL é Sprint 2
    providers.dart  Riverpod: liga cada tela ao seu repositório
  features/
    auth            login
    home            saldo/faturas/orçamento/transações — tela cheia
    transactions    feed + revisão + filtros + importar
    cards           fatura + parcelas futuras + logo do banco
    budgets         orçamento + "+ nova categoria"
    connections     conexões por titular + importar — sem bottom nav
    notifications   não estava no design — Sprint 5/6 real seria igual
```

## CI

`.github/workflows/ci.yml` roda `go build/vet/test` + migrations contra um
Postgres de serviço, e `flutter analyze/test`, em paralelo.

## Validado até agora

- `go build/vet/test` e `flutter analyze/test`, sempre.
- Fluxo de login/`me`/`connections`/`requestSync` contra Postgres real, com o
  worker consumindo o job inserido.
- **RLS de verdade:** `internal/db/rls_test.go` compara a role `prumo`
  (dono — vaza) com `prumo_app` (não-dono — isola) lendo a mesma categoria de
  dois households diferentes.
- **Ingestão Sprint 1 de ponta a ponta:** `internal/ingestion/worker_integration_test.go`
  roda `SyncWorker.Work` contra Postgres real + um servidor Pluggy fake
  (fixtures de `internal/pluggy/testdata`) e confirma: 2 contas upsertadas, 1
  fatura criada, 3 jobs `transaction.raw_received` enfileirados, status da
  conexão atualizado.
- As 5 telas do app, incluindo os fluxos "em aberto", testadas visualmente no
  Chrome (light e dark, com e sem filtros ativos).

**Não verificado:** as shapes do cliente Pluggy (`internal/pluggy/models.go`)
contra uma conta real — não há credenciais neste ambiente. O app Flutter não
foi testado num emulador/dispositivo mobile de verdade, só via `flutter
build web` no Chrome.
