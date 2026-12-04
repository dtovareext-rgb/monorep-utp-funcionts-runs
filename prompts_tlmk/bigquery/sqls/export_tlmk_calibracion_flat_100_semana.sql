-- Export calibración: hasta 100 llamadas estratificadas (~33–34 / tipif)
-- Semana 2026-11-24 → 2026-11-30. Requiere hist_tlmk flat cargado.

DECLARE d0 DATE DEFAULT DATE '2026-11-24';
DECLARE d1 DATE DEFAULT DATE '2026-11-30';
DECLARE n_por_tipif INT64 DEFAULT 34;

WITH ranked AS (
  SELECT
    f.*,
    ROW_NUMBER() OVER (
      PARTITION BY f.tipificacion_prompt
      ORDER BY f.process_date, f.hora_descarga, f.conversation_id
    ) AS rn
  FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_flat` AS f
  WHERE f.process_date BETWEEN d0 AND d1
    AND f.tipificacion_prompt IN ('Descalificado', 'RA', 'Se_inscribira')
)
SELECT
  process_date,
  fecha_descarga,
  hora_descarga,
  conversation_id,
  recording_id,
  cola_nombre,
  uri,
  tipificacion_prompt,
  tipificacion_final,
  ROUND(nota_ficha_completa_pct, 2) AS nota_ficha_sql,
  estado_ficha_completa AS estado_ficha_sql,
  ROUND(nota_calidad_comercial_pct, 2) AS nota_comercial_sql,
  estado_calidad_comercial AS estado_comercial_sql,
  ROUND(cobertura_ficha_pct, 2) AS cobertura_ficha_pct,
  ROUND(cobertura_comercial_pct, 2) AS cobertura_comercial_pct,
  estado_general_criticos,
  n_criterios,
  ROUND(nota_ficha_completa_pct_llm, 2) AS nota_ficha_llm,
  ROUND(nota_calidad_comercial_pct_llm, 2) AS nota_comercial_llm,
  estado_ficha_completa_llm,
  estado_calidad_comercial_llm,
  estado_general_criticos_llm,
  CAST(NULL AS FLOAT64) AS nota_ficha_humano,
  CAST(NULL AS STRING) AS estado_ficha_humano,
  CAST(NULL AS FLOAT64) AS nota_comercial_humano,
  CAST(NULL AS STRING) AS estado_comercial_humano,
  CAST(NULL AS STRING) AS criticos_humano,
  CAST(NULL AS STRING) AS acuerdo_tipificacion,
  CAST(NULL AS STRING) AS comentarios_calidad
FROM ranked
WHERE rn <= n_por_tipif
ORDER BY tipificacion_prompt, process_date, conversation_id
LIMIT 100;
