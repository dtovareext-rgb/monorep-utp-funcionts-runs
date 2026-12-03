-- =============================================================================
-- Tramo 2 — Penalizaciones SONDEO / Prospección en colas RA + sin contacto
-- Rango reportado: 21/09 → 02/10 (696 regs). Hist PRD desde 2025-12-15 → usar 2026.
-- Location: US | Solo lectura
-- =============================================================================

DECLARE d0 DATE DEFAULT DATE '2026-09-21';
DECLARE d1 DATE DEFAULT DATE '2026-10-02';

-- Universo: eval PRD + CRM (cola) + tipif prompt
CREATE TEMP TABLE tmp_sondeo_tramo2 AS
SELECT
  e.process_date,
  e.uri,
  e.SONDEO,
  e.SONDEO_descripcion,
  r.motivacion_marcacion,
  r.identifica_campus_marcacion,
  r.sondeo_interes_marcacion,
  p.tipificacion,
  p.cola_nombre,
  p.cmr_rango,
  c.conclusion_nombres,
  c.tipificacion AS tipificacion_crm,
  -- Heurísticas de “no evaluable”
  REGEXP_CONTAINS(
    UPPER(CONCAT(
      IFNULL(e.SONDEO_descripcion, ''), ' ',
      IFNULL(e.json_text, ''), ' ',
      IFNULL(r.motivacion_descripcion, ''), ' ',
      IFNULL(r.sondeo_interes_descripcion, '')
    )),
    r'BUZ[OÓ]N|VOICEMAIL|NO CONTEST|SIN RESPUESTA|TIMBRADO|IVR|SIN CONTACTO|NO HAY CONTACTO|NO EFECTIVO|CASILLA|MENSAJE DE VOZ'
  ) AS flag_sin_contacto_txt,
  CASE
    WHEN p.tipificacion = 'RA' THEN TRUE
    WHEN REGEXP_CONTAINS(UPPER(IFNULL(p.cola_nombre, '')), r'\bRA\b') THEN TRUE
    ELSE FALSE
  END AS flag_cola_o_tipif_ra
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_prd` AS e
LEFT JOIN `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_raw` AS r
  ON r.uri = e.uri
 AND r.process_date = e.process_date
LEFT JOIN `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_prompt_raw` AS p
  ON p.uri = e.uri
LEFT JOIN `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_descarga_crm_raw` AS c
  ON c.gcs_audio_path = e.uri
WHERE e.process_date BETWEEN d0 AND d1;

-- 1) Totales del tramo
SELECT
  COUNT(*) AS n_eval,
  COUNTIF(SONDEO = '0') AS n_sondeo_0,
  COUNTIF(SONDEO = '1') AS n_sondeo_1,
  COUNTIF(flag_cola_o_tipif_ra) AS n_ra,
  COUNTIF(flag_cola_o_tipif_ra AND SONDEO = '0') AS n_ra_sondeo_0,
  COUNTIF(flag_sin_contacto_txt) AS n_flag_sin_contacto,
  COUNTIF(flag_sin_contacto_txt AND SONDEO = '0') AS n_sin_contacto_sondeo_0
FROM tmp_sondeo_tramo2;

-- 2) Desglose RA penalizados en SONDEO (candidatos a regularizar)
SELECT
  tipificacion,
  cola_nombre,
  motivacion_marcacion,
  identifica_campus_marcacion,
  sondeo_interes_marcacion,
  COUNT(*) AS n
FROM tmp_sondeo_tramo2
WHERE flag_cola_o_tipif_ra
  AND SONDEO = '0'
GROUP BY 1, 2, 3, 4, 5
ORDER BY n DESC
LIMIT 100;

-- 3) Conteo tipo “reporte 696”: RA + SONDEO=0  OR  sin_contacto + SONDEO=0
SELECT
  COUNTIF(flag_cola_o_tipif_ra AND SONDEO = '0') AS n_ra_penalizado_sondeo,
  COUNTIF(flag_sin_contacto_txt AND SONDEO = '0' AND NOT flag_cola_o_tipif_ra) AS n_sin_contacto_no_ra_penalizado,
  COUNTIF(
    (flag_cola_o_tipif_ra AND SONDEO = '0')
    OR (flag_sin_contacto_txt AND SONDEO = '0')
  ) AS n_union_candidatos
FROM tmp_sondeo_tramo2;

-- 4) Muestra 30 URIs para revisión manual
SELECT
  process_date,
  tipificacion,
  cola_nombre,
  conclusion_nombres,
  SONDEO,
  motivacion_marcacion,
  identifica_campus_marcacion,
  sondeo_interes_marcacion,
  flag_cola_o_tipif_ra,
  flag_sin_contacto_txt,
  uri,
  SUBSTR(SONDEO_descripcion, 1, 300) AS sondeo_desc_head
FROM tmp_sondeo_tramo2
WHERE (flag_cola_o_tipif_ra AND SONDEO = '0')
   OR (flag_sin_contacto_txt AND SONDEO = '0')
ORDER BY process_date, uri
LIMIT 30;
