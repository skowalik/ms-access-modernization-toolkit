<#
.SYNOPSIS
    Extracts the complete schema from a Microsoft Access (.accdb/.mdb) database.

.DESCRIPTION
    Uses the DAO (Data Access Objects) COM interface to read an Access database
    and extract all tables, columns, queries (with SQL), forms, reports,
    macros, modules, and relationships.

    Outputs a structured Markdown report suitable for planning a modernization.

.PARAMETER Path
    Path to the .accdb or .mdb file.

.PARAMETER OutputPath
    Path for the output report. Defaults to "schema-report.md" in the current directory.

.EXAMPLE
    .\Extract-AccessSchema.ps1 -Path "C:\databases\MyApp.accdb"

.EXAMPLE
    .\Extract-AccessSchema.ps1 -Path "C:\databases\MyApp.accdb" -OutputPath "C:\output\report.md"

.NOTES
    Requires:
    - Microsoft Access Database Engine (64-bit)
      Download: https://www.microsoft.com/en-us/download/details.aspx?id=54920
    - PowerShell 5.1+ or PowerShell 7+
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, HelpMessage = "Path to the .accdb or .mdb file")]
    [ValidateScript({ Test-Path $_ })]
    [string]$Path,

    [Parameter(HelpMessage = "Output path for the schema report")]
    [string]$OutputPath = "schema-report.md"
)

$ErrorActionPreference = "Stop"

# Resolve full path
$Path = (Resolve-Path $Path).Path
$dbName = [System.IO.Path]::GetFileNameWithoutExtension($Path)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Access Schema Extractor" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Database: $Path"
Write-Host ""

# ──────────────────────────────────────────────
# Connect via DAO
# ──────────────────────────────────────────────
Write-Host "Connecting to database..." -ForegroundColor Yellow
try {
    $dao = New-Object -ComObject DAO.DBEngine.120
}
catch {
    Write-Host "ERROR: Could not create DAO.DBEngine.120 COM object." -ForegroundColor Red
    Write-Host "Install the Microsoft Access Database Engine (64-bit):" -ForegroundColor Red
    Write-Host "https://www.microsoft.com/en-us/download/details.aspx?id=54920" -ForegroundColor Red
    exit 1
}

try {
    $db = $dao.OpenDatabase($Path)
}
catch {
    Write-Host "ERROR: Could not open database: $_" -ForegroundColor Red
    exit 1
}

Write-Host "Connected successfully.`n" -ForegroundColor Green

