param (
    [string]$DaxModelPath = ".\DaxModel.json",
    [string]$LayoutPath = ".\Layout.json",
    [string]$OutputCsvPath = ".\unused_columns.csv"
)

if (-not (Test-Path $DaxModelPath)) { throw "DaxModel.json not found at: $DaxModelPath" }
if (-not (Test-Path $LayoutPath)) { throw "Layout.json not found at: $LayoutPath" }

# 1. Load DAX model metadata (extracted from .vpax)
$daxModel = Get-Content -Raw -Path $DaxModelPath | ConvertFrom-Json

$allColumns = New-Object System.Collections.Generic.List[PSObject]
foreach ($table in $daxModel.Tables) {
    foreach ($col in $table.Columns) {
        $allColumns.Add([PSCustomObject]@{
            Table             = $table.TableName
            Column            = $col.ColumnName
            FullName          = "$($table.TableName)[$($col.ColumnName)]"
            IsReferencedInDAX = $col.IsReferenced
            UsedInVisuals     = $false
            InMeasures        = $false
        })
    }
}

# 2. Load Power BI Report\Layout JSON (extracted from .pbix)
$layoutRaw = Get-Content -Raw -Encoding Unicode -Path $LayoutPath

# 3. Cross-reference columns across visuals and DAX measures
foreach ($col in $allColumns) {
    $colName = $col.Column

    $p1 = '\"Property\":\"' + $colName + '\"'
    $p2 = '"Property":"' + $colName + '"'
    $p3 = '.' + $colName + '\"'
    $p4 = '.' + $colName + '"'

    if ($layoutRaw.Contains($p1) -or $layoutRaw.Contains($p2) -or $layoutRaw.Contains($p3) -or $layoutRaw.Contains($p4)) {
        $col.UsedInVisuals = $true
    }

    foreach ($table in $daxModel.Tables) {
        foreach ($measure in $table.Measures) {
            $expr = $measure.Expression
            if ($null -ne $expr) {
                if ($expr.Contains("[$colName]") -or $expr.Contains("'$($col.Table)'[$colName]")) {
                    $col.InMeasures = $true
                }
            }
        }
    }
}

# 4. Filter unused non-system columns
$unused = $allColumns | Where-Object {
    $_.UsedInVisuals -eq $false -and
    $_.InMeasures -eq $false -and
    $_.IsReferencedInDAX -eq $false -and
    -not ($_.Column.StartsWith("RowNumber")) -and
    $_.Table -notmatch "LocalDateTable|DateTableTemplate"
}

$unused | Select-Object Table, Column, FullName | Export-Csv -Path $OutputCsvPath -NoTypeInformation

Write-Output "Analysis complete."
Write-Output "Total columns: $($allColumns.Count)"
Write-Output "Unused columns detected: $($unused.Count)"

if ($unused.Count -gt 0) {
    Write-Output "`nCandidate columns for safe removal:"
    $unused | Select-Object Table, Column | Format-Table -AutoSize
}
