Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Runtime.WindowsRuntime

$null = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager, Windows.Media.Control, ContentType=WindowsRuntime]
$null = [Windows.Storage.Streams.IRandomAccessStreamWithContentType, Windows.Storage.Streams, ContentType=WindowsRuntime]
$null = [Windows.Storage.Streams.IInputStream, Windows.Storage.Streams, ContentType=WindowsRuntime]

$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
    $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
function Await($op, $type) {
    $task = $asTask.MakeGenericMethod($type).Invoke($null, @($op))
    if ($task.Wait(2000)) { $task.Result }
}

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="MusicWidget" Width="460" Height="84" WindowStyle="None" AllowsTransparency="True"
        Background="Transparent" Topmost="False" ShowInTaskbar="False" ResizeMode="NoResize"
        FontFamily="Segoe UI Variable Text, Segoe UI">
  <Window.Resources>
    <SolidColorBrush x:Key="Accent" Color="#B9A8FF"/>
    <SolidColorBrush x:Key="Bg" Color="#E6201B33"/>
    <Style TargetType="Button">
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="FontFamily" Value="Segoe Fluent Icons, Segoe MDL2 Assets"/>
      <Setter Property="FontSize" Value="15"/>
      <Setter Property="Width" Value="32"/>
      <Setter Property="Height" Value="32"/>
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="Transparent" CornerRadius="8">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Background" Value="#33FFFFFF"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Fill" TargetType="RepeatButton">
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RepeatButton">
        <Border Background="Transparent"><Border Height="4" CornerRadius="2" Background="{TemplateBinding Background}"/></Border>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <ControlTemplate x:Key="Line" TargetType="Slider">
            <Grid Height="18" Background="Transparent">
              <Border Height="4" CornerRadius="2" Background="#40FFFFFF"/>
              <Track x:Name="PART_Track">
                <Track.DecreaseRepeatButton><RepeatButton Command="Slider.DecreaseLarge" Style="{StaticResource Fill}" Background="{DynamicResource Accent}"/></Track.DecreaseRepeatButton>
                <Track.IncreaseRepeatButton><RepeatButton Command="Slider.IncreaseLarge" Style="{StaticResource Fill}" Background="Transparent"/></Track.IncreaseRepeatButton>
                <Track.Thumb><Thumb Width="8" Height="8"><Thumb.Template><ControlTemplate TargetType="Thumb"><Ellipse Fill="White"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb>
              </Track>
            </Grid>
          </ControlTemplate>
    <Style x:Key="Tile" TargetType="Button">
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Margin" Value="5"/>
      <Setter Property="BorderBrush" Value="{DynamicResource Accent}"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="2" CornerRadius="12">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#33FFFFFF"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
  </Window.Resources>
  <Border CornerRadius="14" Background="{DynamicResource Bg}" BorderBrush="#40FFFFFF" BorderThickness="1">
    <Grid Margin="12,0,12,0">
      <StackPanel x:Name="Main" Orientation="Horizontal" VerticalAlignment="Center">
        <Grid x:Name="CoverBox" Width="56" Height="56">
          <Border CornerRadius="10" Background="#40FFFFFF"/>
          <TextBlock Text="&#x266B;" FontSize="26" Foreground="White" HorizontalAlignment="Center" VerticalAlignment="Center"/>
          <Border x:Name="Cover" CornerRadius="10"/>
          <Image x:Name="Badge" Width="20" Height="20" HorizontalAlignment="Right" VerticalAlignment="Bottom" Margin="0,0,-5,-5"/>
        </Grid>
        <StackPanel x:Name="Info" Width="128" Margin="14,0,8,0" VerticalAlignment="Center">
          <TextBlock x:Name="Song" Text="Ничего не играет" Foreground="White" FontSize="14" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
          <DockPanel>
            <Button x:Name="Open" Content="&#xE8A7;" DockPanel.Dock="Right" Width="18" Height="18" FontSize="10" ToolTip="Открыть плеер"/>
            <TextBlock x:Name="Artist" Text="Включите музыку" Foreground="#C8FFFFFF" FontSize="12" TextTrimming="CharacterEllipsis"/>
          </DockPanel>
          <Slider x:Name="Bar" Template="{StaticResource Line}" Maximum="1" IsMoveToPointEnabled="True" Focusable="False" ToolTip="Перемотка"/>
        </StackPanel>
        <StackPanel x:Name="Controls" Orientation="Horizontal" HorizontalAlignment="Center">
        <Button x:Name="Prev" Content="&#xE892;" ToolTip="Предыдущий трек"/>
        <Button x:Name="Back" ToolTip="Назад на 10 секунд">
          <Grid>
            <TextBlock Text="&#xE72C;" FontSize="22" RenderTransformOrigin="0.5,0.5"><TextBlock.RenderTransform><ScaleTransform ScaleX="-1"/></TextBlock.RenderTransform></TextBlock>
            <TextBlock Text="10" FontFamily="Segoe UI" FontSize="8" HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Grid>
        </Button>
        <Button x:Name="Play" Content="&#xE768;" FontSize="20"/>
        <Button x:Name="Fwd" ToolTip="Вперёд на 10 секунд">
          <Grid>
            <TextBlock Text="&#xE72C;" FontSize="22"/>
            <TextBlock Text="10" FontFamily="Segoe UI" FontSize="8" HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Grid>
        </Button>
        <Button x:Name="Next" Content="&#xE893;" ToolTip="Следующий трек"/>
        </StackPanel>
        <Slider x:Name="Vol" Template="{StaticResource Line}" Width="52" Margin="8,0,0,0" Maximum="1" IsMoveToPointEnabled="True" VerticalAlignment="Center" Focusable="False" ToolTip="Громкость">
          
        </Slider>
      </StackPanel>
      <Grid x:Name="Panel" Margin="-5,24,-5,8" Visibility="Collapsed">
        <Grid x:Name="Choices">
          <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition/><ColumnDefinition x:Name="Col3"/></Grid.ColumnDefinitions>
          <Grid.RowDefinitions><RowDefinition/><RowDefinition x:Name="Row2"/></Grid.RowDefinitions>
          <Button x:Name="ToSquare" Style="{StaticResource Tile}" Content="Квадратный"/>
          <Button x:Name="ToWide" Grid.Column="1" Style="{StaticResource Tile}" Content="Прямоугольный"/>
          <Button x:Name="Delete" Style="{StaticResource Tile}" Content="Удалить"/>
        </Grid>
        <Grid x:Name="Confirm" Visibility="Collapsed">
          <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition/></Grid.ColumnDefinitions>
          <Grid.RowDefinitions><RowDefinition/><RowDefinition/></Grid.RowDefinitions>
          <TextBlock Grid.ColumnSpan="2" Text="Точно?" Foreground="White" FontSize="15" FontWeight="SemiBold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
          <Button x:Name="Yes" Grid.Row="1" Style="{StaticResource Tile}" Margin="5,0" Content="Да, удалить"/>
          <Button x:Name="No" Grid.Row="1" Grid.Column="1" Style="{StaticResource Tile}" Margin="5,0" Content="Нет"/>
        </Grid>
      </Grid>
      <Button x:Name="Gear" Content="&#xE713;" FontSize="11" Width="18" Height="18" Margin="0,3,-8,0" HorizontalAlignment="Right" VerticalAlignment="Top" ToolTip="Настройки"/>
      <Button x:Name="Close" Content="&#xE8BB;" FontSize="8" Width="18" Height="18" Margin="0,3,12,0" HorizontalAlignment="Right" VerticalAlignment="Top" Visibility="Hidden" ToolTip="Закрыть"/>
      <TextBlock Text="beta 1.6" FontSize="8" Foreground="#70FFFFFF" HorizontalAlignment="Right" VerticalAlignment="Bottom" Margin="0,0,-4,3"/>
    </Grid>
  </Border>
