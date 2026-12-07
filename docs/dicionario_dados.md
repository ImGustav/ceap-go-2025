# Dicionário de dados

**Grupo 8 · Gastos parlamentares (CEAP) · Deputados federais de Goiás, 2025**

Este documento descreve as tabelas do banco `dados/projeto.db`, a view usada na análise e as fontes de cada coluna. O fluxo completo está em [`diagrama_pipeline.png`](diagrama_pipeline.png).

## Visão geral

| Objeto | Tipo | Uma linha por | Linhas | Chave | Fonte |
|---|---|---|---|---|---|
| `candidatos_2022` | tabela | candidato a deputado federal em GO | 377 | PK `cpf` | TSE |
| `deputados` | tabela | deputado federal de GO (legislatura 57) | 20 | PK `id_deputado`; FK `cpf` → `candidatos_2022` | API da Câmara |
| `despesas` | tabela | nota da cota parlamentar | 3.957 | PK `id_despesa`; FK `id_deputado` → `deputados` | CEAP (Câmara) |
| `vw_resumo_deputado` | view | deputado (junta as três fontes) | 20 | `id_deputado` | derivada |

```
candidatos_2022 (cpf PK)  ◄── deputados.cpf
deputados (id_deputado PK) ◄── despesas.id_deputado
```

Valores monetários estão em reais (R$). Datas estão no formato `AAAA-MM-DD`. Textos vêm em maiúsculas (padronizados no notebook 01). Chaves de texto (`cpf`, `cnpj_cpf_fornecedor`) são guardadas como texto para não perder zeros à esquerda.

---

## Tabela `despesas`

Fonte: cota para o exercício da atividade parlamentar (CEAP) de 2025, arquivo da Câmara dos Deputados, filtrado para `siglaUF = GO`.

| Coluna | Tipo | Nulos | Descrição |
|---|---|---|---|
| `id_despesa` | INTEGER (PK) | 0 | Identificador sequencial criado por nós (o arquivo original não tem). |
| `id_deputado` | INTEGER (FK) | 0 | Id do deputado na API da Câmara. Liga com `deputados.id_deputado`. |
| `sigla_partido` | TEXT | 0 | Partido do deputado na data da nota (pode diferir de `deputados.partido_atual`). |
| `categoria` | TEXT | 0 | Tipo de despesa da cota (16 categorias, ex.: divulgação da atividade parlamentar, combustíveis, telefonia). |
| `especificacao` | TEXT | 2.217 | Detalhe da categoria. Só vem preenchido para combustíveis (tipo de combustível). |
| `fornecedor` | TEXT | 0 | Nome do fornecedor, como informado à Câmara. |
| `cnpj_cpf_fornecedor` | TEXT | 0 | CNPJ ou CPF do fornecedor, só dígitos. |
| `numero_documento` | TEXT | 26 | Número do documento fiscal. |
| `tipo_documento` | INTEGER | 0 | Tipo do documento: `0` nota fiscal, `1` recibo, `4` nota fiscal eletrônica. |
| `data_emissao` | TEXT | 235 | Data de emissão do documento. Pode ser de dezembro/2024 ou janeiro/2026, porque a cota é contada pela competência (`mes`/`ano`), não pela data da nota. |
| `valor_documento` | REAL | 0 | Valor bruto do documento. |
| `valor_glosa` | REAL | 26 | Parte do valor recusada pela Câmara (glosa). 271 notas têm glosa maior que zero. |
| `valor_liquido` | REAL | 0 | Valor efetivamente debitado da cota (`valor_documento` menos `valor_glosa`). Pode ser negativo (28 notas, estornos de passagem). **É a medida de gasto usada em toda a análise.** |
| `mes` | INTEGER | 0 | Mês de competência (1 a 12). |
| `ano` | INTEGER | 0 | Ano de competência (sempre 2025). |
| `parcela` | INTEGER | 0 | Número da parcela. `0` quando não é parcelado. |
| `passageiro` | TEXT | 3.943 | Nome do passageiro, só em passagens aéreas. |
| `trecho` | TEXT | 3.943 | Trecho da viagem, só em passagens aéreas. |
| `id_documento` | INTEGER | 209 | Id do documento na Câmara. Nulo quando não há documento digitalizado. |
| `url_documento` | TEXT | 429 | Link para o PDF da nota no site da Câmara. |

Os nulos de `especificacao`, `passageiro` e `trecho` não são erro: dependem da categoria da despesa.

## Tabela `deputados`

Fonte: API de Dados Abertos da Câmara (`/deputados` e `/deputados/{id}`), legislatura 57, UF GO.

