-- =====================================================================
-- Consultas SQL do projeto — CEAP GO 2025 (Grupo 8)
-- Q1 a Q8: consultas | Q9: view final vw_resumo_deputado
-- Banco: dados/projeto.db (gerado pelo notebook 02_etl_sql.ipynb)
--
-- Tabelas:
--   despesas        (uma linha por nota fiscal da cota, GO 2025)
--   deputados       (uma linha por deputado federal de GO, legislatura 57)
--   candidatos_2022 (uma linha por candidato a dep. federal em GO, TSE 2022)
--
-- Ligações:
--   despesas.id_deputado -> deputados.id_deputado
--   deputados.cpf        -> candidatos_2022.cpf
-- =====================================================================


-- ---------------------------------------------------------------------
-- Q1. Quanto cada deputado gastou da cota em 2025?
-- JOIN de 2 tabelas (despesas x deputados). LEFT JOIN a partir de
-- deputados, para que quem não lançou nota apareça com total 0.
-- ---------------------------------------------------------------------
SELECT
    d.nome_eleitoral,
    d.partido_atual,
    COUNT(e.id_despesa)                     AS qtd_notas,
    ROUND(COALESCE(SUM(e.valor_liquido), 0), 2) AS total_liquido,
    ROUND(AVG(e.valor_liquido), 2)          AS ticket_medio
FROM deputados AS d
LEFT JOIN despesas AS e ON e.id_deputado = d.id_deputado
GROUP BY d.id_deputado
ORDER BY total_liquido DESC;


-- ---------------------------------------------------------------------
-- Q2. Em que tipo de despesa o dinheiro da cota vai?
-- Total por categoria e a participação de cada uma no total geral
-- (função de janela SUM() OVER ()).
-- ---------------------------------------------------------------------
SELECT
    categoria,
    COUNT(*)                                                AS qtd_notas,
    ROUND(SUM(valor_liquido), 2)                            AS total_liquido,
    ROUND(100.0 * SUM(valor_liquido) / SUM(SUM(valor_liquido)) OVER (), 1) AS pct_do_total
FROM despesas
GROUP BY categoria
ORDER BY total_liquido DESC;


-- ---------------------------------------------------------------------
-- Q3. (JOIN de 3 tabelas) O resultado na eleição de 2022 tem relação
-- com o gasto da cota?
-- despesas -> deputados (id_deputado) -> candidatos_2022 (cpf).
-- Agrupa pela situação no TSE (eleito por QP, por média, suplente).
-- Total e média calculados por deputado (subconsulta), para que quem
-- lança muitas notas pequenas não pese mais na média.
-- ---------------------------------------------------------------------
SELECT
    c.situacao_eleicao,
    COUNT(*)                          AS qtd_deputados,
    ROUND(SUM(g.total_liquido), 2)    AS total_liquido,
    ROUND(AVG(g.total_liquido), 2)    AS media_por_deputado
FROM (
    SELECT e.id_deputado, SUM(e.valor_liquido) AS total_liquido
    FROM despesas AS e
    GROUP BY e.id_deputado
) AS g
JOIN deputados       AS d ON d.id_deputado = g.id_deputado
JOIN candidatos_2022 AS c ON c.cpf         = d.cpf
GROUP BY c.situacao_eleicao
ORDER BY media_por_deputado DESC;


-- ---------------------------------------------------------------------
-- Q4. (JOIN de 3 tabelas) Gasto por grau de instrução e ocupação
-- declarados ao TSE, com a maior categoria de despesa de cada deputado.
-- ---------------------------------------------------------------------
WITH por_categoria AS (
    SELECT id_deputado, categoria, SUM(valor_liquido) AS total,
           ROW_NUMBER() OVER (PARTITION BY id_deputado
                              ORDER BY SUM(valor_liquido) DESC) AS posicao
    FROM despesas
    GROUP BY id_deputado, categoria
)
SELECT
    d.nome_eleitoral,
    c.grau_instrucao,
    c.ocupacao,
    ROUND(SUM(p.total), 2)                              AS total_liquido,
    MAX(CASE WHEN p.posicao = 1 THEN p.categoria END)   AS maior_categoria
FROM por_categoria   AS p
JOIN deputados       AS d ON d.id_deputado = p.id_deputado
JOIN candidatos_2022 AS c ON c.cpf         = d.cpf
GROUP BY d.id_deputado
ORDER BY total_liquido DESC;


-- ---------------------------------------------------------------------
-- Q5. (Qualidade) Quantos nulos há em cada coluna de despesas?
-- COUNT(coluna) ignora nulos, então COUNT(*) - COUNT(coluna) = nulos.
-- ---------------------------------------------------------------------
SELECT 'especificacao'       AS coluna, COUNT(*) - COUNT(especificacao)       AS nulos FROM despesas
UNION ALL SELECT 'cnpj_cpf_fornecedor', COUNT(*) - COUNT(cnpj_cpf_fornecedor) FROM despesas
UNION ALL SELECT 'numero_documento',    COUNT(*) - COUNT(numero_documento)    FROM despesas
UNION ALL SELECT 'data_emissao',        COUNT(*) - COUNT(data_emissao)        FROM despesas
UNION ALL SELECT 'valor_glosa',         COUNT(*) - COUNT(valor_glosa)         FROM despesas
UNION ALL SELECT 'valor_liquido',       COUNT(*) - COUNT(valor_liquido)       FROM despesas
UNION ALL SELECT 'id_documento',        COUNT(*) - COUNT(id_documento)        FROM despesas
UNION ALL SELECT 'url_documento',       COUNT(*) - COUNT(url_documento)       FROM despesas
ORDER BY nulos DESC;


