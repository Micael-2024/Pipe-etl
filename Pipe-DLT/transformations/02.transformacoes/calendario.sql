-- ============================================================================
-- LAKEFLOW DECLARATIVE PIPELINE - CALENDÁRIO E DIAS ÚTEIS
-- ============================================================================
-- Migrado da sintaxe DLT legada para LakeFlow Declarative Pipeline
-- Contém: Calendário ISO, Feriados Fixos, Feriados Dinâmicos, Dias Úteis
-- ============================================================================


-- ============================================================================
-- CALENDÁRIO DIMENSIONAL (ISO)
-- ============================================================================

CREATE TEMPORARY VIEW calendario_dm
COMMENT 'Dim calendário ISO: gera dias/semanas, nomes e marcadores; base para joins temporais.'
AS 
WITH PARAMETROS AS (
  SELECT 
    TO_DATE('2018-01-01') AS DATA_INICIO,
    DATE_ADD(
      ADD_MONTHS(
        DATE_TRUNC('year', CURRENT_DATE), 
        24
      ), 
      -1
    ) AS DATA_FIM
), 
DATAS AS (
  SELECT 
    EXPLODE(
      SEQUENCE(
        P.DATA_INICIO, P.DATA_FIM, INTERVAL 1 DAY
      )
    ) AS DATA 
  FROM PARAMETROS P
), 
BASE AS (
  SELECT 
    D.DATA, 
    ((DAYOFWEEK(D.DATA) + 5) % 7) + 1 AS DIA_DA_SEMANA_ISO,
    DATE_SUB(
      D.DATA, 
      (((DAYOFWEEK(D.DATA) + 5) % 7) + 1) - 1
    ) AS INICIO_SEMANA_ISO
  FROM DATAS D
), 
ISO AS (
  SELECT 
    B.*, 
    YEAR(DATE_ADD(B.INICIO_SEMANA_ISO, 3)) AS ANO_ISO,
    TO_DATE(
      CONCAT(
        YEAR(DATE_ADD(B.INICIO_SEMANA_ISO, 3)), 
        '-01-04'
      )
    ) AS REF_04_JAN, 
    DATE_SUB(
      TO_DATE(
        CONCAT(
          YEAR(DATE_ADD(B.INICIO_SEMANA_ISO, 3)), 
          '-01-04'
        )
      ), 
      ((DAYOFWEEK(
        TO_DATE(
          CONCAT(
            YEAR(DATE_ADD(B.INICIO_SEMANA_ISO, 3)), 
            '-01-04'
          )
        )
      ) + 5) % 7)
    ) AS INICIO_SEMANA1_ISO
  FROM BASE B
), 
ENRIQUECIDA AS (
  SELECT 
    CAST(DATE_FORMAT(I.DATA, 'yyyyMMdd') AS INT) AS ID_DATA, 
    I.DATA AS DATA_COMPLETA, 
    YEAR(I.DATA) AS ANO, 
    QUARTER(I.DATA) AS TRIMESTRE, 
    MONTH(I.DATA) AS MES, 
    DAY(I.DATA) AS DIA_DO_MES, 
    DAYOFYEAR(I.DATA) AS DIA_DO_ANO, 
    CAST(FLOOR(DATEDIFF(I.INICIO_SEMANA_ISO, I.INICIO_SEMANA1_ISO) / 7) + 1 AS INT) AS SEMANA_ISO, 
    I.ANO_ISO, 
    I.DIA_DA_SEMANA_ISO, 
    I.INICIO_SEMANA_ISO, 
    DATE_ADD(I.INICIO_SEMANA_ISO, 6) AS FIM_SEMANA_ISO, 
    (YEAR(I.DATA) * 100 + MONTH(I.DATA)) AS ID_MES, 
    DATE_TRUNC('month', I.DATA) AS INICIO_MES, 
    LAST_DAY(I.DATA) AS FIM_MES, 
    DATE_TRUNC('quarter', I.DATA) AS INICIO_TRIMESTRE, 
    DATE_ADD(ADD_MONTHS(DATE_TRUNC('quarter', I.DATA), 3), -1) AS FIM_TRIMESTRE, 
    DATE_TRUNC('year', I.DATA) AS INICIO_ANO, 
    DATE_ADD(ADD_MONTHS(DATE_TRUNC('year', I.DATA), 12), -1) AS FIM_ANO, 
    CASE MONTH(I.DATA) 
      WHEN 1 THEN 'Janeiro' 
      WHEN 2 THEN 'Fevereiro' 
      WHEN 3 THEN 'Março' 
      WHEN 4 THEN 'Abril' 
      WHEN 5 THEN 'Maio' 
      WHEN 6 THEN 'Junho' 
      WHEN 7 THEN 'Julho' 
      WHEN 8 THEN 'Agosto' 
      WHEN 9 THEN 'Setembro' 
      WHEN 10 THEN 'Outubro' 
      WHEN 11 THEN 'Novembro' 
      WHEN 12 THEN 'Dezembro' 
    END AS NOME_MES, 
    CASE MONTH(I.DATA) 
      WHEN 1 THEN 'Jan' 
      WHEN 2 THEN 'Fev' 
      WHEN 3 THEN 'Mar' 
      WHEN 4 THEN 'Abr' 
      WHEN 5 THEN 'Mai' 
      WHEN 6 THEN 'Jun' 
      WHEN 7 THEN 'Jul' 
      WHEN 8 THEN 'Ago' 
      WHEN 9 THEN 'Set' 
      WHEN 10 THEN 'Out' 
      WHEN 11 THEN 'Nov' 
      WHEN 12 THEN 'Dez' 
    END AS NOME_MES_ABREV, 
    CONCAT('T', QUARTER(I.DATA)) AS NOME_TRIMESTRE,
    CONCAT(CAST(YEAR(I.DATA) AS STRING), '-T', QUARTER(I.DATA)) AS ANO_TRIMESTRE,
    CASE I.DIA_DA_SEMANA_ISO 
      WHEN 1 THEN 'Segunda' 
      WHEN 2 THEN 'Terça' 
      WHEN 3 THEN 'Quarta' 
      WHEN 4 THEN 'Quinta' 
      WHEN 5 THEN 'Sexta' 
      WHEN 6 THEN 'Sábado' 
      WHEN 7 THEN 'Domingo' 
    END AS NOME_DIA_SEMANA, 
    CASE I.DIA_DA_SEMANA_ISO 
      WHEN 1 THEN 'Seg' 
      WHEN 2 THEN 'Ter' 
      WHEN 3 THEN 'Qua' 
      WHEN 4 THEN 'Qui' 
      WHEN 5 THEN 'Sex' 
      WHEN 6 THEN 'Sáb' 
      WHEN 7 THEN 'Dom' 
    END AS NOME_DIA_SEMANA_ABREV,
    (I.DIA_DA_SEMANA_ISO IN (6, 7)) AS FLAG_FIM_DE_SEMANA, 
    (I.DIA_DA_SEMANA_ISO BETWEEN 1 AND 5) AS FLAG_DIA_UTIL_SEM_FERIADO,
    (I.DATA = DATE_TRUNC('month', I.DATA)) AS FLAG_INICIO_MES, 
    (I.DATA = LAST_DAY(I.DATA)) AS FLAG_FIM_MES, 
    (I.DATA = DATE_TRUNC('quarter', I.DATA)) AS FLAG_INICIO_TRIMESTRE, 
    (I.DATA = DATE_ADD(ADD_MONTHS(DATE_TRUNC('quarter', I.DATA), 3), -1)) AS FLAG_FIM_TRIMESTRE, 
    (I.DATA = DATE_TRUNC('year', I.DATA)) AS FLAG_INICIO_ANO, 
    (I.DATA = DATE_ADD(ADD_MONTHS(DATE_TRUNC('year', I.DATA), 12), -1)) AS FLAG_FIM_ANO, 
    LPAD(CAST(MONTH(I.DATA) AS STRING), 2, '0') AS MES_MM, 
    LPAD(CAST(DAY(I.DATA) AS STRING), 2, '0') AS DIA_DD, 
    DATE_FORMAT(I.DATA, 'yyyy-MM') AS ANO_MES, 
    DATE_FORMAT(I.DATA, 'yyyy-MM-dd') AS DATA_ISO, 
    90000 + CAST((LPAD(CAST(MONTH(I.DATA) AS STRING), 2, '0') || LPAD(CAST(DAY(I.DATA) AS STRING), 2, '0')) AS INTEGER) AS ID_MESDIA,
    CAST(
      CEIL(
        (DAY(I.DATA) + (((DAYOFWEEK(DATE_TRUNC('month', I.DATA)) + 5) % 7) + 1) - 1) / 7.0
      ) AS INT
    ) AS SEMANA_DO_MES_ISO 
  FROM ISO I
) 
SELECT 
  ID_DATA, 
  DATA_COMPLETA, 
  ANO, 
  ANO_ISO, 
  TRIMESTRE, 
  NOME_TRIMESTRE, 
  ANO_TRIMESTRE, 
  MES, 
  ID_MES, 
  NOME_MES, 
  NOME_MES_ABREV, 
  ANO_MES, 
  DIA_DO_MES, 
  DIA_DO_ANO, 
  SEMANA_ISO, 
  SEMANA_DO_MES_ISO, 
  DIA_DA_SEMANA_ISO, 
  NOME_DIA_SEMANA,
  NOME_DIA_SEMANA_ABREV, 
  INICIO_SEMANA_ISO, 
  FIM_SEMANA_ISO, 
  INICIO_MES, 
  FIM_MES, 
  INICIO_TRIMESTRE, 
  FIM_TRIMESTRE, 
  INICIO_ANO, 
  FIM_ANO, 
  FLAG_FIM_DE_SEMANA, 
  FLAG_DIA_UTIL_SEM_FERIADO, 
  FLAG_INICIO_MES, 
  FLAG_FIM_MES, 
  FLAG_INICIO_TRIMESTRE, 
  FLAG_FIM_TRIMESTRE, 
  FLAG_INICIO_ANO, 
  FLAG_FIM_ANO, 
  MES_MM, 
  DIA_DD, 
  ID_MESDIA,
  DATA_ISO 
