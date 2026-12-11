# Gastos parlamentares — Grupo 8

## Tema
Uso da Cota para o Exercício da Atividade Parlamentar (CEAP) pelos deputados federais de Goiás em 2025, cruzado com o perfil pessoal e eleitoral de cada um.

## Pergunta-guia
> O perfil dos deputados federais de Goiás (partido, escolaridade, ocupação e situação na eleição de 2022) tem relação com a forma como eles usam a cota parlamentar em 2025?

## Integrantes
- Gustavo Henrique Carvalho
- Rodrigo Victorio
- André Lucas
- João Vitor Lima

## Fontes de dados

| Fonte | Publicador | Link | Formato | Data da coleta | Papel |
|---|---|---|---|---|---|
| Cota parlamentar 2025 (`despesas-deputados-2025.json`) | Câmara dos Deputados | https://dadosabertos.camara.leg.br/swagger/api.html#staticfile | JSON | 2026-12-04 | Fonte principal (dataset do trabalho de limpeza) |
| API de Dados Abertos — `/deputados` e `/deputados/{id}` | Câmara dos Deputados | https://dadosabertos.camara.leg.br/swagger/api.html | JSON (API) | 2026-12-06 | Fonte nova: CPF, partido, escolaridade |
| Candidatos — Eleições 2022 (`consulta_cand_2022_GO.csv`) | Tribunal Superior Eleitoral (TSE) | https://dadosabertos.tse.jus.br/dataset/candidatos-2022 | CSV (`;`, latin-1) | 2026-12-04 | Fonte nova de outro publicador: ocupação, instrução, situação na eleição |

### Chaves de junção
| Merge | Esquerda | Direita | Chave | Tipo |
|---|---|---|---|---|
| 1 | CEAP (uma linha por nota) | API (uma linha por deputado) | `idDeputado` ↔ `id` | `m:1` |
| 2 | API (uma linha por deputado) | TSE (uma linha por candidato) | CPF (11 dígitos, texto) | `1:1` |

## Entregas

Cada checkpoint tem uma tag no Git. O link abre o repositório exatamente como estava naquela entrega.

