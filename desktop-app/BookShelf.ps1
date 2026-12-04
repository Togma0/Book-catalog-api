$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

$script:catalogUrl = 'http://localhost:18081'
$script:memberUrl = 'http://localhost:18082'
$script:loanUrl = 'http://localhost:18083'
$script:appStatePath = Join-Path $env:LOCALAPPDATA 'BookShelf\app-state.json'

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="BookShelf — библиотека" Height="800" Width="1240" MinHeight="650" MinWidth="950"
        WindowStartupLocation="CenterScreen" Background="#F4F7FB" FontFamily="Segoe UI">
  <Window.Resources>
    <Style TargetType="Button"><Setter Property="Padding" Value="15,9"/><Setter Property="Margin" Value="0,0,8,0"/><Setter Property="Background" Value="#6755E8"/><Setter Property="Foreground" Value="White"/><Setter Property="BorderThickness" Value="0"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Cursor" Value="Hand"/></Style>
    <Style TargetType="TextBox"><Setter Property="Padding" Value="9,7"/><Setter Property="Margin" Value="0,4,10,10"/><Setter Property="BorderBrush" Value="#DDE2EC"/><Setter Property="BorderThickness" Value="1"/><Setter Property="MinWidth" Value="120"/></Style>
    <Style TargetType="ComboBox"><Setter Property="Padding" Value="7,6"/><Setter Property="Margin" Value="0,4,10,10"/><Setter Property="MinWidth" Value="180"/></Style>
    <Style TargetType="DataGrid"><Setter Property="AutoGenerateColumns" Value="False"/><Setter Property="CanUserAddRows" Value="False"/><Setter Property="IsReadOnly" Value="True"/><Setter Property="GridLinesVisibility" Value="Horizontal"/><Setter Property="HeadersVisibility" Value="Column"/><Setter Property="RowHeight" Value="36"/><Setter Property="AlternatingRowBackground" Value="#F8F9FC"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Margin" Value="0,8,0,14"/><Setter Property="CanUserResizeColumns" Value="True"/><Setter Property="HorizontalScrollBarVisibility" Value="Auto"/></Style>
  </Window.Resources>
  <Grid>
    <Grid.RowDefinitions><RowDefinition Height="72"/><RowDefinition Height="*"/><RowDefinition Height="32"/></Grid.RowDefinitions>
    <Border Grid.Row="0" Background="White" BorderBrush="#E8EBF2" BorderThickness="0,0,0,1">
      <DockPanel Margin="24,0">
        <StackPanel Orientation="Horizontal" VerticalAlignment="Center"><Border Width="40" Height="40" CornerRadius="12" Background="#6755E8"><TextBlock Text="Б" Foreground="White" FontSize="22" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><StackPanel Margin="12,0,0,0" VerticalAlignment="Center"><TextBlock Text="BookShelf" FontSize="20" FontWeight="Bold" Foreground="#20253B"/><TextBlock Text="УПРАВЛЕНИЕ БИБЛИОТЕКОЙ" FontSize="9" Foreground="#8990A5"/></StackPanel></StackPanel>
        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center"><TextBlock x:Name="ApiStatus" Text="Проверка сервисов…" VerticalAlignment="Center" Foreground="#8990A5" Margin="0,0,14,0"/><Button x:Name="RefreshButton" Content="Обновить"/></StackPanel>
      </DockPanel>
    </Border>
    <Grid Grid.Row="1" Margin="24,20">
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
      <Border Grid.Row="0" CornerRadius="16" Padding="24,18" Margin="0,0,0,16" Background="#ECEAFF"><StackPanel><TextBlock Text="ПАНЕЛЬ БИБЛИОТЕКИ" Foreground="#7464E9" FontSize="10" FontWeight="Bold"/><TextBlock Text="Книги, читатели и выдачи — в одном месте" FontSize="25" FontWeight="Bold" Foreground="#20253B" Margin="0,6,0,3"/><TextBlock Text="Добавляйте книги, регистрируйте читателей и оформляйте возвраты. Изменения сохраняются в базе данных." Foreground="#747B91" TextWrapping="Wrap"/><TextBlock x:Name="SummaryText" Text="Книг: —   Читателей: —   Выдач: —" Foreground="#6555D7" FontWeight="SemiBold" Margin="0,8,0,0"/></StackPanel></Border>
      <TabControl Grid.Row="1" x:Name="Tabs" Background="White" BorderBrush="#E8EBF2" Padding="8">
        <TabItem Header="Книги"><DockPanel Margin="10"><StackPanel DockPanel.Dock="Top"><TextBlock Text="Каталог книг" FontSize="21" FontWeight="Bold" Margin="0,0,0,12"/><WrapPanel><StackPanel><TextBlock Text="Название"/><TextBox x:Name="BookTitle" Width="210"/></StackPanel><StackPanel><TextBlock Text="Автор"/><TextBox x:Name="BookAuthor" Width="180"/></StackPanel><StackPanel><TextBlock Text="Жанр"/><TextBox x:Name="BookGenre" Width="150"/></StackPanel><StackPanel><TextBlock Text="Год"/><TextBox x:Name="BookYear" Width="90"/></StackPanel><Button x:Name="AddBookButton" Content="Добавить книгу" VerticalAlignment="Center" Margin="0,0,8,10"/></WrapPanel></StackPanel><DataGrid x:Name="BooksGrid"><DataGrid.Columns><DataGridTextColumn Header="Название книги" Binding="{Binding title}" Width="2*"/><DataGridTextColumn Header="Автор" Binding="{Binding author}" Width="1.5*"/><DataGridTextColumn Header="Жанр" Binding="{Binding genre}" Width="*"/><DataGridTextColumn Header="Год" Binding="{Binding year}" Width="70"/></DataGrid.Columns></DataGrid></DockPanel></TabItem>
        <TabItem Header="Читатели"><DockPanel Margin="10"><StackPanel DockPanel.Dock="Top"><TextBlock Text="Читатели библиотеки" FontSize="21" FontWeight="Bold" Margin="0,0,0,12"/><WrapPanel><StackPanel><TextBlock Text="Имя и фамилия"/><TextBox x:Name="MemberName" Width="230"/></StackPanel><StackPanel><TextBlock Text="Электронная почта"/><TextBox x:Name="MemberEmail" Width="250"/></StackPanel><Button x:Name="AddMemberButton" Content="Зарегистрировать читателя" VerticalAlignment="Center" Margin="0,0,8,10"/></WrapPanel></StackPanel><DataGrid x:Name="MembersGrid"><DataGrid.Columns><DataGridTextColumn Header="Имя пользователя" Binding="{Binding name}" Width="*"/><DataGridTextColumn Header="Электронная почта" Binding="{Binding email}" Width="2*"/><DataGridTextColumn Header="ID" Binding="{Binding id}" Width="70"/></DataGrid.Columns></DataGrid></DockPanel></TabItem>
        <TabItem Header="Выдачи"><DockPanel Margin="10"><StackPanel DockPanel.Dock="Top"><TextBlock Text="Выдача и возврат книг" FontSize="21" FontWeight="Bold" Margin="0,0,0,12"/><WrapPanel><StackPanel><TextBlock Text="Книга"/><ComboBox x:Name="LoanBook" Width="300" DisplayMemberPath="Label"/></StackPanel><StackPanel><TextBlock Text="Читатель"/><ComboBox x:Name="LoanMember" Width="300" DisplayMemberPath="Label"/></StackPanel><Button x:Name="CreateLoanButton" Content="Выдать книгу" VerticalAlignment="Center" Margin="0,0,8,10"/><Button x:Name="ReturnLoanButton" Content="Вернуть выбранную" VerticalAlignment="Center" Margin="0,0,8,10" Background="#252A40"/></WrapPanel><TextBlock Text="Выбери активную выдачу в таблице и нажми «Вернуть выбранную»." Foreground="#81889A" Margin="0,0,0,6"/></StackPanel><DataGrid x:Name="LoansGrid"><DataGrid.Columns><DataGridTextColumn Header="Книга" Binding="{Binding bookTitle}" Width="1.5*"/><DataGridTextColumn Header="Автор" Binding="{Binding bookAuthor}" Width="1.2*"/><DataGridTextColumn Header="Читатель" Binding="{Binding memberName}" Width="1.2*"/><DataGridTextColumn Header="Пользователь / email" Binding="{Binding memberEmail}" Width="1.5*"/><DataGridTextColumn Header="Выдана" Binding="{Binding createdAt}" Width="140"/><DataGridTextColumn Header="Статус" Binding="{Binding statusLabel}" Width="110"/><DataGridTextColumn Header="ID выдачи" Binding="{Binding id}" Width="80"/></DataGrid.Columns></DataGrid></DockPanel></TabItem>
      </TabControl>
    </Grid>
    <Border Grid.Row="2" Background="White" BorderBrush="#E8EBF2" BorderThickness="0,1,0,0"><TextBlock x:Name="FooterStatus" Text="Готово" VerticalAlignment="Center" Margin="24,0" Foreground="#7E8597" FontSize="11"/></Border>
  </Grid>
