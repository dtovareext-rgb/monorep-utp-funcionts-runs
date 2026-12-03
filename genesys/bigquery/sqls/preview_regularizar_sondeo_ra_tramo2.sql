-- =============================================================================
-- Preview only — NO escribe. Contar candidatos Tramo 2.
-- Location: US
-- =============================================================================

DECLARE d0 DATE DEFAULT DATE '2026-09-21';
DECLARE d1 DATE DEFAULT DATE '2026-10-02';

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
