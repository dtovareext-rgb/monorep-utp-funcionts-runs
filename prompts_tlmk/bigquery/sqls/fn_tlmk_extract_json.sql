-- Extrae el primer objeto JSON de un fence ```json ... ``` o del texto completo.
-- Uso: CREATE OR REPLACE + luego en flatten SP.

CREATE OR REPLACE FUNCTION `prd-utpbi-data-operation.adf_speech_analytics.fn_tlmk_extract_json`(p_text STRING)
RETURNS STRING
AS (
  -- Preferir fence ```json ... ``` (greedy dentro del fence). Fallback: desde primer '{'.
  CASE
    WHEN p_text IS NULL THEN NULL
    WHEN REGEXP_CONTAINS(p_text, r'(?s)```json\s*(\{.*\})\s*```')
      THEN REGEXP_EXTRACT(p_text, r'(?s)```json\s*(\{.*\})\s*```')
    WHEN REGEXP_CONTAINS(p_text, r'(?s)```\s*(\{.*\})\s*```')
      THEN REGEXP_EXTRACT(p_text, r'(?s)```\s*(\{.*\})\s*```')
    WHEN STRPOS(p_text, '{') > 0
      THEN SUBSTR(p_text, STRPOS(p_text, '{'))
    ELSE NULL
  END
);
