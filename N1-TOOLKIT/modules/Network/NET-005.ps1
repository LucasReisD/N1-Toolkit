Register-N1Procedure -Id 'NET-005' -Diagnose {
    param($Ctx)
    $a = Get-N1Primary (Get-N1Adapters $Ctx)
    if (-not $a) { return @{ Tests = @(New-N1Test 'LINK' 'Conexao' 'FALHA' 'Nenhum adaptador conectado')
        Findings = @(New-N1Finding 'CONFIRMADO' 'Sem conexao de rede' 'Nenhuma interface Up' @() 'Executar NET-001.') } }
    $tests = @(New-N1Test 'LINK' 'Conexao' 'OK' $a.Name); $findings = @()

    $validIp = $a.IPv4 -and -not (Test-N1Apipa $a.IPv4)
    if ($validIp) { $tests += New-N1Test 'IP' 'Endereco IPv4' 'OK' $a.IPv4 }
    else {
        $tests += New-N1Test 'IP' 'Endereco IPv4' 'FALHA' "$(if ($a.IPv4) { $a.IPv4 } else { 'ausente' })"
        $findings += New-N1Finding 'CONFIRMADO' 'Sem endereco IP valido' 'IPv4 ausente ou APIPA' @('renew','restart')
    }
    $gwOk = $false
    if ($a.Gateway) { $gwOk = [bool](& $Ctx.Probe.Ping $a.Gateway) }
    $tests += New-N1Test 'GW' 'Gateway' $(if ($gwOk) { 'OK' } else { 'ALERTA' }) "$(if ($a.Gateway) { $a.Gateway } else { 'ausente' })$(if (-not $gwOk) { ' sem resposta' })"

    $tcp = [bool](@($Ctx.Settings.externalIps | Where-Object { & $Ctx.Probe.TestTcp $_ 443 }).Count)
    $dnsOk = [bool](@($Ctx.Settings.externalNames | Where-Object { @(& $Ctx.Probe.Resolve $_).Count }).Count)
    $web = [bool](@($Ctx.Settings.externalNames | Where-Object { & $Ctx.Probe.TestTcp $_ 443 }).Count)
    $proxy = & $Ctx.Probe.GetProxy
    $hasProxy = $proxy.Enabled -or $proxy.Pac
    $tests += New-N1Test 'TCPIP' 'TCP 443 por IP externo' $(if ($tcp) { 'OK' } elseif ($hasProxy) { 'INCONCLUSIVO' } else { 'FALHA' }) "$(if ($tcp) { 'conectou' } else { 'nao conectou' })"
    $tests += New-N1Test 'DNS' 'Resolucao de nomes externos' $(if ($dnsOk) { 'OK' } elseif ($hasProxy) { 'INCONCLUSIVO' } else { 'FALHA' }) "$(if ($dnsOk) { 'resolveu' } else { 'nao resolveu' })"
    $tests += New-N1Test 'WEB' 'HTTPS direto por nome (porta 443)' $(if ($web) { 'OK' } elseif ($hasProxy) { 'INCONCLUSIVO' } else { 'FALHA' }) "$(if ($web) { 'conectou' } else { 'nao conectou' })"
    $tests += New-N1Test 'PROXY' 'Proxy do usuario' $(if ($hasProxy) { 'ALERTA' } else { 'OK' }) $(if ($hasProxy) { "ativo: $($proxy.Server) $($proxy.Pac)" } else { 'nao configurado' })

    if ($hasProxy -and -not $web) {
        $findings += New-N1Finding 'HIPOTESE' 'O acesso pode depender do proxy (nao testado atraves dele)' 'Proxy ativo e sem conexao direta' @() 'Conferir se o proxy e o padrao da empresa e testar no navegador.'
    } elseif ($validIp -and -not $tcp -and -not $web) {
        $acts = @(); if ($a.Dhcp) { $acts += 'renew' }; $acts += 'restart'
        $text = if ($gwOk) { 'Rede local responde, mas a saida para a internet falha (firewall, link ou provedor)' } else { 'Sem saida: gateway e destinos externos sem resposta' }
        if ($gwOk) { $findings += New-N1Finding 'PROVAVEL' $text 'Gateway OK e TCP externo falhou' @() 'Verificar se outros computadores tem a falha e escalar ao N2.' }
        else { $findings += New-N1Finding 'PROVAVEL' $text 'Ping ao gateway e TCP externo falharam' $acts }
    } elseif ($tcp -and -not $dnsOk) {
        $findings += New-N1Finding 'PROVAVEL' 'Ha conectividade, mas o DNS nao resolve' 'TCP por IP funcionou e nomes falharam' @('flush') 'Executar NET-004.'
    }

    if ($Ctx.Params.TargetHost) {
        $h = $Ctx.Params.TargetHost; $port = $Ctx.Params.TargetPort
        $resolved = $h -match '^[\d.]+$' -or [bool](@(& $Ctx.Probe.Resolve $h).Count)
        $open = $resolved -and (& $Ctx.Probe.TestTcp $h $port)
        $tests += New-N1Test 'ALVO' "Sistema ${h}:$port" $(if ($open) { 'OK' } else { 'FALHA' }) $(if ($open) { 'porta acessivel' } elseif (-not $resolved) { 'nome nao resolve' } else { 'porta inacessivel' })
        if (-not $resolved) { $findings += New-N1Finding 'CONFIRMADO' "O nome $h nao resolve neste computador" 'Consulta DNS sem resposta' @('flush') 'Verificar o nome, a VPN e executar NET-004.' }
        elseif (-not $open) { $findings += New-N1Finding 'HIPOTESE' 'Servico parado, firewall, rota ou VPN impedindo o acesso' "TCP ${h}:$port falhou" @() 'Testar de outro computador. Se falhar tambem, escalar.' }
    }
    @{ Tests = $tests; Findings = $findings }
} -Actions @{ flush = (New-N1FlushAction); renew = (New-N1RenewAction); restart = (New-N1RestartAction) }