</Window>
'@

$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
'Cover','Song','Artist','Close','Prev','Play','Next','Bar','Back','Fwd','Open','Badge','Vol','Gear','Panel','Choices','Confirm','ToSquare','ToWide','Delete','Yes','No','Col3','Row2','Main','CoverBox','Info','Controls' | ForEach-Object { $ui[$_] = $win.FindName($_) }

$managerType = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager]
$script:manager = $null
$script:key = ''

function Get-Cover($thumb) {
    try {
        $ras = Await ($thumb.OpenReadAsync()) ([Windows.Storage.Streams.IRandomAccessStreamWithContentType])
        $method = [System.IO.WindowsRuntimeStreamExtensions].GetMethod('AsStreamForRead', [type[]]@([Windows.Storage.Streams.IInputStream]))
        $stream = $method.Invoke($null, @($ras))
        $memory = New-Object IO.MemoryStream
        $stream.CopyTo($memory)
        $memory.Position = 0
        $img = New-Object Windows.Media.Imaging.BitmapImage
        $img.BeginInit()
        $img.CacheOption = 'OnLoad'
        $img.StreamSource = $memory
        $img.EndInit()
        $brush = New-Object Windows.Media.ImageBrush $img
        $brush.Stretch = 'UniformToFill'
        $brush
    } catch { $null }
}

