Register-N1Procedure -Id 'NET-003' -Diagnose {
    param($Ctx)
    $a = Get-N1Primary (Get-N1Adapters $Ctx)
    if (-not $a -or -not $a.Gateway) { return @{ Tests = @(New-N1Test 'GW' 'Gateway configurado' 'FALHA' 'Nenhum gateway')
        Findings = @(New-N1Finding 'CONFIRMADO' 'Nao ha gateway para testar' 'Sem interface conectada com rota padrao' @() 'Executar NET-001 e NET-002.') } }
    $tests = @(New-N1Test 'GW' 'Gateway configurado' 'OK' $a.Gateway); $findings = @()
    if (& $Ctx.Probe.Ping $a.Gateway) {
        $tests += New-N1Test 'GWPING' 'Ping no gateway' 'OK' 'Respondeu'
    } else {
        $beyond = [bool](@($Ctx.Settings.externalIps | Where-Object { & $Ctx.Probe.TestTcp $_ 443 }).Count)
        if ($beyond) {
            $tests += New-N1Test 'GWPING' 'Ping no gateway' 'ALERTA' 'Sem resposta, mas ha trafego alem dele'
            $findings += New-N1Finding 'HIPOTESE' 'Gateway apenas bloqueia ICMP' 'Conexao TCP externa funcionou' @() 'Nenhuma correcao necessaria com base neste teste.'
        } else {
            $tests += New-N1Test 'GWPING' 'Ping no gateway' 'FALHA' 'Sem resposta e sem trafego externo'
            $acts = if ($a.Dhcp) { @('renew','restart') } else { @('restart') }
            $findings += New-N1Finding 'PROVAVEL' 'Gateway inacessivel' "Sem resposta de $($a.Gateway)" $acts 'Verificar se outros computadores da rede tem o mesmo problema (se sim, escalar).'
        }
    }
    @{ Tests = $tests; Findings = $findings }
} -Actions @{ renew = (New-N1RenewAction); restart = (New-N1RestartAction) }
