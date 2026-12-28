Register-N1Procedure -Id 'NET-002' -Diagnose {
    param($Ctx)
    $a = Get-N1Primary (Get-N1Adapters $Ctx)
    if (-not $a) { return @{ Tests = @(New-N1Test 'LINK' 'Conexao' 'FALHA' 'Nenhum adaptador conectado')
        Findings = @(New-N1Finding 'CONFIRMADO' 'Sem adaptador conectado' 'Nenhuma interface Up' @() 'Executar NET-001.') } }
    $tests = @(); $findings = @()
    $mode = if ($a.Dhcp) { 'DHCP' } else { 'IP fixo' }
    if (-not $a.IPv4) {
        $tests += New-N1Test 'IP' 'Endereco IPv4' 'FALHA' 'Ausente'
        $findings += New-N1Finding 'CONFIRMADO' 'Adaptador conectado sem IPv4' "Interface $($a.Name) ($mode)" @('renew','restart')
    } elseif (Test-N1Apipa $a.IPv4) {
        $tests += New-N1Test 'IP' 'Endereco IPv4' 'FALHA' "$($a.IPv4) (APIPA)"
        $findings += New-N1Finding 'CONFIRMADO' 'Computador nao obteve endereco valido (APIPA)' "IP $($a.IPv4)" @('renew','restart') 'Se persistir, verificar servidor DHCP, escopo esgotado e VLAN.'
    } else { $tests += New-N1Test 'IP' 'Endereco IPv4' 'OK' "$($a.IPv4)/$($a.Prefix) ($mode)" }
    if ($a.Gateway) { $tests += New-N1Test 'GW' 'Gateway configurado' 'OK' $a.Gateway }
    else {
        $tests += New-N1Test 'GW' 'Gateway configurado' 'FALHA' 'Ausente'
        $act = if ($a.Dhcp) { @('renew') } else { @() }
        $findings += New-N1Finding 'PROVAVEL' 'Sem gateway padrao' "Interface $($a.Name) ($mode)" $act 'Comparar com a configuracao de um computador da mesma rede.'
    }
    if (@($a.Dns).Count) { $tests += New-N1Test 'DNSCFG' 'DNS configurado' 'OK' (@($a.Dns) -join ', ') }
    else { $tests += New-N1Test 'DNSCFG' 'DNS configurado' 'FALHA' 'Nenhum'; $findings += New-N1Finding 'CONFIRMADO' 'Nenhum servidor DNS configurado' "Interface $($a.Name)" @() 'Executar NET-004.' }
    @{ Tests = $tests; Findings = $findings }
} -Actions @{ renew = (New-N1RenewAction); restart = (New-N1RestartAction) }
