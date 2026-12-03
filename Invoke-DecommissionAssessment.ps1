#requires -Version 5.1
#requires -RunAsAdministrator
<#
.SYNOPSIS
    Windows Server Decommission Assessment - v1.1.0-rc1
.DESCRIPTION
    Read-only local inventory and historical evidence collection. Writes reports only.
    Historical results are bounded by retention and configured collection limits.
#>
[CmdletBinding()]
param(
    [ValidateRange(1,365)][int]$HistoryDays = 30,
    [string]$OutputPath = 'C:\Assessment',
    [string]$DnsServer,
    [string]$DnsZone,
    [switch]$ResolveEndpointNames,
    [ValidateRange(1,1000000)][int]$MaxEvents = 50000,
    [ValidateRange(1,1000000)][int]$MaxIisRows = 50000
)
$ErrorActionPreference = 'Stop'
trap {
    Write-Host ('Fatal error at line {0}: {1}' -f $_.InvocationInfo.ScriptLineNumber,$_.Exception.Message) -ForegroundColor Red
    Write-Host $_.InvocationInfo.PositionMessage -ForegroundColor Red
    Write-Host $_.ScriptStackTrace -ForegroundColor Red
    exit 1
}
Write-Host 'Windows Server Decommission Assessment v1.1.0-rc1' -ForegroundColor Cyan
$Start = Get-Date
$Since = $Start.AddDays(-$HistoryDays)
$Root = Join-Path $OutputPath ("{0}-{1}-{2}" -f $env:COMPUTERNAME,$Start.ToString('yyyyMMdd-HHmmss'),([guid]::NewGuid().ToString('N').Substring(0,6)))
New-Item -ItemType Directory -Path $Root -Force | Out-Null
$script:Data = [ordered]@{}
$script:Coverage = New-Object 'System.Collections.Generic.List[object]'
$script:Notes = New-Object 'System.Collections.Generic.List[object]'
function Add-Note($Source,$Message) {
    $script:Notes.Add([pscustomobject]@{Source=$Source;Message=$Message})
}
function Collect($Name,[scriptblock]$Action) {
    Write-Host "Collecting $Name ..." -ForegroundColor Cyan
    $rows = New-Object 'System.Collections.Generic.List[object]'
    $state = 'Collected'; $detail = ''
    try { & $Action | ForEach-Object { if ($null -ne $_) { $rows.Add($_) } } }
    catch { $state = 'Incomplete'; $detail = $_.Exception.Message }
    if ($state -eq 'Collected' -and $rows.Count -eq 0) { $state = 'No evidence' }
    if ($state -eq 'Incomplete' -and $rows.Count -eq 0) { $state = 'Failed' }
    $script:Data[$Name] = @($rows.ToArray())
    $script:Coverage.Add([pscustomobject]@{Source=$Name;State=$state;Rows=$rows.Count;Detail=$detail})
}
function Skip($Name,$Reason) {
    $script:Data[$Name] = @()
    $script:Coverage.Add([pscustomobject]@{Source=$Name;State='Not collected';Rows=0;Detail=$Reason})
}
function Get-AssessmentEventHistory {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)][ValidateNotNullOrEmpty()][string]$LogName,
        [Parameter(Mandatory=$true)][ValidateNotNullOrEmpty()][int[]]$EventIds,
        [Parameter(Mandatory=$true)][ValidateNotNullOrEmpty()][string]$Source
    )
    $Log = $LogName
    $validIds = @($EventIds | Where-Object { $_ -gt 0 })
    if ($validIds.Count -eq 0 -or $validIds.Count -ne $EventIds.Count) {
        throw "Invalid event IDs for $Source."
    }
    $filter = @{LogName=$LogName; Id=[int[]]$validIds; StartTime=$Since; EndTime=$Start}
    $info = Get-WinEvent -ListLog $Log
    if (-not $info.IsEnabled) { Add-Note $Source 'Log currently disabled; retained records may still exist.' }
    try {
        $old = Get-WinEvent -LogName $Log -Oldest -MaxEvents 1
        if ($old.TimeCreated -gt $Since) { Add-Note $Source "Oldest retained event: $($old.TimeCreated.ToString('o')); requested period not fully demonstrated." }
    } catch { Add-Note $Source "Retention could not be established: $($_.Exception.Message)" }
    $n=0
    try {
        Get-WinEvent -FilterHashtable $filter -MaxEvents ($MaxEvents+1) | ForEach-Object {
            $n++
            if ($n -le $MaxEvents) {
                $event = $_; $xml = [xml]$event.ToXml(); $d=@{}
                foreach ($node in $xml.Event.EventData.Data) { if ($node.Name) { $d[[string]$node.Name]=$node.InnerText } }
                [pscustomobject]@{Event=$event;Fields=$d}
            }
        }
    } catch { if ($_.FullyQualifiedErrorId -notlike 'NoMatchingEventsFound*') { throw } }
    if ($n -gt $MaxEvents) { Add-Note $Source "Event limit $MaxEvents reached; older matches omitted." }
}
Collect 'System' {
    $os=Get-CimInstance Win32_OperatingSystem; $cs=Get-CimInstance Win32_ComputerSystem
    [pscustomobject]@{Computer=$env:COMPUTERNAME;Domain=$cs.Domain;OS=$os.Caption;Version=$os.Version;Build=$os.BuildNumber;LastBoot=$os.LastBootUpTime;UptimeDays=[math]::Round(($Start-$os.LastBootUpTime).TotalDays,2);MemoryGB=[math]::Round($cs.TotalPhysicalMemory/1GB,2);MemoryUsedPercent=[math]::Round((1-$os.FreePhysicalMemory/$os.TotalVisibleMemorySize)*100,2);CPUPercent=(Get-CimInstance Win32_Processor | Measure-Object LoadPercentage -Average).Average}
}
Collect 'IPAddresses' { Get-NetIPAddress | Select-Object IPAddress,AddressFamily,InterfaceAlias,PrefixLength }
Collect 'Software' {
    foreach ($p in @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*')) {
        if (Test-Path $p) { Get-ItemProperty $p | Where-Object DisplayName | Select-Object DisplayName,DisplayVersion,Publisher,InstallDate }
    }
}
Collect 'Features' { Get-WindowsFeature | Where-Object Installed | Select-Object Name,DisplayName,FeatureType }
Collect 'Services' { Get-CimInstance Win32_Service | Select-Object Name,DisplayName,State,StartMode,StartName,ProcessId }
Collect 'TCP' {
    Get-NetTCPConnection | Where-Object { $_.State -in @('Listen','Established') } | ForEach-Object {
        $c=$_; $p=Get-Process -Id $c.OwningProcess -ErrorAction SilentlyContinue
        [pscustomobject]@{LocalAddress=$c.LocalAddress;LocalPort=$c.LocalPort;RemoteAddress=$c.RemoteAddress;RemotePort=$c.RemotePort;State=[string]$c.State;PID=$c.OwningProcess;Process=$p.ProcessName}
    }
}
Collect 'UDP' { Get-NetUDPEndpoint | Select-Object LocalAddress,LocalPort,OwningProcess }
Collect 'SMBShares' { Get-SmbShare | Select-Object Name,Path,Description,Special,CurrentUsers }
Collect 'SMBSessions' { Get-SmbSession | Select-Object ClientComputerName,ClientUserName,NumOpens,SecondsIdle }
Collect 'SMBOpenFiles' { Get-SmbOpenFile | Select-Object FileId,ClientComputerName,ClientUserName,Path }
Collect 'SMBHistory' {
    Get-AssessmentEventHistory -LogName 'Security' -EventIds @(5140,5145) -Source 'SMBHistory' | ForEach-Object {
        $d=$_.Fields; $e=$_.Event
        [pscustomobject]@{TimeUTC=$e.TimeCreated.ToUniversalTime().ToString('o');EventId=$e.Id;User=($d.SubjectDomainName+'\'+$d.SubjectUserName);SourceIP=$d.IpAddress;Share=$d.ShareName;LocalPath=$d.ShareLocalPath;RelativeTarget=$d.RelativeTargetName;AuditKeywords=($e.KeywordsDisplayNames -join '; ')}
    }
}
Add-Note 'SMBHistory' '5140/5145 coverage depends on audit policy and retention; events are access/audit evidence, not proof of every successful file read.'
if (Get-Module -ListAvailable WebAdministration) {
    Collect 'IISSites' { Import-Module WebAdministration; Get-Website | ForEach-Object { [pscustomobject]@{Name=$_.Name;ID=$_.ID;State=[string]$_.State;Path=$_.PhysicalPath;Pool=$_.ApplicationPool;LogDirectory=[string]$_.logFile.directory;LogEnabled=[string]$_.logFile.enabled;LogFormat=[string]$_.logFile.logFormat} } }
    Collect 'IISBindings' { Get-Website | ForEach-Object { $site=$_; Get-WebBinding -Name $site.Name | ForEach-Object { [pscustomobject]@{Site=$site.Name;Protocol=$_.protocol;Binding=$_.bindingInformation} } } }
    Collect 'IISPools' { Get-ChildItem IIS:\AppPools | Select-Object Name,State,managedRuntimeVersion,managedPipelineMode }
    Collect 'IISHistory' {
        $count=0; $issues=@()
        foreach ($site in $script:Data['IISSites']) {
            if ($site.LogFormat -ne 'W3C') { Add-Note 'IISHistory' "Unsupported log format for $($site.Name)"; continue }
            if ($site.LogEnabled -ne 'True') { Add-Note 'IISHistory' "Logging disabled for $($site.Name)" }
            $dir=Join-Path ([Environment]::ExpandEnvironmentVariables($site.LogDirectory)) "W3SVC$($site.ID)"
            if (-not (Test-Path $dir)) { Add-Note 'IISHistory' "Log directory missing: $dir"; continue }
            $logs=@(Get-ChildItem $dir -Filter '*.log' -File | Where-Object LastWriteTime -ge $Since | Sort-Object LastWriteTime -Descending)
            if (-not $logs.Count) { Add-Note 'IISHistory' "No candidate log files for $($site.Name)" }
            foreach ($log in $logs) {
                $fields=$null
                $stream=$null; $reader=$null
                try {
                    $stream=[System.IO.File]::Open($log.FullName,[System.IO.FileMode]::Open,[System.IO.FileAccess]::Read,([System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete))
                    $reader=New-Object System.IO.StreamReader -ArgumentList $stream
                    while ($null -ne ($line=$reader.ReadLine())) {
                    if ($line.StartsWith('#Fields:')) { $fields=$line.Substring(8).Trim() -split '\s+'; continue }
                    if (-not $fields -or $line.StartsWith('#') -or [string]::IsNullOrWhiteSpace($line)) { continue }
                    $v=$line.Trim() -split '\s+'; if ($v.Count -ne $fields.Count) { continue }
                    $d=@{}; for($i=0;$i -lt $fields.Count;$i++){ $d[$fields[$i]]=$v[$i] }
                    $dt=[datetime]::MinValue
                    if (-not [datetime]::TryParseExact(($d['date']+' '+$d['time']),'yyyy-MM-dd HH:mm:ss',[cultureinfo]::InvariantCulture,[Globalization.DateTimeStyles]::AssumeUniversal,[ref]$dt)) { continue }
                    if ($dt.ToUniversalTime() -lt $Since.ToUniversalTime() -or $dt.ToUniversalTime() -gt $Start.ToUniversalTime()) { continue }
                    if ($count -ge $MaxIisRows) { Add-Note 'IISHistory' "Row limit $MaxIisRows reached; collection truncated."; return }
                    $count++
                    [pscustomobject]@{TimeUTC=$dt.ToUniversalTime().ToString('o');Site=$site.Name;SourceIP=$d['c-ip'];DestinationIP=$d['s-ip'];Port=$d['s-port'];Host=$d['cs-host'];Method=$d['cs-method'];URI=$d['cs-uri-stem'];Status=$d['sc-status'];TimeMs=$d['time-taken']}
                    }
                } catch {
                    $issues += $log.FullName
                    Add-Note 'IISHistory' ("Cannot read $($log.FullName): $($_.Exception.Message)")
                } finally {
                    if ($null -ne $reader) { $reader.Dispose() }
                    if ($null -ne $stream) { $stream.Dispose() }
                }
            }
        }
        if ($issues.Count) { throw "$($issues.Count) IIS log file(s) could not be read; available rows retained." }
    }
    Add-Note 'IISHistory' 'Per-site W3C logs only; centralized/custom logging, missing fields, buffered requests and retention can limit coverage.'
} else { foreach($n in @('IISSites','IISBindings','IISPools','IISHistory')) { Skip $n 'WebAdministration module unavailable; IIS presence not established.' } }
Collect 'Tasks' {
    Get-ScheduledTask | ForEach-Object {
        $t=$_; $i=Get-ScheduledTaskInfo -TaskName $t.TaskName -TaskPath $t.TaskPath
        [pscustomobject]@{Name=$t.TaskName;Path=$t.TaskPath;State=[string]$t.State;RunAs=$t.Principal.UserId;Actions=($t.Actions.Execute -join '; ');Arguments=($t.Actions.Arguments -join '; ');Intervals=($t.Triggers | ForEach-Object {$_.Repetition.Interval}) -join '; ';LastRun=$i.LastRunTime;NextRun=$i.NextRunTime;LastResult=$i.LastTaskResult}
    }
}
Collect 'TaskHistory' {
    Get-AssessmentEventHistory -LogName 'Microsoft-Windows-TaskScheduler/Operational' -EventIds @(100,102,200,201) -Source 'TaskHistory' | ForEach-Object {
        $d=$_.Fields; $e=$_.Event
        [pscustomobject]@{TimeUTC=$e.TimeCreated.ToUniversalTime().ToString('o');EventId=$e.Id;Task=$d.TaskName;Result=$d.ResultCode;Instance=$d.TaskInstanceId}
    }
}
Collect 'Certificates' { Get-ChildItem Cert:\LocalMachine\My | Select-Object Subject,Issuer,Thumbprint,NotBefore,NotAfter,HasPrivateKey }
if ($DnsServer -and $DnsZone -and (Get-Module -ListAvailable DnsServer)) {
    Collect 'DNS' {
        $ips=@($script:Data['IPAddresses'].IPAddress | Where-Object {$_ -notin @('127.0.0.1','::1')})
        $records=@(Get-DnsServerResourceRecord -ComputerName $DnsServer -ZoneName $DnsZone)
        $names=@($records | Where-Object { ($_.RecordType -eq 'A' -and $_.RecordData.IPv4Address.IPAddressToString -in $ips) -or ($_.RecordType -eq 'AAAA' -and $_.RecordData.IPv6Address.IPAddressToString -in $ips) } | ForEach-Object { if($_.HostName -eq '@'){$DnsZone}else{"$($_.HostName).$DnsZone"} })
        # Expand alias chains within the selected zone.
        do { $before=$names.Count; foreach($r in $records | Where-Object RecordType -eq 'CNAME') { if($r.RecordData.HostNameAlias.TrimEnd('.') -in $names){ $alias="$($r.HostName).$DnsZone"; if($alias -notin $names){$names+= $alias} } } } while($names.Count -gt $before)
        foreach($r in $records){ $fq=if($r.HostName -eq '@'){$DnsZone}else{"$($r.HostName).$DnsZone"}; if($fq -in $names -and $r.RecordType -in @('A','AAAA','CNAME')){ [pscustomobject]@{Name=$fq;Type=[string]$r.RecordType;Target= switch($r.RecordType){'A'{$r.RecordData.IPv4Address.IPAddressToString};'AAAA'{$r.RecordData.IPv6Address.IPAddressToString};'CNAME'{$r.RecordData.HostNameAlias}}} } }
    }
    Add-Note 'DNS' 'Selected forward zone only; PTR, other zones and DNS query history not collected.'
} elseif (-not $DnsServer -or -not $DnsZone) { Skip 'DNS' 'Specify DnsServer and DnsZone.' } else { Skip 'DNS' 'DnsServer module missing locally. Optional feature: RSAT-DNS-Server.' }
Write-Host 'Consolidating findings ...' -ForegroundColor Cyan
$findings=@(
    foreach($n in @('SMBSessions','SMBOpenFiles','SMBHistory','IISHistory','TaskHistory','DNS')) {
        $c=@($script:Data[$n]).Count
        if($c -gt 0){[pscustomobject]@{Source=$n;Count=$c;Assessment='Evidence or reference found; investigate ownership and impact.'}}
    }
    foreach($t in $script:Data['Tasks'] | Where-Object {$_.Path -notlike '\Microsoft\*' -and $_.State -ne 'Disabled'}){[pscustomobject]@{Source='Task outside Microsoft namespace';Count=1;Assessment=($t.Path+$t.Name+' - review business purpose')}}
)
$script:Data['Findings']=$findings
$script:Data['Coverage']=$script:Coverage.ToArray()
$script:Data['Limitations']=$script:Notes.ToArray()
$report=[ordered]@{Version='1.1.0-rc1';Computer=$env:COMPUTERNAME;CollectedUTC=$Start.ToUniversalTime().ToString('o');RequestedSinceUTC=$Since.ToUniversalTime().ToString('o');Data=$script:Data}
function ConvertTo-AssessmentHtmlEncodedText($v){[System.Net.WebUtility]::HtmlEncode([string]$v)}
# Correlate observed endpoints; DNS aliases are references, not clients.
Write-Host 'Correlating observed endpoints ...' -ForegroundColor Cyan
$peers = @{}
$localIPs = @($script:Data['IPAddresses'].IPAddress)
foreach ($source in @('SMBHistory','IISHistory','SMBSessions','SMBOpenFiles','TCP')) {
    foreach ($r in $script:Data[$source]) {
        if ($null -eq $r) { continue }
        if ($source -eq 'TCP' -and $r.State -ne 'Established') { continue }
        $peer = switch ($source) {
            'TCP' { if ($r.State -eq 'Established') { $r.RemoteAddress } }
            'SMBSessions' { $r.ClientComputerName }
            'SMBOpenFiles' { $r.ClientComputerName }
            default { $r.SourceIP }
        }
        if ($null -eq $peer -or [string]::IsNullOrWhiteSpace([string]$peer)) { continue }
        $peer = ([string]$peer).Trim()
        $parsedIP = $null
        if ([System.Net.IPAddress]::TryParse($peer,[ref]$parsedIP)) {
            if ($parsedIP.IsIPv4MappedToIPv6) { $parsedIP = $parsedIP.MapToIPv4() }
            if ([System.Net.IPAddress]::IsLoopback($parsedIP)) { continue }
            $peer = $parsedIP.ToString()
        }
        if (!$peer -or $peer -in @('-','0.0.0.0','::','127.0.0.1','::1') -or $peer -in @($script:Data['IPAddresses'].IPAddress)) { continue }
        if (!$peers.ContainsKey($peer)) { $peers[$peer] = [ordered]@{Endpoint=$peer;SMBHistory=0;IISHistory=0;SMBSessions=0;SMBOpenFiles=0;TCP=0;FirstObservedUTC='';LastObservedUTC='';Users=@{};Targets=@{};Ports=@{};Processes=@{}} }
        $entry=$peers[$peer]
        $entry[$source]++
        if ($r.TimeUTC) {
            $stamp=[datetimeoffset]::MinValue
            if ([datetimeoffset]::TryParse([string]$r.TimeUTC,[ref]$stamp)) {
                $iso=$stamp.UtcDateTime.ToString('o')
                if (!$entry.FirstObservedUTC -or $iso -lt $entry.FirstObservedUTC) {$entry.FirstObservedUTC=$iso}
                if (!$entry.LastObservedUTC -or $iso -gt $entry.LastObservedUTC) {$entry.LastObservedUTC=$iso}
            }
        }
        foreach($u in @($r.User,$r.ClientUserName)){if($u -and $u -ne '-'){$entry.Users[[string]$u]=1}}
        foreach($target in @($r.Share,$r.Site)){if($target -and $target -ne '-'){$entry.Targets[[string]$target]=1}}
        if($source -like 'SMB*'){$entry.Ports['SMB (service 445)']=1}
        if($source -eq 'IISHistory' -and $r.Port){$entry.Ports[('HTTP local '+$r.Port)]=1}
        if($source -eq 'TCP'){$entry.Ports[('TCP local '+$r.LocalPort+' / remote '+$r.RemotePort)]=1;if($r.Process){$entry.Processes[[string]$r.Process]=1}}
    }
}
$peerRows = @(foreach($entry in ($peers.Values | Sort-Object { $_.Endpoint })) {
    $name=''; $resolution='Not requested'
    if($ResolveEndpointNames){
        $ip=$null
        if([System.Net.IPAddress]::TryParse($entry.Endpoint,[ref]$ip)){
            try {$name=[System.Net.Dns]::GetHostEntry($ip).HostName;$resolution='Resolved - unverified'} catch {$resolution='Unavailable'}
        }else{$resolution='Endpoint already a label'}
    }
    $entry['Hostname']=$name; $entry['NameResolution']=$resolution
    $entry['EvidenceClass']=if($entry.SMBHistory -or $entry.IISHistory -or $entry.SMBSessions -or $entry.SMBOpenFiles){'Service access evidence'}else{'TCP snapshot only'}
    foreach($k in @('Users','Targets','Ports','Processes')){$entry[$k]=(@($entry[$k].Keys | Sort-Object) -join '; ')}
    [pscustomobject]$entry
})
$review = @($script:Coverage | Where-Object {$_.State -in @('Failed','Incomplete','Not collected')}).Count
$priority = if ($peerRows.Count -or $findings.Count) {'Evidence requires investigation'} elseif ($review -or $script:Notes.Count) {'Coverage requires investigation'} else {'Manual validation required'}
# Derived evidence, separate from raw collection.
$activity = @(foreach ($source in @('SMBHistory','IISHistory','TaskHistory')) {
    $valid = @($script:Data[$source] | Where-Object { $_.TimeUTC })
    foreach ($bucket in ($valid | Group-Object { ([datetimeoffset]::Parse($_.TimeUTC)).UtcDateTime.ToString('yyyy-MM-dd HH:00') } | Sort-Object Name)) {
        [pscustomobject]@{Source=$source;HourUTC=$bucket.Name;Events=$bucket.Count}
    }
})
$taskReview = @(foreach ($t in $script:Data['Tasks']) {
    $category = if ($t.Path -like '\Microsoft\Windows\*') {'Windows namespace - verify'} else {'Unclassified - review'}
    [pscustomobject]@{Task=($t.Path+$t.Name);Category=$category;State=$t.State;RunAs=$t.RunAs;Actions=$t.Actions;Arguments=$t.Arguments;LastResult=$t.LastResult}
})
$script:Data['EndpointEvidence']=$peerRows
$script:Data['HourlyActivity']=$activity
$script:Data['TaskReview']=$taskReview
Write-Host 'Exporting CSV and JSON ...' -ForegroundColor Cyan
foreach ($key in $script:Data.Keys) {
    if (@($script:Data[$key]).Count) { $script:Data[$key] | Export-Csv (Join-Path $Root "$key.csv") -NoTypeInformation -Encoding UTF8 }
}
$report | ConvertTo-Json -Depth 8 | Set-Content (Join-Path $Root 'Assessment.json') -Encoding UTF8
$activityHtml=New-Object System.Text.StringBuilder
foreach ($source in @('SMBHistory','IISHistory','TaskHistory')) {
    $series=@($activity | Where-Object Source -eq $source)
    [void]$activityHtml.Append('<h3>'+ $source +'</h3>')
    if (!$series.Count) { [void]$activityHtml.Append('<p>No timestamped rows observed; check coverage.</p>'); continue }
    $peak=($series | Measure-Object Events -Maximum).Maximum
    foreach ($point in ($series | Select-Object -Last 48)) {
        $width=[int](100*$point.Events/$peak)
        [void]$activityHtml.Append("<div class='barrow'><span>$($point.HourUTC)</span><div class='track'><div style='width:$width%'></div></div><b>$($point.Events)</b></div>")
    }
}
function New-AssessmentMetric($Name,$Label) {
    $c=$script:Coverage | Where-Object Source -eq $Name | Select-Object -First 1
    $value=if($c.State -in @('Failed','Not collected')){'&mdash;'}else{[string]$c.Rows}
    '<div class="metric"><span>'+$Label+'</span><b>'+$value+'</b><small>'+ (ConvertTo-AssessmentHtmlEncodedText $c.State) +'</small></div>'
}
Write-Host 'Generating HTML report ...' -ForegroundColor Cyan
$body=New-Object System.Text.StringBuilder
$sections=[ordered]@{ 'Review'=@('Findings','Coverage','Limitations'); 'Network'=@('IPAddresses','TCP','UDP','DNS'); 'File services'=@('SMBShares','SMBSessions','SMBOpenFiles','SMBHistory'); 'Web services'=@('IISSites','IISBindings','IISPools','IISHistory'); 'Automation'=@('TaskReview','Tasks','TaskHistory'); 'Activity detail'=@('HourlyActivity'); 'Inventory'=@('System','Software','Features','Services','Certificates') }
foreach($group in $sections.Keys){
    [void]$body.Append('<section class="group" id="'+($group -replace ' ','-')+'"><h2>'+ $group +'</h2>')
    foreach($key in $sections[$group]){
        $rows=@($script:Data[$key]); $title=ConvertTo-AssessmentHtmlEncodedText $key
        $cov=$script:Coverage | Where-Object Source -eq $key | Select-Object -First 1
        $state=if($cov){ConvertTo-AssessmentHtmlEncodedText $cov.State}else{''}
        [void]$body.Append("<details data-state='$state'><summary>$title <span class='count'>$($rows.Count)</span><small>$state</small></summary>")
        if($rows.Count){[void]$body.Append('<div class="scroll">');[void]$body.Append(($rows | ConvertTo-Html -Fragment | Out-String));[void]$body.Append('</div>')}else{[void]$body.Append('<p>No rows returned. Check coverage and limitations.</p>')}
        [void]$body.Append('</details>')
    }
    [void]$body.Append('</section>')
}
$hostLabel=ConvertTo-AssessmentHtmlEncodedText $env:COMPUTERNAME
$peerTable=if($peerRows.Count){$peerRows | ConvertTo-Html -Fragment | Out-String}else{'<p>No remote endpoints observed in collected sources.</p>'}
$nodes=New-Object System.Text.StringBuilder
foreach($r in ($peerRows | Select-Object -First 40)){
    $label=ConvertTo-AssessmentHtmlEncodedText $r.Endpoint
    $resolved=ConvertTo-AssessmentHtmlEncodedText $r.Hostname
    $class=ConvertTo-AssessmentHtmlEncodedText $r.EvidenceClass
    $types=@(foreach($s in @('SMBHistory','IISHistory','SMBSessions','SMBOpenFiles','TCP')){if($r.$s -gt 0){$s}}) -join ', '
    [void]$nodes.Append("<div class='node'><strong>$label</strong><small>$resolved</small><small>$types</small><small>$class</small></div>")
}
$remaining=[math]::Max(0,$peerRows.Count-40)
$sys=$script:Data['System'] | Select-Object -First 1
$systemHtml=New-Object System.Text.StringBuilder
foreach($prop in @('OS','Domain','UptimeDays','CPUPercent','MemoryGB','MemoryUsedPercent')){
    $val=if($null -ne $sys -and $null -ne $sys.$prop){ConvertTo-AssessmentHtmlEncodedText $sys.$prop}else{'Unavailable'}
    [void]$systemHtml.Append("<div><small>$prop</small><strong>$val</strong></div>")
}
$html=@"
<!doctype html><html lang="en-US"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Decommission Assessment</title><style>
*{box-sizing:border-box}body{margin:0;background:#f1f5f9;color:#172b40;font:14px Segoe UI,Arial,sans-serif}header{background:#142438;color:white;padding:28px 5%}h1{margin:8px 0;font-size:27px}header small{color:#b9cce0}main{max-width:1500px;margin:auto;padding:24px}h2{font-size:17px;margin:0 0 14px}.metrics{display:grid;grid-template-columns:repeat(auto-fit,minmax(160px,1fr));gap:12px}.metric,.panel,.group,details{background:white;border:1px solid #dbe3ec;border-radius:9px;padding:16px}.metric b{display:block;font-size:30px;margin:6px 0}.metric small,summary small,.node small{color:#526579;display:block}.panel,.group{margin:16px 0}.notice{border-left:4px solid #b45309}.toolbar{display:flex;gap:8px;flex-wrap:wrap;position:sticky;top:0;background:#f1f5f9;padding:12px 0;z-index:2}input,select,button{font:inherit;padding:10px;border:1px solid #b6c4d3;border-radius:6px;background:white;color:inherit}input{flex:1;min-width:200px}button,summary{cursor:pointer}details{padding:12px;margin:8px 0}summary{font-weight:600}summary small{float:right;font-weight:400}.count{color:#64748b;margin-left:8px}.scroll{overflow:auto;max-height:460px;margin-top:12px}table{border-collapse:collapse;width:100%;font-size:12px}td,th{text-align:left;padding:9px;border-bottom:1px solid #e2e8f0;white-space:nowrap}th{position:sticky;top:0;background:#e2e8f0}.map{display:grid;grid-template-columns:minmax(140px,1fr) 2fr;align-items:center;gap:32px}.server{background:#142438;color:white;padding:24px;border-radius:8px;text-align:center;overflow-wrap:anywhere}.nodes{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:8px;border-left:2px solid #94a3b8;padding-left:20px}.node{border:1px solid #dbe3ec;border-radius:6px;padding:10px;overflow-wrap:anywhere}.node small{margin-top:4px}[hidden]{display:none!important}@media(max-width:600px){main{padding:12px}.map{grid-template-columns:1fr}.nodes{border-left:0;padding:0}summary small{float:none}}@media print{.toolbar{display:none}.scroll{max-height:none;overflow:visible}}
html{scroll-behavior:smooth;scroll-padding-top:85px}body{--surface:white;--bg:#f1f5f9;--ink:#172b40}aside{position:fixed;top:0;bottom:0;left:0;width:215px;background:#142438;color:white;padding:24px 16px;overflow:auto}aside a{display:block;color:#dbeafe;text-decoration:none;padding:10px;border-radius:5px}aside a:hover{background:#334155}aside button{margin-top:20px}header,main{margin-left:215px}main{max-width:none}.barrow{display:grid;grid-template-columns:140px 1fr 55px;gap:10px;align-items:center;margin:6px 0;font-size:12px}.track{background:#e2e8f0;height:10px;border-radius:4px}.track div{background:#2563eb;height:100%;border-radius:4px}body.dark{background:#0f172a;color:#e2e8f0}body.dark .metric,body.dark .panel,body.dark .group,body.dark details,body.dark input,body.dark select,body.dark button,body.dark .toolbar{background:#1e293b;color:#e2e8f0;border-color:#475569}body.dark th{background:#334155}body.dark small,body.dark .count{color:#cbd5e1}@media(max-width:850px){aside{position:static;width:auto}aside a{display:inline-block}header,main{margin-left:0}}@media print{aside{display:none}header,main{margin-left:0}body.dark{background:white;color:black}}
aside button{background:#334155;color:#fff;border-color:#64748b}aside a.active{background:#334155;border-left:3px solid #60a5fa}.systemgrid{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:12px}.systemgrid strong,.systemgrid small{display:block}.systemgrid small{opacity:.8}.nodes{grid-template-columns:1fr;position:relative;gap:12px}.node{position:relative}.node:before{content:'';position:absolute;left:-21px;top:50%;width:20px;border-top:1px solid #94a3b8}.map{grid-template-columns:minmax(140px,1fr) minmax(180px,2fr);max-width:900px}.barrow{max-width:850px}.pager{display:flex;gap:8px;align-items:center;padding:8px 0;flex-wrap:wrap}.pager input{min-width:120px}.pager button{padding:5px 10px}@media(max-width:600px){.map{grid-template-columns:1fr}.node:before{display:none}}@media print{.pager{display:none}}
header{display:flex;align-items:center;justify-content:space-between;gap:24px}.header-title{min-width:0}.header-controls{display:flex;align-items:center;justify-content:flex-end;gap:12px;flex-shrink:0}.header-controls button,.header-controls select,body.dark .header-controls button,body.dark .header-controls select{background:#334155;color:#fff;border-color:#64748b;min-height:42px}.header-controls button{min-width:120px}.header-controls select{min-width:100px}.header-controls button:hover,.header-controls select:hover{background:#475569}.header-controls :focus-visible{outline:2px solid #93c5fd;outline-offset:3px}@media(max-width:1100px){header{flex-wrap:wrap}.header-controls{margin-left:auto}}@media(max-width:600px){.header-controls{margin-left:0;justify-content:flex-start;flex-wrap:wrap}}@media print{.header-controls{display:none}}
</style></head><body><aside><strong>INFRASTRUCTURE TOOLS</strong><a href="#Overview">Overview</a><a href="#Dependencies">Dependencies</a><a href="#Activity">Activity</a><a href="#Review">Findings &amp; coverage</a><a href="#Network">Network</a><a href="#File-services">File services</a><a href="#Web-services">Web services</a><a href="#Automation">Automation</a><a href="#Inventory">Inventory</a></aside><header id="Overview"><div class="header-title"><small>PAULO COSTA TI / INFRASTRUCTURE TOOLS</small><h1>Windows Server Decommission Assessment</h1>$hostLabel | v1.1.0-rc1</div><div class="header-controls"><button id="theme" type="button" aria-pressed="false">Toggle theme</button><select id="language" aria-label="Language / Idioma"><option value="en-US">EN-US</option><option value="pt-BR">PT-BR</option></select></div></header><main>
<p>Requested history: $HistoryDays days | Collected UTC: $($Start.ToUniversalTime().ToString('o'))</p>
<div class="metrics">$(New-AssessmentMetric 'SMBHistory' 'SMB audit events')$(New-AssessmentMetric 'IISHistory' 'IIS requests')$(New-AssessmentMetric 'DNS' 'DNS references')<div class="metric">Observed endpoints<b>$($peerRows.Count)</b><small>Distinct endpoint labels</small></div><div class="metric">Findings<b>$($findings.Count)</b><small>Review items</small></div><div class="metric">Collection issues<b>$review</b><small>Failed, incomplete or skipped sources</small></div><div class="metric">Limitations<b>$($script:Notes.Count)</b><small>Coverage caveats</small></div></div>
<section class="panel"><h2>Server overview (point-in-time)</h2><div class="systemgrid">$($systemHtml.ToString())</div></section><section class="panel notice"><h2>$priority</h2><p>Manual review required. No automatic decommission approval. Zero rows do not establish absence of dependencies. Reports may contain sensitive infrastructure data.</p><p>Review application owners, scheduled business cycles, backup and rollback plans before shutdown.</p></section>
<section class="panel" id="Dependencies"><h2>Observed endpoint map</h2><p>Associations, not verified dependencies or traffic direction. IP addresses and hostnames may represent the same device. Proxies and NAT may obscure clients.</p><div class="map"><div class="server">$hostLabel</div><div class="nodes">$($nodes.ToString())</div></div><p>Map limited to 40 endpoints; $remaining additional endpoints. Full list below. DNS references are listed separately.</p><details><summary>Endpoint evidence ($($peerRows.Count))</summary><div class="scroll">$peerTable</div></details></section>
<section class="panel" id="Activity"><h2>Observed hourly activity (UTC)</h2><p>Last 48 observed hourly buckets per source; each series has its own scale. Missing hours do not establish inactivity.</p>$($activityHtml.ToString())</section><div class="toolbar"><input id="q" placeholder="Search all evidence" aria-label="Search evidence"><select id="state" aria-label="Collection status"><option value="">All collection states</option><option value="Collected">Collected</option><option value="No evidence">No evidence</option><option value="Incomplete">Incomplete</option><option value="Failed">Failed</option><option value="Not collected">Not collected</option></select><button id="expand">Expand all</button><button id="collapse">Collapse all</button><button onclick="window.print()">Print current view</button></div>
$($body.ToString())</main><script>
(function(){
var lang='en-US';var dict={"INFRASTRUCTURE TOOLS": "FERRAMENTAS DE INFRAESTRUTURA", "PAULO COSTA TI / INFRASTRUCTURE TOOLS": "PAULO COSTA TI / FERRAMENTAS DE INFRAESTRUTURA", "Windows Server Decommission Assessment": "Avalia\u00e7\u00e3o de Descomissionamento do Windows Server", "Decommission Assessment": "Avalia\u00e7\u00e3o de Descomissionamento", "Overview": "Vis\u00e3o geral", "Dependencies": "Depend\u00eancias", "Activity": "Atividade", "Findings & coverage": "Achados e cobertura", "Network": "Rede", "File services": "Servi\u00e7os de arquivos", "Web services": "Servi\u00e7os web", "Automation": "Automa\u00e7\u00e3o", "Inventory": "Invent\u00e1rio", "Toggle theme": "Alternar tema", "Light theme": "Tema claro", "Dark theme": "Tema escuro", "SMB audit events": "Eventos de auditoria SMB", "IIS requests": "Requisi\u00e7\u00f5es IIS", "DNS references": "Refer\u00eancias DNS", "Observed endpoints": "Endpoints observados", "Distinct endpoint labels": "Identificadores distintos de endpoints", "Findings": "Achados", "Review items": "Itens para revis\u00e3o", "Collection issues": "Problemas de coleta", "Failed, incomplete or skipped sources": "Fontes com falha, incompletas ou n\u00e3o coletadas", "Limitations": "Limita\u00e7\u00f5es", "Coverage caveats": "Ressalvas de cobertura", "Server overview (point-in-time)": "Vis\u00e3o geral do servidor (instant\u00e2nea)", "Evidence requires investigation": "Evid\u00eancias requerem investiga\u00e7\u00e3o", "Coverage requires investigation": "Cobertura requer investiga\u00e7\u00e3o", "Manual validation required": "Valida\u00e7\u00e3o manual necess\u00e1ria", "Manual review required. No automatic decommission approval. Zero rows do not establish absence of dependencies. Reports may contain sensitive infrastructure data.": "Revis\u00e3o manual obrigat\u00f3ria. N\u00e3o h\u00e1 aprova\u00e7\u00e3o autom\u00e1tica de descomissionamento. A aus\u00eancia de registros n\u00e3o comprova a inexist\u00eancia de depend\u00eancias. Os relat\u00f3rios podem conter dados sens\u00edveis de infraestrutura.", "Review application owners, scheduled business cycles, backup and rollback plans before shutdown.": "Revise os respons\u00e1veis pelas aplica\u00e7\u00f5es, ciclos de neg\u00f3cio, backups e planos de revers\u00e3o antes do desligamento.", "Observed endpoint map": "Mapa de endpoints observados", "Associations, not verified dependencies or traffic direction. IP addresses and hostnames may represent the same device. Proxies and NAT may obscure clients.": "Associa\u00e7\u00f5es, n\u00e3o depend\u00eancias ou dire\u00e7\u00e3o de tr\u00e1fego confirmadas. IPs e nomes podem representar o mesmo dispositivo. Proxies e NAT podem ocultar clientes.", "Observed hourly activity (UTC)": "Atividade hor\u00e1ria observada (UTC)", "Last 48 observed hourly buckets per source; each series has its own scale. Missing hours do not establish inactivity.": "\u00daltimos 48 intervalos hor\u00e1rios observados por fonte; cada s\u00e9rie tem sua pr\u00f3pria escala. Horas ausentes n\u00e3o comprovam inatividade.", "Search all evidence": "Pesquisar todas as evid\u00eancias", "Search evidence": "Pesquisar evid\u00eancias", "Collection status": "Estado da coleta", "All collection states": "Todos os estados de coleta", "Collected": "Coletado", "No evidence": "Sem evid\u00eancias", "Incomplete": "Incompleto", "Failed": "Falha", "Not collected": "N\u00e3o coletado", "Expand all": "Expandir tudo", "Collapse all": "Recolher tudo", "Print current view": "Imprimir visualiza\u00e7\u00e3o atual", "Review": "Revis\u00e3o", "Coverage": "Cobertura", "Activity detail": "Detalhes da atividade", "System": "Sistema", "IPAddresses": "Endere\u00e7os IP", "Software": "Software", "Features": "Recursos", "Services": "Servi\u00e7os", "SMBShares": "Compartilhamentos SMB", "SMBSessions": "Sess\u00f5es SMB", "SMBOpenFiles": "Arquivos SMB abertos", "SMBHistory": "Hist\u00f3rico SMB", "IISSites": "Sites IIS", "IISBindings": "Bindings IIS", "IISPools": "Pools IIS", "IISHistory": "Hist\u00f3rico IIS", "Tasks": "Tarefas", "TaskHistory": "Hist\u00f3rico de tarefas", "TaskReview": "Revis\u00e3o de tarefas", "HourlyActivity": "Atividade hor\u00e1ria", "Certificates": "Certificados", "EndpointEvidence": "Evid\u00eancias de endpoints", "No rows returned. Check coverage and limitations.": "Nenhum registro retornado. Verifique a cobertura e as limita\u00e7\u00f5es.", "No remote endpoints observed in collected sources.": "Nenhum endpoint remoto observado nas fontes coletadas.", "No timestamped rows observed; check coverage.": "Nenhum registro com hor\u00e1rio observado; verifique a cobertura.", "Service access evidence": "Evid\u00eancia de acesso a servi\u00e7o", "TCP snapshot only": "Apenas captura instant\u00e2nea TCP", "Not requested": "N\u00e3o solicitado", "Resolved - unverified": "Resolvido - n\u00e3o verificado", "Unavailable": "Indispon\u00edvel", "Endpoint already a label": "Endpoint j\u00e1 identificado por nome", "Windows namespace - verify": "Namespace Windows - verificar", "Unclassified - review": "N\u00e3o classificado - revisar", "Task outside Microsoft namespace": "Tarefa fora do namespace Microsoft", "Evidence or reference found; investigate ownership and impact.": "Evid\u00eancia ou refer\u00eancia encontrada; investigue respons\u00e1veis e impacto.", "Filter this table": "Filtrar esta tabela", "Previous": "Anterior", "Next": "Pr\u00f3ximo", "OS": "Sistema operacional", "Domain": "Dom\u00ednio", "UptimeDays": "Dias em execu\u00e7\u00e3o", "CPUPercent": "CPU (%)", "MemoryGB": "Mem\u00f3ria (GB)", "MemoryUsedPercent": "Mem\u00f3ria utilizada (%)", "Computer": "Computador", "Version": "Vers\u00e3o", "Build": "Compila\u00e7\u00e3o", "LastBoot": "\u00daltima inicializa\u00e7\u00e3o", "AddressFamily": "Fam\u00edlia de endere\u00e7os", "InterfaceAlias": "Interface", "PrefixLength": "Prefixo", "DisplayName": "Nome de exibi\u00e7\u00e3o", "DisplayVersion": "Vers\u00e3o exibida", "Publisher": "Fornecedor", "InstallDate": "Data de instala\u00e7\u00e3o", "Name": "Nome", "FeatureType": "Tipo de recurso", "State": "Estado", "StartMode": "Modo de inicializa\u00e7\u00e3o", "StartName": "Conta de inicializa\u00e7\u00e3o", "ProcessId": "ID do processo", "LocalAddress": "Endere\u00e7o local", "LocalPort": "Porta local", "RemoteAddress": "Endere\u00e7o remoto", "RemotePort": "Porta remota", "Process": "Processo", "OwningProcess": "Processo propriet\u00e1rio", "Path": "Caminho", "Description": "Descri\u00e7\u00e3o", "Special": "Especial", "CurrentUsers": "Usu\u00e1rios atuais", "ClientComputerName": "Computador cliente", "ClientUserName": "Usu\u00e1rio cliente", "NumOpens": "Arquivos abertos", "SecondsIdle": "Segundos ocioso", "FileId": "ID do arquivo", "TimeUTC": "Hor\u00e1rio UTC", "EventId": "ID do evento", "User": "Usu\u00e1rio", "SourceIP": "IP de origem", "Share": "Compartilhamento", "LocalPath": "Caminho local", "RelativeTarget": "Destino relativo", "AuditKeywords": "Palavras-chave de auditoria", "Pool": "Pool", "LogDirectory": "Diret\u00f3rio de logs", "LogEnabled": "Log habilitado", "LogFormat": "Formato de log", "Site": "Site", "Protocol": "Protocolo", "Binding": "Binding", "managedRuntimeVersion": "Vers\u00e3o do runtime", "managedPipelineMode": "Modo do pipeline", "DestinationIP": "IP de destino", "Port": "Porta", "Host": "Host", "Method": "M\u00e9todo", "Status": "Status", "TimeMs": "Tempo (ms)", "RunAs": "Executar como", "Actions": "A\u00e7\u00f5es", "Arguments": "Argumentos", "Intervals": "Intervalos", "LastRun": "\u00daltima execu\u00e7\u00e3o", "NextRun": "Pr\u00f3xima execu\u00e7\u00e3o", "LastResult": "\u00daltimo resultado", "Task": "Tarefa", "Result": "Resultado", "Instance": "Inst\u00e2ncia", "Subject": "Assunto", "Issuer": "Emissor", "Thumbprint": "Impress\u00e3o digital", "NotBefore": "V\u00e1lido a partir de", "NotAfter": "V\u00e1lido at\u00e9", "HasPrivateKey": "Possui chave privada", "Type": "Tipo", "Target": "Destino", "Source": "Fonte", "Count": "Quantidade", "Assessment": "Avalia\u00e7\u00e3o", "Rows": "Registros", "Detail": "Detalhe", "Message": "Mensagem", "Endpoint": "Endpoint", "Hostname": "Nome do host", "NameResolution": "Resolu\u00e7\u00e3o de nome", "EvidenceClass": "Classe de evid\u00eancia", "Users": "Usu\u00e1rios", "Targets": "Destinos", "Ports": "Portas", "Processes": "Processos", "HourUTC": "Hora UTC", "Events": "Eventos", "Category": "Categoria", "5140/5145 coverage depends on audit policy and retention; events are access/audit evidence, not proof of every successful file read.": "A cobertura dos eventos 5140/5145 depende da pol\u00edtica de auditoria e reten\u00e7\u00e3o; os eventos s\u00e3o evid\u00eancias de acesso/auditoria, n\u00e3o prova de cada leitura bem-sucedida.", "Per-site W3C logs only; centralized/custom logging, missing fields, buffered requests and retention can limit coverage.": "Somente logs W3C por site; logs centralizados ou personalizados, campos ausentes, requisi\u00e7\u00f5es em buffer e reten\u00e7\u00e3o podem limitar a cobertura.", "Selected forward zone only; PTR, other zones and DNS query history not collected.": "Somente a zona direta selecionada; PTR, outras zonas e hist\u00f3rico de consultas DNS n\u00e3o coletados.", "Specify DnsServer and DnsZone.": "Informe DnsServer e DnsZone.", "DnsServer module missing locally. Optional feature: RSAT-DNS-Server.": "M\u00f3dulo DnsServer ausente localmente. Recurso opcional: RSAT-DNS-Server.", "WebAdministration module unavailable; IIS presence not established.": "M\u00f3dulo WebAdministration indispon\u00edvel; presen\u00e7a do IIS n\u00e3o confirmada.", "Log currently disabled; retained records may still exist.": "Log desabilitado atualmente; registros retidos ainda podem existir."};
function tr(v){if(lang==='en-US')return v;if(Object.prototype.hasOwnProperty.call(dict,v))return dict[v];var rules=[[/^Requested history: (.*?) days \| Collected UTC: (.*)`$/,'Histórico solicitado: `$1 dias | Coletado UTC: `$2'],[/^Map limited to 40 endpoints; (.*?) additional endpoints\. Full list below\. DNS references are listed separately\.`$/,'Mapa limitado a 40 endpoints; `$1 endpoints adicionais. Lista completa abaixo. Referências DNS listadas separadamente.'],[/^Endpoint evidence \((.*?)\)`$/,'Evidências de endpoints (`$1)'],[/^Log directory missing: (.*)`$/,'Diretório de logs ausente: `$1'],[/^Oldest retained event: (.*?); requested period not fully demonstrated\.`$/,'Evento retido mais antigo: `$1; período solicitado não totalmente demonstrado.'],[/^(.*?) - review business purpose`$/,'`$1 - revisar finalidade de negócio'],[/^Unsupported log format for (.*)`$/,'Formato de log não suportado para `$1'],[/^Logging disabled for (.*)`$/,'Log desabilitado para `$1'],[/^No candidate log files for (.*)`$/,'Nenhum arquivo de log candidato para `$1'],[/^Event limit (.*?) reached; older matches omitted\.`$/,'Limite de `$1 eventos atingido; registros antigos omitidos.'],[/^Row limit (.*?) reached; collection truncated\.`$/,'Limite de `$1 registros atingido; coleta truncada.'],[/^Retention could not be established: (.*)`$/,'Não foi possível determinar a retenção: `$1'],[/^Cannot read (.*)`$/,'Não foi possível ler `$1']];for(var i=0;i<rules.length;i++){if(rules[i][0].test(v))return v.replace(rules[i][0],rules[i][1]);}return v;}
var originals=new WeakMap();function localizeText(el){Array.from(el.childNodes).forEach(function(n){if(n.nodeType!==3||!n.nodeValue.trim())return;if(!originals.has(n))originals.set(n,n.nodeValue);var raw=originals.get(n);n.nodeValue=raw.replace(/\S(?:[\s\S]*\S)?/,function(v){return tr(v);});});}
function applyLanguage(){document.documentElement.lang=lang;document.title=tr('Decommission Assessment');document.querySelectorAll('aside strong,aside a,header small,h1,h2,h3,.metric,.metric span,.metric small,.systemgrid small,.notice p,#Dependencies p,#Dependencies summary,#Activity p,main > p,.group summary,.group summary small,.group details > p,.node small,th,#state option,#expand,#collapse,.toolbar button,.pager button').forEach(localizeText);document.querySelectorAll('input,select').forEach(function(e){['placeholder','aria-label'].forEach(function(a){if(e.hasAttribute(a)){var k='data-original-'+a;if(!e.hasAttribute(k))e.setAttribute(k,e.getAttribute(a));e.setAttribute(a,tr(e.getAttribute(k)));}});});document.querySelectorAll('table').forEach(function(t){var headers=Array.from(t.querySelectorAll('th'));t.querySelectorAll('td').forEach(function(c){var h=headers[c.cellIndex];if(!h)return;var key=h.dataset.originalHeader;if(!key)return;var section=t.closest('section');var review=section&&section.id==='Review';var derived=section&&section.id==='Dependencies';var taskReview=t.closest('details')&&t.closest('details').querySelector('summary').textContent.match(/TaskReview|Revisão de tarefas/);if((review&&['Source','State','Assessment','Message','Detail'].includes(key))||(derived&&['EvidenceClass','NameResolution'].includes(key))||(taskReview&&key==='Category'))localizeText(c);});});var theme=document.getElementById('theme');theme.textContent=tr(document.body.classList.contains('dark')?'Light theme':'Dark theme');filter();}

document.getElementById('theme').onclick=function(){var dark=document.body.classList.toggle('dark');this.textContent=tr(dark?'Light theme':'Dark theme');this.setAttribute('aria-pressed',String(dark));};document.querySelectorAll('aside a').forEach(function(a){a.addEventListener('click',function(){document.querySelectorAll('aside a').forEach(function(x){x.classList.remove('active');});a.classList.add('active');});});var q=document.getElementById('q'),s=document.getElementById('state');function filter(){var term=q.value.toLowerCase();document.querySelectorAll('details').forEach(function(d){var rows=d.querySelectorAll('tr'),hits=0;rows.forEach(function(r){if(r.querySelector('td')){r.dataset.globalMatch=String(!term||r.textContent.toLowerCase().includes(term));if(r.dataset.globalMatch==='true')hits++;}});var title=d.querySelector('summary').textContent.toLowerCase();var match=!term||hits>0||title.includes(term);var state=!s.value||d.getAttribute('data-state')===s.value;d.hidden=!(match&&state);if(term&&match&&state)d.open=true;});document.querySelectorAll('.group').forEach(function(g){g.hidden=!Array.from(g.querySelectorAll('details')).some(function(d){return !d.hidden;});});document.querySelectorAll('table').forEach(function(t){if(t.refreshPage)t.refreshPage(true);});}document.querySelectorAll('table').forEach(function(t){t.querySelectorAll('th').forEach(function(h,i){h.dataset.originalHeader=h.textContent;h.tabIndex=0;h.style.cursor='pointer';var asc=true;function sort(){var rows=Array.from(t.querySelectorAll('tr')).filter(function(r){return r.querySelector('td');});rows.sort(function(a,b){return (asc?1:-1)*a.cells[i].textContent.localeCompare(b.cells[i].textContent,undefined,{numeric:true});});rows.forEach(function(r){r.parentNode.appendChild(r);});asc=!asc;if(t.refreshPage)t.refreshPage(true);}h.onclick=sort;h.onkeydown=function(e){if(e.key==='Enter'||e.key===' '){e.preventDefault();sort();}};});});document.querySelectorAll('table').forEach(function(t){var page=0,size=50,bar=document.createElement('div');bar.className='pager';var search=document.createElement('input');search.placeholder='Filter this table';search.setAttribute('aria-label','Filter this table');var prev=document.createElement('button'),next=document.createElement('button'),label=document.createElement('span');prev.textContent='Previous';next.textContent='Next';bar.append(search,prev,next,label);t.parentNode.insertBefore(bar,t);t.refreshPage=function(reset){if(reset)page=0;var rows=Array.from(t.querySelectorAll('tr')).filter(function(r){return r.querySelector('td');}),term=search.value.toLowerCase(),matches=rows.filter(function(r){return r.dataset.globalMatch!=='false'&&r.textContent.toLowerCase().includes(term);});var pages=Math.max(1,Math.ceil(matches.length/size));page=Math.min(page,pages-1);rows.forEach(function(r){r.hidden=true;});matches.slice(page*size,(page+1)*size).forEach(function(r){r.hidden=false;});label.textContent=matches.length+(lang==='pt-BR'?' registros encontrados | Página ':' matching rows | Page ')+(page+1)+' / '+pages;prev.disabled=page===0;next.disabled=page>=pages-1;};search.oninput=function(){t.refreshPage(true);};prev.onclick=function(){page--;t.refreshPage(false);};next.onclick=function(){page++;t.refreshPage(false);};t.refreshPage(true);});q.addEventListener('input',filter);s.addEventListener('change',filter);document.getElementById('expand').onclick=function(){document.querySelectorAll('details:not([hidden])').forEach(function(d){d.open=true;});};document.getElementById('collapse').onclick=function(){document.querySelectorAll('details').forEach(function(d){d.open=false;});};document.getElementById('language').onchange=function(){lang=this.value;applyLanguage();};})();
</script></body></html>
"@
$html | Set-Content (Join-Path $Root 'Assessment.html') -Encoding UTF8
$script:Coverage | Format-Table -AutoSize
Write-Host "Reports: $Root" -ForegroundColor Green
