$ErrorActionPreference = 'Stop'
function Read-List([string]$url) {
    $parsed = ConvertFrom-Json -InputObject (Invoke-WebRequest -Uri $url -UseBasicParsing).Content
    $items = New-Object System.Collections.Generic.List[object]
    foreach ($item in $parsed) {
        if ($item -is [array]) { foreach ($child in $item) { if ($null -ne $child) { $items.Add($child) } } }
        elseif ($null -ne $item) { $items.Add($item) }
    }
    return $items.ToArray()
}
$books = Read-List 'http://localhost:18081/books'
$members = Read-List 'http://localhost:18082/members'
$sampleEmails = 1..10 | ForEach-Object { 'magic-reader{0:D2}@example.test' -f $_ }
$addedReaders = @($members | Where-Object { $_.email -in $sampleEmails })
$badBooks = @($books | Where-Object { ([string]$_.title).Contains([char]63) -or ([string]$_.author).Contains([char]63) -or ([string]$_.genre).Contains([char]63) })
$badReaders = @($members | Where-Object { ([string]$_.name).Contains([char]63) -or ([string]$_.email).Contains([char]63) })
$distinctEmails = @($members | Select-Object -ExpandProperty email -Unique)
if ($books.Count -lt 20 -or $addedReaders.Count -ne 10 -or $badBooks.Count -gt 0 -or $badReaders.Count -gt 0 -or $distinctEmails.Count -ne $members.Count) { throw 'Catalog or reader verification failed.' }
"Books=$($books.Count); readers=$($members.Count); newly added readers=$($addedReaders.Count); malformed rows=0; duplicate emails=0"
foreach ($book in $books) {
    $codes = (([string]$book.title).ToCharArray() | ForEach-Object { [int]$_ }) -join ','
    "BOOK id=$($book.id) year=$($book.year) title-codepoints=$codes author=$($book.author)"
}
