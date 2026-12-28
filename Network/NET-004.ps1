Register-N1Procedure -Id 'NET-004' -Diagnose {
    param($Ctx)
    $a = Get-N1Primary (Get-N1Adapters $Ctx)
    if (-not $a) { return @{ Tests = @(New-N1Test 'LINK' 'Conexao' 'FALHA' 'Nenhum adaptador conectado')
        Findings = @(New-N1Finding 'CONFIRMADO' 'Sem conexao de rede' 'Nenhuma interface Up' @() 'Executar NET-001.') } }
    $tests = @(); $findings = @()
    $names = @($Ctx.Settings.internalNames) + @($Ctx.Settings.externalNames)
    if ($Ctx.Params.TargetHost -and $Ctx.Params.TargetHost -notmatch '^[\d.]+$') { $names += $Ctx.Params.TargetHost }
    $names = @($names | Where-Object { $_ } | Select-Object -Unique)
    $failed = @()
    foreach ($n in $names) {
        $ips = @(& $Ctx.Probe.Resolve $n)
        if ($ips.Count) { $tests += New-N1Test "DNS-$n" "Resolver $n" 'OK' ($ips -join ', ') }
        else { $failed += $n; $tests += New-N1Test "DNS-$n" "Resolver $n" 'FALHA' 'Sem resposta' }
    }
    $dns = @($a.Dns) -join ', '
    if ($failed.Count -and $failed.Count -eq $names.Count) {
        $acts = @('flush'); if ($a.Dhcp) { $acts += 'autodns' }
        $findings += New-N1Finding 'PROVAVEL' 'Falha de resolucao DNS' "Nenhum nome resolvido usando: $dns" $acts 'Comparar os DNS com os oficiais da empresa antes de alterar.'
    } elseif ($failed.Count) {
        $findings += New-N1Finding 'HIPOTESE' "Falha apenas em: $($failed -join ', ')" "Outros nomes resolveram usando: $dns" @('flush') 'Nome incorreto, registro ausente ou DNS sem a zona interna (verificar VPN).'
    }
    @{ Tests = $tests; Findings = $findings }
} -Actions @{
    flush = (New-N1FlushAction)
    autodns = @{ Title = 'Voltar DNS para automatico (DHCP)'; Level = 'R3'; RequiresAdmin = $true; DropsConnection = $true
        Impact = 'Substitui os DNS definidos manualmente. Em rede de dominio, DNS errado impede logon e acesso.'
        Command = 'Set-DnsClientServerAddress -InterfaceIndex <n> -ResetServerAddresses'
        Reversal = 'Set-DnsClientServerAddress com os enderecos registrados antes da alteracao'
        Backup = { param($Ctx) $a = Get-N1Primary (Get-N1Adapters $Ctx); "Interface $($a.Index): DNS $(@($a.Dns) -join ',')" }
        Run = {
            param($Ctx)
            $a = Get-N1Primary (Get-N1Adapters $Ctx)
            if (-not $a -or -not $a.Dhcp) { throw 'Somente permitido em adaptador com DHCP.' }
            & $Ctx.Probe.ResetDns $a.Index
        } }
}
