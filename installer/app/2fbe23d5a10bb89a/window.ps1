# The installer's window. It only shows things: update.ps1 updates a pack and get.ps1 downloads one, the same way with or without it. If the window can't open, update.ps1 runs in a plain console instead.
param([string]$List = "", [string]$Boot = "", [string]$Cache = "", [switch]$NoShow)
$here = Split-Path -Parent $MyInvocation.MyCommand.Path; $engine = Join-Path $here "update.ps1"; $getter = Join-Path $here "get.ps1"
try {
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms
. (Join-Path $here "lib.ps1"); $net = $List -and (Test-Path -LiteralPath $List); $u = if ($net) { Read-List $List } else { $null }

function Frame($name, $inner, $extra = "") { @"
<Grid x:Name="$name" $extra><Border BorderBrush="#7f52f0" BorderThickness="1" Background="#0c0a13" Padding="16,13">$inner</Border>
<Rectangle Width="5" Height="5" Fill="#ffc928" HorizontalAlignment="Left" VerticalAlignment="Top" Margin="-2"/><Rectangle Width="5" Height="5" Fill="#ffc928" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="-2"/>
<Rectangle Width="5" Height="5" Fill="#ffc928" HorizontalAlignment="Left" VerticalAlignment="Bottom" Margin="-2"/><Rectangle Width="5" Height="5" Fill="#ffc928" HorizontalAlignment="Right" VerticalAlignment="Bottom" Margin="-2"/>
<Rectangle Width="44" Height="2" Fill="#ffc928" HorizontalAlignment="Left" VerticalAlignment="Top" Margin="18,0"/><Rectangle Width="44" Height="2" Fill="#ffc928" HorizontalAlignment="Right" VerticalAlignment="Bottom" Margin="18,0"/></Grid>
"@ }
$blocks = (0..23 | ForEach-Object { '<Rectangle Margin="1.5,0" Fill="#221b35"/>' }) -join ""
[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Cobblemon League Installer" Width="760" Height="604" WindowStyle="None" ResizeMode="CanMinimize"
 WindowStartupLocation="CenterScreen" Background="#06050a" Foreground="#ece8ff" FontFamily="Consolas" FontSize="14" UseLayoutRounding="True" SnapsToDevicePixels="True" TextOptions.TextFormattingMode="Display">
 <Window.Resources>
  <Style x:Key="base" TargetType="Button"><Setter Property="Cursor" Value="Hand"/><Setter Property="Height" Value="46"/><Setter Property="Margin" Value="0,0,14,0"/><Setter Property="FocusVisualStyle"><Setter.Value><Style><Setter Property="Control.Template"><Setter.Value><ControlTemplate><Rectangle Stroke="#ece8ff" StrokeThickness="1" StrokeDashArray="3 2" Margin="-4"/></ControlTemplate></Setter.Value></Setter></Style></Setter.Value></Setter></Style>
  <Style x:Key="gold" TargetType="Button" BasedOn="{StaticResource base}"><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Grid><Rectangle x:Name="s" Fill="#7f52f0" Margin="4,4,-4,-4" Visibility="Hidden"/><Border x:Name="b" Background="#ffc928" Padding="24,0"><ContentPresenter VerticalAlignment="Center" HorizontalAlignment="Center"/></Border></Grid>
   <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="s" Property="Visibility" Value="Visible"/><Setter TargetName="b" Property="Background" Value="#ffdb6b"/></Trigger><Trigger Property="IsPressed" Value="True"><Setter TargetName="s" Property="Visibility" Value="Hidden"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="line" TargetType="Button" BasedOn="{StaticResource base}"><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="b" BorderBrush="#7f52f0" BorderThickness="1" Background="#06050a" Padding="20,0"><ContentPresenter VerticalAlignment="Center" HorizontalAlignment="Center"/></Border>
   <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#221640"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="tiny" TargetType="Button"><Setter Property="Width" Value="46"/><Setter Property="Foreground" Value="#a49cc0"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="b" Background="Transparent"><ContentPresenter VerticalAlignment="Center" HorizontalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#3b2e60"/><Setter Property="Foreground" Value="#ece8ff"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style TargetType="ListBoxItem"><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,8,7"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem"><Border x:Name="b" BorderBrush="#3b2e60" BorderThickness="1" Background="#0c0a13" Padding="13,8"><DockPanel><Rectangle x:Name="d" Width="10" Height="10" Fill="#221b35" Stroke="#7f52f0" StrokeThickness="1" Margin="0,0,13,0" DockPanel.Dock="Left"/><ContentPresenter/></DockPanel></Border>
   <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#151022"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#ffc928"/><Setter TargetName="d" Property="Fill" Value="#ffc928"/><Setter TargetName="d" Property="Stroke" Value="#ffc928"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style TargetType="ScrollBar"><Setter Property="Width" Value="8"/><Setter Property="MinWidth" Value="8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar"><Grid Background="#0c0a13"><Track x:Name="PART_Track" IsDirectionReversed="True"><Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Rectangle Fill="#7f52f0"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb></Track></Grid></ControlTemplate></Setter.Value></Setter></Style>
 </Window.Resources>
 <Border BorderBrush="#7f52f0" BorderThickness="1"><DockPanel>
  <DockPanel x:Name="bar" DockPanel.Dock="Top" Height="40" Background="#09070e">
   <Button x:Name="x" DockPanel.Dock="Right" Style="{StaticResource tiny}" AutomationProperties.Name="Close"><Path Data="M0,0 L10,10 M10,0 L0,10" Stroke="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}" StrokeThickness="1.5"/></Button>
   <Button x:Name="min" DockPanel.Dock="Right" Style="{StaticResource tiny}" AutomationProperties.Name="Minimize"><Path Data="M0,0 L11,0" Stroke="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}" StrokeThickness="1.5"/></Button>
   <StackPanel Orientation="Horizontal" Margin="15,0" VerticalAlignment="Center"><Rectangle Width="10" Height="10" Fill="#7f52f0" Margin="0,0,7,0"/><Rectangle Width="10" Height="10" Fill="#ffc928" Margin="0,0,7,0"/><Rectangle Width="10" Height="10" Fill="#3b2e60" Margin="0,0,14,0"/><TextBlock FontSize="13" Foreground="#a49cc0">jcl / <Run Foreground="#ece8ff">installer</Run></TextBlock></StackPanel>
  </DockPanel>
  <Border DockPanel.Dock="Top" Height="188" BorderBrush="#7f52f0" BorderThickness="0,1"><Grid><Image x:Name="banner" Stretch="UniformToFill"/>
   <StackPanel Orientation="Horizontal" VerticalAlignment="Bottom" Margin="28,0,0,20"><Image x:Name="logo" Width="64" Height="64" Margin="0,0,18,0" RenderOptions.BitmapScalingMode="NearestNeighbor"/>
    <StackPanel VerticalAlignment="Center"><Image x:Name="title" HorizontalAlignment="Left"/><StackPanel Orientation="Horizontal" Margin="0,11,0,0"><Border Background="#ffc928" Padding="8,2"><TextBlock x:Name="ver" Foreground="#0a0812" FontWeight="Bold" FontSize="13"/></Border><TextBlock x:Name="from" Foreground="#bdb5d8" FontSize="13" Margin="12,2,0,0"/></StackPanel></StackPanel></StackPanel></Grid></Border>
  <Grid Margin="28,24,28,26"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
   <Image x:Name="head" HorizontalAlignment="Left"/>
   <StackPanel Grid.Row="1" Margin="0,16,0,0">
    <TextBlock x:Name="text" TextWrapping="Wrap" LineHeight="21" Foreground="#a49cc0"/>
    <ListBox x:Name="list" Margin="0,14,0,0" MaxHeight="168" Background="Transparent" BorderThickness="0" Padding="0" ScrollViewer.HorizontalScrollBarVisibility="Disabled" VirtualizingPanel.IsVirtualizing="False"/>
    $(Frame "one" '<StackPanel><TextBlock x:Name="where" FontSize="15" FontWeight="Bold" Foreground="#ffc928"/><TextBlock x:Name="path" Foreground="#a49cc0" FontSize="13" Margin="0,4,0,0" TextTrimming="CharacterEllipsis"/></StackPanel>' 'Margin="2,18,2,0"')
    <StackPanel x:Name="prog" Margin="0,22,0,0"><UniformGrid x:Name="cells" Rows="1" Height="18" Margin="-1.5,0">$blocks</UniformGrid><DockPanel Margin="0,12,0,0"><TextBlock x:Name="pct" DockPanel.Dock="Right" Foreground="#ffc928" FontWeight="Bold"/><TextBlock x:Name="now" Foreground="#ece8ff" TextTrimming="CharacterEllipsis"/></DockPanel></StackPanel>
    <TextBlock x:Name="more" TextWrapping="Wrap" LineHeight="20" FontSize="13" Foreground="#857d9f" Margin="0,16,0,0"/>
   </StackPanel>
   <StackPanel Grid.Row="2" Orientation="Horizontal"><Button x:Name="go" Style="{StaticResource gold}" IsDefault="True"/><Button x:Name="alt" Style="{StaticResource line}"/></StackPanel>
  </Grid></DockPanel></Border>
</Window>
"@
$w = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml)); $c = @{}; foreach ($n in "bar","x","min","banner","logo","title","ver","from","head","text","list","one","where","path","prog","cells","pct","now","more","go","alt") { $c[$n] = $w.FindName($n) }
function Pic($n) { $b = New-Object Windows.Media.Imaging.BitmapImage; $b.BeginInit(); $b.CacheOption = "OnLoad"; $b.UriSource = New-Object Uri (Join-Path (Join-Path $here "art") $n); $b.EndInit(); $b.Freeze(); $b }
function Set-Word($img, $n) { $b = Pic "$n.png"; $img.Source = $b; $img.Width = $b.PixelWidth / 3; $img.Height = $b.PixelHeight / 3 }                       # the words are drawn three times as large, for sharp screens
function Set-Button($b, $n, $say, $do) { $b.IsEnabled = $true; if (-not $n) { $b.Visibility = "Collapsed"; $b.Tag = $null; return }; $i = New-Object Windows.Controls.Image; Set-Word $i $n; $b.Content = $i; [Windows.Automation.AutomationProperties]::SetName($b, $say); $b.Tag = $do; $b.Visibility = "Visible" }
$c.banner.Source = Pic "banner.jpg"; $c.logo.Source = Pic "logo.png"; $w.Icon = $c.logo.Source; Set-Word $c.title "title"; if ($net) { $c.ver.Text = "VERSION $($u.version)"; $c.from.Text = "Installs the pack and keeps it up to date" } else { $c.ver.Text = "OFFLINE" }
$s = @{ busy = $false; row = $null; mb = 0; file = ""; tool = $null; pack = ""; packs = @(); lines = @(); proc = $null; read = $null; after = $null; page = "" }

function PackName($p) { $l = Split-Path -Leaf $p; if (@("minecraft", ".minecraft", "instance") -contains $l) { $l = Split-Path -Leaf (Split-Path -Parent $p) }; $l }
function Show-Page($name, $head, $text, $more = "") { $s.page = $name; Set-Word $c.head $head; [Windows.Automation.AutomationProperties]::SetName($c.head, $name); $c.text.Text = $text; $c.text.Visibility = if ($text) { "Visible" } else { "Collapsed" }; $c.more.Text = $more; foreach ($k in "list", "one", "prog") { $c[$k].Visibility = "Collapsed" } }
function Set-Progress($n) { $c.pct.Text = "$n %"; for ($i = 0; $i -lt $c.cells.Children.Count; $i++) { $c.cells.Children[$i].Fill = if ($i -lt [Math]::Ceiling($n * $c.cells.Children.Count / 100)) { if ($n -ge 100) { "#ffc928" } else { "#7f52f0" } } else { "#221b35" } } }

# runs update.ps1 without a window of its own; what it says is read while it works, so this window never freezes
function Start-Engine($arg, $after, $file = $engine) {
    $i = New-Object Diagnostics.ProcessStartInfo; $i.FileName = Join-Path $PSHOME "powershell.exe"; $i.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$file`" -List $(Quote-Path $List) $arg"; $i.UseShellExecute = $false; $i.CreateNoWindow = $true; $i.RedirectStandardOutput = $true; $i.RedirectStandardInput = $true; $i.StandardOutputEncoding = [Text.Encoding]::UTF8
    $s.busy = $true; $s.lines = @(); $s.after = $after; $s.proc = [Diagnostics.Process]::Start($i); $s.proc.StandardInput.Close(); $s.read = $s.proc.StandardOutput.ReadLineAsync(); $timer.Start()
}
$timer = New-Object Windows.Threading.DispatcherTimer; $timer.Interval = [TimeSpan]::FromMilliseconds(60)
$timer.Add_Tick({ try {
    while ($s.read.IsCompleted) {
        $l = $s.read.Result; if ($null -eq $l) { $timer.Stop(); $s.proc.WaitForExit(); $s.busy = $false; & $s.after $s.proc.ExitCode; return }
        if ($l -match '^@(\d+)$') { Set-Progress ([int]$Matches[1]) } elseif ($l -match '^MB\|(\d+)$') { $c.now.Text = "$($Matches[1]) of $($s.mb) MB" } elseif ($l -match '^Got\|(\d+)\|(\d+)$') { $got = $Matches[1]; $of = $Matches[2]; $c.now.Text = "$(@($s.lines | Where-Object { $_ -like 'Downloading*' })[-1] -replace '\.\.\.$', ''), $got of $of MB" } elseif ($l -match '^Wait\|(.*)$') { $c.now.Text = $Matches[1] } elseif ($l.Trim()) { $s.lines += $l.Trim(); if ($l -match '^(Downloading|Updated|Removed)') { $c.now.Text = $l.Trim() } }
        $s.read = $s.proc.StandardOutput.ReadLineAsync()
    }
} catch { $timer.Stop(); $s.busy = $false; Show-Bad $_.Exception.Message } })
function Quote-Path($p) { '"' + $p.TrimEnd('\') + '"' }

function Show-Bad($why) { Show-Page "bad" "h_bad" $why; Set-Button $c.go "b_again" "Try again" { Start-Find }; Set-Button $c.alt "b_quit" "Close" { $w.Close() } }
function Show-Net { Show-Page "net" "h_net" "I can't reach joeyscobblemonleague.com. Check your internet connection, then try again."; Set-Button $c.go "b_again" "Try again" { if ($Boot) { Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$Boot`"" }; $w.Close() }; Set-Button $c.alt "b_quit" "Close" { $w.Close() } }
function Start-Find {
    if (-not $net) { Show-Net; return }; Show-Page "find" "h_find" "Checking your launchers for the pack."; Set-Button $c.go $null; Set-Button $c.alt $null
    Start-Engine "-Find" { param($code) $s.packs = @(Read-Found); Show-Home }
}
function Read-Found { $s.lines | Where-Object { $_ -match '^(new|old|other)\|' } | ForEach-Object { $k, $v, $l, $p = $_ -split '\|', 4; @{ state = $k; ver = $v; who = $l; path = $p } } }
# One line for every pack there is, and one for every launcher that doesn't have it yet
function Show-Home {
    $rows = @($s.packs | ForEach-Object { $say = if ($_.state -eq "new") { "Up to date" } elseif ($_.state -eq "old") { if ($_.ver -and $_.ver -ne $u.version) { "Version $($_.ver). Update to $($u.version)" } else { "Update to $($u.version)" } } else { "A version I don't know, so I can't update it" }; @{ kind = "pack"; state = $_.state; title = "$($_.who): $(PackName $_.path)"; say = $say; path = $_.path; who = $_.who } })
    foreach ($t in $tools) { if ((Find-Exe $t) -and @($s.packs | Where-Object { $_.who -eq $t.who -and $_.state -ne "other" }).Count -eq 0) { $rows += @{ kind = "tool"; state = "none"; title = $t.name; say = "The pack isn't here yet. Install it, $([Math]::Round($u.($t.kind).size / 1MB)) MB"; tool = $t; who = $t.who; path = "" } } }
    $order = "CurseForge", "Modrinth App", "Prism Launcher"; $rows = @($rows | Sort-Object { $i = [array]::IndexOf($order, $_.who); if ($i -lt 0) { 9 } else { $i } }, { [array]::IndexOf(@("old", "none", "new", "other"), $_.state) }, { $_.title })
    if ($rows.Count -eq 0) { Show-First; return }; if ($rows.Count -eq 1 -and $rows[0].state -eq "old") { Show-Ready $rows[0]; return }; if ($rows.Count -eq 1 -and $rows[0].state -eq "new") { Show-Same $rows[0]; return }
    Show-Page "home" "h_where" $(if (@($rows | Where-Object { $_.state -eq 'old' }).Count) { "There's a new version. Pick where to install or update it." } else { "Pick where you want the pack." }); $c.list.Items.Clear(); foreach ($r in $rows) { Add-Choice $r.title $r.say $r $r.path }
    $c.list.Visibility = "Visible"; $want = 0; for ($i = $rows.Count - 1; $i -ge 0; $i--) { if ($rows[$i].state -eq "none") { $want = $i } }; for ($i = $rows.Count - 1; $i -ge 0; $i--) { if ($rows[$i].state -eq "old") { $want = $i } }; $c.list.SelectedIndex = $want; Set-Go
    Set-Button $c.alt "b_other" "Pick another folder" { Pick-Folder }
}
# the yellow button says what it does to the line that's picked
function Set-Go {
    if ($s.page -ne "home" -or -not $c.list.SelectedItem) { return }; $r = $c.list.SelectedItem.Tag
    if ($r.state -eq "none") { Set-Button $c.go "b_install" "Install here" { Start-Get $c.list.SelectedItem.Tag.tool } } elseif ($r.state -eq "new") { Set-Button $c.go "b_done" "Up to date" { } } else { Set-Button $c.go "b_update" "Update now" { Start-Update $c.list.SelectedItem.Tag } }
    $c.go.IsEnabled = $r.state -eq "old" -or $r.state -eq "none"
}
function Show-None($why) { Show-Page "none" "h_none" $why "CurseForge app: right-click the pack, then Open Folder.`nModrinth App: open the pack, then click the folder button."; Set-Button $c.go "b_pick" "Pick the folder" { Pick-Folder }; Set-Button $c.alt "b_quit" "Close" { $w.Close() } }

