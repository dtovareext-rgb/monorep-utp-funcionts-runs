-- Validación post Gen IA + flatten (día piloto)

SELECT
  tipificacion,
  conversation_id,
  parse_ok,
  LENGTH(ml_generate_text_llm_result) AS result_chars,
  LENGTH(json_text) AS json_chars,
  REGEXP_CONTAINS(ml_generate_text_llm_result, r'(?i)VOZ|FICHA|Markdown|##') AS parece_markdown,
  REGEXP_CONTAINS(IFNULL(json_text, ''), r'"criterios"') AS tiene_criterios
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_raw`
WHERE process_date = DATE '2026-02-28'
ORDER BY tipificacion;

SELECT
  tipificacion_prompt,
  tipificacion_final,
  n_criterios,
  ROUND(nota_ficha_completa_pct, 2) AS nota_ficha_sql,
  estado_ficha_completa,
  ROUND(nota_calidad_comercial_pct, 2) AS nota_com_sql,
  estado_calidad_comercial,
  estado_general_criticos,
  ROUND(nota_ficha_completa_pct_llm, 2) AS nota_ficha_llm,
  ROUND(nota_calidad_comercial_pct_llm, 2) AS nota_com_llm
FROM `prd-utpbi-data-operation.adf_speech_analytics.hist_tlmk_calidad_v1_flat`
WHERE process_date = DATE '2026-02-28'
ORDER BY tipificacion_prompt;
