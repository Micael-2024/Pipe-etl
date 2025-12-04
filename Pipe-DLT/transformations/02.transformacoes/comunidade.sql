-- ============================================================================
-- LAKEFLOW DECLARATIVE PIPELINE - COMUNIDADE (Zero Dúvidas)
-- ============================================================================
-- Migrado da sintaxe DLT legada para LakeFlow Declarative Pipeline
-- ============================================================================


-- ============================================================================
-- BUILD: COMUNIDADE SANITIZADA
-- ============================================================================

CREATE TEMPORARY VIEW comunidade_build
COMMENT '
DESCRIÇÃO GERAL:
Comunidade sanitizada para consumo analítico.

REGRA DE NEGÓCIO:
- Remove colunas técnicas e sanitiza CAMPO_TEXTO via regex

DESCRIÇÃO DOS FILTROS:
- IN_STATUS_REGISTRO = true e DT_FIM_VIGENCIA aberta na fonte

FONTES DE DADOS:
1. comunidade_origem

QUALIDADE DE DADOS:
- Campos obrigatórios: ORIGINAL_ID, ID_THREAD, DATETIME_POSTAGEM
'
AS
WITH comunidade_filtrada AS (
  SELECT *
  FROM comunidade_origem
  WHERE in_status_registro = true
    AND dt_fim_vigencia = '2999-12-31T00:00:00.000Z'
),
comunidade_limpa AS (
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
  FROM comunidade_filtrada
),
comunidade_sem_html AS (
  SELECT
    REGEXP_REPLACE(
      CAMPO_TEXTO_ORIGINAL,
      '<.*?>|&([a-z0-9]+|#[0-9]{1,6}|#x[0-9a-f]{1,6});|<.*|//.*|\\}.*|\\{.*',
      ''
    ) AS CAMPO_TEXTO,
    * EXCEPT (CAMPO_TEXTO_ORIGINAL)
  FROM comunidade_limpa
)
SELECT
  *,
  YEAR(DATETIME_POSTAGEM) AS YEAR,
  MONTH(DATETIME_POSTAGEM) AS MONTH,
  DAY(DATETIME_POSTAGEM) AS DAY
FROM comunidade_sem_html;

