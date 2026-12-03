# Tramo 2 — Penalizaciones `_Prospección_Sondeo` en RA / sin contacto

## Pedido
- Excluir **SONDEO** en colas/tipif **RA** (no penalizar).
- Marcar **sin contacto efectivo / buzón** como **no evaluables**.
- Validar ~**696** regs **2026-09-21 → 2026-10-02** y regularizar.
  (Hist PRD solo tiene data desde 2025-12-15; 2024/2025-09 no existen en tabla.)

## Diagnose (desglose 696)
| Regla | n |
|---|---|
| A tipif=RA | 647 |
| B cola RA (cualquier tipif) | **703** ≈ 696 |
| C cola RA y tipif=RA | 117 |
| D cola RA y tipif=DS-SI | 586 |
| E tipif=RA y NA/NA/0 | 143 |
| F tipif=RA ∪ cola RA | 1233 (sobreconteo por DS-SI en Nacional RA) |
| G/H sin_contacto_txt | 0 |

**Definición de regularización / SP:** tipif=`RA` **o** cola `RA_*` **o** `\bRA\b` → `SONDEO='NA'`.
- Diagnose B=703 ≈ 696 usaba solo `\bRA\b` (p.ej. `Nacional RA`).
- `RA_CENTRAL_*` no matchea `\bRA\b` (el `_` es word-char) → hay que usar `STARTS_WITH(..., 'RA_')`.
- Unión tipif∪cola corregida ≈ **F=1233** del desglose.

## Fix hacia adelante (`sp_utpbi_do_ia_speech`)
Agregado PRD:
1. tipif RA **o** cola `RA_*` **o** `\bRA\b` → `SONDEO = 'NA'`
2. algún componente `0` → `0`
3. los 3 componentes `NA` → `NA` (antes caían a `1`)
4. else `1`

Join a `genesys_audios_prompt_raw` (tipificacion + cola_nombre) en el INSERT a PRD.

## Artefactos
- `bigquery/sqls/diagnose_penalizacion_sondeo_ra_tramo2.sql`
- `bigquery/sqls/diagnose_sondeo_ra_desglose_696.sql`
- `bigquery/sqls/regularizar_sondeo_ra_tramo2.sql` ← preview + UPDATE + validación
- Patch en `bigquery/procedures/sp_utpbi_do_ia_speech.sql`

## Cloud Shell — orden recomendado

```bash
# 0) Subir artefactos al home de Cloud Shell (desde tu PC / Editor)
#    - preview_regularizar_sondeo_ra_tramo2.sql
#    - regularizar_sondeo_ra_tramo2.sql
#    - validate_sondeo_ra_tramo2.sql
#    - sp_utpbi_do_ia_speech.sql  (ya con CREATE OR REPLACE)

# 1) Preview (solo lectura)
bq query --use_legacy_sql=false --location=US \
  --project_id=prd-utpbi-data-operation \
  < ~/preview_regularizar_sondeo_ra_tramo2.sql

# 2) UPDATE + validación embebida
bq query --use_legacy_sql=false --location=US \
  --project_id=prd-utpbi-data-operation \
  < ~/regularizar_sondeo_ra_tramo2.sql

# 3) Validación explícita (n_ra_aun_sondeo_0 debe ser 0)
bq query --use_legacy_sql=false --location=US \
  --project_id=prd-utpbi-data-operation \
  < ~/validate_sondeo_ra_tramo2.sql

# 4) Redeploy SP hacia adelante
bq query --use_legacy_sql=false --location=US \
  --project_id=prd-utpbi-data-operation \
  < ~/sp_utpbi_do_ia_speech.sql

# 5) Confirmar last_altered
bq query --use_legacy_sql=false --location=US \
  --project_id=prd-utpbi-data-operation \
  "SELECT last_altered
   FROM \`prd-utpbi-data-operation.raw_genesys_audios.INFORMATION_SCHEMA.ROUTINES\`
   WHERE routine_name = 'sp_utpbi_do_ia_speech'"
```

## Hecho (2026-12-01)
- Regularizados **1233** regs tramo → `SONDEO='NA'`; `n_ra_aun_sondeo_0=0`.
- SP redeployed: `last_altered = 2026-12-01 19:14:41`.

## Pendiente
- Confirmar con Zoho/ops que `SONDEO='NA'` no rompe score `_Prospección_Sondeo`.
- sin_contacto/buzón: G/H = 0 en texto; reforzar vía prompt/componentes NA (regla 3 del agregado).
- Commit/PR del patch en repo cuando convenga.