Add-Type -AssemblyName System.Drawing
$script:wall = ''
function Update-Accent {
    try {
        $desk = Get-ItemProperty 'HKCU:\Control Panel\Desktop'
        $file = Join-Path $env:APPDATA 'Microsoft\Windows\Themes\TranscodedWallpaper'
        if (-not $desk.WallPaper -or -not (Test-Path $file)) { $file = $null }
        $solid = (Get-ItemProperty 'HKCU:\Control Panel\Colors').Background
        $stamp = if ($file) { "$((Get-Item $file).LastWriteTimeUtc.Ticks)" } else { "$solid" }
        if ($stamp -eq $script:wall) { return }
        if ($file) {
            $img = New-Object Windows.Media.Imaging.BitmapImage
            $img.BeginInit(); $img.CacheOption = 'OnLoad'; $img.CreateOptions = 'IgnoreImageCache'
            $img.DecodePixelWidth = 48; $img.UriSource = [Uri]$file; $img.EndInit()
            $bmp = New-Object Windows.Media.Imaging.FormatConvertedBitmap($img, [Windows.Media.PixelFormats]::Bgra32, $null, 0)
            $stride = $bmp.PixelWidth * 4
            $px = New-Object byte[] ($stride * $bmp.PixelHeight)
            $bmp.CopyPixels($px, $stride, 0)
        } else {
            $c = $solid.Split(' ')
            $px = [byte[]]@($c[2], $c[1], $c[0], 255)
        }
        $w = New-Object double[] 12; $r = New-Object double[] 12; $g = New-Object double[] 12; $b = New-Object double[] 12
        for ($i = 0; $i -lt $px.Length; $i += 4) {
            $max = [Math]::Max($px[$i], [Math]::Max($px[$i+1], $px[$i+2]))
            $min = [Math]::Min($px[$i], [Math]::Min($px[$i+1], $px[$i+2]))
            if ($max -lt 50 -or ($max - $min) -lt 30) { continue }
            $weight = ($max - $min) / $max * ($max - $min)
            $k = [int][Math]::Floor([Drawing.Color]::FromArgb($px[$i+2], $px[$i+1], $px[$i]).GetHue() / 30) % 12
            $w[$k] += $weight; $r[$k] += $weight * $px[$i+2]; $g[$k] += $weight * $px[$i+1]; $b[$k] += $weight * $px[$i]
        }
        $best = 0
        for ($k = 1; $k -lt 12; $k++) { if ($w[$k] -gt $w[$best]) { $best = $k } }
        if ($w[$best] -gt 0) { $rgb = @(($r[$best] / $w[$best]), ($g[$best] / $w[$best]), ($b[$best] / $w[$best])) }
        else { $rgb = @(200, 200, 205) }
        $up = 240 / [Math]::Max(1, ($rgb | Measure-Object -Maximum).Maximum)
        $accent = [Windows.Media.Color]::FromRgb([byte][Math]::Min(255, $rgb[0]*$up), [byte][Math]::Min(255, $rgb[1]*$up), [byte][Math]::Min(255, $rgb[2]*$up))
        $back = [Windows.Media.Color]::FromArgb(225, [byte]($accent.R*0.28), [byte]($accent.G*0.28), [byte]($accent.B*0.28))
        $win.Resources['Accent'] = (New-Object Windows.Media.SolidColorBrush $accent).psobject.BaseObject
        $win.Resources['Bg'] = (New-Object Windows.Media.SolidColorBrush $back).psobject.BaseObject
        $script:wall = $stamp
    } catch { }
}

