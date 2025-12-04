-- ============================================================================
-- LAKEFLOW DECLARATIVE PIPELINE - FÓRUM TUTORIA
-- ============================================================================
-- Migrado da sintaxe DLT legada para LakeFlow Declarative Pipeline
-- ============================================================================


-- ============================================================================
-- BUILD: FÓRUM DEDUPLICADO
-- ============================================================================

CREATE TEMPORARY VIEW forum_build
COMMENT '
DESCRIÇÃO GERAL:
Fórum tutoria deduplicado para dimensões e fatos.

REGRA DE NEGÓCIO:
- Dedup por (ID_THREAD, DATETIME_POSTAGEM) mantendo maior NM_PARTICAO

DESCRIÇÃO DOS FILTROS:
- IN_STATUS_REGISTRO = true e DT_FIM_VIGENCIA aberta na fonte
- ORIGEM = TUTORIA, STATUS = VISIVEL em passos posteriores

FONTES DE DADOS:
1. forum_origem
2. forum_bk_origem

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_THREAD, DATETIME_POSTAGEM
'
AS
WITH forum_filtrada AS (
  SELECT *
  FROM forum_origem
  WHERE in_status_registro = true
    AND dt_fim_vigencia = '2999-12-31T00:00:00.000Z'
),
forum_limpa AS (
  SELECT 
    CAMPO_TEXTO AS CAMPO_TEXTO_ORIGINAL,
    NM_PARTICAO AS NM_PARTICAO_ORIGINAL,
    * EXCEPT (
      DT_CARGA, 
      NM_ARQUIVO_ORIGEM, 
      IN_STATUS_REGISTRO, 
      DT_INICIO_VIGENCIA,
      DT_FIM_VIGENCIA, 
      CD_TIPO_OPERACAO, 
      NM_SISTEMA_ORIGEM, 
      NR_ANO_PARTICAO,
      NR_MES_PARTICAO, 
      NR_DIA_PARTICAO,
      QT_INCONSISTENCIA,
      CAMPO_TEXTO,
      NM_PARTICAO
    )
  FROM forum_filtrada
),
forum_sem_html AS (
  SELECT
    REGEXP_REPLACE(
      CAMPO_TEXTO_ORIGINAL,
      '<.*?>|&([a-z0-9]+|#[0-9]{1,6}|#x[0-9a-f]{1,6});|<.*|//.*|\\}.*|\\{.*',
      ''
    ) AS CAMPO_TEXTO,
    CAST(NM_PARTICAO_ORIGINAL AS INTEGER) AS NM_PARTICAO,
    * EXCEPT (CAMPO_TEXTO_ORIGINAL, NM_PARTICAO_ORIGINAL)
  FROM forum_limpa
),
forum_particionada AS (
  SELECT
    *,
    YEAR(DATETIME_POSTAGEM) AS YEAR,
    MONTH(DATETIME_POSTAGEM) AS MONTH,
    DAY(DATETIME_POSTAGEM) AS DAY
  FROM forum_sem_html
),
forum_bk AS (
  SELECT
    CAMPO_TEXTO,
    CAST('0' AS INTEGER) AS NM_PARTICAO,
    CAST(NVL('', NULL) AS INTEGER) AS ID,
    ORIGINAL_ID,
    ID_THREAD,
    ID_COMCOMITANTE,
    SCHOOL_ID,
    DONO_QUESTAO_NOME,
    DONO_QUESTAO_EMAIL_INSTITUCIONAL,
    DONO_QUESTAO_CODE_PESSOA,
    TIPO,
    TIPO_PESSOA,
    ID_PESSOA,
    NOME,
    EMAIL_INSTITUCIONAL,
    CODE_PESSOA,
    TAGID,
    NOME_TURMA,
    CODE,
    COORDENADOR_NOME,
    COORDENADOR_EMAIL,
    UID,
    EMAIL,
    DATA_POSTAGEM,
    DATETIME_POSTAGEM,
    ORIGEM,
    STATUS,
    QUALIFICADO,
    DESQUALIFICADO,
    SEM_QUALIFICACAO,
    NAO_APLICA_QUALIF,
    AVALIACAO,
    DESCRICAO_AVALIACAO,
    NVL('', NULL) AS NECESSITA_RESPOSTA,
    YEAR,
    MONTH,
    DAY
  FROM forum_bk_origem
),
forum_unida AS (
  SELECT * FROM forum_particionada
  UNION ALL
  SELECT * FROM forum_bk
)
SELECT *
FROM forum_unida
QUALIFY RANK() OVER (
  PARTITION BY ID_THREAD, DATETIME_POSTAGEM
  ORDER BY NM_PARTICAO DESC
) = 1;


