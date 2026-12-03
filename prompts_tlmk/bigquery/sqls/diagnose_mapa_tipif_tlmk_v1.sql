-- Diagnóstico mapa TLMK v1 (mismo CASE que sp_utpbi_genesys_update_prompt_tlmk_v1).
-- Solo lectura. Ajusta el intervalo si hace falta.

WITH base AS (
  SELECT
    cola_nombre,
    tipificacion,
    conclusion_nombres,
    CASE
      WHEN REGEXP_CONTAINS(UPPER(COALESCE(conclusion_nombres, '')), r'^DESCALIFIC')
        THEN 'Descalificado'
      WHEN REGEXP_CONTAINS(UPPER(COALESCE(conclusion_nombres, '')), r'EQUIVOCADO|NO EXISTE|FUERA DE SERVICIO')
        THEN 'Descalificado'
      WHEN REGEXP_CONTAINS(UPPER(COALESCE(conclusion_nombres, '')), r'SE\s*INSCRIB')
        THEN 'Se_inscribira'
      WHEN REGEXP_CONTAINS(UPPER(COALESCE(conclusion_nombres, '')), r'^RA\s*[:\-]')
        THEN 'RA'
      WHEN NULLIF(TRIM(conclusion_nombres), '') IS NULL
        OR UPPER(TRIM(conclusion_nombres)) = 'ININ-WRAP-UP-TIMEOUT'
        THEN NULL
      WHEN UPPER(TRIM(COALESCE(tipificacion, ''))) = 'RA'
        THEN 'RA'
      WHEN UPPER(TRIM(COALESCE(tipificacion, ''))) = 'DS'
        THEN 'Descalificado'
      WHEN UPPER(TRIM(COALESCE(tipificacion, ''))) = 'SI'
        THEN 'Se_inscribira'
      ELSE NULL
    END AS tipif_tlmk_v1
  FROM `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_descarga_crm_raw`
  WHERE fecha_descarga >= DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY)
)

-- Detalle (top combinaciones)
SELECT
  tipif_tlmk_v1,
  tipificacion,
  conclusion_nombres,
  cola_nombre,
  COUNT(*) AS n
FROM base
GROUP BY 1, 2, 3, 4
ORDER BY n DESC
LIMIT 300;
