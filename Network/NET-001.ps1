Register-N1Procedure -Id 'NET-001' -Diagnose {
    param($Ctx)
    $all = Get-N1Adapters $Ctx
    $phys = @($all | Where-Object { $_.Physical })
    $up = @($phys | Where-Object { $_.Status -eq 'Up' })
    $off = @($phys | Where-Object { $_.Status -eq 'Disabled' })
    $tests = @(); $findings = @()
    if (-not $phys.Count) {
        return @{ Tests = @(New-N1Test 'ADAPTADOR' 'Adaptadores fisicos' 'FALHA' 'Nenhum detectado')
            Findings = @(New-N1Finding 'PROVAVEL' 'Driver ausente, adaptador desativado no firmware ou falha de hardware' 'O Windows nao listou adaptador fisico' @() 'Verificar Gerenciador de Dispositivos e BIOS/UEFI.') }
    }
    foreach ($a in $phys) {
        $st = if ($a.Status -eq 'Up') { 'OK' } else { 'ALERTA' }
        $tests += New-N1Test "ADP-$($a.Name)" "Adaptador $($a.Name)" $st "$($a.Status) | $($a.LinkSpeed) | $($a.Description)"
    }
    if ($up.Count) { $tests += New-N1Test 'ADAPTADOR' 'Algum adaptador conectado' 'OK' "$($up.Count) conectado(s)" }
    else {
        $tests += New-N1Test 'ADAPTADOR' 'Algum adaptador conectado' 'FALHA' 'Nenhum conectado'
        if ($off.Count) { $findings += New-N1Finding 'CONFIRMADO' "Adaptador desabilitado: $($off[0].Name)" 'Estado Disabled e nenhum outro adaptador conectado' @('enable') 'Confirmar se nao foi desabilitado por politica.' }
        else { $findings += New-N1Finding 'HIPOTESE' 'Cabo desconectado, Wi-Fi nao associado ou porta do switch sem link' 'Adaptadores habilitados, porem sem conexao' @() 'Conferir cabo, porta, chave/modo aviao e rede Wi-Fi.' }
    }
    @{ Tests = $tests; Findings = $findings }
} -Actions @{
    enable = @{ Title = 'Habilitar adaptador desabilitado'; Level = 'R2'; RequiresAdmin = $true
        Impact = 'Ativa uma interface de rede no computador.'; Command = 'Enable-NetAdapter -Name "<adaptador>"'
        Run = {
            param($Ctx)
            $a = @(Get-N1Adapters $Ctx | Where-Object { $_.Physical -and $_.Status -eq 'Disabled' }) | Select-Object -First 1
            if (-not $a) { throw 'Nao ha adaptador desabilitado.' }
            & $Ctx.Probe.EnableAdapter $a.Name
        } }
}
