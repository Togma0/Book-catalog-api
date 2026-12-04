$ErrorActionPreference = 'Stop'

$compilerCandidates = @(
    (Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'),
    (Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe')
)
$compiler = $compilerCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $compiler) {
    throw 'C# compiler not found. Install .NET Framework 4.x developer tools or Visual Studio Build Tools.'
}

$source = Join-Path $PSScriptRoot 'BookShelfLauncher.cs'
$uiScript = Join-Path $PSScriptRoot 'BookShelf.ps1'
$output = Join-Path $PSScriptRoot 'BookShelf.exe'
foreach ($file in @($source, $uiScript)) {
    if (-not (Test-Path $file)) { throw "Required build input not found: $file" }
}

$compilerArgs = @(
    '/nologo',
    '/target:winexe',
    '/platform:anycpu',
    '/optimize+',
    '/reference:System.Windows.Forms.dll',
    "/resource:$uiScript,BookShelf.ps1",
    "/out:$output",
    $source
)
& $compiler @compilerArgs
if ($LASTEXITCODE -ne 0) { throw "C# compiler exited with code $LASTEXITCODE" }

Get-Item $output | Select-Object FullName, Length, LastWriteTime
