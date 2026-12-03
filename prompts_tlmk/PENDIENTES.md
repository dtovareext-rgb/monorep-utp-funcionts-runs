# Pendientes — Nuevas pautas de calidad TLMK (+ Admisión #3)

**Origen:** mail a Fabian / Dalia — implementar prompts de pautas Telemarketing y Admisión en Speech Analytics (criterios, pesos, reglas; probar puntuación, errores críticos, consistencia vs Calidad).

**Material en repo:** `prompts_tlmk/prompts_tlmk/` (9 DOCX + `Pauta Calidad TLMK.xlsx`).

**Estado global:** contenido + pipeline Gen IA listos; **no** plug-and-play.  
**Plan v1:** ver [`PLAN_V1_VOZ.md`](./PLAN_V1_VOZ.md). Textos limpios: `voz_v1/`.

---

## Hecho / disponible

- [x] 9 prompts DOCX: Voz / Escrito / Prospección × Descalificado / RA / Se_inscribirá
- [x] Excel pauta (pesos, críticos, guía, KPIs, mapa COPC)
- [x] Pipeline voz actual: `utp_pront_instruccions` → `genesys_audios_prompt_raw` → `sp_utpbi_do_ia_speech` → `hist_utp_gen_ia_results_*`
- [x] Pipeline Admisión (otra pauta): clasif / PECUF / PECNEG
- [x] SA-125 = extracción de hechos (no score de calidad)
- [x] **v1 alcance fijado = solo Voz** (3 tipif)
- [x] Extracción limpia DOCX Voz → `voz_v1/*.txt`
- [x] Diff vs prompts actuales + mapa tipif propuesto (`PLAN_V1_VOZ.md`)

---

## Pendientes técnicos (TLMK)

### 1. Diseño / mapeo
- [x] Mapa tipificaciones nuevas (`Descalificado`, `RA`, `Se inscribirá`) vs actuales (`RA`, `DS-SI` + `cmr_rango`) — propuesto en plan v1
- [x] Decisión: v1 solo **Voz Genesys**
- [x] Muestra CRM 30d: fuente primaria = `conclusion_nombres` (no `tipificacion` RA/DS/SI; timeout ≠ tipif)
- [x] CASE SP corregido (sin override por cola RA) + `bigquery/sqls/diagnose_mapa_tipif_tlmk_v1.sql`
- [ ] Re-validar mapa con diagnose SQL (esperar `Se_inscribira` > 0; TIMEOUT → NULL)
- [ ] Confirmar con negocio: `Equivocado…` → Descalificado; wrapups “otros” (examen/SAE/etc.)
- [ ] Relación con colas Speech del mail de colas (si aplica routing distinto)
- [ ] Escrito + Prospección: fases 2–3

### 2. Carga de prompts
- [x] Extraer texto de DOCX Voz → `.txt` versionados
- [x] UPSERT SQL de los 3 prompts → `bigquery/upsert_utp_pront_instruccions_tlmk_voz_v1.sql` (**ejecutado en PRD**)
- [x] Decisión salida: **JSON paralelo** (§11) + Markdown §9 (ver `DESIGN_PARSER_V1.md`)
- [x] Apéndice JSON en `voz_v1` + UPSERT regenerado en repo (**re-UPSERT PRD pendiente**)
- [x] SP nuevo piloto `bigquery/sp_utpbi_genesys_update_prompt_tlmk_v1.sql` (CASE wrapup; **desplegado en PRD**; no toca el SP legacy)

### 3. Scoring
- [x] DDL hist TLMK v1 (raw/flat/criterios) + fn extract JSON + plantilla recalc en repo
- [x] CREATE tablas/fn en PRD (usuario)
- [x] SP Gen IA piloto 3 muestras + flatten en repo (`sp_utpbi_do_ia_speech_tlmk_v1_piloto`, `sp_tlmk_calidad_v1_flatten`)
- [x] Deploy + CALL Gen IA piloto + flatten en PRD (**3/3 parse_ok, 22 criterios**; override JSON-first)
- [x] Validar parse_ok / 22 criterios / notas SQL vs LLM (SQL = fuente de verdad)
- [x] SP de día estratificado en repo: `sp_utpbi_do_ia_speech_tlmk_v1` (`p_max_por_tipif`)
- [x] Deploy + CALL SP de día (`2026-02-28`, ~10/tipif) → **100% parse_ok**, avg 22 criterios
- [ ] Calibración Calidad (humano vs flat)
- [ ] No mezclar con SA-125 / hist legacy

### 4. Calibración / QA
- [ ] Pedir a Calidad muestra etiquetada (n evaluaciones humanas por tipif)
- [ ] Correr piloto IA vs humano
- [ ] Ajustar prompt / post-reglas según gaps
- [ ] Criterio de “listo para prod” acordado con Calidad

### 5. Admisión (mismo mail → ticket #3)
- [ ] Material de prompts Admisión **no** está en `prompts_tlmk` — solicitar / ubicar
- [ ] Definir si reusa PECUF/PECNEG o pauta nueva
- [ ] Enlace explícito en tracking al ítem #3

### 6. Comunicación
- [ ] Respuesta de viabilidad + alcance v1 + dependencia de calibración
- [ ] ETA tentativo tras confirmar mapa CRM + muestra Calidad

---

## Orden sugerido de trabajo

1. ~~Confirmar alcance v1 = solo Voz (3 DOCX tipif).~~
2. ~~Diff DOCX Voz vs prompts actuales.~~
3. ~~Proponer mapa tipif + plan carga.~~
4. ~~Diagnose + UPSERT + deploy SP + CALL `2026-02-28` OK.~~
5. ~~Diseño B + apéndice JSON + DDL en repo.~~
6. ~~Piloto Gen IA 3 muestras OK (JSON-first + flatten).~~
7. ~~SP día estratificado en repo.~~ **Siguiente:** deploy/CALL día (10 por tipif) → calibración Calidad → prod gradual.
8. Escrito / Prospección / Admisión en fases siguientes.

---

## Notas

- Carpeta anidada: `prompts_tlmk/prompts_tlmk/` (renombrar/aplanar si estorba).
- Escrito TLMK probablemente toca stack OneMarketer, no solo Genesys voz.
- Prospección: confirmar colas/CRM reales antes de cablear.
- Los prompts nuevos piden salida **Markdown**, no el JSON `*_marcacion` legacy: el cutover de parseo es el mayor gap técnico.
