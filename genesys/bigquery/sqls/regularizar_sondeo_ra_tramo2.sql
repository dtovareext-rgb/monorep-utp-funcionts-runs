-- =============================================================================
-- Regularización Tramo 2: SONDEO → NA en RA (21/09–02/10/2026)
--
-- Nota diagnose B=703 usaba solo \bRA\b (cubre "Nacional RA", NO "RA_CENTRAL_*"
-- porque "_" es word-char). Aquí: tipif=RA OR cola RA_* OR \bRA\b
-- → equivale a F≈1233 del desglose (unión tipif∪cola corregida).
--
-- Location: US | Escribe hist PRD
-- =============================================================================

DECLARE d0 DATE DEFAULT DATE '2026-09-21';
DECLARE d1 DATE DEFAULT DATE '2026-10-02';

-- Preview
SELECT
  COUNT(*) AS n_a_regularizar,
  COUNTIF(p.tipificacion = 'RA') AS n_tipif_ra,
  COUNTIF(STARTS_WITH(UPPER(IFNULL(p.cola_nombre, '')), 'RA_')) AS n_cola_ra_underscore,
  COUNTIF(REGEXP_CONTAINS(UPPER(IFNULL(p.cola_nombre, '')), r'\bRA\b')) AS n_cola_ra_word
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
  AND e.process_date BETWEEN d0 AND d1
  AND e.SONDEO = '0'
  AND (
    p.tipificacion = 'RA'
    OR STARTS_WITH(UPPER(IFNULL(p.cola_nombre, '')), 'RA_')
    OR REGEXP_CONTAINS(UPPER(IFNULL(p.cola_nombre, '')), r'\bRA\b')
  );

-- Validación post: restantes SONDEO=0 en RA deberían ser 0
SELECT
  e.SONDEO,
  COUNT(*) AS n
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_prd` AS e
JOIN `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_prompt_raw` AS p
  ON p.uri = e.uri
WHERE e.process_date BETWEEN d0 AND d1
  AND (
    p.tipificacion = 'RA'
    OR STARTS_WITH(UPPER(IFNULL(p.cola_nombre, '')), 'RA_')
    OR REGEXP_CONTAINS(UPPER(IFNULL(p.cola_nombre, '')), r'\bRA\b')
  )
GROUP BY 1
ORDER BY 1;