$script:source = ''
function Update-Badge($id) {
    if ($id -eq $script:source) { return }
    $script:source = $id
    $ui.Badge.Source = $null
    try {
        $name = if ($id -like '*.exe') { [IO.Path]::GetFileNameWithoutExtension($id) }
                elseif ($id -eq '308046B0AF4A39CB') { 'firefox' }
                elseif ($id -like '*Spotify*') { 'spotify' }
                elseif ($id -like 'MSEdge*') { 'msedge' }
                elseif ($id -like 'Chrome*') { 'chrome' }
                else { (Get-StartApps | Where-Object { $_.AppID -eq $id } | Select-Object -First 1).Name }
        if (-not $name) { return }
        $proc = Get-Process | Where-Object { ($_.ProcessName -eq $name -or $_.Description -eq $name) -and $_.Path } | Select-Object -First 1
        if ($proc) {
            $icon = [Drawing.Icon]::ExtractAssociatedIcon($proc.Path)
            $ui.Badge.Source = [Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($icon.Handle, [Windows.Int32Rect]::Empty, [Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
        }
    } catch { }
}

function Skip-Seconds($sec) {
    $s = $script:manager.GetCurrentSession()
    if (-not $s) { return }
    $t = $s.GetTimelineProperties()
    $pos = $t.Position.TotalSeconds
    if ("$($s.GetPlaybackInfo().PlaybackStatus)" -eq 'Playing') { $pos += ([DateTimeOffset]::Now - $t.LastUpdatedTime).TotalSeconds }
    $pos = [Math]::Max(0, $pos + $sec)
    if ($t.EndTime.TotalSeconds -gt 0) { $pos = [Math]::Min($pos, $t.EndTime.TotalSeconds) }
    $null = $s.TryChangePlaybackPositionAsync([long]($pos * 10000000))
}

function Update-Widget {
    Update-Accent
    if (-not $ui.Vol.IsMouseCaptureWithin) { try { $ui.Vol.Value = [AudioVolume]::Get() } catch { } }
    try {
        $s = $script:manager.GetCurrentSession()
        if (-not $s) {
            $ui.Song.Text = 'Ничего не играет'
            $ui.Artist.Text = 'Включите музыку в любом плеере'
            $ui.Cover.Background = $null
            $ui.Badge.Source = $null
            $script:source = ''
            $ui.Bar.Value = 0
            $ui.Play.Content = [string][char]0xE768
            $script:key = ''
            return
        }
        Update-Badge $s.SourceAppUserModelId
        $p = Await ($s.TryGetMediaPropertiesAsync()) ([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties])
        $playing = "$($s.GetPlaybackInfo().PlaybackStatus)" -eq 'Playing'
        $ui.Play.Content = [string][char]$(if ($playing) { 0xE769 } else { 0xE768 })
        if ($p) {
            $new = "$($p.Title)|$($p.Artist)"
            if ($new -ne $script:key) {
                $script:key = $new
                $script:tries = 0
                $ui.Cover.Background = $null
                $ui.Song.Text = $p.Title
                $ui.Artist.Text = $p.Artist
                $ui.Song.ToolTip = $p.Title
            }
            if (-not $ui.Cover.Background -and $p.Thumbnail -and $script:tries -lt 5) {
                $script:tries++
                $ui.Cover.Background = Get-Cover $p.Thumbnail
            }
        }
        $t = $s.GetTimelineProperties()
        $end = $t.EndTime.TotalSeconds
        if ($end -gt 0) {
            $pos = $t.Position.TotalSeconds
            if ($playing) { $pos += ([DateTimeOffset]::Now - $t.LastUpdatedTime).TotalSeconds }
            if (-not $ui.Bar.IsMouseCaptureWithin) { $ui.Bar.Value = [Math]::Min(1, $pos / $end) }
        } else { $ui.Bar.Value = 0 }
    } catch { }
}

$ui.Play.Add_Click({ $s = $script:manager.GetCurrentSession(); if ($s) { $null = $s.TryTogglePlayPauseAsync() } })
$ui.Next.Add_Click({ $s = $script:manager.GetCurrentSession(); if ($s) { $null = $s.TrySkipNextAsync() } })
$ui.Prev.Add_Click({ $s = $script:manager.GetCurrentSession(); if ($s) { $null = $s.TrySkipPreviousAsync() } })
$ui.Back.Add_Click({ Skip-Seconds -10 })
$ui.Fwd.Add_Click({ Skip-Seconds 10 })
$ui.Open.Add_Click({
    $id = $script:source
    if (-not $id) { return }
    try {
        if ($id -like '*.exe') {
            $proc = Get-Process ([IO.Path]::GetFileNameWithoutExtension($id)) -ErrorAction Stop | Where-Object { $_.Path } | Select-Object -First 1
            Start-Process $proc.Path
        } else { Start-Process "shell:AppsFolder\$id" }
    } catch { }
})
try { $ui.Vol.Value = [AudioVolume]::Get() } catch { }
$ui.Vol.Add_ValueChanged({ try { [AudioVolume]::Set([single]$ui.Vol.Value) } catch { } })
$win.Add_MouseEnter({ $ui.Close.Visibility = 'Visible' })
$win.Add_MouseLeave({ $ui.Close.Visibility = 'Hidden' })
Update-Accent
$ui.Bar.Add_PreviewMouseLeftButtonUp({
    $s = $script:manager.GetCurrentSession()
    if (-not $s) { return }
    $t = $s.GetTimelineProperties()
    $end = $t.EndTime.TotalSeconds
    if ($end -gt 0) { $null = $s.TryChangePlaybackPositionAsync([long]($ui.Bar.Value * $end * 10000000)) }
})

$shapeFile = Join-Path $env:APPDATA 'MusicWidget\shape.txt'
function Set-Shape($shape) {
    $square = $shape -eq 'square'
    if ($square) {
        $win.Width = 260; $win.Height = 260
        $ui.Main.Orientation = 'Vertical'
        $ui.CoverBox.Width = 108; $ui.CoverBox.Height = 108
        $ui.Info.Width = 200; $ui.Info.Margin = '0,8,0,4'
        $ui.Vol.Width = 160; $ui.Vol.Margin = '0,4,0,0'
    } else {
        $win.Width = 460; $win.Height = 84
        $ui.Main.Orientation = 'Horizontal'
        $ui.CoverBox.Width = 56; $ui.CoverBox.Height = 56
        $ui.Info.Width = 128; $ui.Info.Margin = '14,0,8,0'
        $ui.Vol.Width = 52; $ui.Vol.Margin = '8,0,0,0'
    }
    $align = if ($square) { 'Center' } else { 'Stretch' }
    $ui.Song.TextAlignment = if ($square) { 'Center' } else { 'Left' }
    $ui.Artist.HorizontalAlignment = $align
    $star = New-Object Windows.GridLength(1, [Windows.GridUnitType]::Star)
    $zero = New-Object Windows.GridLength(0)
    $ui.Col3.Width = if ($square) { $zero } else { $star }
    $ui.Row2.Height = if ($square) { $star } else { $zero }
    [Windows.Controls.Grid]::SetRow($ui.Delete, [int]$square)
    [Windows.Controls.Grid]::SetColumn($ui.Delete, $(if ($square) { 0 } else { 2 }))
    [Windows.Controls.Grid]::SetColumnSpan($ui.Delete, $(if ($square) { 2 } else { 1 }))
    # keep the widget on screen after it changes size
    $vr = [Windows.SystemParameters]::VirtualScreenLeft + [Windows.SystemParameters]::VirtualScreenWidth
    $vb = [Windows.SystemParameters]::VirtualScreenTop + [Windows.SystemParameters]::VirtualScreenHeight
    if ($win.Left + $win.Width -gt $vr) { $win.Left = $vr - $win.Width - 16 }
    if ($win.Top + $win.Height -gt $vb) { $win.Top = $vb - $win.Height - 56 }
}
function Save-Shape($shape) {
    $null = New-Item -ItemType Directory -Force -Path (Split-Path $shapeFile)
    Set-Content $shapeFile $shape
    Set-Shape $shape
}
function Show-Settings($open) {
    $ui.Panel.Visibility = if ($open) { 'Visible' } else { 'Collapsed' }
    $ui.Main.Visibility = if ($open) { 'Hidden' } else { 'Visible' }
    $ui.Choices.Visibility = 'Visible'
    $ui.Confirm.Visibility = 'Collapsed'
}
$ui.Gear.Add_Click({ Show-Settings ($ui.Panel.Visibility -ne 'Visible') })
$ui.ToSquare.Add_Click({ Save-Shape 'square'; Show-Settings $false })
$ui.ToWide.Add_Click({ Save-Shape 'wide'; Show-Settings $false })
$ui.Delete.Add_Click({ $ui.Choices.Visibility = 'Collapsed'; $ui.Confirm.Visibility = 'Visible' })
$ui.No.Add_Click({ Show-Settings $false })
$ui.Yes.Add_Click({ Start-Process ([AudioVolume].Assembly.Location) '--uninstall-now' })
$saved = if (Test-Path $shapeFile) { (Get-Content $shapeFile -Raw).Trim() } else { 'wide' }
Set-Shape $saved
$ui.Close.Add_Click({ $win.Close() })
$win.Add_MouseLeftButtonDown({
    $win.DragMove()
    $null = New-Item -ItemType Directory -Force -Path (Join-Path $env:APPDATA 'MusicWidget')
    [IO.File]::WriteAllText((Join-Path $env:APPDATA 'MusicWidget\position.txt'),
        $win.Left.ToString([Globalization.CultureInfo]::InvariantCulture) + ';' + $win.Top.ToString([Globalization.CultureInfo]::InvariantCulture))
})

$area = [Windows.SystemParameters]::WorkArea
$win.Left = $area.Right - $win.Width - 16
$win.Top = $area.Bottom - $win.Height - 16

$shell = [long]$args[0]
$posDir = Join-Path $env:APPDATA 'MusicWidget'
$posFile = Join-Path $posDir 'position.txt'
$inv = [Globalization.CultureInfo]::InvariantCulture
if (Test-Path $posFile) {
    try {
        $xy = (Get-Content $posFile -Raw).Trim().Split(';')
        $x = [double]::Parse($xy[0], $inv); $y = [double]::Parse($xy[1], $inv)
        $vx = [Windows.SystemParameters]::VirtualScreenLeft; $vy = [Windows.SystemParameters]::VirtualScreenTop
        if ($x -ge $vx -and $y -ge $vy -and
            $x -lt $vx + [Windows.SystemParameters]::VirtualScreenWidth - 40 -and
            $y -lt $vy + [Windows.SystemParameters]::VirtualScreenHeight - 40) { $win.Left = $x; $win.Top = $y }
    } catch { }
}
$win.Add_SourceInitialized({ (New-Object Windows.Interop.WindowInteropHelper $win).Owner = [IntPtr]$shell })

$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(1)
$timer.Add_Tick({ Update-Widget })
$win.Add_ContentRendered({
    Set-Shape $saved
    $script:manager = Await ($managerType::RequestAsync()) $managerType
    Update-Widget
    $timer.Start()
})
$null = $win.ShowDialog()
$timer.Stop()
