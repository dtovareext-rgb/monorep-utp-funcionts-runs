-- =============================================================================
-- Validación post-regularización Tramo 2 (21/09–02/10/2026)
-- Esperado: en RA, SONDEO='0' = 0; casi todo en 'NA'
-- =============================================================================

DECLARE d0 DATE DEFAULT DATE '2026-09-21';
DECLARE d1 DATE DEFAULT DATE '2026-10-02';

WITH ra AS (
  SELECT
    e.SONDEO,
    e.uri
  FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_prd` AS e
  JOIN `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_prompt_raw` AS p
    ON p.uri = e.uri
  WHERE e.process_date BETWEEN d0 AND d1
    AND (
      p.tipificacion = 'RA'
      OR STARTS_WITH(UPPER(IFNULL(p.cola_nombre, '')), 'RA_')
      OR REGEXP_CONTAINS(UPPER(IFNULL(p.cola_nombre, '')), r'\bRA\b')
    )
)
SELECT
  SONDEO,
  COUNT(*) AS n
FROM ra
GROUP BY 1
ORDER BY 1;

-- Restantes penalizados en RA (debe ser 0)
SELECT COUNT(*) AS n_ra_aun_sondeo_0
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_prd` AS e
JOIN `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_prompt_raw` AS p
  ON p.uri = e.uri
WHERE e.process_date BETWEEN d0 AND d1
  AND e.SONDEO = '0'
  AND (
    p.tipificacion = 'RA'
    OR STARTS_WITH(UPPER(IFNULL(p.cola_nombre, '')), 'RA_')
    OR REGEXP_CONTAINS(UPPER(IFNULL(p.cola_nombre, '')), r'\bRA\b')
  );
