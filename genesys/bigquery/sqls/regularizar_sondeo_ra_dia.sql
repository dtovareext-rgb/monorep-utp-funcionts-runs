-- =============================================================================
-- Regularizar SONDEO→NA en RA para UN día (sin re-correr Gen IA)
-- Cambiar d0. Location: US
-- =============================================================================

DECLARE d0 DATE DEFAULT DATE '2026-11-30';

-- Preview
SELECT COUNT(*) AS n_a_regularizar
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_prd` AS e
JOIN `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_prompt_raw` AS p
  ON p.uri = e.uri
WHERE e.process_date = d0
  AND e.SONDEO = '0'
  AND (
    p.tipificacion = 'RA'
    OR STARTS_WITH(UPPER(IFNULL(p.cola_nombre, '')), 'RA_')
    OR REGEXP_CONTAINS(UPPER(IFNULL(p.cola_nombre, '')), r'\bRA\b')
  );

-- UPDATE
UPDATE `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_prd` AS e
SET
  e.SONDEO = 'NA',
  e.SONDEO_descripcion = CONCAT(
    '[REG_TRAMO2_RA] SONDEO no exigible en RA. ',
    IFNULL(e.SONDEO_descripcion, '')
  )
FROM `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_prompt_raw` AS p
WHERE p.uri = e.uri
  AND e.process_date = d0
  AND e.SONDEO = '0'
  AND (
    p.tipificacion = 'RA'
    OR STARTS_WITH(UPPER(IFNULL(p.cola_nombre, '')), 'RA_')
    OR REGEXP_CONTAINS(UPPER(IFNULL(p.cola_nombre, '')), r'\bRA\b')
  );

-- Validación
SELECT e.SONDEO, COUNT(*) AS n
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_prd` AS e
JOIN `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_prompt_raw` AS p
  ON p.uri = e.uri
WHERE e.process_date = d0
  AND (
    p.tipificacion = 'RA'
    OR STARTS_WITH(UPPER(IFNULL(p.cola_nombre, '')), 'RA_')
    OR REGEXP_CONTAINS(UPPER(IFNULL(p.cola_nombre, '')), r'\bRA\b')
  )
GROUP BY 1
ORDER BY 1;
