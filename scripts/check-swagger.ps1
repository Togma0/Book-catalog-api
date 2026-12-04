$ErrorActionPreference = "Stop"
$checks = @(
    "http://localhost:8081/swagger/v1/swagger.json",
    "http://localhost:8082/swagger/v1/swagger.json",
    "http://localhost:8083/swagger/v1/swagger.json"
)
foreach ($url in $checks) {
    $response = Invoke-WebRequest -Uri $url -UseBasicParsing
    if ($response.StatusCode -ne 200) { throw "Swagger check failed: $url" }
    $doc = $response.Content | ConvertFrom-Json
    Write-Host "OK $url — $($doc.info.title)" -ForegroundColor Green
}
