# PowerShell runner for v3 — robust profiling pickup (profile.json OR prof_*.json)
$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$duckdb  = "C:\Users\Kevin Bell\Downloads\duckdb_cli-windows-amd64\duckdb.exe"
$script  = "C:\Users\Kevin Bell\Downloads\m2_duckdb_v3.sql"
$workDir = "C:\duck_work"
$profile = Join-Path $workDir "profile.json"

if (!(Test-Path $workDir)) { New-Item -ItemType Directory -Path $workDir | Out-Null }
# Don't delete prof_*.json if the SQL writes per-query files; just clear the legacy combined file
if (Test-Path $profile) { Remove-Item $profile -Force }

# ---- run SQL (capture stdout+stderr so we see errors) ----
& $duckdb -c ".read '$script'" 2>&1 | Out-Host

Write-Host ""
Write-Host "=== Total times (six entries expected) ==="

# Preferred: pick up per-query JSON files (A..F). Fallback to combined profile.json.
$profFiles = Get-ChildItem -Path $workDir -Filter "prof_*.json" -ErrorAction SilentlyContinue | Sort-Object Name
if (-not $profFiles -and (Test-Path $profile)) {
  $profFiles = ,(Get-Item $profile) # singleton array
}

# Label map (used when A..F files exist)
$labelByFile = @{
  "prof_A.json" = "A) CSV: select *"
  "prof_B.json" = "B) CSV: count(*)"
  "prof_C.json" = "C) CSV: count Chrome"
  "prof_D.json" = "D) TABLE: select *"
  "prof_E.json" = "E) TABLE: count(*)"
  "prof_F.json" = "F) TABLE: count Chrome"
}

# Extract time from each file:
$rows = foreach ($pf in $profFiles) {
  $raw = Get-Content -LiteralPath $pf.FullName -Raw -ErrorAction SilentlyContinue
  if (-not $raw) {
    [pscustomobject]@{ Query = $labelByFile[$pf.Name]; TotalTimeSeconds = $null; File = $pf.Name }
    continue
  }

  # Try JSON first (file may be a single JSON object or JSONL)
  $secs = $null
  $objects = @()
  try {
    $tryObj = $raw | ConvertFrom-Json -ErrorAction Stop
    if ($tryObj -is [System.Collections.IEnumerable]) { $objects = $tryObj } else { $objects = @($tryObj) }
  } catch {
    # JSON parse failed; we'll regex-scrape below
  }

  if ($objects.Count -gt 0) {
    foreach ($o in $objects) {
      if ($o -ne $null) {
        if ($o.PSObject.Properties.Name -contains 'latency')       { $secs = [double]$o.latency; break }
        elseif ($o.PSObject.Properties.Name -contains 'total_time') { $secs = [double]$o.total_time; break }
        elseif ($o.PSObject.Properties.Name -contains 'time')       { $secs = [double]$o.time; break }
      }
    }
  }

  # Fallback: scrape "Total time: 0.123s" from text
  if ($secs -eq $null) {
    $m = [regex]::Match($raw,'Total\s*time:\s*([0-9.]+)s','IgnoreCase')
    if ($m.Success) { $secs = [double]$m.Groups[1].Value }
  }

  # Pick a label
  $label = $labelByFile[$pf.Name]
  if (-not $label) {
    # If we only have profile.json, show a generic label
    $label = "Combined profile"
  }

  [pscustomobject]@{
    Query            = $label
    TotalTimeSeconds = $secs
    File             = $pf.Name
  }
}

if ($rows) {
  # If we accidentally picked up the combined profile.json, show any/all matches
  # and, if there are 6 per-query files, the labels will already be correct.
  $rows | Format-Table -Auto
} else {
  Write-Warning "No profiling files found. Expected prof_*.json or profile.json in $workDir"
}

Write-Host ""
if (Test-Path $profile) {
  Write-Host "Profile file (combined) at: $profile"
} else {
  Write-Host "Per-query profiles looked for at: $workDir\prof_A..F.json"
}
