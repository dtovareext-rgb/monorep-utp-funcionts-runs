-- Export calibración TLMK v1 — 22 criterios long (CSV)
-- Semana 2026-11-24 → 2026-11-30 (mismas llamadas que flat_100_semana).
--   bq query --use_legacy_sql=false --location=US --format=csv \
--     --project_id=prd-utpbi-data-operation \
--     < export_tlmk_calibracion_criterios.sql > tlmk_calibracion_criterios_2026-11-24_30.csv

DECLARE d0 DATE DEFAULT DATE '2026-11-24';
DECLARE d1 DATE DEFAULT DATE '2026-11-30';
DECLARE n_por_tipif INT64 DEFAULT 34;

WITH ranked AS (
  SELECT
    f.conversation_id,
    f.tipificacion_prompt,
    ROW_NUMBER() OVER (
      PARTITION BY f.tipificacion_prompt
      ORDER BY f.process_date, f.hora_descarga, f.conversation_id
    ) AS rn
  FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_flat` AS f
  WHERE f.process_date BETWEEN d0 AND d1
    AND f.tipificacion_prompt IN ('Descalificado', 'RA', 'Se_inscribira')
),
muestra AS (
  SELECT conversation_id
  FROM ranked
  WHERE rn <= n_por_tipif
  LIMIT 100
)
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
INNER JOIN muestra AS m USING (conversation_id)
WHERE c.process_date BETWEEN d0 AND d1
ORDER BY c.tipificacion_prompt, c.conversation_id, c.codigo;