</Window>
'@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)
$names = @('ApiStatus','SummaryText','RefreshButton','BookTitle','BookAuthor','BookGenre','BookYear','AddBookButton','BooksGrid','MemberName','MemberEmail','AddMemberButton','MembersGrid','LoanBook','LoanMember','CreateLoanButton','ReturnLoanButton','LoansGrid','FooterStatus')
foreach ($name in $names) { Set-Variable -Name $name -Value $window.FindName($name) -Scope Script }

$script:books = @()
$script:members = @()
$script:loans = @()

function Show-Status([string]$message, [bool]$isError = $false) {
    $script:FooterStatus.Text = $message
    $script:FooterStatus.Foreground = if ($isError) { [Windows.Media.Brushes]::Firebrick } else { [Windows.Media.Brushes]::DarkSlateGray }
}

function Write-AppLog([string]$message) {
    $logPath = Join-Path $env:TEMP 'BookShelf.log'
    Add-Content -LiteralPath $logPath -Value ('{0:u} {1}' -f [datetime]::Now, $message) -Encoding UTF8
}

function Save-AppState {
    try {
        $directory = Split-Path -Parent $script:appStatePath
        if (-not (Test-Path $directory)) { New-Item -ItemType Directory -Path $directory -Force | Out-Null }
        $state = @{
            bookTitle = $script:BookTitle.Text
            bookAuthor = $script:BookAuthor.Text
            bookGenre = $script:BookGenre.Text
            bookYear = $script:BookYear.Text
            memberName = $script:MemberName.Text
            memberEmail = $script:MemberEmail.Text
            selectedTab = $script:Tabs.SelectedIndex
        }
        $json = ConvertTo-Json -InputObject $state -Depth 4
        $tempPath = $script:appStatePath + '.tmp'
        [System.IO.File]::WriteAllText($tempPath, $json, (New-Object System.Text.UTF8Encoding($false)))
        Move-Item -LiteralPath $tempPath -Destination $script:appStatePath -Force
    } catch {
        Write-AppLog "Save-AppState failed: $($_ | Out-String)"
    }
}

