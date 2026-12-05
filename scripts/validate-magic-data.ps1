$ErrorActionPreference = 'Stop'
$source = Join-Path $PSScriptRoot 'add-magic-library-data.ps1'
$tokens = $null
$parseErrors = $null
[System.Management.Automation.Language.Parser]::ParseFile($source, [ref]$tokens, [ref]$parseErrors) | Out-Null
if ($parseErrors.Count -gt 0) {
    $parseErrors | ForEach-Object { Write-Output "Line $($_.Extent.StartLineNumber): $($_.Message)" }
    exit 1
}
Write-Output 'Magic library data script syntax passed.'
