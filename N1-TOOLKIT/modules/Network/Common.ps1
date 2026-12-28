# Adaptadores fisicos + virtuais que possuem gateway (VPN, por exemplo)
function Get-N1Adapters { param($Ctx) @(& $Ctx.Probe.GetAdapters | Where-Object { $_.Physical -or $_.Gateway }) }

# Adaptador principal: conectado, de preferencia com gateway
function Get-N1Primary {
    param($Adapters)
    $up = @($Adapters | Where-Object { $_.Status -eq 'Up' })
    $gw = @($up | Where-Object { $_.Gateway })
    if ($gw.Count) { return $gw[0] }
    if ($up.Count) { return $up[0] }
    return $null
}

function Test-N1Apipa { param([string]$Ip) return $Ip -like '169.254.*' }

# Acoes reutilizadas. O alvo e recalculado na hora da execucao.
function New-N1RenewAction {
    @{ Title = 'Renovar endereco DHCP'; Level = 'R2'; RequiresAdmin = $true; DropsConnection = $true
       Impact = 'A conexao pode cair por alguns segundos.'; Command = 'ipconfig /renew "<adaptador>"'
       Run = {
           param($Ctx)
           $a = Get-N1Primary (Get-N1Adapters $Ctx)
           if (-not $a) { throw 'Nenhum adaptador conectado.' }
           if (-not $a.Dhcp) { throw 'O adaptador usa IP fixo; nada a renovar.' }
           & $Ctx.Probe.RenewDhcp $a.Name
       } }
}
function New-N1RestartAction {
    @{ Title = 'Reiniciar adaptador de rede'; Level = 'R2'; RequiresAdmin = $true; DropsConnection = $true
       Impact = 'A rede fica indisponivel por cerca de 10 segundos; sessoes abertas podem cair.'; Command = 'Restart-NetAdapter -Name "<adaptador>"'
       Run = {
           param($Ctx)
           $a = Get-N1Primary (Get-N1Adapters $Ctx)
           if (-not $a) { throw 'Nenhum adaptador conectado.' }
           & $Ctx.Probe.RestartAdapter $a.Name
       } }
}
function New-N1FlushAction {
    @{ Title = 'Limpar cache DNS'; Level = 'R1'; RequiresAdmin = $true
       Impact = 'Nomes serao consultados novamente.'; Command = 'Clear-DnsClientCache'
       Run = { param($Ctx) & $Ctx.Probe.FlushDns } }
}
