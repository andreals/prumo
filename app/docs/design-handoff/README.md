# Handoff de design — App de finanças pessoais

Pacote para o Claude Code implementar as telas em **Flutter**.

## Como usar

1. Descompacte esta pasta dentro do repositório (ex.: `docs/design-handoff/`).
2. No Claude Code, cole o prompt abaixo.

```
Leia docs/design-handoff/README.md, docs/design-handoff/SPEC.md e os arquivos em
docs/design-handoff/telas/. Implemente as 5 telas em Flutter dentro de app/,
seguindo os tokens e componentes do SPEC.md. Comece criando o tema (cores,
tipografia) e os componentes reutilizáveis; depois as telas na ordem:
Início, Transações, Cartão, Orçamento, Conexões. Use dados mockados num
repositório fake com a mesma forma das queries GraphQL descritas no SPEC.md,
para trocar pela API real depois. Use go_router para a navegação e Riverpod
para estado. Não invente telas que não estão no design; liste o que ficou em
aberto no fim.
```

## O que tem aqui

| Arquivo | O que é |
| --- | --- |
| `SPEC.md` | Especificação: navegação, tela a tela, tokens visuais, componentes e dados da API |
| `telas/Main.dc.html` | Início |
| `telas/Transacoes.dc.html` | Transações e revisão |
| `telas/Cartao.dc.html` | Cartão e fatura |
| `telas/Orcamento.dc.html` | Orçamento |
| `telas/Conexoes.dc.html` | Conexões |

## Como ler os arquivos `.dc.html`

São os arquivos-fonte do canvas de design, não páginas prontas para abrir no
navegador (dependem de um runtime do editor). Leia-os como **referência exata
de layout**:

- O markup dentro de `<x-dc>` é a árvore visual. Os estilos estão inline, com
  os valores exatos (px, cores, raios, gaps).
- `<sc-for list="{{x}}" as="item">` = um `ListView`/`Column` gerado a partir
  de uma lista; `<sc-if value="{{x}}">` = renderização condicional.
- `{{nome}}` são valores vindos do bloco `<script>` no fim do arquivo
  (`renderVals()`), que traz os **dados de exemplo** e a lógica de UI
  (ex.: regra de cor das barras de orçamento, seleção de chips, confirmação de
  categoria). Porte essa lógica para Dart.
- `<a href="Outra.dc.html">` = navegação para outra tela.
- Os ícones são SVG inline de traço; troque pelos equivalentes do Material
  Symbols (outlined) ou Lucide.
