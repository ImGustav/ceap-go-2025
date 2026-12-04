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
| API de Dados Abertos — `/deputados` e `/deputados/{id}` | Câmara dos Deputados | https://dadosabertos.camara.leg.br/swagger/api.html | JSON (API) | AAAA-MM-DD | Fonte nova: CPF, partido, escolaridade |
| Candidatos — Eleições 2022 (`consulta_cand_2022_GO.csv`) | Tribunal Superior Eleitoral (TSE) | https://dadosabertos.tse.jus.br/dataset/candidatos-2022 | CSV (`;`, latin-1) | 2026-12-04 | Fonte nova de outro publicador: ocupação, instrução, situação na eleição |

### Chaves de junção
| Merge | Esquerda | Direita | Chave | Tipo |
|---|---|---|---|---|
| 1 | CEAP (uma linha por nota) | API (uma linha por deputado) | `idDeputado` ↔ `id` | `m:1` |
| 2 | API (uma linha por deputado) | TSE (uma linha por candidato) | CPF (11 dígitos, texto) | `1:1` |

## Estrutura

```
.
├── README.md
├── 01_extracao_integracao.ipynb
└── dados/
    ├── brutos/      # arquivos como vieram da fonte
    └── tratados/
```

## Como rodar
1. Colocar em `dados/brutos/`:
   - `despesas-deputados-2025.json`
   - `consulta_cand_2022_GO.csv` (de dentro do `consulta_cand_2022.zip` do TSE) ou o próprio zip
2. Abrir `01_extracao_integracao.ipynb` e executar **Kernel → Restart & Run All**.
   Na primeira execução o notebook consulta a API da Câmara e salva a resposta em `dados/brutos/api_deputados_GO_leg57.json`. Nas próximas, ele lê esse arquivo.

> Se `despesas-deputados-2025.json` passar de 100 MB (limite do GitHub), ele não vai para o repositório. Baixe-o em: https://www.camara.leg.br/cotas/Ano-2025.json.zip