FROM ENRIQUECIDA 
ORDER BY DATA_COMPLETA;


-- ============================================================================
-- FERIADOS FIXOS
-- ============================================================================

CREATE TEMPORARY VIEW calendario_feriados_fixos
COMMENT 'Catálogo de feriados fixos por dia/mês; gera ID_MESDIA para join com calendário.'
AS
WITH datas_feriados_fixos AS (
  SELECT 01 AS DIA, 01 AS MES, 'Confraternização Universal' AS NOME_EVENTO, 'FERIADO' AS TIPO_EVENTO, 'NACIONAL' AS ABRANGENCIA, CAST(NULL AS STRING) AS UF, CAST(NULL AS STRING) AS MUNICIPIO, CAST(NULL AS STRING) AS OBSERVACAO
  UNION ALL SELECT 21, 04, 'Tiradentes', 'FERIADO', 'NACIONAL', NULL, NULL, NULL
  UNION ALL SELECT 01, 05, 'Dia do Trabalho', 'FERIADO', 'NACIONAL', NULL, NULL, NULL
  UNION ALL SELECT 07, 09, 'Independência do Brasil', 'FERIADO', 'NACIONAL', NULL, NULL, NULL
  UNION ALL SELECT 12, 10, 'Nossa Senhora Aparecida', 'FERIADO', 'NACIONAL', NULL, NULL, NULL
  UNION ALL SELECT 02, 11, 'Finados', 'FERIADO', 'NACIONAL', NULL, NULL, NULL
  UNION ALL SELECT 15, 11, 'Proclamação da República', 'FERIADO', 'NACIONAL', NULL, NULL, NULL
  UNION ALL SELECT 25, 12, 'Natal', 'FERIADO', 'NACIONAL', NULL, NULL, NULL
)
SELECT 
  90000 + CAST(LPAD(CAST(MES AS STRING), 2, '0') || LPAD(CAST(DIA AS STRING), 2, '0') AS INTEGER) AS ID_MESDIA,
  DIA,
  MES,
  NOME_EVENTO,
  TIPO_EVENTO,
  ABRANGENCIA,
  UF,
  MUNICIPIO,
  OBSERVACAO
