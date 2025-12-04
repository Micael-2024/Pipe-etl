-- ============================================================================
-- LAKEFLOW DECLARATIVE PIPELINE - DESTINOS (GOLD LAYER)
-- ============================================================================
-- Migrado da sintaxe DLT legada para LakeFlow Declarative Pipeline
-- Principais mudanças:
--   - CREATE OR REFRESH LIVE TABLE → CREATE OR REFRESH MATERIALIZED VIEW
--   - Constraints mantidos com a mesma sintaxe
-- ============================================================================


-- ============================================================================
-- DIMENSÃO: DIAS ÚTEIS
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_dias_uteis (
  CONSTRAINT dq_du_data_nao_nula EXPECT (DATA IS NOT NULL),
  CONSTRAINT dq_du_flag_bool EXPECT (FLAG_DIA_UTIL IN (true, false)),
  CONSTRAINT dq_du_proximo_dia EXPECT (PROXIMO_DIA_UTIL IS NOT NULL AND PROXIMO_DIA_UTIL >= DATA)
)
COMMENT '
DESCRIÇÃO GERAL:
Dimensão operacional de dias úteis (DATA, NOME_DIA, ABRANGENCIA, FLAG_DIA_UTIL, PROXIMO_DIA_UTIL).
É a referência temporal central para normalizar horários à janela de atendimento (08:00–20:00)
e somar horas úteis nos cálculos de TMR/TMSR do chat e do fórum.

REGRAS DE NEGÓCIO (SÍNTESE):
- Um dia é útil quando não é fim de semana e não está em feriados fixos/dinâmicos.
- PROXIMO_DIA_UTIL aponta para o próximo dia do calendário cuja FLAG_DIA_UTIL = true.
- A janela útil de atendimento é 08:00–20:00.

QUALIDADE DE DADOS:
- Campos obrigatórios: DATA (date), FLAG_DIA_UTIL (boolean), PROXIMO_DIA_UTIL (date)
'
AS
SELECT
  DATA,
  NOME_DIA_SEMANA_ABREV,
  NOME_EVENTO,
  ABRANGENCIA,
  FLAG_DIA_UTIL,
  PROXIMO_DIA_UTIL
FROM dim_dias_uteis_build;


-- ============================================================================
-- SILVER: COMUNIDADE
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_comunidade (
  CONSTRAINT dq_comunidade_original_id EXPECT (ORIGINAL_ID IS NOT NULL),
  CONSTRAINT dq_comunidade_id_thread EXPECT (ID_THREAD IS NOT NULL),
  CONSTRAINT dq_comunidade_datetime EXPECT (DATETIME_POSTAGEM IS NOT NULL)
)
COMMENT '
DESCRIÇÃO GERAL:
Base silver da Comunidade: conteúdo sanitizado (remoção de HTML/entidades) e particionado
por YEAR/MONTH/DAY para consumo em datasets e exploração.

REGRAS DE NEGÓCIO (SÍNTESE):
- Remoção de colunas técnicas e limpeza de texto via regex.
- Particionamento derivado de DATETIME_POSTAGEM.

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
  NM_PARTICAO,
  YEAR,
  MONTH,
  DAY
FROM comunidade_build;


-- ============================================================================
-- SILVER: FÓRUM
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_forum (
  CONSTRAINT dq_forum_original_id EXPECT (ORIGINAL_ID IS NOT NULL),
  CONSTRAINT dq_forum_id_thread EXPECT (ID_THREAD IS NOT NULL),
  CONSTRAINT dq_forum_datetime EXPECT (DATETIME_POSTAGEM IS NOT NULL)
)
COMMENT '
DESCRIÇÃO GERAL:
Base silver do Fórum (origem TUTORIA) após sanitização e deduplicação, pronta para
modelos dimensionais e fatos de interação (perguntas/respostas) e métricas de SLA.

REGRAS DE NEGÓCIO (SÍNTESE):
- Dedup por (ID_THREAD, DATETIME_POSTAGEM) priorizando maior NM_PARTICAO.
- Remoção de HTML/entidades do CAMPO_TEXTO.
- Particionamento YEAR/MONTH/DAY.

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
  NM_PARTICAO,
  YEAR,
  MONTH,
  DAY
FROM forum_build;


-- ============================================================================
-- SILVER: CHAT COORDENADOR
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_chat_coordenador (
  CONSTRAINT dq_chat_coord_msg EXPECT (ID_THREAD_MESSAGE IS NOT NULL),
  CONSTRAINT dq_chat_coord_dt EXPECT (DATE_TIME_POSTAGEM IS NOT NULL)
)
COMMENT '
DESCRIÇÃO GERAL:
Pós-chat Coordenador (silver): mensagens sanitizadas (remoção de HTML/entidades) e
particionadas para consumo analítico.

