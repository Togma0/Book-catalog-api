$ErrorActionPreference = 'Stop'
$raw = (Invoke-WebRequest -Uri 'http://localhost:18081/books' -UseBasicParsing).Content
$books = @(ConvertFrom-Json -InputObject $raw)
$bad = @()
foreach ($book in $books) {
    $containsQuestion = ([string]$book.title).Contains([char]63) -or ([string]$book.author).Contains([char]63) -or ([string]$book.genre).Contains([char]63)
    if ($containsQuestion) { $bad += $book.id }
}
$expected = @(
    [string]::Concat([char[]](0x041F,0x0440,0x0438,0x043A,0x043B,0x044E,0x0447,0x0435,0x043D,0x0438,0x044F,0x0020,0x043A,0x0430,0x043F,0x0438,0x0442,0x0430,0x043D,0x0430,0x0020,0x0412,0x0440,0x0443,0x043D,0x0433,0x0435,0x043B,0x044F),
    [string]::Concat([char[]](0x0414,0x0435,0x043D,0x0438,0x0441,0x043A,0x0438,0x043D,0x044B,0x0020,0x0440,0x0430,0x0441,0x0441,0x043A,0x0430,0x0437,0x044B)
)
foreach ($title in $expected) {
    $matches = @($books | Where-Object { $_.title -ceq $title })
    if ($matches.Count -ne 1) { throw 'One of the sample books is missing or duplicated.' }
}
if ($bad.Count) { throw "Bad records still contain '?': $($bad -join ',')" }
"Book count=$($books.Count); malformed records=0; sample books verified=2"
foreach ($book in $books) { "ID=$($book.id) title=$($book.title) author=$($book.author)" }