function Restore-AppState {
    if (-not (Test-Path $script:appStatePath)) { return }
    try {
        $state = Get-Content -LiteralPath $script:appStatePath -Raw -Encoding UTF8 | ConvertFrom-Json
        $script:BookTitle.Text = [string]$state.bookTitle
        $script:BookAuthor.Text = [string]$state.bookAuthor
        $script:BookGenre.Text = [string]$state.bookGenre
        $script:BookYear.Text = [string]$state.bookYear
        $script:MemberName.Text = [string]$state.memberName
        $script:MemberEmail.Text = [string]$state.memberEmail
        if ($null -ne $state.selectedTab) { $script:Tabs.SelectedIndex = [int]$state.selectedTab }
    } catch {
        Write-AppLog "Restore-AppState failed: $($_ | Out-String)"
    }
}

function Invoke-Api([string]$url, [string]$method = 'GET', $body = $null) {
    if ($null -ne $body) {
        $json = ConvertTo-Json -InputObject $body -Depth 6 -Compress
        $utf8Body = [System.Text.Encoding]::UTF8.GetBytes($json)
        return Invoke-RestMethod -Uri $url -Method $method -ContentType 'application/json; charset=utf-8' -Body $utf8Body
    }
    return Invoke-RestMethod -Uri $url -Method $method
}

