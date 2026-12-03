-- 1 muestra por tipif TLMK v1 (día piloto). Solo lectura.
-- Ajusta fecha si el CALL fue otro día.

WITH ranked AS (
  SELECT
    p.fecha_descarga,
    p.hora_descarga,
    p.conversation_id,
    p.recording_id,
    p.tipificacion,
    c.cola_nombre,
    c.tipificacion AS tipificacion_crm,
    c.conclusion_nombres,
    LENGTH(p.prompt) AS prompt_chars,
    p.prompt,
    ROW_NUMBER() OVER (
      PARTITION BY p.tipificacion
      ORDER BY p.hora_descarga, p.conversation_id
    ) AS rn
  FROM `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_prompt_raw` AS p
  LEFT JOIN `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_descarga_crm_raw` AS c
    ON c.fecha_descarga = p.fecha_descarga
   AND c.hora_descarga = p.hora_descarga
   AND c.conversation_id = p.conversation_id
   AND c.recording_id = p.recording_id
  WHERE p.fecha_descarga = DATE '2026-02-28'
    AND p.tipificacion IN ('Descalificado', 'RA', 'Se_inscribira')
)
SELECT
  tipificacion,
  conversation_id,
  recording_id,
  cola_nombre,
  tipificacion_crm,
  conclusion_nombres,
  prompt_chars,
  -- preview: cabecera del prompt TLMK
  SUBSTR(prompt, 1, 800) AS prompt_head,
  -- confirma que no quedó OUTPUT legacy *_marcacion
  REGEXP_CONTAINS(prompt, r'_marcacion') AS tiene_marcacion_legacy
FROM ranked
WHERE rn = 1
ORDER BY tipificacion;
