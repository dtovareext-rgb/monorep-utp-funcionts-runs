-- =============================================================================
-- Piloto Gen IA TLMK v1 — SOLO 3 conversation_id de muestra (2026-02-28).
-- No toca hist_utp_gen_ia_results_* ni sp_utpbi_do_ia_speech legacy.
-- Escribe en hist_tlmk_calidad_v1_raw.
--
-- Prerrequisitos:
--   - prompts con §11 ya en prompt_raw (UPSERT + CALL prompt SP)
--   - tablas hist_tlmk_calidad_v1_* creadas
--
-- Deploy:
--   bq query --use_legacy_sql=false --location=US \
--     --project_id=prd-utpbi-data-operation \
--     < sp_utpbi_do_ia_speech_tlmk_v1_piloto.sql
--
-- Run:
--   bq query --use_legacy_sql=false --location=US \
--     --project_id=prd-utpbi-data-operation \
--     "CALL \`prd-utpbi-data-operation.adf_speech_analytics.sp_utpbi_do_ia_speech_tlmk_v1_piloto\`(DATE '2026-02-28')"
-- =============================================================================

CREATE OR REPLACE PROCEDURE `prd-utpbi-data-operation.adf_speech_analytics.sp_utpbi_do_ia_speech_tlmk_v1_piloto`(
  p_fecha_descarga DATE
)
BEGIN
  DECLARE external_table STRING DEFAULT '`prd-utpbi-data-operation.adf_speech_analytics.tmp_tlmk_v1_piloto_ext`';
  DECLARE conexion STRING DEFAULT '`prd-utpbi-data-operation.US.utp_gen_ia_process`';
  DECLARE v_uris STRING;
  DECLARE v_sql STRING;
  DECLARE v_fecha_str STRING;
  SET v_fecha_str = FORMAT_DATE('%Y-%m-%d', p_fecha_descarga);

  -- Muestras validadas (1 por tipif)
  CREATE OR REPLACE TEMP TABLE tmp_tlmk_piloto_ids AS
  SELECT * FROM UNNEST([
    STRUCT('0632cd33-047b-4a95-b945-4fecff701b37' AS conversation_id, '1aab8963-3fd3-4b0d-a043-a465d2a3bd13' AS recording_id),
    STRUCT('1c6bc55a-85ad-429d-8b6e-3acfccc4e090', '4ea5e544-2ad6-4975-b122-acbf7a3fd347'),
    STRUCT('0d0444c3-e45f-476f-bf33-281e2bf21de4', 'fc28067f-5eec-4b4e-9af2-b661c5ae9843')
  ]);

  SET v_uris = (
    SELECT CONCAT('[', STRING_AGG(CONCAT('"', p.uri, '"'), ', '), ']')
    FROM `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_prompt_raw` AS p
    INNER JOIN tmp_tlmk_piloto_ids AS i
      ON i.conversation_id = p.conversation_id
     AND i.recording_id = p.recording_id
    WHERE p.fecha_descarga = p_fecha_descarga
      AND p.tipificacion IN ('Descalificado', 'RA', 'Se_inscribira')
      AND p.uri IS NOT NULL
  );

  IF v_uris IS NULL OR v_uris = '[]' THEN
    SELECT ERROR(CONCAT('TLMK piloto: sin URIs para fecha ', v_fecha_str));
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

  CREATE OR REPLACE TEMP TABLE tmp_tlmk_piloto_input AS
  SELECT
    p.fecha_descarga,
    p.hora_descarga,
    p.conversation_id,
    p.recording_id,
    p.tipificacion,
    c.cola_nombre,
    p.uri,
    -- Override duro: JSON primero (tope 8192). Evita truncar Markdown sin JSON (caso RA).
    CONCAT(
      'OVERRIDE DE FORMATO (OBLIGATORIO, PRIORIDAD MÁXIMA):\n',
      '1) Tu respuesta DEBE empezar exactamente con el carácter { del JSON schema_version=tlmk_voz_v1 (§11).\n',
      '2) Prohibido escribir Markdown, títulos o prosa ANTES del JSON.\n',
      '3) Incluye exactamente 22 criterios con cita/justificacion ≤120 chars.\n',
      '4) Tras cerrar el JSON con }, opcional: resumen Markdown ≤200 palabras.\n',
      '5) Si hay conflicto con otras instrucciones de formato, gana este OVERRIDE.\n\n',
      p.prompt
    ) AS prompt,
    ext.ref AS audio
  FROM `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_prompt_raw` AS p
  INNER JOIN tmp_tlmk_piloto_ids AS i
    ON i.conversation_id = p.conversation_id
   AND i.recording_id = p.recording_id
  LEFT JOIN `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_descarga_crm_raw` AS c
    ON c.fecha_descarga = p.fecha_descarga
   AND c.hora_descarga = p.hora_descarga
   AND c.conversation_id = p.conversation_id
   AND c.recording_id = p.recording_id
  INNER JOIN `prd-utpbi-data-operation.adf_speech_analytics.tmp_tlmk_v1_piloto_ext` AS ext
    ON ext.uri = p.uri
  WHERE p.fecha_descarga = p_fecha_descarga
    AND p.tipificacion IN ('Descalificado', 'RA', 'Se_inscribira');

  CREATE OR REPLACE TEMP TABLE tmp_tlmk_piloto_ia AS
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
      FROM tmp_tlmk_piloto_input
    ),
    STRUCT(
      'ml_generate_text_llm_result STRING' AS output_schema,
      8192 AS max_output_tokens,  -- tope AI.GENERATE_TABLE (US)
      0 AS temperature
    )
  ) AS ia;

  DELETE FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_raw`
  WHERE process_date = p_fecha_descarga
    AND conversation_id IN (
      SELECT conversation_id FROM tmp_tlmk_piloto_ids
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
  FROM tmp_tlmk_piloto_ia;

END;