| Checkpoint | Semana | Data | Versão | O que entrou |
|---|---|---|---|---|
| CP1 — Fontes de dados e primeiro merge validado | 16 | 2026-12-04 | [`cp1`](https://github.com/ImGustav/ceap-go-2025/tree/cp1) | README inicial, fontes, `01_extracao_integracao.ipynb` parcial com os merges `left` validados (`indicator=True`, `validate=`) |
| CP2 — Banco SQLite e primeiras consultas | 17 | 2026-12-06 | [`cp2`](https://github.com/ImGustav/ceap-go-2025/tree/cp2) | Notebook 01 concluído (`inner`/`left`, `join`, `concat`), dados em `dados/tratados/`, `02_etl_sql.ipynb` (carga no SQLite e consultas), `sql/consultas.sql`, `dados/projeto.db` |
| CP3 — Perguntas, hipóteses e rascunho do painel | 18 | 2026-12-10 | [`cp3`](https://github.com/ImGustav/ceap-go-2025/tree/cp3) | Notebook 02 concluído (8 consultas, view `vw_resumo_deputado` e conferência da Q1 com Pandas); `03_eda_visualizacao.ipynb` com público-alvo e Big Idea, 5 perguntas com hipótese e status (confirmada, refutada ou inconclusiva), análises univariada e bivariada, rascunho do painel e gráficos em `figuras/` |

## Estrutura

```
.
├── README.md
├── requirements.txt
├── 01_extracao_integracao.ipynb   # extração, junções (merge left/inner, join, concat) e dados tratados
├── 02_etl_sql.ipynb               # carga no SQLite (CREATE TABLE + to_sql), 8 consultas e view final
├── 03_eda_visualizacao.ipynb      # EDA, gráficos, antes e depois e painel final
├── sql/
│   └── consultas.sql              # as consultas SQL (Q1 a Q8) e a view final (Q9), comentadas
├── docs/
│   ├── dicionario_dados.md        # dicionário de dados (tabelas, colunas, chaves, limitações)
│   ├── diagrama_pipeline.png      # diagrama do fluxo do pipeline (código em diagrama_pipeline.mmd)
│   ├── resumo_executivo.pdf       # resumo de 1 página: Big Idea, gráficos, recomendações, limitações
│   └── pitch_slides.pdf           # slides do pitch
└── dados/
    ├── brutos/                    # arquivos como vieram da fonte
    ├── tratados/                  # despesas.csv, deputados.csv, candidatos_2022.csv
    └── projeto.db                 # banco SQLite gerado pelo notebook 02 (~1,3 MB)
```

## Banco SQLite (`dados/projeto.db`)

| Tabela | Uma linha por | Linhas | Chave primária | Chave estrangeira |
|---|---|---|---|---|
| `candidatos_2022` | candidato a dep. federal em GO (TSE) | 377 | `cpf` | — |
| `deputados` | deputado federal de GO (API da Câmara) | 20 | `id_deputado` | `cpf` → `candidatos_2022` |
| `despesas` | nota da cota parlamentar (CEAP GO 2025) | 3.957 | `id_despesa` | `id_deputado` → `deputados` |
| `vw_resumo_deputado` (view) | deputado, com perfil pessoal, perfil eleitoral e resumo do gasto | 20 | `id_deputado` | — |

A view `vw_resumo_deputado` junta as três tabelas e é a base do notebook 03. Todas as colunas estão descritas em [`docs/dicionario_dados.md`](docs/dicionario_dados.md).

## Fluxo do pipeline

![Diagrama do pipeline](docs/diagrama_pipeline.png)

## Como rodar
1. Instalar as dependências: `pip install -r requirements.txt`.
2. Colocar em `dados/brutos/` (ou deixar o notebook baixar o zip da CEAP sozinho):
   - `despesas-deputados-2025.json` ou `Ano-2025.json.zip`
   - `consulta_cand_2022_GO.csv` (de dentro do `consulta_cand_2022.zip` do TSE) ou o próprio zip
3. Abrir `01_extracao_integracao.ipynb` e executar **Kernel → Restart & Run All**. Ele grava os CSV em `dados/tratados/`.
   Se `dados/brutos/api_deputados_GO_leg57.json` não existir, o notebook consulta a API da Câmara e salva a resposta nesse arquivo.
4. Abrir `02_etl_sql.ipynb` e executar **Restart & Run All**. Ele recria `dados/projeto.db` do zero, roda as 8 consultas e cria a view `vw_resumo_deputado`.
5. Abrir `03_eda_visualizacao.ipynb` e executar **Restart & Run All**. Ele lê a view do banco e gera os gráficos e o painel final.

As consultas também podem ser rodadas fora do Python, com o cliente `sqlite3`: `sqlite3 dados/projeto.db < sql/consultas.sql`.

> Se `despesas-deputados-2025.json` passar de 100 MB (limite do GitHub), ele não vai para o repositório. Baixe-o em: https://www.camara.leg.br/cotas/Ano-2025.json.zip

## Documentos

| Documento | Arquivo |
|---|---|
| Dicionário de dados | [`docs/dicionario_dados.md`](docs/dicionario_dados.md) |
| Diagrama do pipeline | [`docs/diagrama_pipeline.png`](docs/diagrama_pipeline.png) |
| Resumo executivo (1 página) | `docs/resumo_executivo.pdf` |
| Slides do pitch | `docs/pitch_slides.pdf` |

## Vídeo do pitch

**Link:** https://drive.google.com/file/d/14VnXWbA9DXtbxyr-5AAqCNiHl8na2bWh/view

Pasta no Google Drive (acesso para "qualquer pessoa com o link"): https://drive.google.com/drive/folders/1ujuEtxayWKeQcjl-v4pRZVoY4HezVh2b?usp=sharing

Duração de 5 a 7 minutos, com a participação de todos os integrantes.