| Coluna | Tipo | Nulos | Descrição |
|---|---|---|---|
| `id_deputado` | INTEGER (PK) | 0 | Id do deputado na API da Câmara. |
| `nome_civil` | TEXT | 0 | Nome completo. |
| `cpf` | TEXT (UNIQUE, FK) | 0 | CPF com 11 dígitos, como texto. Chave de ligação com o TSE. |
| `sexo` | TEXT | 0 | `M` ou `F`. |
| `data_nascimento` | TEXT | 0 | Data de nascimento. |
| `escolaridade` | TEXT | 2 | Escolaridade segundo a Câmara: `ENSINO FUNDAMENTAL`, `ENSINO MÉDIO`, `SUPERIOR INCOMPLETO`, `SUPERIOR`, `PÓS-GRADUAÇÃO`, `MESTRADO`. Dois suplentes não informaram. |
| `nome_eleitoral` | TEXT | 0 | Nome de urna. |
| `partido_atual` | TEXT | 0 | Partido atual segundo a API. |
| `situacao` | TEXT | 0 | `EXERCÍCIO` (17) ou `SUPLÊNCIA` (3). |

## Tabela `candidatos_2022`

Fonte: Tribunal Superior Eleitoral, arquivo `consulta_cand_2022`, UF GO, cargo deputado federal. Quando a mesma pessoa aparece duas vezes (candidatura registrada de novo), fica a linha válida.

| Coluna | Tipo | Nulos | Descrição |
|---|---|---|---|
| `cpf` | TEXT (PK) | 0 | CPF com 11 dígitos. |
| `nome_candidato` | TEXT | 0 | Nome completo. |
| `nome_urna` | TEXT | 0 | Nome na urna. |
| `partido_2022` | TEXT | 0 | Partido pelo qual concorreu em 2022. |
| `ocupacao` | TEXT | 0 | Ocupação declarada ao TSE (63 valores distintos, ex.: `EMPRESÁRIA/EMPRESÁRIO`, `MÉDICA/MÉDICO`). |
| `grau_instrucao` | TEXT | 0 | Instrução declarada ao TSE, de `LÊ E ESCREVE` a `SUPERIOR COMPLETO`. |
| `situacao_eleicao` | TEXT | 0 | Resultado: `ELEITO POR QP` (7), `ELEITO POR MÉDIA` (10), `SUPLENTE` (119), `NÃO ELEITO` (219), `#NULO` (22). |
| `situacao_candidatura` | TEXT | 0 | `APTO` (336) ou `INAPTO` (41). |

## View `vw_resumo_deputado`

Uma linha por deputado, com perfil pessoal, perfil eleitoral e resumo do gasto. É a base do notebook 03. Definição em `sql/consultas.sql` (Q9).

| Coluna | Origem | Descrição |
|---|---|---|
| `id_deputado` | `deputados` | Id na API da Câmara. |
| `nome_eleitoral` | `deputados` | Nome de urna. |
| `partido_atual` | `deputados` | Partido atual. |
| `partido_2022` | `candidatos_2022` | Partido na eleição de 2022. |
| `sexo` | `deputados` | `M` ou `F`. |
| `situacao` | `deputados` | `EXERCÍCIO` ou `SUPLÊNCIA`. |
| `escolaridade` | `deputados` | Escolaridade segundo a Câmara. |
| `grau_instrucao` | `candidatos_2022` | Instrução segundo o TSE. Mantida junto da anterior porque as fontes nem sempre concordam. |
| `ocupacao` | `candidatos_2022` | Ocupação declarada ao TSE. |
| `situacao_eleicao` | `candidatos_2022` | Resultado da eleição de 2022. |
| `qtd_notas` | calculada | Número de notas do deputado (0 para quem não lançou). |
| `total_liquido` | calculada | Soma de `valor_liquido` (0 para quem não lançou). |
| `ticket_medio` | calculada | `total_liquido` dividido por `qtd_notas`. Nulo quando não há notas. |
| `categoria_principal` | calculada | Categoria com maior valor líquido do deputado. Nula quando não há notas. |
| `pct_categoria_principal` | calculada | Percentual do total do deputado que vai para a categoria principal. |

Conferência: a soma de `total_liquido` na view é R$ 7.543.923,39, igual à soma de `valor_liquido` em `despesas`.

---

## Chaves de junção e integridade

| Ligação | Tipo | Observação |
|---|---|---|
| `despesas.id_deputado` → `deputados.id_deputado` | muitos para um | As 3.957 notas têm deputado (0 sem par). |
| `deputados.cpf` → `candidatos_2022.cpf` | um para um | Os 20 deputados têm candidatura no TSE (0 sem par). |

Os dois deputados sem nota (Hildo do Candango e Márcio Correa, suplentes) ficam no banco e na view com gasto zero. 357 candidatos de 2022 não viraram deputados e ficam na tabela só como referência.

## Limitações dos dados

- A CEAP tem só 2025; não permite comparar com outros anos.
- São apenas 20 deputados, então diferenças entre grupos (partido, escolaridade) têm poucos casos por grupo.
- Suplentes exerceram o mandato por parte do ano e gastam menos por esse motivo.
- `escolaridade` (Câmara) e `grau_instrucao` (TSE) são autodeclaradas e podem divergir.
- `partido_atual` pode ser diferente de `partido_2022` (troca de partido).
- O valor da cota tem teto, então muitos deputados ficam perto do mesmo total; isso reduz a variação para explicar.
