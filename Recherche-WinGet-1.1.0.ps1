#requires -Version 5.1
# Recherche WinGet 1.1.0 | Windows PowerShell 5.1 et PowerShell 7.x
[CmdletBinding()]
param([switch]$SelfTest,[switch]$WhatIf,[switch]$StaChild)
$ErrorActionPreference = 'Stop'
$previewOnly = [bool]($WhatIf -or $WhatIfPreference)
$terms = 'firefox chrome chromium brave edge opera vivaldi vlc mpv audacity obs spotify steam discord slack teams zoom signal telegram thunderbird outlook libreoffice openoffice sumatrapdf acrobat adobe inkscape gimp krita blender paint.net sharex greenshot 7zip winrar peazip notepad++ vscode visualstudio git github python nodejs docker postman powershell terminal powertoys putty winscp filezilla keepass bitwarden veracrypt rustdesk anydesk teamviewer everything treesize rufus virtualbox wireshark' -split ' '
function Get-Suggestions([string]$Query) {
    $q = $Query.ToLowerInvariant().Trim()
    $alt = switch -Regex ($q) {
        'navigateur|browser' { 'Firefox','Chrome','Brave' }
        'lecteur|video|vidéo' { 'VLC','mpv' }
        'bureau|office|tableur' { 'LibreOffice','OpenOffice' }
        'compress|archive|7.zip' { '7zip','PeaZip' }
        'éditeur|editeur|code' { 'VSCode','Notepad++' }
        'photo|dessin' { 'Gimp','Krita' }
        'pdf' { 'SumatraPDF','Acrobat' }
    }
    $near = foreach ($word in $terms) {
        if ([math]::Abs($word.Length-$q.Length) -gt 3) { continue }
        $row = 0..$word.Length
        for ($i=1; $i -le $q.Length; $i++) {
            $prev = $row
            $row = [int[]]::new($word.Length+1)
            $row[0] = $i
            for ($j=1; $j -le $word.Length; $j++) {
                $cost = [int]($q[$i-1] -ne $word[$j-1])
                $row[$j] = [math]::Min([math]::Min($prev[$j],$row[$j-1])+1,$prev[$j-1]+$cost)
            }
        }
        if ($row[-1] -le [math]::Min(3,[math]::Ceiling($q.Length/3))) {
            [pscustomobject]@{Word=$word;Score=$row[-1]}
        }
    }
    $parts = @($q -split '[\s.\/_-]+' | Where-Object Length -ge 2)
    $all = @($alt) + @($near | Sort-Object Score | ForEach-Object Word) + $parts
    if ($q.Length -ge 4) { $all += $q.Substring(0,[math]::Min(5,$q.Length-1)) }
    $all | Where-Object { $_ -and $_ -ne $q } | Select-Object -Unique -First 5
}
function Read-Results([int]$Code,[string]$Data) {
    if ($Code.ToString('X8') -eq '8A150014') { return }
    if ($Code -ne 0) { throw ('WinGet 0x{0:X8} • {1}' -f $Code,$Data.Trim()) }
    $lines = ($Data -replace '\x1B\[[0-9;?]*[a-zA-Z]','') -split '[\r\n]+'
    $sep = 0
    while ($sep -lt $lines.Count -and $lines[$sep] -notmatch '^-{5,}\s*$') { $sep++ }
    if (!$sep -or $sep -ge $lines.Count) { throw 'Tableau WinGet absent. Vérifie la source winget dans un terminal.' }
    $head = $lines[$sep-1]
    $idPos = [regex]::Match($head,'(?i)\s(id|identifiant)\s')
    $ver = [regex]::Match($head,'(?i)\s(version|versión)(\s|$)')
    if (!$idPos.Success -or !$ver.Success) { throw "En-tête non reconnu • $head" }
    $start = $idPos.Index+1
    $end = $ver.Index+1
    $seen = 0
    foreach ($line in ($lines | Select-Object -Skip ($sep+1))) {
        if ($line.Length -le $end -or $line[$start-1] -ne ' ' -or $line[$end-1] -ne ' ') { continue }
        $key = $line.Substring($start,$end-$start).Trim()
        if ($key -cnotmatch '^[A-Za-z0-9][A-Za-z0-9_+.-]*\.[A-Za-z0-9_+.-]+$' -or $key.EndsWith('...')) { continue }
        $seen++
        [pscustomobject]@{Nom=$line.Substring(0,$start).Trim();Id=$key;Version=($line.Substring($end).Trim() -split '\s+')[0];Source='winget'}
    }
    if (!$seen) { throw 'Aucun ID complet lisible. Précise la recherche ou vérifie la sortie de winget search.' }
}
# Règles CRT Windows. Aucun passage par cmd.exe ou par une expression PowerShell.
function ConvertTo-WindowsArgument([string]$Value) {
    if ($Value -match '[\x00-\x1f]') { throw 'Caractère de contrôle interdit.' }
    if ($Value -match '^[A-Za-z0-9_+.:/-]+$') { return $Value }
    $builder = [Text.StringBuilder]::new()
    [void]$builder.Append('"')
    $slashes=0
    foreach ($ch in $Value.ToCharArray()) {
        if ($ch -eq '\') { $slashes++; continue }
        if ($ch -eq '"') { $slashes=2*$slashes+1 }
        [void]$builder.Append([char]92,$slashes).Append($ch)
        $slashes=0
    }
    [void]$builder.Append([char]92,(2*$slashes)).Append('"')
    return $builder.ToString()
}
function New-Command([string]$Path,[string[]]$Tokens) {
    $info = [Diagnostics.ProcessStartInfo]::new($Path)
    $info.UseShellExecute = $false
    $info.Arguments = $(foreach ($token in $Tokens) { ConvertTo-WindowsArgument $token }) -join ' '
    return $info
}
function New-InstallCommand([string]$Path,[string]$PackageId) {
    if ($PackageId -cnotmatch '^[A-Za-z0-9][A-Za-z0-9_+.-]*\.[A-Za-z0-9_+.-]+\z') { throw 'ID invalide' }
    New-Command $Path @('install','--id',$PackageId,'--exact','--source','winget','--no-upgrade')
}
if ($SelfTest) {
    $sample = "Nom             Id                Version  Correspondance\n-----------------------------------------------\nFirefox         Mozilla.Firefox   130.0    Tag: web".Replace('\n',"`n")
    $pkg = Read-Results 0 $sample
    if ($pkg.Id -cne 'Mozilla.Firefox' -or $pkg.Version -ne '130.0') { throw 'Table' }
    if ((Get-Suggestions 'firefx') -notcontains 'firefox' -or (Get-Suggestions 'navigateur') -notcontains 'Chrome') { throw 'Suggestions' }
    if (@(Read-Results 0x8A150014 'vide').Count) { throw 'Vide' }
    foreach ($case in @(@(1,'hors ligne'),@(0,'invalide'),@(0,$sample.Replace('Firefox   130','Firefo…   130')))) {
        $caught=$false
        try { $null=Read-Results $case[0] $case[1] } catch { $caught=$true }
        if (!$caught) { throw 'Erreur ignorée' }
    }
    $test = New-InstallCommand 'winget.exe' $pkg.Id
    if ($test.Arguments -cne 'install --id Mozilla.Firefox --exact --source winget --no-upgrade') { throw 'Arguments' }
    if ((ConvertTo-WindowsArgument '') -cne '""' -or
        (ConvertTo-WindowsArgument 'x y\') -cne '"x y\\"' -or
        (ConvertTo-WindowsArgument 'a\"b') -cne '"a\\\"b"' -or
        (ConvertTo-WindowsArgument 'a" --id Evil.App &') -cne '"a\" --id Evil.App &"') { throw 'Échappement Windows' }
    $blocked=$false
    try { $null=New-InstallCommand 'winget.exe' 'Bad.Id --silent' } catch { $blocked=$true }
    if (!$blocked) { throw 'Validation ID' }
    if (!$previewOnly -and $WhatIf) { throw 'Simulation' }
    'OK • tableau, suggestions, absence, erreurs, ID tronqué et arguments. Aucun processus lancé.'
    return
}
if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) { throw 'Windows 10/11 avec WinGet requis.' }
if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') {
    if ($StaChild -or !$PSCommandPath) { throw 'Lance le fichier avec powershell.exe -NoProfile -STA -File .\Recherche-WinGet-1.1.0.ps1' }
    $engine = if ($PSVersionTable.PSEdition -eq 'Desktop') { 'powershell.exe' } else { 'pwsh.exe' }
    $options = @('-NoProfile','-STA','-File',$PSCommandPath,'-StaChild')
    if ($previewOnly) { $options += '-WhatIf' }
    $child=[Diagnostics.Process]::Start((New-Command (Join-Path $PSHOME $engine) $options))
    $child.WaitForExit()
    if ($child.ExitCode -ne 0) { throw 'Le lancement en mode STA a échoué.' }
    return
}
$exe = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
if (!(Test-Path -LiteralPath $exe)) { throw "Alias WinGet absent. Vérifie App Installer et l’alias winget.exe." }
try { Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase } catch { throw "WPF indisponible sur cet hôte Windows. $($_.Exception.Message)" }
[xml]$layout = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" Title="Recherche WinGet 1.1.0" Height="570" Width="860" MinHeight="440" MinWidth="660" Background="#F3F6FA" WindowStartupLocation="CenterScreen" FontSize="15">
<DockPanel Margin="24">
<TextBlock DockPanel.Dock="Top" Text="Trouver une application" FontSize="26" FontWeight="SemiBold" Foreground="#173657"/>
<DockPanel DockPanel.Dock="Top" Margin="0,16,0,12">
<Button DockPanel.Dock="Right" Name="retry" Padding="14,6" Margin="8,0,0,0">Rechercher</Button>
<TextBox Name="query" Padding="8,6" MaxLength="100" ToolTip="Nom ou identifiant WinGet"/>
</DockPanel>
<WrapPanel DockPanel.Dock="Top" Name="choices" />
<Button DockPanel.Dock="Bottom" HorizontalAlignment="Right" Name="install" Padding="20,9" Background="#1558A0" Foreground="White" IsEnabled="False">Installer la sélection</Button>
<TextBox DockPanel.Dock="Bottom" Name="status" Height="70" IsReadOnly="True" BorderThickness="0" Background="Transparent" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" Padding="0,10" Text="Saisis au moins deux caractères. Source • winget"/>
<DataGrid Name="grid" AutoGenerateColumns="False" IsReadOnly="True" SelectionMode="Single" SelectionUnit="FullRow" GridLinesVisibility="Horizontal" HorizontalGridLinesBrush="#E0E8F0" RowHeight="32" ColumnHeaderHeight="34" BorderBrush="#D0DCE6">
<DataGrid.Columns>
<DataGridTextColumn Header="Nom" Binding="{Binding Nom}" Width="2*"/>
<DataGridTextColumn Header="ID" Binding="{Binding Id}" Width="2*"/>
<DataGridTextColumn Header="Version" Binding="{Binding Version}" Width="*"/>
<DataGridTextColumn Header="Source" Binding="{Binding Source}" Width="80"/>
</DataGrid.Columns></DataGrid>
</DockPanel></Window>
'@
$window = [Windows.Markup.XamlReader]::Load([Xml.XmlNodeReader]::new($layout))
foreach ($name in 'query','grid','status','install','retry','choices') {
    Set-Variable -Name $name -Value $window.FindName($name)
}
$state = @{process=$null; pending=$false; installing=$false}
function Request-Search {
    if ($state.installing) { return }
    $choices.Children.Clear()
    $grid.ItemsSource=$null
    $install.IsEnabled=$false
    if ($state.process) {
        try { if (!$state.process.HasExited) { $state.process.Kill() } } catch {}
        $state.process.Dispose()
        $state.process=$null
    }
    $state.pending=$false
    $value=$query.Text.Trim()
    if ($value.Length -lt 2 -or $value.StartsWith('-')) { $status.Text='Saisis au moins deux caractères sans tiret initial.'; return }
    $state.term=$value
    $state.pending=$true
    $state.due=[datetime]::UtcNow.AddMilliseconds(480)
    $status.Text='Recherche en cours…'
}
$query.Add_TextChanged({ Request-Search })
$retry.Add_Click({ Request-Search })
$grid.Add_SelectionChanged({ $install.IsEnabled=($null -ne $grid.SelectedItem -and !$state.installing) })
function Enable-Controls {
    $state.installing=$false
    $query.IsEnabled=$retry.IsEnabled=$grid.IsEnabled=$true
    $install.IsEnabled=($null -ne $grid.SelectedItem)
}
if ($previewOnly) { $window.Title += ' • SIMULATION'; $install.Content='Simuler la sélection' }
$install.Add_Click({
    try {
        $item=$grid.SelectedItem
        if (!$item -or $state.process) { return }
        $info=New-InstallCommand $exe $item.Id
        if ($previewOnly) { $status.Text='Simulation • winget '+$info.Arguments; return }
        $msg="Installer $($item.Nom) ?   ID • $($item.Id)   Source • winget   Version affichée • $($item.Version). WinGet choisira la dernière version disponible. Suis les invites dans le terminal."
        if ([Windows.MessageBox]::Show($window,$msg,'Confirmer','YesNo','Question','No') -ne 'Yes') { return }
        $state.process=[Diagnostics.Process]::Start($info)
        $state.installing=$true
        $query.IsEnabled=$grid.IsEnabled=$retry.IsEnabled=$install.IsEnabled=$false
        $status.Text='Installation en cours. Vérifie le terminal pour les éventuelles demandes de confirmation.'
    } catch { $status.Text=$_.Exception.Message; Enable-Controls }
})
$timer=[Windows.Threading.DispatcherTimer]::new()
$timer.Interval=[timespan]::FromMilliseconds(110)
$timer.Add_Tick({
    try {
        if ($state.pending -and [datetime]::UtcNow -ge $state.due) {
            $state.pending=$false
            $si=New-Command $exe @('search','--query',$state.term,'--source','winget','--count','60','--disable-interactivity')
            $si.RedirectStandardOutput=$si.RedirectStandardError=$si.CreateNoWindow=$true
            $si.StandardOutputEncoding=$si.StandardErrorEncoding=[Text.Encoding]::UTF8
            $state.process=[Diagnostics.Process]::Start($si)
            $state.stdout=$state.process.StandardOutput.ReadToEndAsync()
            $state.stderr=$state.process.StandardError.ReadToEndAsync()
            $state.limit=[datetime]::UtcNow.AddSeconds(40)
        }
        $proc=$state.process
        if (!$proc) { return }
        if (!$state.installing -and [datetime]::UtcNow -gt $state.limit) {
            if (!$proc.HasExited) { $proc.Kill() }
            throw 'Délai de recherche dépassé. Vérifie le réseau et la source winget.'
        }
        if (!$proc.HasExited) { return }
        $code=$proc.ExitCode
        if ($state.installing) {
            $status.Text=if (!$code) { 'Commande terminée avec succès.' } else { 'Installation annulée ou en échec (0x{0:X8}). Consulte le terminal et les journaux WinGet.' -f $code }
            Enable-Controls
        } else {
            if (!$state.stdout.IsCompleted -or !$state.stderr.IsCompleted) { return }
            $out=$state.stdout.Result
            $err=$state.stderr.Result.Trim()
            if ($err -and (!$code -or $code.ToString('X8') -eq '8A150014')) { throw $err }
            $rows=@(Read-Results $code ($out+[environment]::NewLine+$err))
            if ($rows.Count) {
                $grid.ItemsSource=$rows
                $status.Text="$($rows.Count) résultat(s) affiché(s) • 60 maximum. Les ID illisibles sont écartés. Sélectionne une ligne."
            } else {
                $status.Text='Aucun résultat. Essaie un autre nom ou clique sur une proposition.'
                foreach ($term in (Get-Suggestions $state.term)) {
                    $b=[Windows.Controls.Button]::new()
                    $b.Content=$term
                    $b.Margin='0,0,8,8'
                    $b.Padding='10,5'
                    $b.Add_Click({ param($sender,$eventArgs) $query.Text=[string]$sender.Content })
                    [void]$choices.Children.Add($b)
                }
            }
        }
        $proc.Dispose()
        $state.process=$null
    } catch {
        $status.Text=$_.Exception.Message
        if ($state.process) { $state.process.Dispose(); $state.process=$null }
        Enable-Controls
    }
})
$window.Add_Closing({
    param($sender,$eventArgs)
    if ($state.installing) { $eventArgs.Cancel=$true; $status.Text='Attends la fin de la commande ou annule-la dans le terminal.'; return }
    $timer.Stop()
    if ($state.process) { try { if (!$state.process.HasExited) { $state.process.Kill() } } catch {}; $state.process.Dispose() }
})
$timer.Start()
[void]$query.Focus()
[void]$window.ShowDialog()

