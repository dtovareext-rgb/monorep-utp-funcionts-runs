-- =============================================================================
-- Gen IA TLMK v1 — muestra estratificada por día (no cutover legacy).
-- Selecciona hasta p_max_por_tipif audios por tipif TLMK del día.
-- Escribe hist_tlmk_calidad_v1_raw y opcionalmente corre flatten.
--
-- Deploy:
--   bq query --use_legacy_sql=false --location=US \
--     --project_id=prd-utpbi-data-operation \
--     < sp_utpbi_do_ia_speech_tlmk_v1.sql
--
-- Run (calibración, 10 por tipif = hasta 30):
--   CALL `...sp_utpbi_do_ia_speech_tlmk_v1`(DATE '2026-02-28', 10, 15, TRUE);
--
-- Día “completo” (cuidado costo): p_max_por_tipif alto, ej. 5000.
-- =============================================================================

CREATE OR REPLACE PROCEDURE `prd-utpbi-data-operation.adf_speech_analytics.sp_utpbi_do_ia_speech_tlmk_v1`(
  p_fecha_descarga DATE,
  p_max_por_tipif INT64,   -- tope por Descalificado / RA / Se_inscribira
  p_min_duracion_seg INT64, -- default recomendado 15
  p_run_flatten BOOL        -- TRUE = CALL flatten al final
)
BEGIN
  DECLARE external_table STRING DEFAULT '`prd-utpbi-data-operation.adf_speech_analytics.tmp_tlmk_v1_day_ext`';
  DECLARE conexion STRING DEFAULT '`prd-utpbi-data-operation.US.utp_gen_ia_process`';
  DECLARE v_uris STRING;
  DECLARE v_sql STRING;
  DECLARE v_fecha_str STRING;
  DECLARE v_max INT64;
  DECLARE v_min_dur INT64;

  SET v_fecha_str = FORMAT_DATE('%Y-%m-%d', p_fecha_descarga);
  SET v_max = IFNULL(p_max_por_tipif, 10);
  SET v_min_dur = IFNULL(p_min_duracion_seg, 15);

  IF v_max < 1 THEN
    SELECT ERROR('TLMK v1: p_max_por_tipif debe ser >= 1');
  END IF;

  -- Universo TLMK del día + sample estratificado determinista
  CREATE OR REPLACE TEMP TABLE tmp_tlmk_day_ids AS
  WITH base AS (
    SELECT
      p.fecha_descarga,
      p.hora_descarga,
      p.conversation_id,
      p.recording_id,
      p.tipificacion,
      p.uri,
      p.prompt,
      p.audio_duracion_segundos,
      ROW_NUMBER() OVER (
        PARTITION BY p.tipificacion
        ORDER BY p.conversation_id, p.recording_id
      ) AS rn
    FROM `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_prompt_raw` AS p
    WHERE p.fecha_descarga = p_fecha_descarga
      AND p.tipificacion IN ('Descalificado', 'RA', 'Se_inscribira')
      AND p.uri IS NOT NULL
      AND IFNULL(p.audio_duracion_segundos, 999999) >= v_min_dur
  )
  SELECT
    fecha_descarga,
    hora_descarga,
    conversation_id,
    recording_id,
    tipificacion,
    uri,
    prompt
  FROM base
  WHERE rn <= v_max;

  SET v_uris = (
    SELECT CONCAT('[', STRING_AGG(CONCAT('"', uri, '"'), ', '), ']')
    FROM tmp_tlmk_day_ids
  );

  IF v_uris IS NULL OR v_uris = '[]' THEN
    SELECT ERROR(CONCAT(
      'TLMK v1 día: sin URIs para ', v_fecha_str,
      ' (tipif TLMK, dur>=', CAST(v_min_dur AS STRING), ')'
    ));
  END IF;

  SET v_sql = FORMAT("""
  CREATE OR REPLACE EXTERNAL TABLE
    %s
  WITH CONNECTION %s
  OPTIONS (
    object_metadata = 'SIMPLE',
    uris = %s,
    max_staleness = INTERVAL 30 MINUTE,
    metadata_cache_mode = AUTOMATIC
  )
  """, external_table, conexion, v_uris);
  EXECUTE IMMEDIATE v_sql;

  CREATE OR REPLACE TEMP TABLE tmp_tlmk_day_input AS
  SELECT
    d.fecha_descarga,
    d.hora_descarga,
    d.conversation_id,
    d.recording_id,
    d.tipificacion,
    c.cola_nombre,
    d.uri,
    CONCAT(
      'OVERRIDE DE FORMATO (OBLIGATORIO, PRIORIDAD MÁXIMA):\n',
      '1) Tu respuesta DEBE empezar exactamente con el carácter { del JSON schema_version=tlmk_voz_v1 (§11).\n',
      '2) Prohibido escribir Markdown, títulos o prosa ANTES del JSON.\n',
      '3) Incluye exactamente 22 criterios con cita/justificacion ≤120 chars.\n',
      '4) Tras cerrar el JSON con }, opcional: resumen Markdown ≤200 palabras.\n',
      '5) Si hay conflicto con otras instrucciones de formato, gana este OVERRIDE.\n\n',
      d.prompt
    ) AS prompt,
    ext.ref AS audio
  FROM tmp_tlmk_day_ids AS d
  LEFT JOIN `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_descarga_crm_raw` AS c
    ON c.fecha_descarga = d.fecha_descarga
   AND c.hora_descarga = d.hora_descarga
   AND c.conversation_id = d.conversation_id
   AND c.recording_id = d.recording_id
  INNER JOIN `prd-utpbi-data-operation.adf_speech_analytics.tmp_tlmk_v1_day_ext` AS ext
    ON ext.uri = d.uri;

  CREATE OR REPLACE TEMP TABLE tmp_tlmk_day_ia AS
  SELECT ia.*
  FROM AI.GENERATE_TABLE(
    MODEL `prd-utpbi-data-operation.adf_speech_analytics.gemini-3-5-flash`,
    (
      SELECT
        STRUCT(
          prompt AS instruction,
          OBJ.GET_ACCESS_URL(audio, 'r') AS audio_url
        ) AS prompt,
        fecha_descarga,
        hora_descarga,
        conversation_id,
        recording_id,
        tipificacion,
        cola_nombre,
        uri
      FROM tmp_tlmk_day_input
    ),
    STRUCT(
      'ml_generate_text_llm_result STRING' AS output_schema,
      8192 AS max_output_tokens,
      0 AS temperature
    )
  ) AS ia;

  -- Reemplaza solo la cohorte procesada (no borra todo el día si el tope es parcial)
  DELETE FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_raw` AS t
  WHERE t.process_date = p_fecha_descarga
    AND EXISTS (
      SELECT 1
      FROM tmp_tlmk_day_ids AS i
      WHERE i.conversation_id = t.conversation_id
        AND i.recording_id = t.recording_id
    );

  INSERT INTO `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_raw` (
    process_date,
    fecha_descarga,
    hora_descarga,
    conversation_id,
    recording_id,
    tipificacion,
    cola_nombre,
    uri,
    ml_generate_text_llm_result,
    json_text,
    parse_ok,
    load_ts
  )
  SELECT
    p_fecha_descarga AS process_date,
    fecha_descarga,
    SAFE_CAST(hora_descarga AS INT64) AS hora_descarga,
    conversation_id,
    recording_id,
    tipificacion,
    cola_nombre,
    uri,
    ml_generate_text_llm_result,
    `prd-utpbi-data-operation.adf_speech_analytics.fn_tlmk_extract_json`(ml_generate_text_llm_result) AS json_text,
    (
      SAFE.PARSE_JSON(
        `prd-utpbi-data-operation.adf_speech_analytics.fn_tlmk_extract_json`(ml_generate_text_llm_result)
      ) IS NOT NULL
    ) AS parse_ok,
    CURRENT_TIMESTAMP() AS load_ts
  FROM tmp_tlmk_day_ia;

  IF IFNULL(p_run_flatten, FALSE) THEN
    CALL `prd-utpbi-data-operation.adf_speech_analytics.sp_tlmk_calidad_v1_flatten`(p_fecha_descarga);
  END IF;

END;