# ---- no pack yet: download it and hand it to a launcher
$pc = try { [int]((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB) } catch { 16 }          # how much the game may have depends on what this PC has
$ram = "Give the game $(if ($pc -le 9) { 5120 } elseif ($pc -le 17) { 6144 } else { 8192 }) MB of memory"
$tools = @(
    @{ name = "CurseForge app"; who = "CurseForge"; kind = "zip"; site = "https://www.curseforge.com/download/app"; exe = @("$env:LOCALAPPDATA\Programs\CurseForge Windows\CurseForge.exe", "$env:ProgramFiles\CurseForge Windows\CurseForge.exe"); pass = $false
       steps = "1. Click Open the launcher. Your folder with the pack opens too.`n2. In CurseForge, click Import, then Choose .zip file, and pick the file.`n3. Tick the box, then press All Files. Don't press the orange button: it`n    leaves out files the pack needs.`n4. $($ram): Settings, Minecraft, Java Settings." },
    @{ name = "Modrinth App"; who = "Modrinth App"; kind = "mrpack"; site = "https://modrinth.com/app"; exe = @("$env:LOCALAPPDATA\Modrinth App\Modrinth App.exe", "$env:ProgramFiles\Modrinth App\Modrinth App.exe"); pass = $true
       steps = "1. Click Open the launcher. It starts adding the pack.`n    If it doesn't, press + in the app and pick the file yourself.`n2. If it warns you, press Install anyway.`n3. $($ram): the pack's settings, Java and memory, Customize." },
    @{ name = "Prism Launcher"; who = "Prism Launcher"; kind = "mrpack"; site = "https://prismlauncher.org/download"; exe = @("$env:LOCALAPPDATA\Programs\PrismLauncher\prismlauncher.exe", "$env:ProgramFiles\PrismLauncher\prismlauncher.exe", "${env:ProgramFiles(x86)}\PrismLauncher\prismlauncher.exe"); pass = $true
       steps = "1. Click Open the launcher, then OK in the window that opens.`n2. Prism asks if you trust the pack: tick the box, then press OK.`n3. $($ram): right-click the pack, Edit, Settings, Java." })
function Find-Exe($t) { @($t.exe | Where-Object { Test-Path -LiteralPath $_ })[0] }
function Add-Choice($title, $small, $tag, $tip = "") { $t = New-Object Windows.Controls.StackPanel; $a = New-Object Windows.Controls.TextBlock; $a.Text = $title; $a.FontWeight = "Bold"; $a.Foreground = "#ece8ff"; $a.TextTrimming = "CharacterEllipsis"; $b = New-Object Windows.Controls.TextBlock; $b.Text = $small; $b.FontSize = 12; $b.Foreground = "#857d9f"; $b.TextTrimming = "CharacterEllipsis"; [void]$t.Children.Add($a); [void]$t.Children.Add($b); $o = New-Object Windows.Controls.ListBoxItem; $o.Content = $t; $o.Tag = $tag; $o.ToolTip = if ($tip) { $tip } else { $small }; [void]$c.list.Items.Add($o) }
function Show-First {
    Show-Page "first" "h_first" "The pack runs in one of these. Get one, sign in, then come back here."; $c.list.Items.Clear(); foreach ($t in $tools) { Add-Choice $t.name ($t.site -replace '^https://(www\.)?', '') $t }
    Set-Button $c.go "b_site" "Get the launcher" { Start-Process $c.list.SelectedItem.Tag.site }; Set-Button $c.alt "b_look" "Look again" { Start-Find }; $c.list.SelectedIndex = 0; $c.list.Visibility = "Visible"
}
function Start-Get($t) {
    $s.tool = $t; $s.mb = [Math]::Round($u.($t.kind).size / 1MB); Show-Page "down" "h_down" "You can close this window to stop. It goes on from there next time."; $c.prog.Visibility = "Visible"; Set-Progress 0; $c.now.Text = "Starting..."; Set-Button $c.go $null; Set-Button $c.alt $null
    Start-Engine "-Kind $($t.kind)" { param($code) $hit = @($s.lines | Where-Object { $_ -match '^File\|' })[0]
        if ($code -eq 0 -and $hit) { $s.file = $hit.Substring(5); Show-Step } else { $say = @($s.lines | Where-Object { $_ -notmatch '^(Wait|File|MB)\|' }); Show-Page "failed" "h_bad" $(if ($say.Count) { $say[-1] } else { "The download stopped without saying why. Try again, or ask on our Discord." }); Set-Button $c.go "b_again" "Try again" { Start-Get $s.tool }; Set-Button $c.alt "b_quit" "Close" { $w.Close() } }
    } $getter
}
function Show-Step { $t = $s.tool; Show-Page "step" "h_step" $t.steps "The pack is $(Split-Path -Leaf $s.file), in your Downloads folder. On the server list, pick joeyscobblemonleague.com."; Set-Button $c.go "b_open" "Open the launcher" { Open-Tool }; Set-Button $c.alt "b_folder" "Open the folder" { Open-File } }
function Open-File { Start-Process explorer.exe "/select,`"$($s.file)`"" }
function Open-Tool { $t = $s.tool; $e = Find-Exe $t; if (-not $e) { Start-Find; return }; if ($t.pass) { $a = if ($t.name -eq "Prism Launcher") { "--import `"$($s.file)`"" } else { "`"$($s.file)`"" }; Start-Process -FilePath $e -ArgumentList $a } else { Open-File; Start-Process -FilePath $e } }
function Show-One($r) { $c.where.Text = "$($r.who): $(PackName $r.path)"; $c.path.Text = $r.path; $c.path.ToolTip = $r.path; $c.one.Visibility = "Visible" }
function Show-Ready($r) { $s.row = $r; Show-Page "ready" "h_ready" "Close Minecraft first if it's open." "Your settings, keybinds, shaders, maps and worlds stay as they are."; Show-One $r; Set-Button $c.go "b_update" "Update now" { Start-Update $s.row }; Set-Button $c.alt "b_other" "Pick another folder" { Pick-Folder } }
function Show-Same($r) { $s.row = $r; Show-Page "same" "h_same" "You have $($u.version), the newest version."; Show-One $r; Set-Button $c.go "b_close" "Close" { $w.Close() }; Set-Button $c.alt "b_other" "Pick another folder" { Pick-Folder } }
function Pick-Folder {
    $d = New-Object Windows.Forms.FolderBrowserDialog; $d.Description = "Pick the Cobblemon League folder (the one with 'mods' in it)"; if ($d.ShowDialog() -ne "OK") { return }; Use-Folder $d.SelectedPath
}
function Use-Folder($p) {
    foreach ($x in "minecraft", ".minecraft", "instance") { if (-not (Test-Path -LiteralPath (Join-Path $p "mods")) -and (Test-Path -LiteralPath (Join-Path (Join-Path $p $x) "mods"))) { $p = Join-Path $p $x } }
    if ((Split-Path -Leaf $p) -eq "mods") { $p = Split-Path -Parent $p }                          # they picked the mods folder itself
    Show-Page "find" "h_find" "Checking that folder."; Set-Button $c.go $null; Set-Button $c.alt $null
    Start-Engine "-Find -Folder $(Quote-Path $p)" { param($code) $hit = @(Read-Found); if ($hit.Count -eq 0) { Show-None "That folder doesn't have the Cobblemon League pack in it. Pick the one that has a `"mods`" folder in it." } elseif ($hit[0].state -eq "old") { Show-Ready $hit[0] } elseif ($hit[0].state -eq "new") { Show-Same $hit[0] } else { Show-None "I don't know the version in that folder, so I can't update it. Install the new one next to it instead." } }
}
function Start-Update($row) {
    $s.row = $row; $s.pack = $row.path; Show-Page "work" "h_work" "Don't start Minecraft yet."; $c.prog.Visibility = "Visible"; Set-Progress 2; $c.now.Text = "Checking your files..."; Set-Button $c.go $null; Set-Button $c.alt $null
    Start-Engine "-Quiet -Window -Cache $(Quote-Path $Cache) -Folder $(Quote-Path $s.pack)" { param($code)
        $all = $s.lines -join "`n"; $tail = @($s.lines | Where-Object { $_ -notmatch '^(Cobblemon League .* installer|Your settings, keybinds|Pack: |Downloading|Updated|Removed|Wait\||Got\|)' })
        if ($code -eq 0 -and $all -match 'nothing to do') { Show-Same $s.row }
        elseif ($code -eq 0) { Show-Page "done" "h_done" "You're on $($u.version) now. Start the pack like you always do." ((@($tail | Where-Object { $_ -notmatch '^Done!' }) -join "`n")); $c.prog.Visibility = "Visible"; Set-Progress 100; $c.now.Text = "$(@($s.lines | Where-Object { $_ -match '^(Updated|Removed)' }).Count) changes made"; Set-Button $c.go "b_close" "Close" { $w.Close() }; Set-Button $c.alt "b_folder" "Open the folder" { Start-Process explorer.exe (Quote-Path $s.pack) } }
        else {
            $head = if ($all -match 'still open') { "h_open" } elseif ($all -match 'Nothing was changed|back the way it was') { "h_kept" } else { "h_bad" }
            $say = if ($head -eq "h_open") { "Close the game, then try again. Nothing was changed." } elseif ($tail.Count) { $tail -join "`n" } else { "The updater stopped without saying why. Try again, or ask on our Discord." }
            Show-Page "failed" $head $say; Show-One $s.row; Set-Button $c.go "b_again" "Try again" { Start-Update $s.row }; Set-Button $c.alt "b_quit" "Close" { $w.Close() }
        } }
}
$c.bar.Add_MouseLeftButtonDown({ try { $w.DragMove() } catch { } }); $c.x.Add_Click({ $w.Close() }); $c.min.Add_Click({ $w.WindowState = "Minimized" })
foreach ($b in $c.go, $c.alt) { $b.Add_Click({ param($o, $e) if ($o.Tag -and -not $s.busy) { & $o.Tag } }) }; $c.list.Add_SelectionChanged({ Set-Go }); $c.list.Add_MouseDoubleClick({ if (-not $s.busy -and $c.list.SelectedItem -and $c.go.IsEnabled) { & $c.go.Tag } })
$w.Add_Closing({ param($o, $e) if ($s.busy -and $s.page -eq "work" -and [int]($c.pct.Text -replace "\D", "") -ge 86) { $e.Cancel = $true; $c.text.Text = "Almost there. Closing now could leave the pack half updated." } elseif ($s.busy) { $timer.Stop(); try { $s.proc.Kill() } catch { } } })          # a stop in the middle would leave files moved away
if (-not $NoShow) { $w.Add_ContentRendered({ if ($s.page -eq "") { Start-Find } }); [void]$w.ShowDialog() }
} catch { if ($NoShow) { throw }; Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$engine`" -List `"$List`"" }