REGRAS DE NEGÓCIO (SÍNTESE):
- Remoção de colunas técnicas e limpeza de conteúdo textual via regex.
- Derivação de YEAR/MONTH/DAY a partir de DATE_TIME_POSTAGEM.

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
  NM_PARTICAO,
  YEAR,
  MONTH,
  DAY
FROM chat_coord_build;


-- ============================================================================
-- SILVER: CHAT
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_chat (
  CONSTRAINT dq_chat_id_thread EXPECT (ID_THREAD IS NOT NULL),
  CONSTRAINT dq_chat_id_message EXPECT (ID_THREAD_MESSAGE IS NOT NULL),
  CONSTRAINT dq_chat_datetime EXPECT (DATE_TIME_POSTAGEM IS NOT NULL)
)
COMMENT '
DESCRIÇÃO GERAL:
Silver do Chat (Pergunte ao Tutor): base consolidada e deduplicada, usada como
ponto de partida para dimensões textuais, fatos de aluno e cálculo de SLA.

REGRAS DE NEGÓCIO (SÍNTESE):
- Dedup por (ID_THREAD, DATE_TIME_POSTAGEM) priorizando maior NM_PARTICAO.
- Particionamento YEAR/MONTH/DAY.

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
  NM_PARTICAO,
  YEAR,
  MONTH,
  DAY
FROM chat_build;


-- ============================================================================
-- GOLD: FATO CHAT
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_chat_fato (
  CONSTRAINT dq_chat_fato_id_thread EXPECT (ID_THREAD IS NOT NULL),
  CONSTRAINT dq_chat_fato_num_turma EXPECT (NUM_TURMA IS NOT NULL),
  CONSTRAINT dq_chat_fato_cod_turma EXPECT (COD_TURMA IS NOT NULL),
  CONSTRAINT dq_chat_fato_cod_disc EXPECT (COD_DISCIPLINA IS NOT NULL)
)
COMMENT '
DESCRIÇÃO GERAL:
Fato de Chat: consolida por thread do aluno atributos acadêmicos (turma, curso,
disciplina, professor) e dados do tutor (nome, apelido, e-mail institucional e IES).

REGRAS DE NEGÓCIO (SÍNTESE):
- Resolução de chaves alternativas: NUM_TURMA e MATRICULA.
- Enriquecimento de professor/tutor via domínio de professores (SIA).
- Categorização de IES_TUTOR por regras de nome.

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_THREAD, NUM_TURMA, COD_TURMA, COD_DISCIPLINA
'
AS 
SELECT
  ID_THREAD,
  DATE_TIME_PRIMEIRA_MENSAGEM,
  NUM_TURMA,
  MATRICULA,
  NOME_ALUNO,
  EMAIL_ALUNO,
  COD_TURMA,
  COD_DISCIPLINA,
  NOM_DISCIPLINA,
  NOM_FANTASIA_ALUNO,
  NOM_FANTASIA_TURMA,
  AREA_DE_CONHECIMENTO,
  NOM_CURSO_ALUNO,
  ULTIMA_MENSAGEM,
  MARCA,
  COD_PROFESSOR,
  NOM_PROFESSOR,
  EMAIL_INSTITUCIONAL,
  APELIDO_PROFESSOR,
  NOM_INSTITUICAO,
  IES_TUTOR
FROM chat_fato_build;


-- ============================================================================
-- GOLD: DIMENSÃO CHAT
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_chat_dim (
  CONSTRAINT dq_chat_dim_id_thread EXPECT (ID_THREAD IS NOT NULL),
  CONSTRAINT dq_chat_dim_id_message EXPECT (ID_THREAD_MESSAGE IS NOT NULL),
  CONSTRAINT dq_chat_dim_dt EXPECT (DATE_TIME_POSTAGEM IS NOT NULL),
  CONSTRAINT dq_chat_dim_resumo_50 EXPECT (LENGTH(CAMPO_TEXTO_RESUMIDO) <= 50)
)
COMMENT '
DESCRIÇÃO GERAL:
Dimensão textual do Chat: uma linha por mensagem visível do chat individual.

