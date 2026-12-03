-- =============================================================================
-- SP piloto: arma prompt TLMK v1 (Voz) por wrapup CRM, sin cmr_rango.
-- NO reemplaza sp_utpbi_genesys_update_prompt (legacy RA/DS-SI + rango).
--
-- Hallazgo Paso 1 (muestra 30d): tipificacion CRM solo trae RA/DS/SI y a menudo
-- no cuadra con el wrapup (ej. SI + "Descalificado:…"). Fuente primaria =
-- conclusion_nombres. tipificacion = fallback si wrapup vacío/TIMEOUT.
-- NO forzar por cola RA (mezclaba TIMEOUT y Descalificado → RA).
--
-- Mapa → prompt (cmr_rango='NA'):
--   conclusion "Descalificado:…" / Equivocado…     → Descalificado
--   conclusion "Se inscribira…"                    → Se_inscribira
--   conclusion "RA:…"                              → RA
--   TIMEOUT / vacío                                → NULL (fuera de v1; sin fallback)
--   wrapup no tipif + tipificacion RA|DS|SI        → RA|Descalificado|Se_inscribira
--   resto                                          → NULL (fuera de v1)
--
-- Deploy (dataset raw_genesys_audios = multi-región US):
--   bq query --use_legacy_sql=false --location=US \
--     --project_id=prd-utpbi-data-operation \
--     < sp_utpbi_genesys_update_prompt_tlmk_v1.sql
-- =============================================================================

CREATE OR REPLACE PROCEDURE `prd-utpbi-data-operation.raw_genesys_audios.sp_utpbi_genesys_update_prompt_tlmk_v1`(
  p_fecha_descarga_ini DATE,
  p_fecha_descarga_fin DATE
)
BEGIN

  UPDATE `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_prompt_raw` AS t
  SET t.prompt = v.prompt,
      t.tipificacion = v.tipificacion_tlmk
  FROM (
    SELECT
      ag.fecha_descarga,
      ag.hora_descarga,
      ag.conversation_id,
      ag.recording_id,
      ag.cola_nombre,
      ti.tipificacion AS tipificacion_tlmk,
      TRIM(CONCAT(
        COALESCE(ti.instrucciones, '\n\n\n'),
        COALESCE(
          (SELECT REPLACE(REPLACE(documento_txt, '+', ' '), '*', ' ')
           FROM `prd-utpbi-data-operation.raw_genesys_audios.detalle_carreras_raw`
           WHERE flg_transversar = 'S'),
          ' '
        ),
        '\n\n\n',
        COALESCE(dc.documento_txt, ' ')
        -- TLMK v1 define su propio formato Markdown de salida; no concatenar OUTPUT legacy *_marcacion
      )) AS prompt
    FROM `prd-utpbi-data-operation.raw_genesys_audios.genesys_audios_descarga_crm_raw` AS ag
    LEFT JOIN `prd-utpbi-data-operation.raw_genesys_audios.carrera_homologacion_raw` AS ch
      ON ch.carrera_crm = ag.crm_producto_carrera
    LEFT JOIN `prd-utpbi-data-operation.raw_genesys_audios.detalle_carreras_raw` AS dc
      ON dc.carrera = ch.carrera_configuracion
    LEFT JOIN `prd-utpbi-data-operation.raw_genesys_audios.utp_pront_instruccions` AS ti
      ON ti.tipificacion = CASE
        -- 1) Wrapup detallado (fuente primaria)
        WHEN REGEXP_CONTAINS(UPPER(COALESCE(ag.conclusion_nombres, '')), r'^DESCALIFIC')
          THEN 'Descalificado'
        WHEN REGEXP_CONTAINS(UPPER(COALESCE(ag.conclusion_nombres, '')), r'EQUIVOCADO|NO EXISTE|FUERA DE SERVICIO')
          THEN 'Descalificado'
        WHEN REGEXP_CONTAINS(UPPER(COALESCE(ag.conclusion_nombres, '')), r'SE\s*INSCRIB')
          THEN 'Se_inscribira'
        WHEN REGEXP_CONTAINS(UPPER(COALESCE(ag.conclusion_nombres, '')), r'^RA\s*[:\-]')
          THEN 'RA'
        -- 2) Sin wrapup usable → fuera de v1 (no usar tipificacion=SI en TIMEOUT)
        WHEN NULLIF(TRIM(ag.conclusion_nombres), '') IS NULL
          OR UPPER(TRIM(ag.conclusion_nombres)) = 'ININ-WRAP-UP-TIMEOUT'
          THEN NULL
        -- 3) Wrapup “otro” + tipificacion corta RA|DS|SI
        WHEN UPPER(TRIM(COALESCE(ag.tipificacion, ''))) = 'RA'
          THEN 'RA'
        WHEN UPPER(TRIM(COALESCE(ag.tipificacion, ''))) = 'DS'
          THEN 'Descalificado'
        WHEN UPPER(TRIM(COALESCE(ag.tipificacion, ''))) = 'SI'
          THEN 'Se_inscribira'
        ELSE NULL
      END
     AND ti.cmr_rango = 'NA'
    WHERE ag.fecha_descarga BETWEEN p_fecha_descarga_ini AND p_fecha_descarga_fin
      AND ti.tipificacion IS NOT NULL
  ) AS v
  WHERE t.fecha_descarga = v.fecha_descarga
    AND t.hora_descarga = v.hora_descarga
    AND t.conversation_id = v.conversation_id
    AND t.recording_id = v.recording_id;

END;
