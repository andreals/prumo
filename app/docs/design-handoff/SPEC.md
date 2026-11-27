# Especificação das telas — App de finanças pessoais

Cinco telas de celular (390 × 844): Início, Transações e revisão, Cartão e
fatura, Orçamento e Conexões. Os valores mostrados no design são exemplos.

## Navegação

- Barra inferior fixa (76 px) com 4 abas: Início, Transações, Cartões, Orçamento.
- A partir do Início:
  - atalho "Transações para revisar" e "Ver todas" → Transações
  - cards de fatura e "Ver cartões" → Cartões
  - "Ver tudo" no orçamento → Orçamento
  - selo "4 bancos · sync 06:02" no card de saldo → Conexões
- Conexões não tem barra inferior; botão voltar → Início. "Reconectar" e
  "Conectar nova instituição" abrem https://meu.pluggy.ai (navegador externo).

## Tela a tela

### Início
- Cabeçalho: mês corrente, "Olá, <nome>", botão de notificações (44 × 44).
- Card de saldo (verde): saldo somado das contas, "Entrou no mês", "Saiu no
  mês", selo de sync (abre Conexões).
- Atalho de revisão (laranja): contador de transações com baixa confiança.
- Faturas abertas: 2 cards lado a lado (banco · fecha DD/MM, total, vence
  DD/MM). Vencimento em até 3 dias → texto vermelho "vence em N dias".
- Orçamento do mês: top 3 categorias com barra e "R$ gasto de R$ limite".
- Últimas transações: 4 linhas (iniciais, nome, "categoria · banco · quando",
  valor). Entradas em verde com "+".

### Transações e revisão
- Cabeçalho com botão "Importar" (OFX/CSV).
- Pílulas: "Para revisar · N" e "Todas" (ativa = preta) + "Filtros".
- Modo revisão: texto explicativo; cada card mostra transação, sugestão com
  confiança ("Casa (54%)"), chips de categoria, checkbox "Aplicar sempre a
  <nome>" (marcado) e botão "Confirmar <categoria>".
- Ao confirmar: card mostra "✓ <categoria> · regra criada" e o contador cai.
- Parcelas aparecem no metadado ("Nubank · 24/11 · 2/5").

### Cartão e fatura
- Pílulas para escolher o cartão; trocar atualiza a tela inteira.
- Card da fatura (preto): mês + status, final do cartão, total, fechamento,
  vencimento, disponível, barra de uso do limite (cor #5FD3AE).
- Gráfico "Parcelas nas próximas faturas": 5 barras (meses seguintes), altura
  proporcional ao maior valor, mínimo 4 px; mês vazio mostra "—".
- Lançamentos: nome, "categoria · data" ou "categoria · parcela X de Y", valor.

### Orçamento
- Cabeçalho: "Novembro · faltam N dias".
- Resumo: anel (96 px) com % total usado, "Gasto até agora", "de R$ X planejados".
- Alerta vermelho para categoria acima do limite.
- Lista: nome, "gasto de limite", barra, "Sobram R$ X" / "Passou R$ X".
- Regra de cor: < 80% verde; 80–99% laranja; ≥ 100% vermelho. A partir de 80%
  o rótulo ganha a cor e peso 600.
- Botão tracejado "+ Nova categoria no orçamento".

### Conexões
- Texto: sync às 6h e 18h via Meu Pluggy; até 5 instituições por titular.
- Um card por titular: "N de 5 conexões"; linha por banco com cobertura
  ("conta e cartão") e status. OK em verde ("Atualizado hoje 06:02");
  expirado em vermelho com botão "Reconectar".
- "Importados por arquivo" (ex.: XP, "OFX importado em 20/11") + botão
  "Importar OFX ou CSV".
- Botão principal "Conectar nova instituição".

## Tokens visuais

Fonte: Inter (400, 500, 600, 700).

| Token | Valor | Uso |
| --- | --- | --- |
| background | #F5F6F3 | fundo das telas |
| surface | #FFFFFF | cards, listas, barra inferior |
| border | #E4E6E1 | borda de cards e divisórias |
| borderControl | #DDE0DA | borda de pílulas/botões secundários |
| text | #15181B | texto principal, card da fatura, pílula ativa |
| textSecondary | #5B6168 | metadados, abas inativas |
| textMuted | #3A3F45 | iniciais nos ícones, labels |
| accent | #0B6E55 | saldo, links, botão principal, aba ativa, entradas |
| accentSoft | #E3F1EC | fundo de ícone de entrada |
| warning | #B85C12 / fundo #FFF4E8 / borda #F2D4B0 | revisão, 80–99% |
| critical | #B42318 / fundo #FDECEA / borda #F4C7C1 | estouro, vencimento, expirado |
| track | #ECEEEA | trilho das barras |

| Estilo | Tamanho / peso |
| --- | --- |
| Título da tela | 22 / 700 |
| Valor de destaque | 32 / 700 (letter-spacing -0.5) |
| Título de seção | 16 / 600 |
| Corpo | 15 / 500 |
| Secundário | 13–14 / 400–600 |
| Metadado | 12 / 400 |
| Aba | 11 / 400 (600 ativa) |

Espaçamento: padding de tela 24 (topo) × 20 (laterais); gap entre blocos 16.

## Componentes

- Card: branco, borda 1 px, raio 16 (20 nos cards de destaque), padding 14–20.
- Pílula de filtro: altura 36, raio 18; ativa preta/texto branco.
- Chip de categoria: altura 34, raio 17; selecionado verde/texto branco.
- Barra de progresso: altura 8, raio 4.
- Linha de transação: ícone 40 × 40 raio 12 com iniciais; nome + metadado; valor à direita; divisória.
- Botão principal: verde, altura 44–48, raio 12–14.
- Alvos de toque ≥ 44 px.

## Dados por tela (GraphQL)

| Tela | Query | Campos | Mutations |
| --- | --- | --- | --- |
| Início | `home(month)` | nome; saldo, entradas, saídas; nº instituições e último sync; `needsReviewCount`; faturas abertas (banco, fechamento, vencimento, total); top 3 orçamentos; 4 últimas transações | — |
| Transações | `transactions(filter:{needsReview}, after)` | iniciais, descrição, banco, data, parcela, valor, categoria sugerida, confiança; categorias do household | `categorize(txId, categoryId, createRule)`, `markReviewed`, `uploadUrl` |
| Cartão | `cards`, `bill(cardId, month)` | nome, final, total, status, datas, disponível, % usado, parcelas futuras (5 meses), lançamentos | — |
| Orçamento | `budgets(month)` | dias restantes, total gasto/planejado, por categoria nome/gasto/limite | `upsertBudget` |
| Conexões | `connections` | por titular: nome, conexões usadas/5; por instituição: nome, cobertura, status, último sync ou expiração; importados por arquivo | `uploadUrl`, `requestSync` |

Cores de alerta são calculadas no app a partir desses campos.

## Em aberto (não desenhado)

- Tela de Filtros e de Notificações.
- Fluxo de "+ Nova categoria no orçamento" e de "Importar".
- O rótulo "Esposa" no design deve vir do nome do segundo usuário do household.