FROM datas_feriados_fixos;


-- ============================================================================
-- FERIADOS DINÂMICOS (Baseados na Páscoa)
-- ============================================================================

CREATE TEMPORARY VIEW calendario_feriados_dinamicos
COMMENT 'Feriados dinâmicos: gera eventos móveis com base na data da Páscoa (Carnaval, Cinzas, etc.).'
AS
WITH ANOS AS (
  SELECT EXPLODE(SEQUENCE(2018, YEAR(DATE_ADD(ADD_MONTHS(DATE_TRUNC('year', CURRENT_DATE), 24), -1)))) AS ANO
),
PASCOA AS (
  SELECT 
    ANO, 
    DATEADD(DAY, (19 * (ANO % 19) + 24) % 30 + (2 * (ANO % 4) + 4 * (ANO % 7) + 6 * ((19 * (ANO % 19) + 24) % 30) + 5) % 7, MAKE_DATE(ANO, 3, 22)) AS DATA_PASCOA
  FROM ANOS
),
ANCORAS AS (
  SELECT 
    ANO,
    DATA_PASCOA,
    DATE_ADD(DATA_PASCOA, -46) AS QUARTA_CINZAS,
    DATE_ADD(DATA_PASCOA, -3) AS QUINTA_SANTA,
    DATE_ADD(DATA_PASCOA, -2) AS SEXTA_SANTA,
    DATE_ADD(DATA_PASCOA, 60) AS CORPUS_CHRISTI,
    DATE_ADD(DATE_ADD(DATA_PASCOA, -46), -2) AS DATA_CARNAVAL
  FROM PASCOA
),
EVENTOS AS (
  SELECT A.ANO, A.DATA_CARNAVAL AS DATA_INICIO, DATE_ADD(A.DATA_CARNAVAL, 1) AS DATA_FIM, 'Carnaval' AS NOME_EVENTO, 'PONTO_FACULTATIVO' AS TIPO_EVENTO, 'NACIONAL' AS ABRANGENCIA, CAST(NULL AS STRING) AS UF, CAST(NULL AS STRING) AS MUNICIPIO, CAST(NULL AS STRING) AS OBSERVACAO FROM ANCORAS A
  UNION ALL
  SELECT A.ANO, A.QUARTA_CINZAS, A.QUARTA_CINZAS, 'Quarta-feira de Cinzas', 'PONTO_FACULTATIVO', 'NACIONAL', NULL, NULL, 'Prática varia por local/política' FROM ANCORAS A
  UNION ALL 
  SELECT A.ANO, A.SEXTA_SANTA, A.SEXTA_SANTA, 'Paixão de Cristo', 'FERIADO', 'NACIONAL', NULL, NULL, NULL FROM ANCORAS A
  UNION ALL 
  SELECT A.ANO, A.DATA_PASCOA, A.DATA_PASCOA, 'Domingo de Páscoa', 'PONTO_FACULTATIVO', 'NACIONAL', NULL, NULL, NULL FROM ANCORAS A
  UNION ALL 
  SELECT A.ANO, A.CORPUS_CHRISTI, A.CORPUS_CHRISTI, 'Corpus Christi', 'PONTO_FACULTATIVO', 'NACIONAL', NULL, NULL, NULL FROM ANCORAS A
)
SELECT 
  DATA_INICIO,
  DATA_FIM,
  NOME_EVENTO,
  TIPO_EVENTO,
  ABRANGENCIA,
  UF,
  MUNICIPIO,
  OBSERVACAO