function ConvertTo-FlatApiList($value) {
    foreach ($item in $value) {
        if ($item -is [array]) {
            ConvertTo-FlatApiList $item
        } elseif ($null -ne $item) {
            $item
        }
    }
}

function Get-ApiList([string]$url) {
    $response = Invoke-Api $url
    return @(ConvertTo-FlatApiList $response)
}

function ConvertTo-DisplayText($value) {
    if ($null -eq $value) { return '' }
    if ($value -is [array]) { return (($value | ForEach-Object { [string]$_ }) -join ', ') }
    return [string]$value
}

function Refresh-Data {
    try {
        $script:books = Get-ApiList "$script:catalogUrl/books"
        $script:members = Get-ApiList "$script:memberUrl/members"
        $script:loans = Get-ApiList "$script:loanUrl/loans"
        $script:BooksGrid.ItemsSource = $null
        $bookRows = foreach ($book in $script:books) {
            [pscustomobject]@{
                title = ConvertTo-DisplayText $book.title
                author = ConvertTo-DisplayText $book.author
                genre = ConvertTo-DisplayText $book.genre
                year = ConvertTo-DisplayText $book.year
            }
        }
        $memberRows = foreach ($member in $script:members) {
            [pscustomobject]@{
                name = ConvertTo-DisplayText $member.name
                email = ConvertTo-DisplayText $member.email
                id = ConvertTo-DisplayText $member.id
            }
        }
        $script:BooksGrid.ItemsSource = @($bookRows)
        $script:MembersGrid.ItemsSource = $null
        $script:MembersGrid.ItemsSource = @($memberRows)
        $script:LoansGrid.ItemsSource = $null
        $bookById = @{}
        foreach ($book in $script:books) { $bookById[[string]$book.id] = $book }
        $memberById = @{}
        foreach ($member in $script:members) { $memberById[[string]$member.id] = $member }
        $loanRows = foreach ($loan in $script:loans) {
            $loanBook = $bookById[[string]$loan.bookId]
            $loanMember = $memberById[[string]$loan.memberId]
            [pscustomobject]@{
                id = ConvertTo-DisplayText $loan.id
                bookId = ConvertTo-DisplayText $loan.bookId
                memberId = ConvertTo-DisplayText $loan.memberId
                bookTitle = if ($loanBook) { ConvertTo-DisplayText $loanBook.title } else { "Книга #$(ConvertTo-DisplayText $loan.bookId)" }
                bookAuthor = if ($loanBook) { ConvertTo-DisplayText $loanBook.author } else { 'Автор не найден' }
                memberName = if ($loanMember) { ConvertTo-DisplayText $loanMember.name } else { "Читатель #$(ConvertTo-DisplayText $loan.memberId)" }
                memberEmail = if ($loanMember) { ConvertTo-DisplayText $loanMember.email } else { 'Email не найден' }
                createdAt = ConvertTo-DisplayText $loan.createdAt
                status = ConvertTo-DisplayText $loan.status
                statusLabel = if ((ConvertTo-DisplayText $loan.status) -eq 'active') { 'На руках' } else { 'Возвращена' }
            }
        }
        $script:LoansGrid.ItemsSource = @($loanRows)
        $bookChoices = foreach ($book in $script:books) {
            [pscustomobject]@{ Id = $book.id; Label = ($book.title + ' — ' + $book.author) }
        }
        $memberChoices = foreach ($member in $script:members) {
            [pscustomobject]@{ Id = $member.id; Label = ($member.name + ' — ' + $member.email) }
        }
        $script:LoanBook.ItemsSource = @($bookChoices)
        $script:LoanMember.ItemsSource = @($memberChoices)
        $script:SummaryText.Text = "Книг: $($script:books.Count)   Читателей: $($script:members.Count)   Выдач: $($script:loans.Count)"
        $script:ApiStatus.Text = '● Все сервисы доступны'
        $script:ApiStatus.Foreground = [Windows.Media.Brushes]::ForestGreen
        Show-Status "Данные обновлены: книг $($script:books.Count), читателей $($script:members.Count), выдач $($script:loans.Count)."
    } catch {
        $details = $_ | Out-String
        Write-AppLog "Refresh-Data failed: $details"
        $script:ApiStatus.Text = '● Ошибка загрузки'
        $script:ApiStatus.Foreground = [Windows.Media.Brushes]::Firebrick
        Show-Status "Ошибка загрузки данных: $($_.Exception.Message). Подробности: $env:TEMP\BookShelf.log" $true
    }
}

