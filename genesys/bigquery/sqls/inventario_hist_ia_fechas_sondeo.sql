-- Inventario: dónde hay hist IA + SONDEO (para ubicar tramo 21/09–02/10)
-- Location: US

-- 1) Rango global de process_date en PRD
SELECT
  MIN(process_date) AS min_process_date,
  MAX(process_date) AS max_process_date,
  COUNT(*) AS n_total
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_prd`;

-- 2) Conteos por mes (últimos ~18 meses)
SELECT
  DATE_TRUNC(process_date, MONTH) AS mes,
  COUNT(*) AS n_eval,
  COUNTIF(SONDEO = '0') AS n_sondeo_0,
  COUNTIF(SONDEO = '1') AS n_sondeo_1
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_prd`
WHERE process_date >= DATE '2024-01-01'
GROUP BY 1
ORDER BY 1 DESC;

-- 3) Probar tramos 21/09–02/10 en 2024 y 2025
SELECT
  '2024-09-21..2024-10-02' AS tramo,
  COUNT(*) AS n_eval,
  COUNTIF(SONDEO = '0') AS n_sondeo_0
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_prd`
WHERE process_date BETWEEN DATE '2024-09-21' AND DATE '2024-10-02'
UNION ALL
SELECT
  '2025-09-21..2025-10-02',
  COUNT(*),
  COUNTIF(SONDEO = '0')
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_prd`
WHERE process_date BETWEEN DATE '2025-09-21' AND DATE '2025-10-02';

-- 4) ¿El reporte usa fecha_descarga CRM en vez de process_date?
SELECT
  'crm+prd 2025-09-21..2025-10-02' AS tramo,
  COUNT(*) AS n
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_prd` e
JOIN `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_descarga_crm_raw` c
  ON c.gcs_audio_path = e.uri
WHERE c.fecha_descarga BETWEEN DATE '2025-09-21' AND DATE '2025-10-02'
UNION ALL
SELECT
  'crm+prd 2024-09-21..2024-10-02',
  COUNT(*)
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_utp_gen_ia_results_process_data_prd` e
JOIN `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_descarga_crm_raw` c
  ON c.gcs_audio_path = e.uri
WHERE c.fecha_descarga BETWEEN DATE '2024-09-21' AND DATE '2024-10-02';