# ──────────────────────────────────────────────
# Initialize report
# ──────────────────────────────────────────────
$report = [System.Text.StringBuilder]::new()
[void]$report.AppendLine("# Access Database Schema Report")
[void]$report.AppendLine("")
[void]$report.AppendLine("**Database:** ``$dbName``")
[void]$report.AppendLine("**Extracted:** $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
[void]$report.AppendLine("**Source:** ``$Path``")
[void]$report.AppendLine("")
[void]$report.AppendLine("---")
[void]$report.AppendLine("")

# ──────────────────────────────────────────────
# Tables (via OleDb for column details)
# ──────────────────────────────────────────────
Write-Host "Extracting tables..." -ForegroundColor Yellow
[void]$report.AppendLine("## Tables")
[void]$report.AppendLine("")

$connStr = "Provider=Microsoft.ACE.OLEDB.12.0;Data Source=$Path;"
$conn = New-Object System.Data.OleDb.OleDbConnection($connStr)
$conn.Open()

$tables = $conn.GetSchema("Tables") | Where-Object {
    $_.TABLE_TYPE -eq "TABLE" -and $_.TABLE_NAME -notlike "MSys*"
}

$tableCount = 0
foreach ($table in $tables) {
    $tblName = $table.TABLE_NAME
    $tableCount++
    [void]$report.AppendLine("### $tblName")
    [void]$report.AppendLine("")
    [void]$report.AppendLine("| Column | Type | Size | Nullable |")
    [void]$report.AppendLine("|--------|------|------|----------|")

    try {
        $cmd = New-Object System.Data.OleDb.OleDbCommand("SELECT TOP 1 * FROM [$tblName]", $conn)
        $reader = $cmd.ExecuteReader()
        $schema = $reader.GetSchemaTable()
        foreach ($row in $schema.Rows) {
            $colName = $row['ColumnName']
            $dataType = $row['DataType'].Name
            $size = $row['ColumnSize']
            $nullable = if ($row['AllowDBNull']) { "Yes" } else { "No" }
            [void]$report.AppendLine("| $colName | $dataType | $size | $nullable |")
        }
        $reader.Close()
    }
    catch {
        [void]$report.AppendLine("| *(Could not read schema — table may be linked to unavailable server)* | | | |")
    }
    [void]$report.AppendLine("")
}

# Also check for linked/pass-through tables
$allTableTypes = $conn.GetSchema("Tables") | Where-Object { $_.TABLE_NAME -notlike "MSys*" }
$linkedTables = $allTableTypes | Where-Object { $_.TABLE_TYPE -eq "PASS-THROUGH" -or $_.TABLE_TYPE -eq "LINK" }
if ($linkedTables) {
    [void]$report.AppendLine("### Linked / Pass-Through Tables")
    [void]$report.AppendLine("")
    [void]$report.AppendLine("| Name | Type |")
    [void]$report.AppendLine("|------|------|")
    foreach ($lt in $linkedTables) {
        [void]$report.AppendLine("| $($lt.TABLE_NAME) | $($lt.TABLE_TYPE) |")
    }
    [void]$report.AppendLine("")
}

$conn.Close()
Write-Host "  Found $tableCount local tables, $($linkedTables.Count) linked/pass-through" -ForegroundColor Gray

# ──────────────────────────────────────────────
# Queries (via DAO for full SQL)
# ──────────────────────────────────────────────
Write-Host "Extracting queries..." -ForegroundColor Yellow
[void]$report.AppendLine("## Queries")
[void]$report.AppendLine("")

$queryTypes = @{
    0   = "Select"
    16  = "Crosstab"
    32  = "Delete"
    48  = "Update"
    64  = "Append"
    80  = "Make Table"
    96  = "Data Definition"
    112 = "Pass-Through"
    128 = "Union"
}

$queryCount = 0
foreach ($qd in $db.QueryDefs) {
    # Skip internal/system queries
    if ($qd.Name -like "~*") { continue }

    $queryCount++
    $qType = if ($queryTypes.ContainsKey($qd.Type)) { $queryTypes[$qd.Type] } else { "Type $($qd.Type)" }

    [void]$report.AppendLine("### $($qd.Name) ``[$qType]``")
    [void]$report.AppendLine("")
    if ($qd.Connect) {
        [void]$report.AppendLine("**Connection:** ``$($qd.Connect)``")
        [void]$report.AppendLine("")
    }
    [void]$report.AppendLine('```sql')
    [void]$report.AppendLine($qd.SQL.Trim())
    [void]$report.AppendLine('```')
    [void]$report.AppendLine("")
}

Write-Host "  Found $queryCount queries" -ForegroundColor Gray

# ──────────────────────────────────────────────
# Forms, Reports, Macros, Modules (via Containers)
# ──────────────────────────────────────────────
$sections = @(
    @{ Name = "Forms";   Container = "Forms" },
    @{ Name = "Reports"; Container = "Reports" },
    @{ Name = "Macros";  Container = "Scripts" },
    @{ Name = "Modules"; Container = "Modules" }
)

foreach ($section in $sections) {
    Write-Host "Extracting $($section.Name)..." -ForegroundColor Yellow
    [void]$report.AppendLine("## $($section.Name)")
    [void]$report.AppendLine("")

    $container = $db.Containers | Where-Object { $_.Name -eq $section.Container }
    $itemCount = 0
    if ($container) {
        foreach ($doc in $container.Documents) {
            $itemCount++
            [void]$report.AppendLine("- $($doc.Name)")
        }
    }
    if ($itemCount -eq 0) {
        [void]$report.AppendLine("*(none found)*")
    }
    [void]$report.AppendLine("")
    Write-Host "  Found $itemCount $($section.Name.ToLower())" -ForegroundColor Gray
}

# ──────────────────────────────────────────────
# Summary
# ──────────────────────────────────────────────
[void]$report.AppendLine("---")
[void]$report.AppendLine("")
[void]$report.AppendLine("## Summary")
[void]$report.AppendLine("")
[void]$report.AppendLine("| Object Type | Count |")
[void]$report.AppendLine("|-------------|-------|")
[void]$report.AppendLine("| Tables | $tableCount |")
[void]$report.AppendLine("| Linked/Pass-Through | $($linkedTables.Count) |")
[void]$report.AppendLine("| Queries | $queryCount |")

foreach ($section in $sections) {
    $container = $db.Containers | Where-Object { $_.Name -eq $section.Container }
    $count = 0
    if ($container) { $count = ($container.Documents | Measure-Object).Count }
    [void]$report.AppendLine("| $($section.Name) | $count |")
}
[void]$report.AppendLine("")

# ──────────────────────────────────────────────
# Modernization Recommendations
# ──────────────────────────────────────────────
[void]$report.AppendLine("## Modernization Recommendations")
[void]$report.AppendLine("")
[void]$report.AppendLine("Based on the extracted schema:")
[void]$report.AppendLine("")
if ($linkedTables.Count -gt 0) {
    [void]$report.AppendLine("- ✅ **Data is in SQL Server** — no data migration needed, just replace the Access front-end")
}
else {
    [void]$report.AppendLine("- ⚠️ **Data is local to Access** — will need to migrate data to SQL Server first")
}
[void]$report.AppendLine("- Create **$($sections[0].Name.ToLower())** Blazor pages for each form listed above")
[void]$report.AppendLine("- Create **EF Core entity classes** for each table")
[void]$report.AppendLine("- Translate **$queryCount queries** to LINQ in service classes")
[void]$report.AppendLine("- Convert **reports** to printable Blazor pages or PDF exports")
[void]$report.AppendLine("")

# ──────────────────────────────────────────────
# Write output
# ──────────────────────────────────────────────
$db.Close()

$report.ToString() | Out-File -FilePath $OutputPath -Encoding utf8
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host " Schema report saved to: $OutputPath" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