FROM EVENTOS;


-- ============================================================================
-- DIMENSÃO DIAS ÚTEIS (Build)
-- ============================================================================

CREATE TEMPORARY VIEW dim_dias_uteis_build 
COMMENT 'Dias úteis: aplica feriados fixos/dinâmicos ao calendário e calcula PROXIMO_DIA_UTIL.'
AS
WITH explode_feriados_dinamicos AS (
  SELECT
    EXPLODE(SEQUENCE(P.DATA_INICIO, P.DATA_FIM, INTERVAL 1 DAY)) AS feriado_dinamico, 
    nome_evento,
    abrangencia
  FROM calendario_feriados_dinamicos P
  ORDER BY feriado_dinamico
),
cte_add_id_data AS (
  SELECT 
    CAST(DATE_FORMAT(feriado_dinamico, 'yyyyMMdd') AS INT) AS ID_DATA,
    * 
  FROM explode_feriados_dinamicos
),
cte_flag_dia_util AS (
  SELECT
    dc.data_completa AS DATA,
    dc.NOME_DIA_SEMANA_ABREV,
    COALESCE(fd.nome_evento, ff.nome_evento) AS NOME_EVENTO,
    COALESCE(fd.abrangencia, ff.abrangencia) AS ABRANGENCIA,
    CASE 
      WHEN COALESCE(fd.nome_evento, ff.nome_evento) IS NOT NULL THEN false
      ELSE dc.FLAG_DIA_UTIL_SEM_FERIADO
    END AS FLAG_DIA_UTIL
  FROM calendario_dm dc
  LEFT JOIN calendario_feriados_fixos ff USING (ID_MESDIA)
  LEFT JOIN cte_add_id_data fd USING (ID_DATA)
  WHERE dc.data_completa BETWEEN '2022-01-01' AND CURRENT_DATE() + 5
)
SELECT
  *,
  CASE 
    WHEN FLAG_DIA_UTIL = true THEN DATA
    ELSE MIN(CASE WHEN FLAG_DIA_UTIL = true THEN DATA END) 
      OVER (ORDER BY DATA ROWS BETWEEN CURRENT ROW AND UNBOUNDED FOLLOWING)
  END AS PROXIMO_DIA_UTIL
FROM cte_flag_dia_util;

