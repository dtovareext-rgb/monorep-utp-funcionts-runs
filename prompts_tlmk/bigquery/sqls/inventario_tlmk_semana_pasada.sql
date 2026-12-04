-- Inventario TLMK v1 — semana pasada (Lun 24/11 → Dom 30/11/2026)
-- Ajusta d0/d1 si el calendario de "semana pasada" es otro.

DECLARE d0 DATE DEFAULT DATE '2026-11-24';
DECLARE d1 DATE DEFAULT DATE '2026-11-30';

-- Audios con prompt TLMK listos
SELECT
  p.fecha_descarga,
  p.tipificacion,
  COUNT(*) AS n_prompt
FROM `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_prompt_raw` AS p
WHERE p.fecha_descarga BETWEEN d0 AND d1
  AND p.tipificacion IN ('Descalificado', 'RA', 'Se_inscribira')
GROUP BY 1, 2
ORDER BY 1, 2;

-- Legacy tipif (por si aún no corrió update TLMK)
SELECT
  p.fecha_descarga,
  p.tipificacion,
  COUNT(*) AS n
FROM `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_prompt_raw` AS p
WHERE p.fecha_descarga BETWEEN d0 AND d1
GROUP BY 1, 2
ORDER BY 1, 2;

-- Ya evaluados en hist TLMK
SELECT
  process_date,
  tipificacion,
  COUNT(*) AS n_raw,
  COUNTIF(parse_ok) AS n_parse_ok
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_raw`
WHERE process_date BETWEEN d0 AND d1
GROUP BY 1, 2
ORDER BY 1, 2;

SELECT
  tipificacion_prompt,
  COUNT(*) AS n_flat
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_flat`
WHERE process_date BETWEEN d0 AND d1
GROUP BY 1
ORDER BY 1;
