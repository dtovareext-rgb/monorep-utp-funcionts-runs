-- Plantilla: recalcula notas TLMK desde hist_tlmk_calidad_v1_criterios (fuente de verdad).
-- Ejecutar tras flatten de criterios. Umbrales: ficha ≥70; comercial >60.

WITH scored AS (
  SELECT
    process_date,
    conversation_id,
    recording_id,
    -- Ficha
    SAFE_DIVIDE(
      SUM(IF(cumplimiento = 'CUMPLE', peso, 0)),
      NULLIF(SUM(IF(cumplimiento IN ('CUMPLE', 'NO_CUMPLE'), peso, 0)), 0)
    ) * 100 AS nota_ficha_completa_pct,
    SAFE_DIVIDE(
      SUM(IF(cumplimiento IN ('CUMPLE', 'NO_CUMPLE'), peso, 0)),
      NULLIF(SUM(IF(cumplimiento != 'NO_APLICA', peso, 0)), 0)
    ) * 100 AS cobertura_ficha_pct,
    -- Comercial (COM-01..06)
    SAFE_DIVIDE(
      SUM(IF(STARTS_WITH(codigo, 'COM-') AND cumplimiento = 'CUMPLE', peso, 0)),
      NULLIF(SUM(IF(STARTS_WITH(codigo, 'COM-') AND cumplimiento IN ('CUMPLE', 'NO_CUMPLE'), peso, 0)), 0)
    ) * 100 AS nota_calidad_comercial_pct,
    SAFE_DIVIDE(
      SUM(IF(STARTS_WITH(codigo, 'COM-') AND cumplimiento IN ('CUMPLE', 'NO_CUMPLE'), peso, 0)),
      NULLIF(SUM(IF(STARTS_WITH(codigo, 'COM-') AND cumplimiento != 'NO_APLICA', peso, 0)), 0)
    ) * 100 AS cobertura_comercial_pct,
    LOGICAL_OR(
      codigo IN ('CUM-05', 'CUM-06', 'TRA-02', 'TRA-03')
      AND cumplimiento = 'NO_CUMPLE'
    ) AS hay_critico,
    COUNT(*) AS n_criterios
  FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_criterios`
  WHERE process_date = DATE '2026-02-28'  -- ajustar
  GROUP BY 1, 2, 3
)
SELECT
  *,
  CASE
    WHEN nota_ficha_completa_pct IS NULL THEN 'NO_CALCULABLE'
    WHEN nota_ficha_completa_pct >= 70 THEN 'APROBADO'
    ELSE 'DESAPROBADO'
  END AS estado_ficha_completa,
  CASE
    WHEN nota_calidad_comercial_pct IS NULL THEN 'NO_CALCULABLE'
    WHEN nota_calidad_comercial_pct > 60 THEN 'APROBADO'
    ELSE 'DESAPROBADO'
  END AS estado_calidad_comercial,
  IF(hay_critico, 'REVISION_CRITICA', 'OK') AS estado_general_criticos
FROM scored;
