-- ¿Se regeneraron las 3 filas?
SELECT
  tipificacion,
  conversation_id,
  parse_ok,
  LENGTH(ml_generate_text_llm_result) AS result_chars,
  load_ts,
  REGEXP_CONTAINS(ml_generate_text_llm_result, r'(?s)^\s*```json') AS empieza_con_fence_json,
  REGEXP_CONTAINS(ml_generate_text_llm_result, r'(?s)^\s*\{') AS empieza_con_llave,
  SUBSTR(ml_generate_text_llm_result, 1, 200) AS head,
  SUBSTR(ml_generate_text_llm_result, GREATEST(LENGTH(ml_generate_text_llm_result) - 400, 1)) AS tail
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_raw`
WHERE process_date = DATE '2026-02-28'
ORDER BY tipificacion;
