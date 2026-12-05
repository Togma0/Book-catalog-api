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
        WindowStartupLocation="CenterScreen" Background="#07131F" FontFamily="Segoe UI">
  <Window.Resources>
    <Style TargetType="Button"><Setter Property="Padding" Value="16,10"/><Setter Property="Margin" Value="0,0,8,0"/><Setter Property="Background" Value="#146B68"/><Setter Property="Foreground" Value="#F2FFF9"/><Setter Property="BorderBrush" Value="#64D9C7"/><Setter Property="BorderThickness" Value="1"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="ButtonBorder" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="10" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="ButtonBorder" Property="Background" Value="#238A7F"/><Setter TargetName="ButtonBorder" Property="BorderBrush" Value="#A5FFF0"/></Trigger><Trigger Property="IsPressed" Value="True"><Setter TargetName="ButtonBorder" Property="Background" Value="#0D4E55"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="ButtonBorder" Property="Opacity" Value="0.55"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
    <Style TargetType="TabItem"><Setter Property="Padding" Value="20,11"/><Setter Property="Foreground" Value="#C9E8E4"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Background" Value="#13293A"/><Setter Property="Margin" Value="0,0,5,0"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TabItem"><Border x:Name="TabBorder" Background="{TemplateBinding Background}" BorderBrush="#28636C" BorderThickness="1" CornerRadius="9,9,0,0" Padding="{TemplateBinding Padding}"><ContentPresenter ContentSource="Header" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="TabBorder" Property="Background" Value="#1C4652"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter TargetName="TabBorder" Property="Background" Value="#205A60"/><Setter TargetName="TabBorder" Property="BorderBrush" Value="#64D9C7"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
    <Style TargetType="TextBlock"><Setter Property="Foreground" Value="#D7E9E7"/></Style>
    <Style TargetType="TextBox"><Setter Property="Padding" Value="10,8"/><Setter Property="Margin" Value="0,4,10,10"/><Setter Property="Background" Value="#102131"/><Setter Property="Foreground" Value="#E8F7F5"/><Setter Property="BorderBrush" Value="#397D82"/><Setter Property="BorderThickness" Value="1"/><Setter Property="MinWidth" Value="120"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border x:Name="InputBorder" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="8"><ScrollViewer x:Name="PART_ContentHost" Margin="2"/></Border><ControlTemplate.Triggers><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="InputBorder" Property="BorderBrush" Value="#73E7D5"/><Setter TargetName="InputBorder" Property="BorderThickness" Value="2"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
    <Style TargetType="ComboBox"><Setter Property="Padding" Value="8,7"/><Setter Property="Margin" Value="0,4,10,10"/><Setter Property="Background" Value="#102131"/><Setter Property="Foreground" Value="#E8F7F5"/><Setter Property="BorderBrush" Value="#397D82"/><Setter Property="BorderThickness" Value="1"/><Setter Property="MinWidth" Value="180"/><Setter Property="ItemContainerStyle"><Setter.Value><Style TargetType="ComboBoxItem"><Setter Property="Background" Value="#102131"/><Setter Property="Foreground" Value="#E8F7F5"/><Setter Property="Padding" Value="10,8"/><Setter Property="MinHeight" Value="34"/><Setter Property="HorizontalContentAlignment" Value="Stretch"/><Style.Triggers><Trigger Property="IsHighlighted" Value="True"><Setter Property="Background" Value="#1C5960"/><Setter Property="Foreground" Value="#FFFFFF"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter Property="Background" Value="#286D70"/><Setter Property="Foreground" Value="#FFFFFF"/></Trigger></Style.Triggers></Style></Setter.Value></Setter><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBox"><Grid><Border x:Name="ComboBorder" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="6"><Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="34"/></Grid.ColumnDefinitions><ContentPresenter Grid.Column="0" Margin="9,3,4,3" VerticalAlignment="Center" Content="{TemplateBinding SelectionBoxItem}" ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}" ContentStringFormat="{TemplateBinding SelectionBoxItemStringFormat}"/><ToggleButton x:Name="DropButton" Grid.Column="1" Focusable="False" IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}" Background="Transparent" BorderThickness="0" Cursor="Hand"><TextBlock Text="⌄" Foreground="#76DCCD" FontWeight="Bold" FontSize="16" HorizontalAlignment="Center" VerticalAlignment="Center"/></ToggleButton></Grid></Border><Popup x:Name="PART_Popup" Placement="Bottom" IsOpen="{TemplateBinding IsDropDownOpen}" AllowsTransparency="True" Focusable="False" PopupAnimation="Fade"><Border Background="#0C1B29" BorderBrush="#40C7B8" BorderThickness="1" CornerRadius="6" MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}" MaxHeight="320"><ScrollViewer CanContentScroll="True" Style="{DynamicResource {x:Static GridView.GridViewScrollViewerStyleKey}}"><StackPanel IsItemsHost="True" KeyboardNavigation.DirectionalNavigation="Contained"/></ScrollViewer></Border></Popup></Grid><ControlTemplate.Triggers><Trigger Property="IsKeyboardFocusWithin" Value="True"><Setter TargetName="ComboBorder" Property="BorderBrush" Value="#73E7D5"/><Setter TargetName="ComboBorder" Property="BorderThickness" Value="2"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="ComboBorder" Property="Opacity" Value="0.5"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
    <Style x:Key="AuroraScrollThumb" TargetType="Thumb"><Setter Property="MinHeight" Value="42"/><Setter Property="Background" Value="#40D9C2"/><Setter Property="BorderBrush" Value="#B7FFF1"/><Setter Property="BorderThickness" Value="1"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Thumb"><Border x:Name="ThumbBorder" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="7" Margin="2"/></ControlTemplate></Setter.Value></Setter></Style>
    <Style TargetType="ScrollBar"><Setter Property="Width" Value="19"/><Setter Property="MinWidth" Value="19"/><Setter Property="Background" Value="#102536"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar"><Grid Background="{TemplateBinding Background}" Width="19"><Track x:Name="PART_Track" Orientation="{TemplateBinding Orientation}" Minimum="{TemplateBinding Minimum}" Maximum="{TemplateBinding Maximum}" Value="{TemplateBinding Value}" ViewportSize="{TemplateBinding ViewportSize}" IsDirectionReversed="True"><Track.Thumb><Thumb Style="{StaticResource AuroraScrollThumb}"/></Track.Thumb></Track></Grid></ControlTemplate></Setter.Value></Setter></Style>
    <Style TargetType="DataGridColumnHeader"><Setter Property="Background" Value="#173D49"/><Setter Property="Foreground" Value="#B9F4E8"/><Setter Property="FontWeight" Value="Bold"/><Setter Property="Padding" Value="11,9"/><Setter Property="BorderBrush" Value="#28636C"/><Setter Property="BorderThickness" Value="0,0,1,1"/></Style>
    <Style TargetType="DataGridCell"><Setter Property="Background" Value="Transparent"/><Setter Property="Foreground" Value="#E5F4F2"/><Setter Property="Padding" Value="9,5"/><Setter Property="BorderBrush" Value="#244653"/><Setter Property="BorderThickness" Value="0,0,0,1"/><Style.Triggers><Trigger Property="IsSelected" Value="True"><Setter Property="Background" Value="#286D70"/><Setter Property="Foreground" Value="#FFFFFF"/></Trigger></Style.Triggers></Style>
    <Style TargetType="DataGridRow"><Setter Property="Background" Value="#0D202E"/><Setter Property="Foreground" Value="#E5F4F2"/><Setter Property="MinHeight" Value="40"/><Style.Triggers><Trigger Property="AlternationIndex" Value="1"><Setter Property="Background" Value="#122B38"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter Property="Background" Value="#286D70"/><Setter Property="Foreground" Value="#FFFFFF"/></Trigger></Style.Triggers></Style>
    <Style TargetType="DataGrid"><Setter Property="AutoGenerateColumns" Value="False"/><Setter Property="CanUserAddRows" Value="False"/><Setter Property="IsReadOnly" Value="True"/><Setter Property="GridLinesVisibility" Value="Horizontal"/><Setter Property="HeadersVisibility" Value="Column"/><Setter Property="RowHeight" Value="40"/><Setter Property="AlternationCount" Value="2"/><Setter Property="Background" Value="#0A1926"/><Setter Property="Foreground" Value="#E5F4F2"/><Setter Property="AlternatingRowBackground" Value="#122B38"/><Setter Property="BorderBrush" Value="#28636C"/><Setter Property="BorderThickness" Value="1"/><Setter Property="Margin" Value="0,8,0,14"/><Setter Property="CanUserResizeColumns" Value="True"/><Setter Property="HorizontalScrollBarVisibility" Value="Auto"/></Style>
  </Window.Resources>
  <Grid>
    <Grid.RowDefinitions><RowDefinition Height="72"/><RowDefinition Height="*"/><RowDefinition Height="32"/></Grid.RowDefinitions>
    <Border Grid.Row="0" BorderBrush="#62D7C0" BorderThickness="0,0,0,2"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#091827" Offset="0"/><GradientStop Color="#123A43" Offset="0.48"/><GradientStop Color="#281F49" Offset="1"/></LinearGradientBrush></Border.Background>
      <Grid>
        <DockPanel Margin="24,0">
        <StackPanel Orientation="Horizontal" VerticalAlignment="Center"><Viewbox Width="42" Height="46" Stretch="Uniform"><Canvas Width="42" Height="46"><Path Data="M3,2 L39,2 L39,24 C39,33 30,41 21,45 C12,41 3,33 3,24 Z" Fill="#70E0CD"/><Path Data="M6,5 L36,5 L36,24 C36,31 29,38 21,42 C13,38 6,31 6,24 Z" Fill="#10233A"/><Rectangle Canvas.Left="9" Canvas.Top="9" Width="9" Height="8" Fill="#59D4B0"/><Rectangle Canvas.Left="24" Canvas.Top="9" Width="9" Height="8" Fill="#88E4D4"/><Rectangle Canvas.Left="9" Canvas.Top="20" Width="9" Height="8" Fill="#B39BEE"/><Rectangle Canvas.Left="24" Canvas.Top="20" Width="9" Height="8" Fill="#9DE8ED"/><TextBlock Canvas.Left="17" Canvas.Top="13" Text="H" Foreground="#F2FFFC" FontFamily="Georgia" FontSize="16" FontWeight="Bold"/></Canvas></Viewbox><StackPanel Margin="12,0,0,0" VerticalAlignment="Center"><TextBlock Text="BookShelf" FontSize="20" FontWeight="Bold" Foreground="#E9FFFA"/><TextBlock Text="КАТАЛОГ КНИГ · ЧИТАТЕЛИ · ВЫДАЧИ" FontSize="9" Foreground="#93D8D2" Margin="0,2,0,0"/></StackPanel></StackPanel>
        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center"><TextBlock x:Name="ApiStatus" Text="Проверка сервисов…" VerticalAlignment="Center" Foreground="#C9F3EB" Margin="0,0,14,0"/><Button x:Name="SnowToggleButton" Content="❄ Снег: вкл" Background="#6450A4" Foreground="#F6F0FF" BorderBrush="#B9A4F0"/><Button x:Name="RefreshButton" Content="Обновить" Background="#38AFA0" Foreground="#061C21" BorderBrush="#84F1DD"/></StackPanel>
        </DockPanel>
      <Canvas Height="18" VerticalAlignment="Top" Margin="88,0,88,0" IsHitTestVisible="False">
        <Path Data="M0,0 C90,26 170,-10 260,8 S430,23 520,2 S690,-8 780,10 S950,24 1060,0" Stroke="#C5A45C" StrokeThickness="2" Opacity="0.9"/>
        <Ellipse Canvas.Left="115" Canvas.Top="9" Width="9" Height="9" Fill="#9B2638"/><Ellipse Canvas.Left="263" Canvas.Top="3" Width="9" Height="9" Fill="#D4B65C"/><Ellipse Canvas.Left="409" Canvas.Top="10" Width="9" Height="9" Fill="#2F7658"/><Ellipse Canvas.Left="558" Canvas.Top="2" Width="9" Height="9" Fill="#E8E4D5"/><Ellipse Canvas.Left="708" Canvas.Top="9" Width="9" Height="9" Fill="#9B2638"/><Ellipse Canvas.Left="856" Canvas.Top="6" Width="9" Height="9" Fill="#D4B65C"/>
      </Canvas>
      </Grid>
    </Border>
    <Grid Grid.Row="1" Margin="24,20">
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
      <Border Grid.Row="0" CornerRadius="16" Padding="24,18" Margin="0,0,0,16" BorderBrush="#64D9C7" BorderThickness="1"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#103940" Offset="0"/><GradientStop Color="#164E4A" Offset="0.48"/><GradientStop Color="#312859" Offset="1"/></LinearGradientBrush></Border.Background><StackPanel><TextBlock Text="Книги, читатели и выдачи — в одном месте" FontSize="25" FontWeight="Bold" Foreground="#F0FFFC" Margin="0,6,0,3"/><TextBlock Text="Добавляйте книги, регистрируйте читателей и оформляйте возвраты." Foreground="#C4E5E1" TextWrapping="Wrap"/><TextBlock x:Name="SummaryText" Text="❄  Книг: —   Читателей: —   Выдач: —  ❄" Foreground="#A7F0DF" FontWeight="SemiBold" Margin="0,10,0,0"/></StackPanel></Border>
      <TabControl Grid.Row="1" x:Name="Tabs" Background="#0D1D2B" BorderBrush="#51C8BA" BorderThickness="1" Padding="8">
        <TabItem Header="Книги" Foreground="#75DCC8"><DockPanel Margin="10"><StackPanel DockPanel.Dock="Top"><TextBlock Text="Каталог книг" FontSize="21" FontWeight="Bold" Margin="0,0,0,12"/><WrapPanel><StackPanel><TextBlock Text="Название"/><TextBox x:Name="BookTitle" Width="210"/></StackPanel><StackPanel><TextBlock Text="Автор"/><TextBox x:Name="BookAuthor" Width="180"/></StackPanel><StackPanel><TextBlock Text="Жанр"/><TextBox x:Name="BookGenre" Width="150"/></StackPanel><StackPanel><TextBlock Text="Год"/><TextBox x:Name="BookYear" Width="90"/></StackPanel><Button x:Name="AddBookButton" Content="Добавить книгу" VerticalAlignment="Center" Margin="0,0,8,10"/></WrapPanel></StackPanel><DataGrid x:Name="BooksGrid"><DataGrid.Columns><DataGridTextColumn Header="Название книги" Binding="{Binding title}" Width="2*"/><DataGridTextColumn Header="Автор" Binding="{Binding author}" Width="1.5*"/><DataGridTextColumn Header="Жанр" Binding="{Binding genre}" Width="*"/><DataGridTextColumn Header="Год" Binding="{Binding year}" Width="70"/><DataGridTextColumn Header="Доступность" Binding="{Binding availabilityLabel}" Width="140"/></DataGrid.Columns></DataGrid></DockPanel></TabItem>
        <TabItem Header="Читатели" Foreground="#93E6D3"><DockPanel Margin="10"><StackPanel DockPanel.Dock="Top"><TextBlock Text="Читатели библиотеки" FontSize="21" FontWeight="Bold" Margin="0,0,0,12"/><WrapPanel><StackPanel><TextBlock Text="Имя и фамилия"/><TextBox x:Name="MemberName" Width="230"/></StackPanel><StackPanel><TextBlock Text="Электронная почта"/><TextBox x:Name="MemberEmail" Width="250"/></StackPanel><Button x:Name="AddMemberButton" Content="Зарегистрировать читателя" VerticalAlignment="Center" Margin="0,0,8,10"/></WrapPanel></StackPanel><DataGrid x:Name="MembersGrid"><DataGrid.Columns><DataGridTextColumn Header="Имя пользователя" Binding="{Binding name}" Width="*"/><DataGridTextColumn Header="Электронная почта" Binding="{Binding email}" Width="2*"/><DataGridTextColumn Header="ID" Binding="{Binding id}" Width="70"/></DataGrid.Columns></DataGrid></DockPanel></TabItem>
        <TabItem Header="Выдачи" Foreground="#C0A7F0"><DockPanel Margin="10"><StackPanel DockPanel.Dock="Top"><TextBlock Text="Выдача и возврат книг" FontSize="21" FontWeight="Bold" Margin="0,0,0,12"/><WrapPanel><StackPanel><TextBlock Text="Книга"/><ComboBox x:Name="LoanBook" Width="300" DisplayMemberPath="Label"/><TextBlock x:Name="LoanAvailabilityText" Text="Показываются только доступные книги" Foreground="#78DCCB" FontSize="10" Margin="2,0,0,8"/></StackPanel><StackPanel><TextBlock Text="Читатель"/><ComboBox x:Name="LoanMember" Width="300" DisplayMemberPath="Label"/></StackPanel><Button x:Name="CreateLoanButton" Content="Выдать книгу" VerticalAlignment="Center" Margin="0,0,8,10"/><Button x:Name="ReturnLoanButton" Content="Вернуть выбранную" VerticalAlignment="Center" Margin="0,0,8,10" Background="#252A40"/></WrapPanel><TextBlock Text="Выбери активную выдачу в таблице и нажми «Вернуть выбранную»." Foreground="#81889A" Margin="0,0,0,6"/></StackPanel><DataGrid x:Name="LoansGrid"><DataGrid.Columns><DataGridTextColumn Header="Книга" Binding="{Binding bookTitle}" Width="1.5*"/><DataGridTextColumn Header="Автор" Binding="{Binding bookAuthor}" Width="1.2*"/><DataGridTextColumn Header="Читатель" Binding="{Binding memberName}" Width="1.2*"/><DataGridTextColumn Header="Пользователь / email" Binding="{Binding memberEmail}" Width="1.5*"/><DataGridTextColumn Header="Выдана" Binding="{Binding createdAt}" Width="140"/><DataGridTextColumn Header="Статус" Binding="{Binding statusLabel}" Width="110"/><DataGridTextColumn Header="ID выдачи" Binding="{Binding id}" Width="80"/></DataGrid.Columns></DataGrid></DockPanel></TabItem>
      </TabControl>
    </Grid>
    <Canvas x:Name="SnowCanvas" Grid.Row="1" Margin="24,20" IsHitTestVisible="False" Panel.ZIndex="20" ClipToBounds="True"/>
    <Border Grid.Row="2" Background="#091827" BorderBrush="#51C8BA" BorderThickness="0,1,0,0"><TextBlock x:Name="FooterStatus" Text="Готово" VerticalAlignment="Center" Margin="24,0" Foreground="#BCE8E3" FontSize="11"/></Border>
  </Grid>
