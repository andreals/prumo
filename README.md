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

**Backend — Sprint 0, 1 e boa parte do 2 funcionam de ponta a ponta:**
- Login (Google via Firebase, ou "modo dev" sem Firebase configurado) → API
  verifica o token → query `me` resolve o household no Postgres com RLS
  **de verdade** (ver "RLS" abaixo — isso exigiu duas correções depois do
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
- **`home(month)` e `transactions(filter, after)` (Sprint 2):** reais —
  saldo consolidado (respeitando contas `is_private`), entrou/saiu no mês,
  nº de bancos + horário do último sync, contador de revisão, faturas
  abertas, top 3 orçamentos, últimas transações; `transactions` com
  paginação por cursor (`date,id`) e os filtros de `TransactionFilter`.
  Validado contra Postgres real com dados semeados à mão (ver
  `internal/graph/home.go`/`transactions.go`).
- O resto do schema GraphQL (`cards`, `bill`, `budgets`, `categorize`,
  `upsertBudget`, ...) está gerado e tipado, mas os resolvers retornam "not
  implemented" — cada um tem um `// TODO(sprint-N)` apontando pra spec.
  `fileparser`, `categorizer`, `budgets`, `insights`, `notifications` ainda
  são só stubs com `Worker.Work` que loga.

**App Flutter — as 5 telas do design handoff** (`app/docs/design-handoff/`),
incluindo os itens que o handoff deixou "em aberto" (Notificações, Filtros,
Importar OFX/CSV, "+ Nova categoria"), com tema claro/escuro e badges de
banco. **A tela Início já usa a API real** (`GraphQLHomeRepository`); as
outras quatro continuam em repositórios fake com a mesma forma das queries
GraphQL até seus resolvers existirem (ver `app/lib/data/providers.dart`).

### RLS: duas correções de segurança depois do Sprint 0

1. **O dono de uma tabela no Postgres ignora RLS por padrão** — a role
   `prumo` (que roda as migrations) era dona de todas as tabelas, então as
   policies de `household_isolation` do Sprint 0 nunca estavam realmente
   ativas para ela. `migrations/00002_app_role.sql` cria uma role separada,
   `prumo_app`, sem essa isenção; `cmd/api` agora conecta com ela
   (`API_DATABASE_URL`), não com a `DATABASE_URL` de dono usada por
   `cmd/worker`/`cmd/cron` (que legitimamente precisam ver todos os
   households). `internal/db/rls_test.go` prova a diferença entre as duas
   roles lendo a mesma categoria de dois households.
2. **Consequência direta da correção acima:** toda query que não passa
   explicitamente por `db.Pool.WithHousehold` (que faz um
   `set_config('app.household_id', ...)` dentro da transação) agora volta
   vazia sob `prumo_app` — RLS filtra tudo quando esse setting nunca foi
   definido. Isso pegou até os resolvers "prontos" do Sprint 0
   (`connections`, `requestSync`), que só funcionavam por acidente enquanto
   a API usava a role dona. Toda query em `internal/graph` agora passa por
   `WithHousehold`.
3. **E uma pegadinha adicional:** `users` não pode ter RLS, porque é
   exatamente essa tabela que `internal/auth.PostgresUserResolver` consulta
   para *descobrir* o `household_id` em primeiro lugar — ovo e galinha.
   `migrations/00005_users_no_rls.sql` desliga RLS só nela;
   `internal/auth/resolver_test.go` é o teste de regressão.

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
migrations/    schema (goose) — households, users (nome de exibição, sem RLS —
               ver seção RLS), connections, accounts (+ source_account_id p/
               upsert da Pluggy), credit_cards, bills, transactions,
               categories, rules, budgets, budget_spend; RLS por
               household_id + a role prumo_app que a faz valer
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
    repositories    GraphQLHomeRepository (real) + um Fake*Repository por
                    tela restante — trocar por GraphQL é o resto do Sprint 2/3
    providers.dart  Riverpod: liga cada tela ao seu repositório
  features/
    auth            login
    home            saldo/faturas/orçamento/transações — real, API GraphQL
    transactions    feed + revisão + filtros + importar — fake (precisa do categorizer, Sprint 3)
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
- **RLS de verdade:** `internal/db/rls_test.go` compara a role `prumo`
  (dono — vaza) com `prumo_app` (não-dono — isola) lendo a mesma categoria de
  dois households diferentes; `internal/auth/resolver_test.go` prova que o
  bootstrap de login funciona sob `prumo_app` sem `app.household_id` prévio.
- **Ingestão Sprint 1 de ponta a ponta:** `internal/ingestion/worker_integration_test.go`
  roda `SyncWorker.Work` contra Postgres real + um servidor Pluggy fake
  (fixtures de `internal/pluggy/testdata`) e confirma: 2 contas upsertadas, 1
  fatura criada, 3 jobs `transaction.raw_received` enfileirados, status da
  conexão atualizado.
- **`home`/`transactions` de ponta a ponta:** Postgres real (role `prumo_app`)
  + API rodando + app Flutter de verdade no Chrome, com household/contas/
  transações/orçamento semeados à mão — saldo, faturas, orçamento e feed
  batendo exatamente com os números semeados, incluindo paginação por cursor
  e o filtro `needsReview`.
- As 5 telas do app, incluindo os fluxos "em aberto", testadas visualmente no
  Chrome (light e dark, com e sem filtros ativos).

**Não verificado:** as shapes do cliente Pluggy (`internal/pluggy/models.go`)
contra uma conta real — não há credenciais neste ambiente. O app Flutter não
foi testado num emulador/dispositivo mobile de verdade, só via `flutter
build web` no Chrome.