-- ============================================================================
-- DIAS ÚTEIS DO FÓRUM
-- ============================================================================

CREATE TEMPORARY VIEW forum_dias_uteis 
COMMENT '
DESCRIÇÃO GERAL:
Tabela auxiliar de dias úteis do contexto fórum, mapeando DATA → N_DIA e PROXIMO_DIA_UTIL.

REGRA DE NEGÓCIO:
- Considera FLAG_DIA_UTIL verdadeira na silver de dias úteis, numera em ordem crescente

DESCRIÇÃO DOS FILTROS:
- DATA entre 2022-01-01 e current_date + 180
- FLAG_DIA_UTIL = true

FONTES DE DADOS:
1. dim_dias_uteis_build

QUALIDADE DE DADOS:
- Campos obrigatórios: DATA, PROXIMO_DIA_UTIL
'
AS 
SELECT 
  DATA,
  PROXIMO_DIA_UTIL,
  ROW_NUMBER() OVER (ORDER BY DATA ASC) AS N_DIA
FROM dim_dias_uteis_build
WHERE FLAG_DIA_UTIL = true
  AND DATA BETWEEN '2022-01-01' AND CURRENT_DATE + 180;


-- ============================================================================
-- PRÉVIA DE EXCLUSÃO
-- ============================================================================

CREATE TEMPORARY VIEW forum_exclusao_prev
COMMENT 'Último STATUS e tipificação por mensagem do fórum (prévia de exclusão).'
AS
SELECT
  ID_THREAD,
  ORIGINAL_ID,
  MAX(DATETIME_POSTAGEM) OVER (PARTITION BY ORIGINAL_ID) AS DATETIME_POSTAGEM,
  LAST_VALUE(STATUS) OVER (PARTITION BY ORIGINAL_ID ORDER BY DATETIME_POSTAGEM ASC) AS STATUS,
  CASE
    WHEN TIPO = 'PERGUNTA' AND DONO_QUESTAO_NOME = NOME THEN 'PERGUNTA'
    WHEN TIPO_PESSOA != 'ALUNO' THEN 'RESPOSTA'
  END AS TIPO
FROM forum_build
WHERE ORIGEM = 'TUTORIA'
QUALIFY ROW_NUMBER() OVER (
  PARTITION BY ID_THREAD, ORIGINAL_ID, TIPO, STATUS
  ORDER BY DATETIME_POSTAGEM
) = 1;


-- ============================================================================
-- SELEÇÃO DE INÍCIO DE INTERAÇÃO
-- ============================================================================

CREATE TEMPORARY VIEW forum_selecao 
COMMENT '
DESCRIÇÃO GERAL:
Seleciona eventos de início de interação por thread e associa referências de dia útil para TMR/TMSR.

REGRA DE NEGÓCIO:
- Início quando a primeira mensagem é PERGUNTA ou quando há mudança de TIPO para RESPOSTA

DESCRIÇÃO DOS FILTROS:
- Considera STATUS = VISIVEL, ORIGEM = TUTORIA e período >= 2022-01-01 na exclusão

