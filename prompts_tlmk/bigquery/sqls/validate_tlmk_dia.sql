-- Resumen post SP de día / calibración
SELECT
  tipificacion,
  COUNT(*) AS n,
  COUNTIF(parse_ok) AS n_parse_ok,
  ROUND(COUNTIF(parse_ok) / COUNT(*) * 100, 1) AS pct_parse_ok
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_raw`
WHERE process_date = DATE '2026-02-28'  -- ajustar
GROUP BY 1
ORDER BY 1;

SELECT
  tipificacion_prompt,
  COUNT(*) AS n,
  AVG(n_criterios) AS avg_criterios,
  ROUND(AVG(nota_ficha_completa_pct), 1) AS avg_ficha,
  ROUND(AVG(nota_calidad_comercial_pct), 1) AS avg_com,
  COUNTIF(estado_general_criticos = 'REVISION_CRITICA') AS n_criticos
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_flat`
WHERE process_date = DATE '2026-02-28'  -- ajustar
GROUP BY 1
ORDER BY 1;
