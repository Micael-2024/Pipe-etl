-- ============================================================================
-- LAKEFLOW DECLARATIVE PIPELINE - FONTES DE DADOS
-- ============================================================================
-- Migrado da sintaxe DLT legada para LakeFlow Declarative Pipeline
-- Principais mudanças:
--   - CREATE OR REFRESH LIVE VIEW → CREATE TEMPORARY VIEW (views intermediárias)
--   - Prefixo LIVE. mantido para referências internas ao pipeline
-- ============================================================================


-- ============================================================================
-- FONTE: COMUNIDADE (Zero Dúvidas)
-- ============================================================================

CREATE TEMPORARY VIEW comunidade_origem
COMMENT '
DESCRIÇÃO GERAL:
Fonte comunidade: espelha dados brutos (MariaDB) para o pipeline, preservando colunas de negócio e técnicas.

REGRA DE NEGÓCIO:
- Sem transformação; apenas leitura fiel do silver

DESCRIÇÃO DOS FILTROS:
- Não se aplica na origem (filtragem ocorre nas transformações)

FONTES DE DADOS:
1. dev_estruturante.silver_mariadb_zeroduvidas.estacio_perguntas_respostas_comunidade

QUALIDADE DE DADOS:
- Campos obrigatórios: ORIGINAL_ID, ID_THREAD, DATETIME_POSTAGEM
'
AS
SELECT
  ORIGINAL_ID,
  ID_THREAD,
  SCHOOL_ID,
  ID_COMCOMITANTE,
  TIPO,
  TIPO_PESSOA,
  ID_PESSOA,
  NOME,
  EMAIL_INSTITUCIONAL,
  CODE_PESSOA,
  TAGID,
  CODE,
  COORDENADOR_NOME,
  COORDENADOR_EMAIL,
  UID,
  EMAIL,
  DATA_POSTAGEM,
  DATETIME_POSTAGEM,
  DATETIME_ATUALIZACAO,
  CAMPO_TEXTO,
  ORIGEM,
  STATUS,
  QUALIFICADO,
  DESQUALIFICADO,
  SEM_QUALIFICACAO,
  NAO_APLICA_QUALIF,
  AVALIACAO,
  DESCRICAO_AVALIACAO,
  DT_CARGA,
  NM_ARQUIVO_ORIGEM,
  NM_PARTICAO,
  IN_STATUS_REGISTRO,
  DT_INICIO_VIGENCIA,
  DT_FIM_VIGENCIA,
  CD_TIPO_OPERACAO,
  NM_SISTEMA_ORIGEM,
  NR_ANO_PARTICAO,
  NR_MES_PARTICAO,
  NR_DIA_PARTICAO,
  QT_INCONSISTENCIA
FROM workspace.tutoria_silver.estacio_perguntas_respostas_comunidade;


-- ============================================================================
-- FONTE: FÓRUM TUTORIA
-- ============================================================================

CREATE TEMPORARY VIEW forum_origem
COMMENT '
DESCRIÇÃO GERAL:
Fonte fórum tutoria: dados brutos para limpeza/deduplicação e construção de dimensões/fatos.

REGRA DE NEGÓCIO:
- Sem transformação; apenas leitura fiel do silver

DESCRIÇÃO DOS FILTROS:
- Não se aplica na origem (filtragem ocorre nas transformações)

FONTES DE DADOS:
1. dev_estruturante.silver_mariadb_zeroduvidas.estacio_perguntas_respostas_tutoria

QUALIDADE DE DADOS:
- Campos obrigatórios: ORIGINAL_ID, ID_THREAD, DATETIME_POSTAGEM
'
AS
SELECT
  ID,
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
  CAMPO_TEXTO,
  ORIGEM,
  STATUS,
  QUALIFICADO,
  DESQUALIFICADO,
  SEM_QUALIFICACAO,
  NAO_APLICA_QUALIF,
  AVALIACAO,
  DESCRICAO_AVALIACAO,
  NECESSITA_RESPOSTA,
  DT_CARGA,
  NM_ARQUIVO_ORIGEM,
  NM_PARTICAO,
  IN_STATUS_REGISTRO,
  DT_INICIO_VIGENCIA,
  DT_FIM_VIGENCIA,
  CD_TIPO_OPERACAO,
  NM_SISTEMA_ORIGEM,
  NR_ANO_PARTICAO,
  NR_MES_PARTICAO,
  NR_DIA_PARTICAO,
  QT_INCONSISTENCIA
FROM workspace.tutoria_silver.estacio_perguntas_respostas_tutoria;


