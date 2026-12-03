-- =============================================================================
-- Hist TLMK calidad v1 (aislado del legacy hist_utp_gen_ia_results_*)
-- Dataset: adf_speech_analytics | location US
--
--   bq query --use_legacy_sql=false --location=US \
--     --project_id=prd-utpbi-data-operation \
--     < hist_tlmk_calidad_v1.sql
-- =============================================================================

CREATE TABLE IF NOT EXISTS `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_raw` (
  process_date DATE,
  fecha_descarga DATE,
  hora_descarga INT64,
  conversation_id STRING,
  recording_id STRING,
  tipificacion STRING,
  cola_nombre STRING,
  uri STRING,
  ml_generate_text_llm_result STRING,
  json_text STRING,
  parse_ok BOOL,
  load_ts TIMESTAMP
)
PARTITION BY process_date
OPTIONS (
  description = 'TLMK v1 — respuesta Gen IA cruda (Markdown+JSON) y JSON extraído'
);

CREATE TABLE IF NOT EXISTS `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_flat` (
  process_date DATE,
  fecha_descarga DATE,
  hora_descarga INT64,
  conversation_id STRING,
  recording_id STRING,
  tipificacion_prompt STRING,
  tipificacion_final STRING,
  cola_nombre STRING,
  uri STRING,
  -- KPIs reportados por el modelo (referencia)
  nota_ficha_completa_pct_llm FLOAT64,
  estado_ficha_completa_llm STRING,
  nota_calidad_comercial_pct_llm FLOAT64,
  estado_calidad_comercial_llm STRING,
  cobertura_ficha_pct_llm FLOAT64,
  cobertura_comercial_pct_llm FLOAT64,
  estado_general_criticos_llm STRING,
  -- KPIs recalculados en SQL (fuente de verdad)
  nota_ficha_completa_pct FLOAT64,
  estado_ficha_completa STRING,
  nota_calidad_comercial_pct FLOAT64,
  estado_calidad_comercial STRING,
  cobertura_ficha_pct FLOAT64,
  cobertura_comercial_pct FLOAT64,
  estado_general_criticos STRING,
  n_criterios INT64,
  parse_ok BOOL,
  load_ts TIMESTAMP
)
PARTITION BY process_date
OPTIONS (
  description = 'TLMK v1 — KPIs flat (recalc SQL + LLM) para Zoho/Calidad'
);

CREATE TABLE IF NOT EXISTS `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_criterios` (
  process_date DATE,
  conversation_id STRING,
  recording_id STRING,
  tipificacion_prompt STRING,
  codigo STRING,
  peso FLOAT64,
  cumplimiento STRING,
  cita STRING,
  hablante_tiempo STRING,
  justificacion STRING,
  fuente STRING,
  es_critico BOOL,
  load_ts TIMESTAMP
)
PARTITION BY process_date
CLUSTER BY conversation_id, codigo
OPTIONS (
  description = 'TLMK v1 — 22 criterios por interacción (long)'
);