</Window>
'@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)
$names = @('ApiStatus','SummaryText','RefreshButton','SnowToggleButton','SnowCanvas','BookTitle','BookAuthor','BookGenre','BookYear','AddBookButton','BooksGrid','MemberName','MemberEmail','AddMemberButton','MembersGrid','LoanBook','LoanMember','LoanAvailabilityText','CreateLoanButton','ReturnLoanButton','LoansGrid','FooterStatus')
foreach ($name in $names) { Set-Variable -Name $name -Value $window.FindName($name) -Scope Script }

$script:books = @()
$script:members = @()
$script:loans = @()
$script:snowTimer = New-Object System.Windows.Threading.DispatcherTimer
$script:snowTimer.Interval = [TimeSpan]::FromMilliseconds(40)
$script:snowflakes = New-Object System.Collections.Generic.List[object]
$script:snowRandom = New-Object System.Random
$script:snowEnabled = $true
$script:wandPlayer = $null

function Initialize-WandSound {
    try {
        $soundDirectory = Join-Path $env:LOCALAPPDATA 'BookShelf'
        if (-not (Test-Path $soundDirectory)) { New-Item -ItemType Directory -Path $soundDirectory -Force | Out-Null }
        $soundPath = Join-Path $soundDirectory 'wand-swish.wav'
        if (-not (Test-Path $soundPath)) {
            $sampleRate = 22050
            $sampleCount = [int]($sampleRate * 0.20)
            $stream = [System.IO.File]::Open($soundPath, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::Read)
            $writer = New-Object System.IO.BinaryWriter($stream)
            $writer.Write([System.Text.Encoding]::ASCII.GetBytes('RIFF'))
            $writer.Write([int](36 + ($sampleCount * 2)))
            $writer.Write([System.Text.Encoding]::ASCII.GetBytes('WAVE'))
            $writer.Write([System.Text.Encoding]::ASCII.GetBytes('fmt '))
            $writer.Write([int]16)
            $writer.Write([int16]1)
            $writer.Write([int16]1)
            $writer.Write([int]$sampleRate)
            $writer.Write([int]($sampleRate * 2))
            $writer.Write([int16]2)
            $writer.Write([int16]16)
            $writer.Write([System.Text.Encoding]::ASCII.GetBytes('data'))
            $writer.Write([int]($sampleCount * 2))
            for ($i = 0; $i -lt $sampleCount; $i++) {
                $time = $i / [double]$sampleRate
                $progress = $i / [double]$sampleCount
                $envelope = [Math]::Min(1.0, $progress * 18) * [Math]::Pow(1.0 - $progress, 2.2)
                $frequency = 1050 - (520 * $progress)
                $phase = 2.0 * [Math]::PI * $frequency * $time
                $wave = ([Math]::Sin($phase) * 0.72) + ([Math]::Sin($phase * 2.13) * 0.20) + ([Math]::Sin($phase * 3.7) * 0.08)
                $sample = [int16]([Math]::Max(-32767, [Math]::Min(32767, ($wave * $envelope * 5200))))
                $writer.Write($sample)
            }
            $writer.Flush()
            $writer.Dispose()
        }
        $script:wandPlayer = New-Object System.Media.SoundPlayer($soundPath)
        $script:wandPlayer.Load()
    } catch {
        Write-AppLog "Initialize-WandSound failed: $($_ | Out-String)"
    }
}