-- ============================================================================
-- FONTE: FÓRUM BACKUP (Histórico)
-- ============================================================================

CREATE TEMPORARY VIEW forum_bk_origem
COMMENT '
DESCRIÇÃO GERAL:
Backup histórico do fórum: complementa períodos não cobertos pela fonte principal.

REGRA DE NEGÓCIO:
- Sem transformação; estrutura compatível com a de produção, com YEAR/MONTH/DAY

DESCRIÇÃO DOS FILTROS:
- Não se aplica

FONTES DE DADOS:
1. dev_ensineme.raw.zeroduvidas_forum_bk

QUALIDADE DE DADOS:
- Campos obrigatórios: ORIGINAL_ID, ID_THREAD, DATETIME_POSTAGEM
'
AS
SELECT
  ORIGINAL_ID,
  ID_THREAD,
  SCHOOL_ID,
  ID_COMCOMITANTE,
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
  CAMPO_TEXTO,
  ORIGEM,
  STATUS,
  QUALIFICADO,
  DESQUALIFICADO,
  SEM_QUALIFICACAO,
  NAO_APLICA_QUALIF,
  AVALIACAO,
  DESCRICAO_AVALIACAO,
  YEAR,
  MONTH,
  DAY
FROM workspace.tutoria_raw.zeroduvidas_forum_bk;


-- ============================================================================
-- FONTE: CHAT COORDENADOR (Pós-Chat)
-- ============================================================================

CREATE TEMPORARY VIEW chat_coord_origem
COMMENT '
DESCRIÇÃO GERAL:
Fonte pós-chat coordenador: base bruta para limpeza/sanitização e particionamento.

REGRA DE NEGÓCIO:
- Sem transformação; apenas leitura fiel do silver

DESCRIÇÃO DOS FILTROS:
- Não se aplica na origem (filtragem ocorre nas transformações)

FONTES DE DADOS:
1. dev_estruturante.silver_mariadb_zeroduvidas.estacio_pos_chat_coordenador

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_THREAD_MESSAGE, DATE_TIME_POSTAGEM
'
AS
SELECT
  ID,
  ID_THREAD,
  ID_THREAD_MESSAGE,
  CODE_TURMA_CHAT,
  NOME_TURMA_CHAT,
  CODE_ALUNO_CHAT,
  NOME_ALUNO_CHAT,
  TIPO_PESSOA_MENSAGEM,
  NOME_PESSOA_MENSAGEM,
  EMAIL_INSTITUCIONAL_PESSOA_MENSAGEM,
  CODE_PESSOA_MENSAGEM,
  EMAIL_NOTIFICACAO_PESSOA_MENSAGEM,
  DATA_HORA_POSTAGEM,
  DATE_TIME_POSTAGEM,
  CAMPO_TEXTO,
  POSSUI_ANEXO,
  STATUS,
  NECESSITA_RESPOSTA,
  ORIGEM,
  ESCOLA_ORIGEM,
  DT_CARGA,
  NM_ARQUIVO_ORIGEM,
  NM_PARTICAO,
  IN_STATUS_REGISTRO,
  DT_INICIO_VIGENCIA,
  DT_FIM_VIGENCIA,
  CD_TIPO_OPERACAO,
  NM_SISTEMA_ORIGEM,
  NR_ANO_PARTICAO,
  NR_MES_PARTICAO,
  NR_DIA_PARTICAO,
  QT_INCONSISTENCIA
FROM workspace.tutoria_silver.estacio_pos_chat_coordenador;


-- ============================================================================
-- FONTE: CHAT INDIVIDUAL (Pergunte ao Tutor)
-- ============================================================================

CREATE TEMPORARY VIEW chat_origem
COMMENT '
DESCRIÇÃO GERAL:
Fonte chat individual (Pergunte ao Tutor): base de mensagens para o pipeline de chat.

REGRA DE NEGÓCIO:
- Sem transformação; apenas leitura fiel do silver

DESCRIÇÃO DOS FILTROS:
- Não se aplica na origem (filtragem ocorre nas transformações)

