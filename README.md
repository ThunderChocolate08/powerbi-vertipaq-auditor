# Power BI VertiPaq Dead-Column Auditor

PowerShell utility to detect unused columns in Power BI semantic models by cross-referencing **VertiPaq Analyzer (`.vpax` → `DaxModel.json`)** metadata against the **report visual layer (`.pbix` → `Report/Layout`)** and DAX measure expressions.

## Why?
Large Power BI models often accumulate unused high-cardinality columns (e.g., legacy join keys, auto-generated date tables, deprecated attributes) that inflate VertiPaq RAM consumption and slow down refreshes.

## How It Works
A column is flagged as a **safe removal candidate** only when all four conditions hold:
1. `IsReferenced == false` in `DaxModel.json` (not used in relationships, calculated columns, or VertiPaq references).
2. Absent from `Report/Layout` JSON (`Property` and `queryRef` visual/filter/slicer bindings).
3. Absent from all DAX measure expressions.
4. Not an internal engine/system column (`RowNumber*`, `LocalDateTable*`, `DateTableTemplate*`).

## Usage

1. Export `.vpax` with DAX Studio / VertiPaq Analyzer and extract `DaxModel.json`.
2. Rename your `.pbix` copy to `.zip` and extract `Report/Layout` as `Layout.json`.
3. Run:

```powershell
.\audit_vertipaq.ps1 -DaxModelPath .\DaxModel.json -LayoutPath .\Layout.json -OutputCsvPath .\unused_columns.csv
```

## Example Benchmark
Tested on a 143-column production semantic model: identified **30 unused columns** for safe removal without breaking any report visuals or DAX measures.