REGRAS DE NEGÓCIO (SÍNTESE):
- CAMPO_TEXTO_RESUMIDO limita a 50 caracteres (com reticências quando truncado).
- DATA = CAST(DATE_TIME_POSTAGEM AS DATE).

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_THREAD, ID_THREAD_MESSAGE, DATE_TIME_POSTAGEM
'
AS
SELECT
  ID_THREAD,
  ID_THREAD_MESSAGE,
  NOME_PESSOA_MENSAGEM,
  TIPO_PESSOA_MENSAGEM,
  DATE_TIME_POSTAGEM,
  CAMPO_TEXTO,
  CAMPO_TEXTO_RESUMIDO,
  DATA
FROM chat_dim_build;


-- ============================================================================
-- GOLD: DIMENSÃO INTERAÇÃO CHAT
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_chat_dim_interacao (
  CONSTRAINT dq_chat_interacao_id EXPECT (ID_INTERACAO IS NOT NULL),
  CONSTRAINT dq_chat_interacao_msg_p EXPECT (ID_THREAD_MESSAGE_PERGUNTA IS NOT NULL),
  CONSTRAINT dq_chat_interacao_tmr_tmsr_exclusivos EXPECT (
    (ID_THREAD_MESSAGE_RESPOSTA IS NOT NULL AND TMR IS NOT NULL AND TMSR IS NULL)
    OR 
    (ID_THREAD_MESSAGE_RESPOSTA IS NULL AND TMR IS NULL AND TMSR IS NOT NULL)
  ),
  CONSTRAINT dq_chat_interacao_tempo_nao_negativos EXPECT ((TMR IS NULL OR TMR >= 0) AND (TMSR IS NULL OR TMSR >= 0))
)
COMMENT '
DESCRIÇÃO GERAL:
Dimensão de Interação do Chat: agrupa mensagens por pares pergunta/resposta e
calcula métricas de SLA em horas úteis.

DEFINIÇÕES DE MÉTRICAS:
- TMR (Tempo de Resposta): horas úteis entre a pergunta e a primeira resposta.
- TMSR (Tempo em Espera): horas úteis desde a pergunta quando não há resposta.

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_INTERACAO, ID_THREAD_MESSAGE_PERGUNTA
'
AS
SELECT
  ID_INTERACAO,
  ID_THREAD,
  ID_THREAD_MESSAGE_PERGUNTA,
  ID_THREAD_MESSAGE_RESPOSTA,
  DATETIME_PERGUNTA,
  DATETIME_RESPOSTA,
  NOME_PESSOA_PERGUNTA,
  NOME_PESSOA_RESPOSTA,
  CODE_ALUNO,
  NUM_SEQ_TURMA,
  TMSR,
  TMR
FROM chat_dim_interacao_build;


-- ============================================================================
-- GOLD: DIMENSÃO TMR CHAT
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_chat_dim_tmr (
  CONSTRAINT dq_chat_tmr_id_thread EXPECT (ID_THREAD IS NOT NULL),
  CONSTRAINT dq_chat_tmr_id_message EXPECT (ID_THREAD_MESSAGE IS NOT NULL),
  CONSTRAINT dq_chat_tmr_exclusivos EXPECT (NOT (TMR IS NOT NULL AND TMSR IS NOT NULL)),
  CONSTRAINT dq_chat_tmr_nao_negativos EXPECT ((TMR IS NULL OR TMR >= 0) AND (TMSR IS NULL OR TMSR >= 0))
)
COMMENT '
DESCRIÇÃO GERAL:
Dimensão de TMR/TMSR do Chat por mensagem inicial de interação.

DEFINIÇÕES DE MÉTRICAS:
- TMR: horas úteis entre a mensagem inicial e a resposta.
- TMSR: horas úteis desde a mensagem inicial quando não houve resposta.

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_THREAD, ID_THREAD_MESSAGE
'
AS
SELECT 
  ID_THREAD,
  ID_THREAD_MESSAGE,
  TMR,
  TMSR
FROM chat_dim_tmr_build;


-- ============================================================================
-- GOLD: DIMENSÃO CALENDÁRIO
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_dim_calendario (
  CONSTRAINT dq_cal_id_data EXPECT (ID_DATA IS NOT NULL),
  CONSTRAINT dq_cal_data_completa EXPECT (DATA_COMPLETA IS NOT NULL),
  CONSTRAINT dq_cal_dow_iso EXPECT (DIA_DA_SEMANA_ISO BETWEEN 1 AND 7),
  CONSTRAINT dq_cal_semana_iso EXPECT (SEMANA_ISO BETWEEN 1 AND 53)
)
COMMENT '
DESCRIÇÃO GERAL:
Calendário ISO empresarial com granularidade diária e derivadas necessárias para
análises temporais.

ESCOPO:
- Intervalo: de 2018-01-01 até o fim do mês 24 meses após o ano corrente.

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_DATA, DATA_COMPLETA
'
AS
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
  ID_MESDIA,
  MES_MM,
  DIA_DD,
  DATA_ISO
