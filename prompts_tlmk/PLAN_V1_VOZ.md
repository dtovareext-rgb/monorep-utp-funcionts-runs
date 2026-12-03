# TLMK v1 — Solo Voz Genesys

**Decisión de alcance:** v1 = canal **Voz** únicamente (3 prompts). Escrito / Prospección / Admisión = fases siguientes.

## Material listo

| Tipificación nueva | Archivo limpio | Chars ~ |
|---|---|---|
| Descalificado | `voz_v1/01_Voz_Descalificado.txt` | 30k |
| RA | `voz_v1/02_Voz_RA.txt` | 33k |
| Se inscribirá | `voz_v1/03_Voz_Se_inscribira.txt` | 30k |

Fuente DOCX: `prompts_tlmk/prompts_tlmk/01–03_Voz_*.docx`  
Pauta Excel: `Pauta Calidad TLMK.xlsx` (22 criterios EXP/COM/CUM/TRA).

## Diff vs pipeline actual

| | Hoy (`utp_pront_instruccions`) | Nueva pauta TLMK |
|---|---|---|
| Tipif | `RA` / `DS-SI` (+ `cmr_rango`) | `RA` / `Descalificado` / `Se_inscribirá` |
| Selector | cola → RA vs DS-SI **y** rango edad | tipificación CRM de la interacción (cola = contexto) |
| Criterios | atributos legacy (`saludo`, `rebate`, `*_marcacion` 0/1/NA) | 22 ítems EXP-01…TRA-03 con pesos |
| Salida | JSON estructurado + `OUTPUT` | **Markdown** (informe QA + tablas export) |
| Notas | score por atributo | 2 notas: Ficha (≥70%) y Comercial (>60%); críticos → REVISIÓN CRÍTICA |
| Edad | 4 prompts por rango | 1 prompt; reglas de menores embebidas (COM-02 laboral NA) |

## Mapa tipificación (validado muestra CRM)

Fuente primaria: **`conclusion_nombres`**. No usar solo `tipificacion` (`RA`/`DS`/`SI`) ni override por cola RA.

| CRM / conclusión observada | Prompt v1 | Nota |
|---|---|---|
| `RA:…` | `RA` | Wrapup real |
| `Descalificado:…` / Equivocado… | `Descalificado` | Antes caía en `DS-SI` |
| `Se inscribira…` | `Se_inscribira` | Antes caía en `DS-SI` |
| `ININ-WRAP-UP-TIMEOUT` / vacío | **fuera de v1** | Sin fallback SI/DS |
| Otras / sin mapear | fallback `tipificacion` o NULL | Confirmar con negocio |

`cmr_rango` deja de elegir prompt en v1 (sigue disponible como variable de entrada `[EDAD_ESTUDIANTE]`).

## Cableado técnico (orden)

1. **Carga BQ** — filas nuevas en `utp_pront_instruccions` (o tabla `utp_pront_instruccions_tlmk_v1`) con `tipificacion` ∈ {`RA`,`Descalificado`,`Se_inscribira`}, `cmr_rango='NA'`, `flg_transversal=N`.
2. **SP selector** — variante de `sp_utpbi_genesys_update_prompt` que joinea por tipificación CRM real (no solo cola RA), sin `cmr_rango`.
3. **OUTPUT** — no reusar `OUTPUT` legacy `*_marcacion`; o bien:
   - **Opción A (piloto rápido):** concatenar prompt TLMK solo y parsear Markdown a columnas analíticas (`NOTA_FICHA_*`, `NOTA_COMERCIAL_*`, 22 filas QA).
   - **Opción B (más limpia):** pedir JSON schema paralelo al Markdown (requiere editar prompts / acuerdo Calidad).
4. **Hist / vistas** — columnas nuevas; no romper hist legacy hasta cutover.
5. **Calibración** — muestra etiquetada Calidad (n por tipif) antes de prod.

## Riesgos

- Salida Markdown vs parser Gen IA actual → hay que adaptar post-proceso.
- `DS-SI` agrupa dos tipif nuevas; el mapa CRM debe ser inequívoco.
- Prompts ~30k tokens + ficha carrera + transcripción → revisar límite de contexto del modelo.
- No mezclar con SA-125 (extracción de hechos ≠ score calidad).

## Siguiente paso inmediato

Implementar **carga SQL de los 3 prompts Voz** + borrador de SP selector por tipificación (piloto sin cutover prod).
