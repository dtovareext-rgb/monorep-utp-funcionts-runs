-- =============================================================================
-- Flatten TLMK v1: raw JSON → criterios + flat (recalc SQL).
--
--   bq query --use_legacy_sql=false --location=US \
--     --project_id=prd-utpbi-data-operation \
--     < sp_tlmk_calidad_v1_flatten.sql
--
--   CALL `...sp_tlmk_calidad_v1_flatten`(DATE '2026-02-28');
-- =============================================================================

CREATE OR REPLACE PROCEDURE `prd-utpbi-data-operation.adf_speech_analytics.sp_tlmk_calidad_v1_flatten`(
  p_process_date DATE
)
BEGIN

  DELETE FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_criterios`
  WHERE process_date = p_process_date;

  INSERT INTO `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_criterios` (
    process_date,
    conversation_id,
    recording_id,
    tipificacion_prompt,
    codigo,
    peso,
    cumplimiento,
    cita,
    hablante_tiempo,
    justificacion,
    fuente,
    es_critico,
    load_ts
  )
  SELECT
    r.process_date,
    r.conversation_id,
    r.recording_id,
    r.tipificacion AS tipificacion_prompt,
    JSON_VALUE(c, '$.codigo') AS codigo,
    SAFE_CAST(JSON_VALUE(c, '$.peso') AS FLOAT64) AS peso,
    JSON_VALUE(c, '$.cumplimiento') AS cumplimiento,
    JSON_VALUE(c, '$.cita') AS cita,
    JSON_VALUE(c, '$.hablante_tiempo') AS hablante_tiempo,
    JSON_VALUE(c, '$.justificacion') AS justificacion,
    JSON_VALUE(c, '$.fuente') AS fuente,
    JSON_VALUE(c, '$.codigo') IN ('CUM-05', 'CUM-06', 'TRA-02', 'TRA-03') AS es_critico,
    CURRENT_TIMESTAMP() AS load_ts
  FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_raw` AS r
  CROSS JOIN UNNEST(JSON_QUERY_ARRAY(r.json_text, '$.criterios')) AS c
  WHERE r.process_date = p_process_date
    AND r.parse_ok IS TRUE
    AND r.json_text IS NOT NULL;

  DELETE FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_flat`
  WHERE process_date = p_process_date;

  INSERT INTO `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_flat` (
    process_date,
    fecha_descarga,
    hora_descarga,
    conversation_id,
    recording_id,
    tipificacion_prompt,
    tipificacion_final,
    cola_nombre,
    uri,
    nota_ficha_completa_pct_llm,
    estado_ficha_completa_llm,
    nota_calidad_comercial_pct_llm,
    estado_calidad_comercial_llm,
    cobertura_ficha_pct_llm,
    cobertura_comercial_pct_llm,
    estado_general_criticos_llm,
    nota_ficha_completa_pct,
    estado_ficha_completa,
    nota_calidad_comercial_pct,
    estado_calidad_comercial,
    cobertura_ficha_pct,
    cobertura_comercial_pct,
    estado_general_criticos,
    n_criterios,
    parse_ok,
    load_ts
  )
  WITH scored AS (
    SELECT
      process_date,
      conversation_id,
      recording_id,
      SAFE_DIVIDE(
        SUM(IF(cumplimiento = 'CUMPLE', peso, 0)),
        NULLIF(SUM(IF(cumplimiento IN ('CUMPLE', 'NO_CUMPLE'), peso, 0)), 0)
      ) * 100 AS nota_ficha_completa_pct,
      SAFE_DIVIDE(
        SUM(IF(cumplimiento IN ('CUMPLE', 'NO_CUMPLE'), peso, 0)),
        NULLIF(SUM(IF(cumplimiento != 'NO_APLICA', peso, 0)), 0)
      ) * 100 AS cobertura_ficha_pct,
      SAFE_DIVIDE(
        SUM(IF(STARTS_WITH(codigo, 'COM-') AND cumplimiento = 'CUMPLE', peso, 0)),
        NULLIF(SUM(IF(STARTS_WITH(codigo, 'COM-') AND cumplimiento IN ('CUMPLE', 'NO_CUMPLE'), peso, 0)), 0)
      ) * 100 AS nota_calidad_comercial_pct,
      SAFE_DIVIDE(
        SUM(IF(STARTS_WITH(codigo, 'COM-') AND cumplimiento IN ('CUMPLE', 'NO_CUMPLE'), peso, 0)),
        NULLIF(SUM(IF(STARTS_WITH(codigo, 'COM-') AND cumplimiento != 'NO_APLICA', peso, 0)), 0)
      ) * 100 AS cobertura_comercial_pct,
      LOGICAL_OR(es_critico AND cumplimiento = 'NO_CUMPLE') AS hay_critico,
      COUNT(*) AS n_criterios
    FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_criterios`
    WHERE process_date = p_process_date
    GROUP BY 1, 2, 3
  )
  SELECT
    r.process_date,
    r.fecha_descarga,
    SAFE_CAST(r.hora_descarga AS INT64) AS hora_descarga,
    r.conversation_id,
    r.recording_id,
    r.tipificacion AS tipificacion_prompt,
    JSON_VALUE(r.json_text, '$.tipificacion_final') AS tipificacion_final,
    r.cola_nombre,
    r.uri,
    SAFE_CAST(JSON_VALUE(r.json_text, '$.nota_ficha_completa_pct') AS FLOAT64),
    JSON_VALUE(r.json_text, '$.estado_ficha_completa'),
    SAFE_CAST(JSON_VALUE(r.json_text, '$.nota_calidad_comercial_pct') AS FLOAT64),
    JSON_VALUE(r.json_text, '$.estado_calidad_comercial'),
    SAFE_CAST(JSON_VALUE(r.json_text, '$.cobertura_ficha_pct') AS FLOAT64),
    SAFE_CAST(JSON_VALUE(r.json_text, '$.cobertura_comercial_pct') AS FLOAT64),
    JSON_VALUE(r.json_text, '$.estado_general_criticos'),
    s.nota_ficha_completa_pct,
    CASE
      WHEN s.nota_ficha_completa_pct IS NULL THEN 'NO_CALCULABLE'
      WHEN s.nota_ficha_completa_pct >= 70 THEN 'APROBADO'
      ELSE 'DESAPROBADO'
    END,
    s.nota_calidad_comercial_pct,
    CASE
      WHEN s.nota_calidad_comercial_pct IS NULL THEN 'NO_CALCULABLE'
      WHEN s.nota_calidad_comercial_pct > 60 THEN 'APROBADO'
      ELSE 'DESAPROBADO'
    END,
    s.cobertura_ficha_pct,
    s.cobertura_comercial_pct,
    IF(IFNULL(s.hay_critico, FALSE), 'REVISION_CRITICA', 'OK'),
    s.n_criterios,
    r.parse_ok,
    CURRENT_TIMESTAMP()
  FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_raw` AS r
  LEFT JOIN scored AS s
    ON s.process_date = r.process_date
   AND s.conversation_id = r.conversation_id
   AND s.recording_id = r.recording_id
  WHERE r.process_date = p_process_date;

END;