FONTES DE DADOS:
1. dev_estruturante.silver_mariadb_zeroduvidas.view_estacio_chat_message

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_THREAD, ID_THREAD_MESSAGE, DATE_TIME_POSTAGEM
'
AS
SELECT
  ID_THREAD,
  ID_THREAD_MESSAGE,
  CODE_TURMA_CHAT,
  NOME_TURMA_CHAT,
  COORDENADOR_NOME,
  COORDENADOR_EMAIL,
  CODE_ALUNO_CHAT,
  NOME_ALUNO_CHAT,
  TIPO_PESSOA_MENSAGEM,
  NOME_PESSOA_MENSAGEM,
  EMAIL_INSTITUCIONAL_PESSOA_MENSAGEM,
  CODE_PESSOA_MENSAGEM,
  EMAIL_NOTIFICACAO_PESSOA_MENSAGEM,
  DATA_HORA_POSTAGEM,
  DATE_TIME_POSTAGEM,
  CAMPO_TEXTO,
  POSSUI_ANEXO,
  STATUS,
  ORIGEM,
  NECESSITA_RESPOSTA,
  AVALIACAO,
  DESCRICAO_AVALIACAO,
  ESCOLA_ORIGEM,
  DT_CARGA,
  NM_ARQUIVO_ORIGEM,
  NM_PARTICAO,
  IN_STATUS_REGISTRO,
  DT_INICIO_VIGENCIA,
  DT_FIM_VIGENCIA,
  CD_TIPO_OPERACAO,
  NM_SISTEMA_ORIGEM,
  NR_ANO_PARTICAO,
  NR_MES_PARTICAO,
  NR_DIA_PARTICAO,
  QT_INCONSISTENCIA
FROM workspace.tutoria_silver.view_estacio_chat_message;


-- ============================================================================
-- FONTE: CHAT BACKUP (Histórico)
-- ============================================================================

CREATE TEMPORARY VIEW chat_bk_origem
COMMENT '
DESCRIÇÃO GERAL:
Backup histórico do chat: complementa dados recentes com partição sintética.

REGRA DE NEGÓCIO:
- Sem transformação; estrutura compatível com a de produção, com YEAR/MONTH/DAY

DESCRIÇÃO DOS FILTROS:
- Não se aplica

FONTES DE DADOS:
1. dev_ensineme.raw.zeroduvidas_chat_bk

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_THREAD, ID_THREAD_MESSAGE, DATE_TIME_POSTAGEM
'
AS
SELECT
  ID_THREAD,
  ID_THREAD_MESSAGE,
  CODE_TURMA_CHAT,
  NOME_TURMA_CHAT,
  COORDENADOR_NOME,
  COORDENADOR_EMAIL,
  CODE_ALUNO_CHAT,
  NOME_ALUNO_CHAT,
  TIPO_PESSOA_MENSAGEM,
  NOME_PESSOA_MENSAGEM,
  EMAIL_INSTITUCIONAL_PESSOA_MENSAGEM,
  CODE_PESSOA_MENSAGEM,
  EMAIL_NOTIFICACAO_PESSOA_MENSAGEM,
  DATA_HORA_POSTAGEM,
  DATE_TIME_POSTAGEM,
  CAMPO_TEXTO,
  POSSUI_ANEXO,
  STATUS,
  ORIGEM,
  NECESSITA_RESPOSTA,
  ESCOLA_ORIGEM,
  YEAR,
  MONTH,
  DAY
FROM workspace.tutoria_raw.zeroduvidas_chat_bk;


-- ============================================================================
-- FONTE: FATO ALUNO-TURMA (Gold)
-- ============================================================================

CREATE TEMPORARY VIEW chat_fato_aluno
COMMENT '
DESCRIÇÃO GERAL:
Fato aluno-turma (gold): atributos acadêmicos para enriquecimento do chat/fórum.

REGRA DE NEGÓCIO:
- Restringe a períodos com DT_FIM_PERIODO_ALUNO >= 2022-01-01

DESCRIÇÃO DOS FILTROS:
- DT_FIM_PERIODO_ALUNO >= 2022-01-01

FONTES DE DADOS:
1. dev_ensineme.gold.fato_aluno_turma

QUALIDADE DE DADOS:
- Campos obrigatórios: NUM_SEQ_TURMA, COD_MATRICULA
'
AS
SELECT
  CAST(NUM_SEQ_TURMA AS STRING) AS NUM_SEQ_TURMA,
  CAST(COD_MATRICULA AS STRING) AS COD_MATRICULA,
  NUM_SEQ_ALUNO_TURMA,
  COD_TURMA,
  COD_DISCIPLINA,
  NOM_DISCIPLINA,
  NOM_FANTASIA_ALUNO,
  NOM_FANTASIA_TURMA,
  AREA_DE_CONHECIMENTO,
  NOM_CURSO_ALUNO,
  CPF_PROFESSOR
FROM workspace.tutoria_gold.fato_aluno_turma
WHERE DT_FIM_PERIODO_ALUNO >= '2022-01-01';


-- ============================================================================
-- FONTE: DIM PROFESSOR (Gold)
-- ============================================================================