function Play-WandSound {
    try { if ($null -ne $script:wandPlayer) { $script:wandPlayer.Play() } }
    catch { Write-AppLog "Play-WandSound failed: $($_ | Out-String)" }
}

function Start-Snow {
    if ($script:snowflakes.Count -eq 0) {
        for ($index = 0; $index -lt 42; $index++) {
            $flake = New-Object System.Windows.Shapes.Ellipse
            $size = 2.5 + ($script:snowRandom.NextDouble() * 4.5)
            $flake.Width = $size
            $flake.Height = $size
            $flake.Fill = [Windows.Media.Brushes]::White
            $flake.Opacity = 0.45 + ($script:snowRandom.NextDouble() * 0.5)
            [System.Windows.Controls.Canvas]::SetLeft($flake, $script:snowRandom.NextDouble() * [Math]::Max(1, $script:SnowCanvas.ActualWidth))
            [System.Windows.Controls.Canvas]::SetTop($flake, $script:snowRandom.NextDouble() * [Math]::Max(1, $script:SnowCanvas.ActualHeight))
            $script:SnowCanvas.Children.Add($flake) | Out-Null
            $script:snowflakes.Add([pscustomobject]@{ Shape = $flake; Speed = 0.8 + ($script:snowRandom.NextDouble() * 2.4); Drift = -0.7 + ($script:snowRandom.NextDouble() * 1.4) })
        }
    }
    $script:snowEnabled = $true
    $script:SnowCanvas.Visibility = [System.Windows.Visibility]::Visible
    $script:SnowToggleButton.Content = '❄ Снег: вкл'
    $script:snowTimer.Start()
}

