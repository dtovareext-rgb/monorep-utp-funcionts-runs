-- Export calibración TLMK v1 — 22 criterios long (CSV)
--   bq query --use_legacy_sql=false --location=US --format=csv \
--     --project_id=prd-utpbi-data-operation \
--     < export_tlmk_calibracion_criterios.sql > tlmk_calibracion_criterios_2026-02-28.csv

SELECT
  c.process_date,
  c.conversation_id,
  c.recording_id,
  c.tipificacion_prompt,
  c.codigo,
  c.peso,
  c.cumplimiento AS cumplimiento_ia,
  c.es_critico,
  c.cita,
  c.hablante_tiempo,
  c.justificacion,
  c.fuente,
  CAST(NULL AS STRING) AS cumplimiento_humano,  -- CUMPLE / NO_CUMPLE / NO_APLICA / SIN_EVALUAR
  CAST(NULL AS STRING) AS acuerdo,              -- SI / NO
  CAST(NULL AS STRING) AS comentario_calidad
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_criterios` AS c
WHERE c.process_date = DATE '2026-02-28'
ORDER BY c.tipificacion_prompt, c.conversation_id, c.codigo;