FROM calendario_dm;


-- ============================================================================
-- GOLD: FERIADOS FIXOS
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_feriados_fixos (
  CONSTRAINT dq_fer_fixos_id EXPECT (ID_MESDIA IS NOT NULL),
  CONSTRAINT dq_fer_fixos_nome EXPECT (NOME_EVENTO IS NOT NULL AND LENGTH(NOME_EVENTO) > 0),
  CONSTRAINT dq_fer_fixos_dia_mes EXPECT (DIA BETWEEN 1 AND 31 AND MES BETWEEN 1 AND 12)
)
COMMENT '
DESCRIÇÃO GERAL:
Catálogo de feriados fixos (por dia/mês, sem ano).

REGRAS DE NEGÓCIO:
- Lista eventos recorrentes no mesmo dia/mês todos os anos.

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_MESDIA, NOME_EVENTO
'
AS
SELECT
  ID_MESDIA,
  DIA,
  MES,
  NOME_EVENTO,
  TIPO_EVENTO,
  ABRANGENCIA,
  UF,
  MUNICIPIO,
  OBSERVACAO
FROM calendario_feriados_fixos;


-- ============================================================================
-- GOLD: FERIADOS DINÂMICOS
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_feriados_dinamicos (
  CONSTRAINT dq_fer_dyn_nome EXPECT (NOME_EVENTO IS NOT NULL AND LENGTH(NOME_EVENTO) > 0),
  CONSTRAINT dq_fer_dyn_intervalo EXPECT (DATA_INICIO IS NOT NULL AND DATA_FIM IS NOT NULL AND DATA_INICIO <= DATA_FIM)
)
COMMENT '
DESCRIÇÃO GERAL:
Catálogo de feriados dinâmicos/períodos móveis (Carnaval, Páscoa, etc.).

REGRAS DE NEGÓCIO:
- Cálculo da Páscoa como âncora para geração dos eventos.

QUALIDADE DE DADOS:
- Campos obrigatórios: DATA_INICIO, DATA_FIM, NOME_EVENTO
'
AS
SELECT 
  DATA_INICIO,
  DATA_FIM,
  NOME_EVENTO,
  TIPO_EVENTO,
  ABRANGENCIA,
  UF,
  MUNICIPIO,
  OBSERVACAO
FROM calendario_feriados_dinamicos;


-- ============================================================================
-- GOLD: DIMENSÃO INTERAÇÃO FÓRUM
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_forum_dim_interacao (
  CONSTRAINT dq_forum_interacao_id EXPECT (ID_INTERACAO IS NOT NULL),
  CONSTRAINT dq_forum_interacao_msg_p EXPECT (ID_THREAD_MESSAGE_PERGUNTA IS NOT NULL),
  CONSTRAINT dq_forum_interacao_tmr_tmsr_exclusivos EXPECT (
    (ID_THREAD_MESSAGE_RESPOSTA IS NOT NULL AND TMR IS NOT NULL AND TMSR IS NULL)
    OR (ID_THREAD_MESSAGE_RESPOSTA IS NULL AND TMR IS NULL AND TMSR IS NOT NULL)
  ),
  CONSTRAINT dq_forum_interacao_tempo_nao_negativos EXPECT ((TMR IS NULL OR TMR >= 0) AND (TMSR IS NULL OR TMSR >= 0))
)
COMMENT '
DESCRIÇÃO GERAL:
Dimensão de Interação do Fórum (origem TUTORIA): pareia pergunta/resposta e calcula
TMR/TMSR em horas úteis.

DEFINIÇÕES E REGRAS:
- TMR (Tempo de Resposta): horas úteis entre a pergunta e a primeira resposta.
- TMSR (Tempo em Espera): horas úteis desde a pergunta quando não há resposta.
- INVALIDO: marca interações com respostas de múltiplos nomes.

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_INTERACAO, ID_THREAD_MESSAGE_PERGUNTA
'
AS
SELECT
  ID_INTERACAO,
  ID_THREAD,
  ID_THREAD_MESSAGE_PERGUNTA,
  ID_THREAD_MESSAGE_RESPOSTA,
  DATETIME_PERGUNTA,
  DATETIME_RESPOSTA,
  NOME_PESSOA_PERGUNTA,
  NOME_PESSOA_RESPOSTA,
  CODE_ALUNO,
  NUM_SEQ_TURMA,
  INVALIDO,
  TMSR,
  TMR
FROM forum_dim_interacao_build;


