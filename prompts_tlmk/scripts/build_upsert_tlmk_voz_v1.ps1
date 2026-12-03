$ErrorActionPreference = 'Stop'

function Escape-BqTriple([string]$text) {
  return $text.Replace("'''", "\'\'\'")
}

$src = Join-Path $PSScriptRoot '..\voz_v1' | Resolve-Path
$outDir = Join-Path $PSScriptRoot '..\bigquery'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$outSql = Join-Path $outDir 'upsert_utp_pront_instruccions_tlmk_voz_v1.sql'

$map = @(
  @{ file = '01_Voz_Descalificado.txt'; tip = 'Descalificado'; rango = 'NA' }
  @{ file = '02_Voz_RA.txt'; tip = 'RA'; rango = 'NA' }
  @{ file = '03_Voz_Se_inscribira.txt'; tip = 'Se_inscribira'; rango = 'NA' }
)

$header = @'
-- =============================================================================
-- UPSERT prompts TLMK v1 Voz → utp_pront_instruccions
-- tipificacion ∈ {Descalificado, RA, Se_inscribira} con cmr_rango='NA'
-- (filas RA/DS-SI por rango de edad NO se tocan; el SP legacy sigue intacto)
--
-- Cloud Shell:
--   bq query --use_legacy_sql=false --location=US \
--     --project_id=prd-utpbi-data-operation \
--     < upsert_utp_pront_instruccions_tlmk_voz_v1.sql
-- =============================================================================

'@

$parts = New-Object System.Collections.Generic.List[string]
$parts.Add($header)

foreach ($m in $map) {
  $path = Join-Path $src $m.file
  if (-not (Test-Path $path)) { throw "Missing $path" }
  $text = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
  $lit = "'''" + (Escape-BqTriple $text) + "'''"
  $block = @"
-- $($m.file) → tipificacion=$($m.tip) cmr_rango=$($m.rango)
MERGE ``prd-utpbi-data-operation.raw_genesys_audios.utp_pront_instruccions`` T
USING (
  SELECT
    '$($m.tip)' AS tipificacion,
    '$($m.rango)' AS cmr_rango,
    $lit AS instrucciones,
    'N' AS flg_transversal
) S
ON T.tipificacion = S.tipificacion AND T.cmr_rango = S.cmr_rango
WHEN MATCHED THEN
  UPDATE SET instrucciones = S.instrucciones, flg_transversal = S.flg_transversal
WHEN NOT MATCHED THEN
  INSERT (tipificacion, cmr_rango, instrucciones, flg_transversal)
  VALUES (S.tipificacion, S.cmr_rango, S.instrucciones, S.flg_transversal);

"@
  # Fix double-backtick escaping used to survive here-string: collapse to single backtick for BQ
  $block = $block.Replace('``', '`')
  $parts.Add($block)
  Write-Host "packed $($m.file) tip=$($m.tip) chars=$($text.Length)"
}

[IO.File]::WriteAllText($outSql, ($parts -join "`n"), [Text.UTF8Encoding]::new($false))
Write-Host "Wrote $outSql size=$((Get-Item $outSql).Length)"
