-- Export calibración TLMK v1 — cabecera por interacción (CSV / Sheets / Zoho)
-- Ajusta process_date. En Cloud Shell:
--   bq query --use_legacy_sql=false --location=US --format=csv \
--     --project_id=prd-utpbi-data-operation \
--     < export_tlmk_calibracion_flat.sql > tlmk_calibracion_flat_2026-02-28.csv

SELECT
  f.process_date,
  f.fecha_descarga,
  f.hora_descarga,
  f.conversation_id,
  f.recording_id,
  f.cola_nombre,
  f.uri,
  f.tipificacion_prompt,
  f.tipificacion_final,
  ROUND(f.nota_ficha_completa_pct, 2) AS nota_ficha_sql,
  f.estado_ficha_completa AS estado_ficha_sql,
  ROUND(f.nota_calidad_comercial_pct, 2) AS nota_comercial_sql,
  f.estado_calidad_comercial AS estado_comercial_sql,
  ROUND(f.cobertura_ficha_pct, 2) AS cobertura_ficha_pct,
  ROUND(f.cobertura_comercial_pct, 2) AS cobertura_comercial_pct,
  f.estado_general_criticos,
  f.n_criterios,
  ROUND(f.nota_ficha_completa_pct_llm, 2) AS nota_ficha_llm,
  ROUND(f.nota_calidad_comercial_pct_llm, 2) AS nota_comercial_llm,
  f.estado_ficha_completa_llm,
  f.estado_calidad_comercial_llm,
  f.estado_general_criticos_llm,
  -- columnas vacías para llenar Calidad
  CAST(NULL AS FLOAT64) AS nota_ficha_humano,
  CAST(NULL AS STRING) AS estado_ficha_humano,
  CAST(NULL AS FLOAT64) AS nota_comercial_humano,
  CAST(NULL AS STRING) AS estado_comercial_humano,
  CAST(NULL AS STRING) AS criticos_humano,
  CAST(NULL AS STRING) AS acuerdo_tipificacion,  -- SI / NO / PARCIAL
  CAST(NULL AS STRING) AS comentarios_calidad
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_flat` AS f
WHERE f.process_date = DATE '2026-02-28'
ORDER BY f.tipificacion_prompt, f.conversation_id;