-- ============================================================================
-- GOLD: FATO FÓRUM
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_forum_fato (
  CONSTRAINT dq_forum_fato_id_thread EXPECT (ID_THREAD IS NOT NULL),
  CONSTRAINT dq_forum_fato_num_turma EXPECT (NUM_SEQ_TURMA IS NOT NULL),
  CONSTRAINT dq_forum_fato_cod_turma EXPECT (COD_TURMA IS NOT NULL)
)
COMMENT '
DESCRIÇÃO GERAL:
Fato do Fórum (origem TUTORIA): consolida por thread atributos acadêmicos.

REGRAS DE NEGÓCIO (SÍNTESE):
- Resolução de chaves por regras combinadas.
- RESPONDIDO: indica existência de pelo menos uma resposta visível por não-aluno.

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_THREAD, NUM_SEQ_TURMA, COD_TURMA
'
AS
SELECT
  ID_THREAD,
  NUM_SEQ_TURMA,
  COD_MATRICULA,
  NOME_ALUNO,
  EMAIL_ALUNO,
  COD_TURMA,
  COD_DISCIPLINA,
  NOM_FANTASIA_ALUNO,
  NOM_FANTASIA_TURMA,
  AREA_DE_CONHECIMENTO,
  NOM_CURSO_ALUNO,
  MARCA,
  DATETIME_PRIMEIRA_MENSAGEM,
  NOM_PROFESSOR,
  EMAIL_INSTITUCIONAL,
  APELIDO_PROFESSOR,
  NOM_INSTITUICAO,
  IES_TUTOR,
  RESPONDIDO
FROM forum_fato_build;


-- ============================================================================
-- GOLD: DIMENSÃO TMR FÓRUM
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_forum_dim_tmr (
  CONSTRAINT dq_forum_tmr_id_thread EXPECT (ID_THREAD IS NOT NULL),
  CONSTRAINT dq_forum_tmr_id_message EXPECT (ID_THREAD_MESSAGE IS NOT NULL),
  CONSTRAINT dq_forum_tmr_exclusivos EXPECT (NOT (TMR IS NOT NULL AND TMSR IS NOT NULL)),
  CONSTRAINT dq_forum_tmr_nao_negativos EXPECT ((TMR IS NULL OR TMR >= 0) AND (TMSR IS NULL OR TMSR >= 0))
)
COMMENT '
DESCRIÇÃO GERAL:
Dimensão de TMR/TMSR do Fórum por mensagem inicial de interação.

DEFINIÇÕES DE MÉTRICAS:
- TMR: horas úteis entre a mensagem inicial e a resposta.
- TMSR: horas úteis desde a mensagem inicial quando não houve resposta.

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_THREAD, ID_THREAD_MESSAGE
'
AS
SELECT 
  ID_THREAD,
  ID_THREAD_MESSAGE,
  TMR,
  TMSR
FROM forum_dim_tmr_build;


-- ============================================================================
-- GOLD: DIMENSÃO FÓRUM
-- ============================================================================

CREATE OR REFRESH MATERIALIZED VIEW zeroduvidas_forum_dim (
  CONSTRAINT dq_forum_dim_id_thread EXPECT (ID_THREAD IS NOT NULL),
  CONSTRAINT dq_forum_dim_id_message EXPECT (ID_THREAD_MESSAGE IS NOT NULL),
  CONSTRAINT dq_forum_dim_dt EXPECT (DATE_TIME_POSTAGEM IS NOT NULL),
  CONSTRAINT dq_forum_dim_resumo_50 EXPECT (LENGTH(CAMPO_TEXTO_RESUMIDO) <= 50)
)
COMMENT '
DESCRIÇÃO GERAL:
Dimensão textual do Fórum (origem TUTORIA): um registro por thread/mensagem.

REGRAS DE NEGÓCIO (SÍNTESE):
- CAMPO_TEXTO_RESUMIDO limita a 50 caracteres.
- Normalização de AVALIACAO para POSITIVO, NEGATIVO ou SEM AVALIACAO.

QUALIDADE DE DADOS:
- Campos obrigatórios: ID_THREAD, ID_THREAD_MESSAGE, DATE_TIME_POSTAGEM
'
AS
SELECT 
  ID_THREAD,
  ID_THREAD_MESSAGE,
  NOME_PESSOA_MENSAGEM,
  TIPO_PESSOA_MENSAGEM,
  DATE_TIME_POSTAGEM,
  CAMPO_TEXTO,
  CAMPO_TEXTO_RESUMIDO,
  AVALIACAO,
  DESCRICAO_AVALIACAO,
  DATA
FROM forum_dim_build;

