$ErrorActionPreference = "Stop"
$catalog = "http://localhost:18081"
$members = "http://localhost:18082"
$loans = "http://localhost:18083"
$suffix = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()

Write-Host "== Health checks =="
Invoke-RestMethod "$catalog/health"
Invoke-RestMethod "$members/health"
Invoke-RestMethod "$loans/health"

Write-Host "`n== Create a unique book =="
$book = Invoke-RestMethod -Method Post -Uri "$catalog/books" -ContentType "application/json" -Body (@{
    title = "Smoke Test $suffix"; author = "Automated Test"; genre = "Test"; year = 2026
} | ConvertTo-Json)
$book | ConvertTo-Json

Write-Host "`n== Create a unique member =="
$member = Invoke-RestMethod -Method Post -Uri "$members/members" -ContentType "application/json" -Body (@{
    name = "Smoke Test $suffix"; email = "smoke-$suffix@example.test"
} | ConvertTo-Json)
$member | ConvertTo-Json

Write-Host "`n== Create loan (Loan Service calls Catalog and Member) =="
$loan = Invoke-RestMethod -Method Post -Uri "$loans/loans" -ContentType "application/json" -Body (@{
    bookId = $book.id; memberId = $member.id
} | ConvertTo-Json)
$loan | ConvertTo-Json -Depth 5

Write-Host "`n== Return loan =="
$returnedLoan = Invoke-RestMethod -Method Post -Uri "$loans/loans/$($loan.id)/return"
if ($returnedLoan.status -ne "returned") {
    throw "Expected loan status 'returned', got '$($returnedLoan.status)'"
}
$returnedLoan | ConvertTo-Json -Depth 5

Write-Host "`n== All loans =="
Invoke-RestMethod "$loans/loans" | ConvertTo-Json -Depth 5
Write-Host "`nSmoke test passed."
