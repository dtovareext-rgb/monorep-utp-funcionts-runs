# Diseño parser / hist TLMK v1 (Voz)

Estado: **opción B en curso** — apéndice JSON en `voz_v1` + UPSERT regenerado + DDL hist en repo.  
Pendiente ejecutar en PRD: re-UPSERT prompts, CREATE tablas/fn, SP Gen IA piloto.

## Contexto

- Pipeline actual (`sp_utpbi_do_ia_speech`): `AI.GENERATE_TABLE` → string → se interpreta como **JSON** `*_marcacion` → `hist_utp_gen_ia_results_*`.
- Prompts TLMK v1 piden **Markdown** (secciones 9.1–9.7): resumen, tipif, 2 notas, tabla 22 QA, coaching.
- Tabla export que ya pide el prompt (9.3):

| Columna | Uso |
|---|---|
| ID_INTERACCION | join |
| TIPIFICACION_FINAL | QA tipif |
| NOTA_FICHA_COMPLETA_PCT | score ficha ≥70 |
| ESTADO_FICHA_COMPLETA | APROBADO / DESAPROBADO / NO CALCULABLE |
| NOTA_CALIDAD_COMERCIAL_PCT | score COM >60 |
| ESTADO_CALIDAD_COMERCIAL | idem |
| COBERTURA_FICHA_PCT | |
| COBERTURA_COMERCIAL_PCT | |
| ESTADO_GENERAL_CRITICOS | OK / REVISIÓN CRÍTICA |

- 22 criterios EXP/COM/CUM/TRA; críticos: **CUM-05, CUM-06, TRA-02, TRA-03**.

## Opciones

### A — Markdown-only + parser regex/SQL
- Pros: no tocar textos de pauta.
- Contras: tablas MD inestables (pipes, headers, variantes); frágil en BQ; alto costo de mantenimiento.
- Veredicto: **no** como camino principal.

### B — JSON schema paralelo (recomendado)
- El informe MD sigue para Calidad/humano.
- Al final del prompt (o `output_schema` de `AI.GENERATE_TABLE`) se exige un **bloque máquina** estable:

```json
{
  "id_interaccion": "...",
  "tipificacion_final": "Descalificado|RA|Se_inscribira",
  "nota_ficha_completa_pct": 0.0,
  "estado_ficha_completa": "APROBADO|DESAPROBADO|NO_CALCULABLE",
  "nota_calidad_comercial_pct": 0.0,
  "estado_calidad_comercial": "APROBADO|DESAPROBADO|NO_CALCULABLE",
  "cobertura_ficha_pct": 0.0,
  "cobertura_comercial_pct": 0.0,
  "estado_general_criticos": "OK|REVISION_CRITICA",
  "criterios": [
    {
      "codigo": "EXP-01",
      "peso": 0.02,
      "cumplimiento": "CUMPLE|NO_CUMPLE|NO_APLICA|SIN_EVALUAR",
      "cita": "...",
      "justificacion": "..."
    }
  ],
  "informe_markdown": "..."
}
```

- Pros: encaja con el patrón actual `JSON_VALUE`; calibrable; Zoho/Excel directo.
- Contras: hay que **añadir** al prompt un apéndice “BLOQUE JSON OBLIGATORIO” (sin quitar el MD de §9).
- Veredicto: **sí**.

### C — Solo `output_schema` columnar en GENERATE_TABLE
- Muchas columnas (22×cumplimiento + notas) → schema enorme / poco flexible para citas largas.
- Útil como complemento mínimo (solo KPIs) si el JSON completo falla; no reemplaza B.

## Arquitectura propuesta (B)

```
genesys_audios_prompt_raw (tipif TLMK v1, ya OK)
        │
        ▼
sp_utpbi_do_ia_speech_tlmk_v1   ← SP NUEVO (no tocar legacy)
  AI.GENERATE_TABLE
    tipificacion IN (Descalificado, RA, Se_inscribira)
    output: STRING (JSON) o schema híbrido
        │
        ▼
hist_tlmk_calidad_v1_raw        ← JSON crudo + meta
        │
        ▼
fn / SP flatten
  1) parse KPIs cabecera
  2) UNNEST 22 criterios
  3) RECALCULAR notas en SQL (fuente de verdad aritmética)
  4) críticos = NO_CUMPLE en CUM-05/06/TRA-02/03
        │
        ▼
hist_tlmk_calidad_v1_flat       ← columnas Zoho / Calidad
(+ opcional hist_tlmk_calidad_v1_criterios long)
```

### Regla de oro: recalcular en SQL
No confiar en la aritmética del modelo. Pesos oficiales:

| Código | Peso |
|---|---|
| EXP-01..06 | 0.02, 0.04, 0.03, 0.03, 0.05, 0.03 |
| COM-01..06 | 0.10, 0.06, 0.08, 0.06, 0.12, 0.08 |
| CUM-01..07 | 0.05, 0.05, 0.03, 0.03, 0.01, 0.01, 0.02 |
| TRA-01..03 | 0.04, 0.04, 0.02 |

Fórmulas = las del prompt §5.1. LLM aporta cumplimiento + evidencia; SQL aporta %.

### Aislamiento
- **No** escribir en `hist_utp_gen_ia_results_*` legacy.
- SP Gen IA TLMK solo filtra tipif v1 / día piloto.
- Legacy `RA`/`DS-SI` + `cmr_rango` sigue intacto.

## Orden de implementación

1. ~~**Apéndice JSON** en los 3 `voz_v1/*.txt` + regenerar UPSERT.~~ (`APENDICE_JSON_MAQUINA.txt` §11)
2. ~~DDL hist~~ `bigquery/tables/hist_tlmk_calidad_v1.sql` + `fn_tlmk_extract_json.sql` + `recalc_tlmk_notas_from_criterios.sql`
3. **PRD ahora:** re-UPSERT prompts → CREATE tablas/fn → (luego) SP Gen IA piloto
4. Flatten + recalc pesos/críticos (plantilla SQL lista).
5. Piloto 3 muestras conocidas → revisar MD humano + flat.
6. Calibración Calidad → cutover parcial.

## Decisión pendiente (negocio/técnico)

- ¿El bloque JSON va **además** del Markdown §9 (recomendado) o lo sustituye para máquina?
- ¿`Equivocado…` queda en Descalificado para scoring? (hoy sí en el SP selector)
- ¿Correr Gen IA solo sobre subset tipif v1 del día o cola whitelist?

## Fuera de v1 parser
Escrito / Prospección / Admisión; cutover de `sp_utpbi_do_ia_speech` legacy.
