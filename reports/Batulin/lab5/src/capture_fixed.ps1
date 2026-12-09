$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$tshark = 'D:\Wireshark\tshark.exe'
if (!(Test-Path -LiteralPath $tshark -PathType Leaf)) {
    throw "TShark was not found at $tshark"
}
& $tshark -D
$adapter = Read-Host 'Number of your active physical Wi-Fi or Ethernet interface'
$loop = Read-Host 'Number of the Npcap loopback capture interface'
if ($adapter -notmatch '^\d+$' -or $loop -notmatch '^\d+$') { throw 'Expected two interface numbers.' }
Get-NetIPConfiguration | Format-Table InterfaceAlias,IPv4Address,IPv4DefaultGateway
$localIP = [ipaddress](Read-Host 'IPv4 address of your physical adapter')
$gateway = [ipaddress](Read-Host 'IPv4 address of its default gateway')
$speed = Read-Host 'Physical adapter link rate in Mbps (e.g. 100 or 866.7)'
if ([double]::Parse($speed,[cultureinfo]::InvariantCulture) -le 0) { throw 'Expected a positive link rate.' }
$outDir = Join-Path $PSScriptRoot ('capture-' + (Get-Date -Format yyyyMMdd-HHmmss))
New-Item -ItemType Directory -Path $outDir | Out-Null
Set-Location $outDir
$speed | Set-Content speed.txt
function Capture($iface,$file,$filter,[scriptblock]$action) {
    $cmdArgs = "-i $iface -a duration:16 -w $file.pcapng"
    if ($filter) { $cmdArgs += ' -f "' + $filter + '"' }
    $p = Start-Process -FilePath $tshark -ArgumentList $cmdArgs -PassThru -NoNewWindow
    Start-Sleep 3
    if ($p.HasExited) { throw "Capture failed: $file" }
    & $action
    $p.WaitForExit()
    if ($null -ne $p.ExitCode -and $p.ExitCode -ne 0) {
        throw "Capture failed: $file (exit code $($p.ExitCode))"
    }
    & $tshark -r "$file.pcapng" -c 1 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Cannot read $file.pcapng" }
}
function WebRequest { curl.exe -4 --http1.1 --max-time 10 -sS -o NUL https://www.microsoft.com/ }
Capture $adapter web '' { Start-Process 'https://www.microsoft.com'; WebRequest }
Capture $loop ping 'icmp' { ping.exe -4 -n 4 $localIP.IPAddressToString }
Capture $adapter syn 'ip and tcp dst port 443 and tcp[tcpflags] & tcp-syn != 0' { WebRequest }
Capture $adapter large 'ip and tcp src port 443 and greater 200' { WebRequest }
Capture $adapter echo 'icmp and (icmp[0] = 8 or icmp[0] = 0)' { ping.exe -4 -n 4 $gateway.IPAddressToString }
Capture $adapter arp 'arp' { ping.exe -4 -n 4 $gateway.IPAddressToString }
Write-Host "Captures in $outDir"
Write-Host 'Run: py ../analyze.py .'
