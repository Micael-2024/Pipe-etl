-- ============================================================================
-- LAKEFLOW DECLARATIVE PIPELINE - CHAT COORDENADOR (Pós-Chat)
-- ============================================================================
-- Migrado da sintaxe DLT legada para LakeFlow Declarative Pipeline
-- ============================================================================


-- ============================================================================
-- BUILD: CHAT COORDENADOR SANITIZADO
-- ============================================================================

CREATE TEMPORARY VIEW chat_coord_build
COMMENT '
DESCRIÇÃO GERAL:
Pós-chat coordenador sanitizado e particionado (YEAR/MONTH/DAY).

REGRA DE NEGÓCIO:
- Remove colunas técnicas e sanitiza CAMPO_TEXTO via regex

DESCRIÇÃO DOS FILTROS:
- IN_STATUS_REGISTRO = true e DT_FIM_VIGENCIA aberta na fonte

FONTES DE DADOS:
1. chat_coord_origem

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_THREAD_MESSAGE, DATE_TIME_POSTAGEM
'
AS
WITH chat_coord_filtrada AS (
  SELECT *
  FROM chat_coord_origem
  WHERE in_status_registro = true
    AND dt_fim_vigencia = '2999-12-31T00:00:00.000Z'
),
chat_coord_limpa AS (
  SELECT 
    CAMPO_TEXTO AS CAMPO_TEXTO_ORIGINAL,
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
      CAMPO_TEXTO
    )
  FROM chat_coord_filtrada
),
chat_coord_sem_html AS (
  SELECT
    REGEXP_REPLACE(
      CAMPO_TEXTO_ORIGINAL,
      '<.*?>|&([a-z0-9]+|#[0-9]{1,6}|#x[0-9a-f]{1,6});|<.*|//.*|\\}.*|\\{.*',
      ''
    ) AS CAMPO_TEXTO,
    * EXCEPT (CAMPO_TEXTO_ORIGINAL)
  FROM chat_coord_limpa
)
SELECT
  *,
  YEAR(DATE_TIME_POSTAGEM) AS YEAR,
  MONTH(DATE_TIME_POSTAGEM) AS MONTH,
  DAY(DATE_TIME_POSTAGEM) AS DAY
FROM chat_coord_sem_html;