FONTES DE DADOS:
1. forum_exclusao_prev
2. forum_dias_uteis

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_THREAD, DATETIME_POSTAGEM
'
AS 
WITH forum_exclusao AS (
  SELECT 
    ID_THREAD,
    ORIGINAL_ID AS ID_THREAD_MESSAGE,
    TIPO,
    CASE
      WHEN HOUR(DATETIME_POSTAGEM) >= 20 THEN CAST(DATE_ADD(DATETIME_POSTAGEM, 1) AS DATE)
      ELSE CAST(DATETIME_POSTAGEM AS DATE)
    END AS DATETIME_COMPARACAO,
    DATETIME_POSTAGEM,
    CASE
      WHEN CAST(NOW() AS DATE) <= DATE_ADD(DATETIME_POSTAGEM, 30) THEN CAST(NOW() AS DATE)
      ELSE DATE_ADD(DATETIME_POSTAGEM, 30)
    END AS DATE_TMSR
  FROM forum_exclusao_prev
  WHERE DATETIME_POSTAGEM >= '2022-01-01'
    AND STATUS = 'VISIVEL'
    AND TIPO IS NOT NULL
)
SELECT
  E.ID_THREAD,
  E.ID_THREAD_MESSAGE,
  E.TIPO,
  E.DATETIME_POSTAGEM,
  CASE
    WHEN E.DATETIME_POSTAGEM = MIN(E.DATETIME_POSTAGEM) OVER (PARTITION BY E.ID_THREAD) AND E.TIPO = 'PERGUNTA' THEN 1
    WHEN E.TIPO = 'RESPOSTA' AND E.TIPO != LAG(E.TIPO) OVER (PARTITION BY E.ID_THREAD ORDER BY E.DATETIME_POSTAGEM ASC) THEN 1
  END AS INICIO_INTERACAO,
  DU.N_DIA,
  DUT.N_DIA AS N_DIA_TMSR
FROM forum_exclusao E
LEFT JOIN forum_dias_uteis DU ON E.DATETIME_COMPARACAO = DU.DATA
LEFT JOIN forum_dias_uteis DUT ON E.DATE_TMSR = DUT.DATA
WHERE E.TIPO IS NOT NULL;


-- ============================================================================
-- DIMENSÃO BASE DO FÓRUM
-- ============================================================================

CREATE TEMPORARY VIEW forum_dim_base
COMMENT '
DESCRIÇÃO GERAL:
Base agregada por thread, contendo PRIMEIRA_POSTAGEM e ULTIMO_TEXTO para derivar a dimensão textual.

REGRA DE NEGÓCIO:
- ULTIMO_TEXTO por LAST_VALUE ordenado por data ascendente
- PRIMEIRA_POSTAGEM por MIN(DATETIME_POSTAGEM)

DESCRIÇÃO DOS FILTROS:
- ORIGEM = TUTORIA e STATUS = VISIVEL

FONTES DE DADOS:
1. forum_build

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_THREAD, DATETIME_POSTAGEM
'
AS
WITH forum_dim_thread_message AS (
  SELECT
    ID_THREAD,
    DATETIME_POSTAGEM,
    ORIGINAL_ID AS ID_THREAD_MESSAGE,
    ROW_NUMBER() OVER (PARTITION BY ID_THREAD ORDER BY DATETIME_POSTAGEM ASC) AS SEQ_MENSAGEM
  FROM forum_build
  WHERE ORIGEM = 'TUTORIA'
    AND STATUS = 'VISIVEL'
)
SELECT
  F.*,
  TM.ID_THREAD_MESSAGE,
  LAST_VALUE(F.CAMPO_TEXTO) OVER (
    PARTITION BY F.ID_THREAD
    ORDER BY F.DATETIME_POSTAGEM ASC
    ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
  ) AS ULTIMO_TEXTO,
  MIN(F.DATETIME_POSTAGEM) OVER (PARTITION BY F.ID_THREAD) AS PRIMEIRA_POSTAGEM
FROM forum_build F
LEFT JOIN forum_dim_thread_message TM
  ON F.ID_THREAD = TM.ID_THREAD
  AND F.DATETIME_POSTAGEM = TM.DATETIME_POSTAGEM
WHERE F.ORIGEM = 'TUTORIA'
  AND F.STATUS = 'VISIVEL';


-- ============================================================================
-- DIMENSÃO TEXTUAL DO FÓRUM (Build)
-- ============================================================================

CREATE TEMPORARY VIEW forum_dim_build
COMMENT '
DESCRIÇÃO GERAL:
Pré-dimensão textual do fórum com resumo de texto, avaliação normalizada e data base.

REGRA DE NEGÓCIO:
- CAMPO_TEXTO_RESUMIDO limitado a 50 caracteres
- AVALIACAO normalizada para POSITIVO/NEGATIVO/SEM AVALIACAO

DESCRIÇÃO DOS FILTROS:
- Herdados de forum_dim_base (ORIGEM/STATUS)

