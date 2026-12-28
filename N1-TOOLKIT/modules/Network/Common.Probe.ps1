# Unica camada que toca o sistema operacional. Os testes a substituem por cenarios simulados.
function New-N1NetworkProbe {
    @{
        GetOsName = {
            if ($env:OS -ne 'Windows_NT') { return [Environment]::OSVersion.VersionString }
            $o = Get-CimInstance Win32_OperatingSystem
            "$($o.Caption) $($o.Version)"
        }
        GetAdapters = {
            foreach ($a in Get-NetAdapter -IncludeHidden:$false) {
                $cfg = Get-NetIPConfiguration -InterfaceIndex $a.ifIndex -ErrorAction SilentlyContinue
                $if = Get-NetIPInterface -InterfaceIndex $a.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue
                $ip = @($cfg.IPv4Address) | Select-Object -First 1
                $status = switch ([string]$a.Status) { 'Up' { 'Up' } 'Disabled' { 'Disabled' } default { 'Disconnected' } }
                [pscustomobject]@{
                    Name = $a.Name; Index = $a.ifIndex; Description = $a.InterfaceDescription; Status = $status
                    Physical = [bool]$a.HardwareInterface; LinkSpeed = [string]$a.LinkSpeed
                    IPv4 = [string]$ip.IPAddress; Prefix = $ip.PrefixLength
                    Gateway = [string](@($cfg.IPv4DefaultGateway) | Select-Object -First 1).NextHop
                    Dns = @((Get-DnsClientServerAddress -InterfaceIndex $a.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue).ServerAddresses)
                    Dhcp = ([string]$if.Dhcp -eq 'Enabled')
                    DriverVersion = [string]$a.DriverVersion; DriverDate = [string]$a.DriverDate
                }
            }
        }
        Ping = {
            param($Address)
            $p = New-Object System.Net.NetworkInformation.Ping
            try {
                $ok = 0
                foreach ($i in 1..3) { try { if ($p.Send($Address, 1000).Status -eq 'Success') { $ok++ } } catch { Write-Verbose $_ } }
                return ($ok -gt 0)
            } finally { $p.Dispose() }
        }
        TestTcp = {
            param($HostName, $Port)
            $c = New-Object System.Net.Sockets.TcpClient
            try {
                $t = $c.ConnectAsync([string]$HostName, [int]$Port)
                return ($t.Wait(3000) -and $c.Connected)
            } catch { return $false } finally { $c.Close() }
        }
        Resolve = {
            param($Name)
            if (-not (Get-Command Resolve-DnsName -ErrorAction SilentlyContinue)) { throw 'Resolve-DnsName indisponivel.' }
            try { @(Resolve-DnsName -Name $Name -Type A -DnsOnly -ErrorAction Stop | Where-Object { $_.IPAddress } | ForEach-Object { $_.IPAddress }) }
            catch { @() }
        }
        GetProxy = {
            $k = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
            [pscustomobject]@{ Enabled = [bool]$k.ProxyEnable; Server = [string]$k.ProxyServer; Pac = [string]$k.AutoConfigURL }
        }
        EnableAdapter  = { param($Name) Enable-NetAdapter -Name $Name -Confirm:$false -ErrorAction Stop; 'Adaptador habilitado.' }
        RestartAdapter = { param($Name) Restart-NetAdapter -Name $Name -Confirm:$false -ErrorAction Stop; Start-Sleep -Seconds 8; 'Adaptador reiniciado.' }
        RenewDhcp = {
            param($Name)
            $out = & ipconfig.exe /renew "$Name" 2>&1
            if ($LASTEXITCODE -ne 0) { throw "ipconfig retornou $LASTEXITCODE. $($out -join ' ')" }
            'Concessao renovada.'
        }
        FlushDns = { Clear-DnsClientCache -ErrorAction Stop; 'Cache DNS limpo.' }
        ResetDns = { param($Index) Set-DnsClientServerAddress -InterfaceIndex $Index -ResetServerAddresses -ErrorAction Stop; 'DNS voltou para automatico.' }
        GetInventory = {
            $cs = Get-CimInstance Win32_ComputerSystem
            $os = Get-CimInstance Win32_OperatingSystem
            $inv = [ordered]@{
                Computador = $cs.Name; Fabricante = $cs.Manufacturer; Modelo = $cs.Model; Dominio = $cs.Domain
                Sistema = "$($os.Caption) $($os.Version)"; 'Memoria (GB)' = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
                Processador = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name
            }
            Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object {
                $inv["Disco $($_.DeviceID)"] = '{0:N0} GB livres de {1:N0} GB' -f ($_.FreeSpace / 1GB), ($_.Size / 1GB)
            }
            $inv
        }
    }
}