CREATE TEMPORARY VIEW chat_gold_dim_professor
COMMENT '
DESCRIÇÃO GERAL:
Dim professor (gold): normaliza login e instituição para cruzar com e-mails de tutoria.
'
AS
SELECT 
  LOGIN,
  NOM_PROFESSOR,
  NUM_SEQ_DADOS_PROFESSOR,
  NOM_INSTITUICAO,
  UPPER(SUBSTRING_INDEX(LOGIN, ',', 1)) AS LOGIN_REF,
  SUBSTRING_INDEX(NOM_INSTITUICAO, ',', 1) AS INSTITUICAO_REF
FROM workspace.tutoria_gold.dim_professor;


-- ============================================================================
-- FONTE: DIM TURMA (Gold)
-- ============================================================================

CREATE TEMPORARY VIEW chat_gold_dim_turma
COMMENT '
DESCRIÇÃO GERAL:
Dim turma (gold): atributos mínimos para cruzar professor↔login institucional.
'
AS
SELECT
  COD_PROFESSOR
FROM workspace.tutoria_gold.dim_turma;


-- ============================================================================
-- FONTE: SIA PROFESSOR (Silver)
-- ============================================================================

CREATE TEMPORARY VIEW chat_silver_oracle_sia_professor
COMMENT '
DESCRIÇÃO GERAL:
SIA.professor (silver): chaves mínimas para joins (professor/dados).
'
AS
SELECT
  COD_PROFESSOR,
  NUM_SEQ_DADOS_PROFESSOR,
  IN_STATUS_REGISTRO
FROM workspace.tutoria_silver.sia_professor;


-- ============================================================================
-- FONTE: SIA DADOS PROFESSOR (Silver)
-- ============================================================================

CREATE TEMPORARY VIEW chat_silver_oracle_sia_professor_dados
COMMENT '
DESCRIÇÃO GERAL:
SIA.dados_professor (silver): nome/apelido e instituição (mínimo) para identificar tutor/IES.
'
AS
SELECT
  NUM_SEQ_DADOS_PROFESSOR,
  NOM_PROFESSOR,
  APELIDO_PROFESSOR,
  COD_INSTITUICAO_ALT,
  IN_STATUS_REGISTRO
FROM workspace.tutoria_silver.sia_dados_professor;


-- ============================================================================
-- FONTE: SIA PROFESSOR REGIÃO (Silver)
-- ============================================================================

CREATE TEMPORARY VIEW chat_silver_oracle_sia_professor_regiao
COMMENT '
DESCRIÇÃO GERAL:
SIA.professor_regiao (silver): chaves mínimas de região para mapeamento IES.
'
AS
SELECT
  COD_PROFESSOR,
  COD_REGIAO,
  IN_STATUS_REGISTRO
FROM workspace.tutoria_silver.sia_professor_regiao;


-- ============================================================================
-- FONTE: SIA REGIÃO (Silver)
-- ============================================================================

CREATE TEMPORARY VIEW chat_silver_oracle_sia_regiao
COMMENT '
DESCRIÇÃO GERAL:
SIA.regiao (silver): chaves mínimas para vincular campus→região.
'
AS
SELECT
  COD_REGIAO,
  IN_STATUS_REGISTRO
FROM workspace.tutoria_silver.sia_regiao;


-- ============================================================================
-- FONTE: SIA CAMPUS (Silver)
-- ============================================================================

CREATE TEMPORARY VIEW chat_silver_oracle_sia_campus
COMMENT '
DESCRIÇÃO GERAL:
SIA.campus (silver): chaves mínimas de campus para mapeamento IES.
'
AS
SELECT 
  COD_REGIAO,
  COD_INSTITUICAO,
  IND_CAMPUS_VIRTUAL,
  IN_STATUS_REGISTRO
FROM workspace.tutoria_silver.sia_campus;


-- ============================================================================
-- FONTE: SIA INSTITUIÇÃO ENSINO (Silver)
-- ============================================================================

CREATE TEMPORARY VIEW chat_silver_oracle_sia_instituicao_ensino
COMMENT '
DESCRIÇÃO GERAL:
SIA.instituicao_ensino (silver): nomes consolidados por código de IES (distinct + ordenação).
'
AS
SELECT 
  COD_INSTITUICAO,
  IN_STATUS_REGISTRO,
  CONCAT_WS(', ', 
    ARRAY_SORT(ARRAY_DISTINCT(COLLECT_LIST(NOM_INSTITUICAO)))
  ) AS NOM_INSTITUICAO
FROM workspace.tutoria_silver.sia_instituicao_ensino
GROUP BY ALL;

