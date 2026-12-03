-- Afinar candidatos vs reporte 696 (tramo 2026-09-21..2026-10-02)
DECLARE d0 DATE DEFAULT DATE '2026-09-21';
DECLARE d1 DATE DEFAULT DATE '2026-10-02';

WITH base AS (
  SELECT
    e.SONDEO,
    p.tipificacion,
    p.cola_nombre,
    r.motivacion_marcacion,
    r.identifica_campus_marcacion,
    r.sondeo_interes_marcacion,
    (p.tipificacion = 'RA') AS is_tipif_ra,
    REGEXP_CONTAINS(UPPER(IFNULL(p.cola_nombre, '')), r'\bRA\b') AS is_cola_ra,
    REGEXP_CONTAINS(
      UPPER(CONCAT(
        IFNULL(e.SONDEO_descripcion, ''), ' ',
        IFNULL(r.motivacion_descripcion, ''), ' ',
        IFNULL(r.sondeo_interes_descripcion, '')
      )),
      r'BUZ[OÓ]N|VOICEMAIL|NO CONTEST|SIN RESPUESTA|TIMBRADO|IVR|SIN CONTACTO|CASILLA|MENSAJE DE VOZ'
    ) AS flag_sin_contacto_txt
  FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_prd` e
  LEFT JOIN `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_raw` r
    ON r.uri = e.uri AND r.process_date = e.process_date
  LEFT JOIN `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_prompt_raw` p
    ON p.uri = e.uri
  WHERE e.process_date BETWEEN d0 AND d1
    AND e.SONDEO = '0'
)
SELECT 'A tipif=RA' AS regla, COUNT(*) AS n FROM base WHERE is_tipif_ra
UNION ALL
SELECT 'B cola RA (cualquier tipif)', COUNT(*) FROM base WHERE is_cola_ra
UNION ALL
SELECT 'C cola RA y tipif=RA', COUNT(*) FROM base WHERE is_cola_ra AND is_tipif_ra
UNION ALL
SELECT 'D cola RA y tipif=DS-SI', COUNT(*) FROM base WHERE is_cola_ra AND tipificacion = 'DS-SI'
UNION ALL
SELECT 'E tipif=RA y componentes NA/NA/0', COUNT(*)
FROM base
WHERE is_tipif_ra
  AND IFNULL(motivacion_marcacion, 'NA') = 'NA'
  AND IFNULL(identifica_campus_marcacion, 'NA') = 'NA'
  AND sondeo_interes_marcacion = '0'
UNION ALL
SELECT 'F tipif=RA o (cola RA) — actual diagnose', COUNT(*)
FROM base WHERE is_tipif_ra OR is_cola_ra
UNION ALL
SELECT 'G sin_contacto_txt (no RA)', COUNT(*)
FROM base WHERE flag_sin_contacto_txt AND NOT is_tipif_ra AND NOT is_cola_ra
UNION ALL
SELECT 'H tipif=RA + sin_contacto', COUNT(*)
FROM base WHERE is_tipif_ra AND flag_sin_contacto_txt
ORDER BY regla;