-- ---------------------------------------------------------------------
-- Q6. (Qualidade) Existe nota lançada mais de uma vez?
-- Critério rigoroso: mesmo deputado, mesmo fornecedor, mesmo número de
-- documento, mesmo valor, mesma data e mesmo mês de referência.
-- id_documento mostra se a Câmara recebeu documentos distintos
-- (ids diferentes) ou o mesmo documento repetido (id igual).
-- ---------------------------------------------------------------------
SELECT
    e.id_deputado,
    d.nome_eleitoral,
    e.fornecedor,
    e.numero_documento,
    e.valor_liquido,
    e.data_emissao,
    COUNT(*)                                AS vezes,
    COUNT(DISTINCT e.id_documento)          AS documentos_distintos,
    GROUP_CONCAT(e.id_documento, ' | ')     AS ids_documento
FROM despesas AS e
JOIN deputados AS d ON d.id_deputado = e.id_deputado
GROUP BY e.id_deputado, e.cnpj_cpf_fornecedor, e.numero_documento,
         e.valor_liquido, e.data_emissao, e.mes
HAVING COUNT(*) > 1
ORDER BY vezes DESC, e.valor_liquido DESC;


-- ---------------------------------------------------------------------
-- Q7. (Qualidade) Chaves sem par entre as três tabelas.
-- LEFT JOIN + "IS NULL" do lado direito = linhas da esquerda sem par.
-- ---------------------------------------------------------------------
SELECT 'despesas sem deputado' AS verificacao, COUNT(*) AS qtd
FROM despesas AS e
LEFT JOIN deputados AS d ON d.id_deputado = e.id_deputado
WHERE d.id_deputado IS NULL
UNION ALL
SELECT 'deputados sem despesa em 2025', COUNT(*)
FROM deputados AS d
LEFT JOIN despesas AS e ON e.id_deputado = d.id_deputado
WHERE e.id_despesa IS NULL
UNION ALL
SELECT 'deputados sem candidatura no TSE', COUNT(*)
FROM deputados AS d
LEFT JOIN candidatos_2022 AS c ON c.cpf = d.cpf
WHERE c.cpf IS NULL
UNION ALL
SELECT 'candidatos 2022 que não são deputados', COUNT(*)
FROM candidatos_2022 AS c
LEFT JOIN deputados AS d ON d.cpf = c.cpf
WHERE d.id_deputado IS NULL;


-- ---------------------------------------------------------------------
-- Q8. (Qualidade) Quem são os deputados sem despesa? (detalhe da Q7)
-- ---------------------------------------------------------------------
SELECT d.id_deputado, d.nome_eleitoral, d.situacao, c.situacao_eleicao
FROM deputados AS d
LEFT JOIN despesas        AS e ON e.id_deputado = d.id_deputado
LEFT JOIN candidatos_2022 AS c ON c.cpf         = d.cpf
WHERE e.id_despesa IS NULL;


-- ---------------------------------------------------------------------
-- Q9. VIEW FINAL — vw_resumo_deputado
-- Uma linha por deputado, juntando as três fontes (CEAP + API + TSE):
-- perfil pessoal, perfil eleitoral de 2022 e o resumo do gasto da cota.
-- É a base do notebook 03 (EDA e visualização).
-- LEFT JOIN a partir de deputados: quem não lançou nota continua na
-- view, com qtd_notas = 0 e total_liquido = 0.
-- categoria_principal = categoria com maior valor líquido de cada
-- deputado (ROW_NUMBER() OVER PARTITION BY).
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS vw_resumo_deputado;
CREATE VIEW vw_resumo_deputado AS
WITH por_categoria AS (
    SELECT id_deputado,
           categoria,
           SUM(valor_liquido) AS valor_categoria,
           ROW_NUMBER() OVER (
               PARTITION BY id_deputado
               ORDER BY SUM(valor_liquido) DESC
           ) AS posicao
    FROM despesas
    GROUP BY id_deputado, categoria
),
por_deputado AS (
    SELECT id_deputado,
           COUNT(*)           AS qtd_notas,
           SUM(valor_liquido) AS total_liquido
    FROM despesas
    GROUP BY id_deputado
)
SELECT
    d.id_deputado,
    d.nome_eleitoral,
    d.partido_atual,
    c.partido_2022,
    d.sexo,
    d.situacao,
    d.escolaridade,
    c.grau_instrucao,
    c.ocupacao,
    c.situacao_eleicao,
    COALESCE(p.qtd_notas, 0)                 AS qtd_notas,
    ROUND(COALESCE(p.total_liquido, 0), 2)   AS total_liquido,
    ROUND(p.total_liquido * 1.0 / p.qtd_notas, 2) AS ticket_medio,
    k.categoria                              AS categoria_principal,
    ROUND(100.0 * k.valor_categoria / p.total_liquido, 1) AS pct_categoria_principal
FROM deputados AS d
JOIN candidatos_2022 AS c        ON c.cpf = d.cpf
LEFT JOIN por_deputado AS p      ON p.id_deputado = d.id_deputado
LEFT JOIN por_categoria AS k     ON k.id_deputado = d.id_deputado AND k.posicao = 1;