FONTES DE DADOS:
1. forum_dim_base

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_THREAD, ID_THREAD_MESSAGE, PRIMEIRA_POSTAGEM
'
AS
SELECT 
  ID_THREAD,
  ID_THREAD_MESSAGE,
  NOME AS NOME_PESSOA_MENSAGEM,
  TIPO_PESSOA AS TIPO_PESSOA_MENSAGEM,
  PRIMEIRA_POSTAGEM AS DATE_TIME_POSTAGEM,
  ULTIMO_TEXTO AS CAMPO_TEXTO,
  CASE
    WHEN LENGTH(ULTIMO_TEXTO) <= 50 THEN ULTIMO_TEXTO
    ELSE SUBSTRING(ULTIMO_TEXTO, 1, 47) || '...'
  END AS CAMPO_TEXTO_RESUMIDO,
  CASE
    WHEN AVALIACAO IN ('POSITIVO', 'NEGATIVO') THEN AVALIACAO
    WHEN TIPO_PESSOA != 'ALUNO' AND AVALIACAO NOT IN ('POSITIVO', 'NEGATIVO') THEN 'SEM AVALIACAO'
  END AS AVALIACAO,
  CASE
    WHEN DESCRICAO_AVALIACAO NOT IN ('NAO APLICA', '2NAO APLICA') THEN DESCRICAO_AVALIACAO
  END AS DESCRICAO_AVALIACAO,
  CAST(PRIMEIRA_POSTAGEM AS DATE) AS DATA
FROM forum_dim_base;


-- ============================================================================
-- DIMENSÃO TMR DO FÓRUM (Build)
-- ============================================================================

CREATE TEMPORARY VIEW forum_dim_tmr_build 
COMMENT '
DESCRIÇÃO GERAL:
Pré-dimensão com TMR/TMSR por mensagem inicial no fórum.

REGRA DE NEGÓCIO:
- Janela útil 08–20h; cálculo de horas úteis entre eventos

DESCRIÇÃO DOS FILTROS:
- INICIO_INTERACAO = 1 em forum_selecao

FONTES DE DADOS:
1. forum_selecao

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_THREAD, ID_THREAD_MESSAGE
'
AS 
WITH FINAL AS (
  SELECT 
    ID_THREAD,
    ID_THREAD_MESSAGE,
    CASE
      WHEN HOUR(DATETIME_POSTAGEM) > 19 OR HOUR(DATETIME_POSTAGEM) < 8 THEN 8
      ELSE HOUR(DATETIME_POSTAGEM) + MINUTE(DATETIME_POSTAGEM)/60
    END AS HORA_POSTAGEM,
    CASE
      WHEN HOUR(LEAD(DATETIME_POSTAGEM) OVER (PARTITION BY ID_THREAD ORDER BY DATETIME_POSTAGEM ASC)) > 19 
           OR HOUR(LEAD(DATETIME_POSTAGEM) OVER (PARTITION BY ID_THREAD ORDER BY DATETIME_POSTAGEM ASC)) < 8 THEN 8
      ELSE HOUR(LEAD(DATETIME_POSTAGEM) OVER (PARTITION BY ID_THREAD ORDER BY DATETIME_POSTAGEM ASC)) 
           + MINUTE(LEAD(DATETIME_POSTAGEM) OVER (PARTITION BY ID_THREAD ORDER BY DATETIME_POSTAGEM ASC))/60
    END AS HORA_POSTERIOR,
    (LEAD(N_DIA) OVER (PARTITION BY ID_THREAD ORDER BY DATETIME_POSTAGEM ASC) - N_DIA + 1) * 12 AS HORAS_DIAS,
    (N_DIA_TMSR - N_DIA + 1) * 12 AS HORAS_DIAS_TMSR,
    TIPO,
    CASE
      WHEN LEAD(DATETIME_POSTAGEM) OVER (PARTITION BY ID_THREAD ORDER BY DATETIME_POSTAGEM ASC) IS NULL THEN NULL
      ELSE 1
    END AS RESPONDIDO
  FROM forum_selecao
  WHERE INICIO_INTERACAO = 1
)
SELECT
  ID_THREAD,
  ID_THREAD_MESSAGE,
  CASE
    WHEN RESPONDIDO = 1 THEN HORA_POSTERIOR - HORA_POSTAGEM + HORAS_DIAS
  END AS TMR,
  CASE 
    WHEN RESPONDIDO IS NULL THEN 20 - HORA_POSTAGEM + HORAS_DIAS_TMSR
  END AS TMSR
FROM FINAL
WHERE TIPO = 'PERGUNTA';