$RefreshButton.Add_Click({ Refresh-Data })
$AddBookButton.Add_Click({
    try {
        if ([string]::IsNullOrWhiteSpace($BookTitle.Text) -or [string]::IsNullOrWhiteSpace($BookAuthor.Text)) { throw 'Заполни название и автора книги.' }
        $year = $null
        if (-not [string]::IsNullOrWhiteSpace($BookYear.Text)) { $year = [int]$BookYear.Text }
        $body = @{ title = $BookTitle.Text.Trim(); author = $BookAuthor.Text.Trim(); genre = $BookGenre.Text.Trim(); year = $year }
        $null = Invoke-Api "$catalogUrl/books" 'POST' $body
        $BookTitle.Clear(); $BookAuthor.Clear(); $BookGenre.Clear(); $BookYear.Clear()
        Refresh-Data; Show-Status 'Книга добавлена.'
    } catch { Show-Status $_.Exception.Message $true }
})
$AddMemberButton.Add_Click({
    try {
        if ([string]::IsNullOrWhiteSpace($MemberName.Text) -or [string]::IsNullOrWhiteSpace($MemberEmail.Text)) { throw 'Заполни имя и электронную почту.' }
        $null = Invoke-Api "$memberUrl/members" 'POST' @{ name = $MemberName.Text.Trim(); email = $MemberEmail.Text.Trim() }
        $MemberName.Clear(); $MemberEmail.Clear()
        Refresh-Data; Show-Status 'Читатель зарегистрирован.'
    } catch { Show-Status $_.Exception.Message $true }
})
$CreateLoanButton.Add_Click({
    try {
        if ($null -eq $LoanBook.SelectedItem -or $null -eq $LoanMember.SelectedItem) { throw 'Выбери книгу и читателя.' }
        $result = Invoke-Api "$loanUrl/loans" 'POST' @{ bookId = [int]$LoanBook.SelectedItem.Id; memberId = [int]$LoanMember.SelectedItem.Id }
        Refresh-Data; Show-Status "Выдача №$($result.id) создана. Проверено сервисами каталога и читателей."
    } catch { Show-Status $_.Exception.Message $true }
})
$ReturnLoanButton.Add_Click({
    try {
        if ($null -eq $LoansGrid.SelectedItem) { throw 'Выбери выдачу в таблице.' }
        $selected = $LoansGrid.SelectedItem
        if ($selected.status -ne 'active') { throw 'Эта книга уже возвращена.' }
        $null = Invoke-Api "$loanUrl/loans/$($selected.id)/return" 'POST'
        Refresh-Data; Show-Status "Выдача №$($selected.id): книга возвращена."
    } catch { Show-Status $_.Exception.Message $true }
})

$window.Add_ContentRendered({
    Restore-AppState
    Refresh-Data
})
$stateFields = @($BookTitle, $BookAuthor, $BookGenre, $BookYear, $MemberName, $MemberEmail)
foreach ($field in $stateFields) { $field.Add_TextChanged({ Save-AppState }) }
$Tabs.Add_SelectionChanged({ Save-AppState })
$window.Add_Closing({ Save-AppState })
$null = $window.ShowDialog()
