-- Ver cola de la respuesta: ¿llegó el fence ```json?
SELECT
  tipificacion,
  conversation_id,
  parse_ok,
  LENGTH(ml_generate_text_llm_result) AS result_chars,
  REGEXP_CONTAINS(ml_generate_text_llm_result, r'```json') AS tiene_fence_json,
  REGEXP_CONTAINS(ml_generate_text_llm_result, r'"schema_version"') AS tiene_schema,
  REGEXP_CONTAINS(ml_generate_text_llm_result, r'"criterios"') AS tiene_criterios_txt,
  -- últimos ~600 chars
  SUBSTR(ml_generate_text_llm_result, GREATEST(LENGTH(ml_generate_text_llm_result) - 599, 1)) AS tail
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_raw`
WHERE process_date = DATE '2026-02-28'
ORDER BY tipificacion;
