$ErrorActionPreference = 'Stop'
$source = Join-Path $PSScriptRoot 'BookShelf.ps1'
$tokens = $null
$parseErrors = $null
[System.Management.Automation.Language.Parser]::ParseFile($source, [ref]$tokens, [ref]$parseErrors) | Out-Null
if ($parseErrors.Count -gt 0) {
    $parseErrors | ForEach-Object { Write-Output "Line $($_.Extent.StartLineNumber): $($_.Message)" }
    exit 1
}
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
$content = Get-Content $source -Raw
$match = [regex]::Match($content, '(?s)\[xml\]\$xaml\s*=\s*@''\r?\n(.*?)\r?\n''@')
if (-not $match.Success) { throw 'Embedded WPF XAML not found.' }
[xml]$markup = $match.Groups[1].Value
$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $markup))
foreach ($name in @('BookTitle','BookAuthor','BookGenre','BookYear','MemberName','MemberEmail','Tabs')) {
    if ($null -eq $window.FindName($name)) { throw "Missing control: $name" }
}
Write-Output 'PowerShell syntax and WPF controls passed.'