function Stop-Snow {
    $script:snowEnabled = $false
    $script:snowTimer.Stop()
    $script:SnowCanvas.Visibility = [System.Windows.Visibility]::Collapsed
    $script:SnowToggleButton.Content = '❄ Снег: выкл'
}

$script:snowTimer.Add_Tick({
    $width = [Math]::Max(1, $script:SnowCanvas.ActualWidth)
    $height = [Math]::Max(1, $script:SnowCanvas.ActualHeight)
    foreach ($flake in $script:snowflakes) {
        $left = [System.Windows.Controls.Canvas]::GetLeft($flake.Shape) + $flake.Drift
        $top = [System.Windows.Controls.Canvas]::GetTop($flake.Shape) + $flake.Speed
        if ($top -gt $height + 8) { $top = -8; $left = $script:snowRandom.NextDouble() * $width }
        if ($left -lt -8) { $left = $width + 8 }
        if ($left -gt $width + 8) { $left = -8 }
        [System.Windows.Controls.Canvas]::SetLeft($flake.Shape, $left)
        [System.Windows.Controls.Canvas]::SetTop($flake.Shape, $top)
    }
})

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
        $activeBookIds = @{}
        foreach ($loan in $script:loans) {
            if ((ConvertTo-DisplayText $loan.status) -eq 'active') { $activeBookIds[(ConvertTo-DisplayText $loan.bookId)] = $true }
        }
        $bookRows = foreach ($book in $script:books) {
            $bookIdText = ConvertTo-DisplayText $book.id
            [pscustomobject]@{
                id = $bookIdText
                title = ConvertTo-DisplayText $book.title
                author = ConvertTo-DisplayText $book.author
                genre = ConvertTo-DisplayText $book.genre
                year = ConvertTo-DisplayText $book.year
                availabilityLabel = if ($activeBookIds.ContainsKey($bookIdText)) { 'Выдана читателю' } else { 'Доступна' }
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
        $availableBooks = @($script:books | Where-Object { -not $activeBookIds.ContainsKey((ConvertTo-DisplayText $_.id)) })
        $bookChoices = foreach ($book in $availableBooks) {
            [pscustomobject]@{ Id = [int]$book.id; Label = ((ConvertTo-DisplayText $book.title) + ' — ' + (ConvertTo-DisplayText $book.author)) }
        }
        if ($bookChoices.Count -eq 0) {
            $bookChoices = @([pscustomobject]@{ Id = 0; Label = 'Нет доступных книг — верните выданную книгу' })
            $script:LoanAvailabilityText.Text = 'Все книги сейчас выданы. Верните книгу, чтобы она снова появилась здесь.'
        } else {
            $script:LoanAvailabilityText.Text = "Свободно книг: $($availableBooks.Count). Выданные книги скрыты из списка."
        }
        $memberChoices = foreach ($member in $script:members) {
            [pscustomobject]@{ Id = $member.id; Label = ($member.name + ' — ' + $member.email) }
        }
        $script:LoanBook.ItemsSource = $null
        $script:LoanBook.ItemsSource = @($bookChoices)
        $script:LoanBook.SelectedIndex = -1
        $script:LoanMember.ItemsSource = $null
        $script:LoanMember.ItemsSource = @($memberChoices)
        $script:LoanMember.SelectedIndex = -1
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

$SnowToggleButton.Add_Click({
    Play-WandSound
    if ($script:snowEnabled) { Stop-Snow } else { Start-Snow }
})
$RefreshButton.Add_Click({ Play-WandSound; Refresh-Data })
$AddBookButton.Add_Click({
    Play-WandSound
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
    Play-WandSound
    try {
        if ([string]::IsNullOrWhiteSpace($MemberName.Text) -or [string]::IsNullOrWhiteSpace($MemberEmail.Text)) { throw 'Заполни имя и электронную почту.' }
        $null = Invoke-Api "$memberUrl/members" 'POST' @{ name = $MemberName.Text.Trim(); email = $MemberEmail.Text.Trim() }
        $MemberName.Clear(); $MemberEmail.Clear()
        Refresh-Data; Show-Status 'Читатель зарегистрирован.'
    } catch { Show-Status $_.Exception.Message $true }
})
$CreateLoanButton.Add_Click({
    Play-WandSound
    try {
        if ($null -eq $LoanBook.SelectedItem -or $null -eq $LoanMember.SelectedItem) { throw 'Выбери книгу и читателя.' }
        if ([int]$LoanBook.SelectedItem.Id -le 0) { throw 'Нет свободных книг. Верни активную выдачу, чтобы книга снова стала доступна.' }
        $result = Invoke-Api "$loanUrl/loans" 'POST' @{ bookId = [int]$LoanBook.SelectedItem.Id; memberId = [int]$LoanMember.SelectedItem.Id }
        Refresh-Data; Show-Status "Выдача №$($result.id) создана. Проверено сервисами каталога и читателей."
    } catch { Show-Status $_.Exception.Message $true }
})
$ReturnLoanButton.Add_Click({
    Play-WandSound
    try {
        if ($null -eq $LoansGrid.SelectedItem) { throw 'Выбери выдачу в таблице.' }
        $selected = $LoansGrid.SelectedItem
        if ($selected.status -ne 'active') { throw 'Эта книга уже возвращена.' }
        $null = Invoke-Api "$loanUrl/loans/$($selected.id)/return" 'POST'
        Refresh-Data; Show-Status "Выдача №$($selected.id): книга возвращена."
    } catch { Show-Status $_.Exception.Message $true }
})

$window.Add_ContentRendered({
    Initialize-WandSound
    Restore-AppState
    Refresh-Data
    Start-Snow
    $Tabs.Add_SelectionChanged({ Play-WandSound; Save-AppState })
    $LoanBook.Add_SelectionChanged({ Play-WandSound })
    $LoanMember.Add_SelectionChanged({ Play-WandSound })
    $BooksGrid.Add_SelectionChanged({ Play-WandSound })
    $MembersGrid.Add_SelectionChanged({ Play-WandSound })
    $LoansGrid.Add_SelectionChanged({ Play-WandSound })
})
$stateFields = @($BookTitle, $BookAuthor, $BookGenre, $BookYear, $MemberName, $MemberEmail)
foreach ($field in $stateFields) { $field.Add_TextChanged({ Save-AppState }) }
$Tabs.Add_SelectionChanged({ Save-AppState })
$window.Add_Closing({ $script:snowTimer.Stop(); if ($null -ne $script:wandPlayer) { $script:wandPlayer.Stop(); $script:wandPlayer.Dispose() }; Save-AppState })
$null = $window.ShowDialog()
