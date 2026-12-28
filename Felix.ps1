# FELIX 1.5.1 - System Health, Full Scan, Quick Fix e Available Tools.
# O catalogo e os procedimentos Windows desta compilacao estao embutidos neste arquivo.
# Para execucao remota, publique este arquivo em HTTPS e revise seu conteudo antes de usar.
#requires -Version 5.1
& {
if ($env:OS -ne 'Windows_NT') { Write-Host 'Somente Windows.'; return }
if ([string](Get-ExecutionPolicy) -in 'Restricted','AllSigned') { Write-Host 'A politica de execucao atual restringe scripts. Solicite uma forma de distribuicao aprovada pela equipe de TI; o FELIX nao altera politicas.' -ForegroundColor DarkRed; return }

function Protect-FelixText {
    param([string]$Text)
    if (-not $Text) { return $Text }
    # chave de recuperacao BitLocker, senhas/tokens em "chave=valor" e credenciais em URL
    $t = $Text -replace '\b(\d{6}-){7}\d{6}\b', '[REMOVIDO]'
    $t = $t -replace '(?i)\b(senha|password|pwd|token|secret|apikey|api_key)(\s*[:=]\s*)\S+', '$1$2[REMOVIDO]'
    $t = $t -replace '(?i)(://)[^/\s:@]+:[^/\s@]+@', '$1[REMOVIDO]@'
    return $t
}

function Write-FelixLog {
    param($Ctx, [string]$Event, [string]$Message, [string]$Level = 'INFO')
    if (-not $Ctx.LogFile) { return }
    $entry = [ordered]@{
        time = (Get-Date).ToString('o'); level = $Level; session = $Ctx.SessionId
        version = $Ctx.Version; simulation = [bool]$Ctx.Simulation
        event = $Event; message = (Protect-FelixText $Message)
    }
    try { ($entry | ConvertTo-Json -Compress) | Add-Content -LiteralPath $Ctx.LogFile -Encoding UTF8 }
    catch { Write-Warning "Falha ao gravar log: $($_.Exception.Message)" }
}

function New-FelixIo {
    @{
        Write = { param($Text, $Color) if ($Color) { Write-Host $Text -ForegroundColor $Color } else { Write-Host $Text } }
        Read  = { param($Prompt) Read-Host $Prompt }
        Clear = {
            try {
                if ($Host.UI -and $Host.UI.RawUI) {
                    $Host.UI.RawUI.BackgroundColor = 'Black'
                    $Host.UI.RawUI.ForegroundColor = 'Gray'
                }
                Clear-Host
            } catch { Write-Verbose 'Terminal sem suporte a limpeza de tela' }
        }
    }
}
function Out-Felix {
    param($Ctx, [string]$Text = '', [string]$Color = 'Gray')
    # Tema FELIX: preto, vermelho, branco e cinza. Cores antigas sao normalizadas aqui.
    $mapped = switch -Exact ($Color) {
        # Cores de estado precisam continuar distintas no painel de saude:
        # verde = normal, amarelo = atencao, vermelho = critico, cinza = N/D.
        # Cores frias legadas sao convertidas ao tema vermelho/preto.
        'Cyan'      { 'Red' }
        'Magenta'   { 'DarkRed' }
        default     { $Color }
    }
    & $Ctx.Io.Write $Text $mapped
}
function Read-Felix {
    param($Ctx, [string]$Prompt)
    if ($Ctx.ScopePanel -and $Host.Name -eq 'ConsoleHost') {
        try {
            if (-not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected) {
                return Read-FelixAnimatedPrompt $Ctx $Prompt
            }
        } catch { $Ctx.ScopePanel = $null }
    }
    $v = & $Ctx.Io.Read $Prompt
    if ($null -eq $v) { return $null }
    return ([string]$v).Trim()
}
function Wait-Felix { param($Ctx) [void](Read-Felix $Ctx 'Pressione ENTER para voltar') }
$script:FelixMascot = @'

⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣀⣠⣤⣶⣶⣶⣶⣶⣶⣶⣦⣀⢀⣀⣀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⢠⢤⣠⣶⣿⣿⡿⠿⠛⠛⠛⠛⠉⠛⠛⠛⠛⠿⣷⡦⠞⣩⣶⣸⡆⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⣠⣾⡤⣌⠙⠻⣅⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣠⠔⠋⢀   ⣾⣿⣿ ⠃⣇⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⣠⣾⣿⡟⢇⢻⣧⠄⠀⠈⢓⡢⠴⠒⠒⠒⠒⡲⠚⠁⠀⠐ ⣪⣿⣿⡿⡄ ⣿⣷⡄⠀⠀⠀⠀⠀
⠀⠀⠀⣠⣿⣿⠟⠁⠸⡼⣿⡂⠀⠀⠈⠁⠀⠀⠀⠀⠀⠁⠀⠀⠀⠀⠉⠹ ⣿⣧⢳⡏ ⠹ ⣷⡄⠀⠀⠀⠀
⠀⠀⣰⣿⡿⠃⠀⠀⠀⢧⠑⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠉⠻⠇⡸⠀⠀    ⠘⢿⣦⣄⠀⠀
⠀⢰⣿⣿⠃⠀⠀⠀⠀⡼⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣀⡠⠀⠀⠀⠀⠀⠀⠰⡇⠀⠀⠀    ⠈⣿⣿⣆⠀
⠀⣿⣿⡇⠀⠀⠀⠀⢰⠇⠀⢺⡇⣄⠀⠀⠀⠀⣤⣶⣀⣿⠃⠀⠀⠀⠀⠀⠀⠀⣇⠀⠀⠀⠀    ⠸⣿⣿⡀
⢸⣿⣿⠀⠀⠀⠀⠀⢽⠀⢀⡈⠉⢁⣀⣀⠀⠀⠀⠉⣉⠁⠀⠀⠀⣀⠀⠀⠀⠀⡇⠀⠀⠀⠀⠀    ⣿⣿⡇
⢸⣿⡟⠀⠀⠀⠠⠀⠈⢧⡀⠀⠀⠀⠹⠁⠀⠀⠀⠀⠀⠀⠠⢀⠀⠀⠀⠀⠀⢼⠁⠀⠀⠀⠀⠀     ⢹⣿⡇
⢸⣿⣿⠀⠀⠀⠀⠀⠠⠀⠙⢦⣀⠠⠊⠉⠂⠄⠀⠀⠀⠈⠀⠀⠀⣀⣤⣤⡾⠘⡆⠀⠀⠀⠀⠀   ⣾⣿⡇
⠘⣿⣿⡀⠀⠀⠀⠀⠀⠀⠀⢠⠜⠳⣤⡀⠀⠀⣀⣤⡤⣶⣾⣿⣿⠟⠁⠀⠀⡸⢦⣄⠀⠀   ⢀⣿⣿⠇
⠀⢿⣿⣧⠀⠀⠀⠀⠀⣠⣤⠞⠀⠀⠀⠙⠁⠙⠉⠀⠀⠸⣛⡿⠉⠀⠀⠀⢀⡜⠀⠀⠈⠙⠢  ⣼⣿⡿⠀
⠀⠈⣿⣿⣆⠀⠀⢰⠋⠡⡇⠀⡀⣀⣤⢢⣤⣤⣀⠀⠀⣾⠟⠀⠀⠀⠀⢀⠎⠀⠀⠀⠀⠀  ⣰⣿⣿⠁⠀
⠀⠀⠈⢿⣿⣧⣀⡇⠀⡖⠁⢠⣿⣿⢣⠛⣿⣿⣿⣷⠞⠁⠀⠀⠈⠫⡉⠁⠀⠀⠀⠀ ⢀⣼⣿⠿⠃⠀⠀
⠀⠀⠀⠈⠻⣿⣿⣇⡀⡇⠀⢸⣿⡟⣾⣿⣿⣿⣿⠋⠀⠀⠀⢀⡠⠊⠁⠀⠀⠀⢀ ⣠⣿⠏⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠈⠻⣿⣿⣦⣀⢸⣿⢻⠛⣿⣿⡿⠁⠀⠀⣀⠔⠉⠀⠀⠀⠀ ⣀ ⣴⡿⠟⠁⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠈⠙⠿⣿⣿⣿⣼⣿⣿⣟⠀⠀⡠⠊⠀   ⣀⣀⣠⣴⣶⠿⠟⠉⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠙⠛⠿⣿⣿⣿⣿⣶⣶⣷⣶⣶⡿⠿⠛⠛⠉⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠉⠉⠛⠛⠛⠛⠋⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀
'@

function Get-FelixTerminalWidth {
    param([int]$Fallback = 100)
    $width = 0
    try { if ($Host.UI -and $Host.UI.RawUI) { $width = [int]$Host.UI.RawUI.WindowSize.Width } } catch { }
    if ($width -lt 1) { try { $width = [int][Console]::WindowWidth } catch { } }
    if ($width -lt 1) { $width = $Fallback }
    return [Math]::Max(40, [Math]::Min(220, $width))
}

function Get-FelixTerminalHeight {
    param([int]$Fallback = 30)
    $height = 0
    try { if ($Host.UI -and $Host.UI.RawUI) { $height = [int]$Host.UI.RawUI.WindowSize.Height } } catch { }
    if ($height -lt 1) { try { $height = [int][Console]::WindowHeight } catch { } }
    if ($height -lt 1) { $height = $Fallback }
    return [Math]::Max(18, [Math]::Min(120, $height))
}

function Write-FelixLine {
    param($Ctx)
    $width = Get-FelixTerminalWidth
    Out-Felix $Ctx ('  ' + ('-' * [Math]::Max(24, ($width - 4)))) 'DarkRed'
}

function Limit-FelixText {
    param([string]$Text, [int]$MaxLength = 80)
    if ($null -eq $Text) { return '' }
    $value = [string]$Text
    if ($MaxLength -lt 4) { return $value.Substring(0, [Math]::Min($value.Length, [Math]::Max(0, $MaxLength))) }
    if ($value.Length -gt $MaxLength) { return $value.Substring(0, $MaxLength - 3) + '...' }
    return $value
}

function Convert-FelixBrailleLineToAscii {
    param([string]$Line)
    # A arte original permanece intacta. Esta conversao e apenas um fallback
    # para consoles/fontes sem glifos Braille, evitando os quadrados de ausencia.
    $ramp = @(' ', '.', ':', '-', '=', '+', '*', '#', '%')
    $builder = New-Object System.Text.StringBuilder
    foreach ($ch in $Line.ToCharArray()) {
        $code = [int]$ch
        if ($code -ge 0x2800 -and $code -le 0x28FF) {
            $mask = $code - 0x2800
            $bits = 0
            for ($bit = 0; $bit -lt 8; $bit++) { if (($mask -band (1 -shl $bit)) -ne 0) { $bits++ } }
            [void]$builder.Append($ramp[$bits])
        } elseif ($code -eq 0x3000) {
            [void]$builder.Append(' ')
        } else {
            [void]$builder.Append($ch)
        }
    }
    return $builder.ToString()
}

function Write-FelixMascot {
    param($Ctx)
    # A arte original permanece em Braille, mas e decodificada para pixels e
    # renderizada com blocos de meio-caractere. Isso elimina dependencias da
    # fonte para os glifos Braille e preserva a forma original com melhor fidelidade.
    $sourceLines = @($script:FelixMascot -split "`r?`n")
    if (-not $sourceLines.Count) { return }
    $maxGlyphs = 0
    foreach ($line in $sourceLines) { if ($line.Length -gt $maxGlyphs) { $maxGlyphs = $line.Length } }
    if ($maxGlyphs -lt 1) { return }

    $pixelRows = New-Object System.Collections.Generic.List[string]
    foreach ($line in $sourceLines) {
        $builders = @(
            (New-Object System.Text.StringBuilder),
            (New-Object System.Text.StringBuilder),
            (New-Object System.Text.StringBuilder),
            (New-Object System.Text.StringBuilder)
        )
        $chars = $line.ToCharArray()
        for ($i = 0; $i -lt $maxGlyphs; $i++) {
            $mask = 0
            if ($i -lt $chars.Length) {
                $code = [int]$chars[$i]
                if ($code -ge 0x2800 -and $code -le 0x28FF) { $mask = $code - 0x2800 }
            }
            # Unicode Braille: esquerda = pontos 1,2,3,7; direita = 4,5,6,8.
            [void]$builders[0].Append($(if ($mask -band 1) { '1' } else { '0' }))
            [void]$builders[0].Append($(if ($mask -band 8) { '1' } else { '0' }))
            [void]$builders[1].Append($(if ($mask -band 2) { '1' } else { '0' }))
            [void]$builders[1].Append($(if ($mask -band 16) { '1' } else { '0' }))
            [void]$builders[2].Append($(if ($mask -band 4) { '1' } else { '0' }))
            [void]$builders[2].Append($(if ($mask -band 32) { '1' } else { '0' }))
            [void]$builders[3].Append($(if ($mask -band 64) { '1' } else { '0' }))
            [void]$builders[3].Append($(if ($mask -band 128) { '1' } else { '0' }))
        }
        foreach ($builder in $builders) { $pixelRows.Add($builder.ToString()) }
    }

    $sourceHeight = $pixelRows.Count
    $sourceWidth = 2 * $maxGlyphs
    $terminalWidth = Get-FelixTerminalWidth
    $terminalHeight = Get-FelixTerminalHeight
    $availableWidth = [Math]::Max(24, $terminalWidth - 8)
    # Reserva espaco para titulo, Matrix Rain e prompt da abertura.
    $availablePixelHeight = [Math]::Max(24, ($terminalHeight - 12) * 2)
    $scale = [Math]::Min(1.0, [Math]::Min($availableWidth / [double]$sourceWidth, $availablePixelHeight / [double]$sourceHeight))
    $targetWidth = [Math]::Max(12, [int][Math]::Floor($sourceWidth * $scale))
    $targetHeight = [Math]::Max(12, [int][Math]::Floor($sourceHeight * $scale))
    $padding = [Math]::Max(0, [int](($terminalWidth - $targetWidth) / 2))

    # Hosts sem Console interativo recebem um fallback de densidade ASCII.
    $interactive = $false
    try { $interactive = ($Host.Name -eq 'ConsoleHost' -and -not [Console]::IsOutputRedirected) } catch { }
    if (-not $interactive) {
        $ramp = @(' ', '.', ':', '-', '=', '+', '*', '#')
        for ($ty = 0; $ty -lt $targetHeight; $ty += 2) {
            $sy = [Math]::Min($sourceHeight - 1, [int][Math]::Floor($ty / [double]$targetHeight * $sourceHeight))
            $sb = New-Object System.Text.StringBuilder
            for ($tx = 0; $tx -lt $targetWidth; $tx += 2) {
                $sx = [Math]::Min($sourceWidth - 1, [int][Math]::Floor($tx / [double]$targetWidth * $sourceWidth))
                $hits = 0
                for ($dy = 0; $dy -lt 2; $dy++) {
                    for ($dx = 0; $dx -lt 2; $dx++) {
                        $yy = [Math]::Min($sourceHeight - 1, [int][Math]::Floor(($ty + $dy) / [double]$targetHeight * $sourceHeight))
                        $xx = [Math]::Min($sourceWidth - 1, [int][Math]::Floor(($tx + $dx) / [double]$targetWidth * $sourceWidth))
                        if ($pixelRows[$yy][$xx] -eq '1') { $hits++ }
                    }
                }
                [void]$sb.Append($ramp[[Math]::Min(7, $hits * 2)])
            }
            Out-Felix $Ctx ((' ' * $padding) + $sb.ToString().TrimEnd()) 'Red'
        }
        return
    }

    $oldFg = [Console]::ForegroundColor
    $oldBg = [Console]::BackgroundColor
    try {
        [Console]::BackgroundColor = 'Black'
        for ($ty = 0; $ty -lt $targetHeight; $ty += 2) {
            $topY = [Math]::Min($sourceHeight - 1, [int][Math]::Floor($ty / [double]$targetHeight * $sourceHeight))
            $bottomY = [Math]::Min($sourceHeight - 1, [int][Math]::Floor(($ty + 1) / [double]$targetHeight * $sourceHeight))
            [Console]::Write((' ' * $padding))
            for ($tx = 0; $tx -lt $targetWidth; $tx++) {
                $sx = [Math]::Min($sourceWidth - 1, [int][Math]::Floor($tx / [double]$targetWidth * $sourceWidth))
                $topOn = ($pixelRows[$topY][$sx] -eq '1')
                $bottomOn = ($pixelRows[$bottomY][$sx] -eq '1')
                if ($topOn -and $bottomOn) {
                    [Console]::ForegroundColor = 'Red'; [Console]::BackgroundColor = 'Black'; [Console]::Write([char]0x2588)
                } elseif ($topOn) {
                    [Console]::ForegroundColor = 'Red'; [Console]::BackgroundColor = 'Black'; [Console]::Write([char]0x2580)
                } elseif ($bottomOn) {
                    [Console]::ForegroundColor = 'Black'; [Console]::BackgroundColor = 'Red'; [Console]::Write([char]0x2584)
                } else {
                    [Console]::ForegroundColor = 'Black'; [Console]::BackgroundColor = 'Black'; [Console]::Write(' ')
                }
            }
            [Console]::BackgroundColor = 'Black'
            [Console]::ForegroundColor = 'Red'
            [Console]::WriteLine()
        }
    } catch {
        # Fallback se o host nao suportar blocos ANSI/Unicode.
        Out-Felix $Ctx '  (Renderizacao pixel indisponivel neste host; use Windows Terminal/Consolas.)' 'DarkRed'
    } finally {
        try { [Console]::ForegroundColor = $oldFg; [Console]::BackgroundColor = 'Black' } catch { }
    }
}


# -----------------------------------------------------------------------------
# FELIX ANIMATION ENGINE
# Visual algorithms adapted from ASCII Magic pieces:
# - phosphor-scope-xy (persistent terminal panel)
# - maintenance-mode (gear + rocking wrench during long native repairs)
# Source: https://github.com/kailashsr38/ascii-magic-art
# License and attribution: THIRD-PARTY-NOTICES.md (MIT).
# These PowerShell renderers are compact adaptations for an interactive Windows Console host.
# -----------------------------------------------------------------------------

function New-FelixCanvas {
    param([int]$Width, [int]$Height)
    $canvas = [System.Array]::CreateInstance([char[]], $Height)
    for ($y = 0; $y -lt $Height; $y++) {
        $line = [System.Array]::CreateInstance([char], $Width)
        for ($x = 0; $x -lt $Width; $x++) { $line[$x] = ' ' }
        $canvas.SetValue($line, $y)
    }
    return ,$canvas
}

function Set-FelixCanvasCell {
    param($Canvas, [int]$X, [int]$Y, [string]$Character)
    if ($null -eq $Canvas -or $Y -lt 0 -or $Y -ge $Canvas.Length) { return }
    $row = $Canvas.GetValue($Y)
    if ($X -lt 0 -or $X -ge $row.Length -or [string]::IsNullOrEmpty($Character)) { return }
    $row[$X] = [char]$Character[0]
}

function Set-FelixCanvasText {
    param($Canvas, [int]$X, [int]$Y, [string]$Value, [int]$MaxWidth = 0)
    if ($null -eq $Canvas -or $Y -lt 0 -or $Y -ge $Canvas.Length -or $null -eq $Value) { return }
    $row = $Canvas.GetValue($Y)
    if ($X -lt 0 -or $X -ge $row.Length) { return }
    $limit = $row.Length - $X
    if ($MaxWidth -gt 0) { $limit = [Math]::Min($limit, $MaxWidth) }
    $count = [Math]::Min($Value.Length, $limit)
    for ($i = 0; $i -lt $count; $i++) { $row[$X + $i] = [char]$Value[$i] }
}

function Get-FelixPhosphorFrame {
    param([double]$TimeSeconds)
    # Adaptacao compacta do osciloscopio XY: curvas de Lissajous, troca gradual
    # de razoes e persistencia luminosa em quatro passagens.
    $w = 56; $h = 19
    $canvas = New-FelixCanvas $w $h
    $topRow = $canvas.GetValue(0)
    $bottomRow = $canvas.GetValue($h - 1)
    for ($x = 0; $x -lt $w; $x++) {
        $topRow[$x] = '-'
        $bottomRow[$x] = '-'
    }
    for ($y = 1; $y -lt ($h - 1); $y++) {
        $row = $canvas.GetValue($y)
        $row[0] = '|'
        $row[$w - 1] = '|'
    }
    Set-FelixCanvasCell $canvas 0 0 '+'
    Set-FelixCanvasCell $canvas ($w - 1) 0 '+'
    Set-FelixCanvasCell $canvas ($w - 1) ($h - 1) '+'
    Set-FelixCanvasCell $canvas 0 ($h - 1) '+'
    Set-FelixCanvasText $canvas 3 0 ' FELIX / PHOSPHOR SCOPE ' 27

    $cx = 14.0; $cy = 9.0; $rx = 10.0; $ry = 7.0
    for ($deg = 0; $deg -lt 360; $deg += 4) {
        $rad = $deg * [Math]::PI / 180.0
        $x = [int][Math]::Round($cx + [Math]::Cos($rad) * $rx)
        $y = [int][Math]::Round($cy + [Math]::Sin($rad) * $ry)
        Set-FelixCanvasCell $canvas $x $y '#'
    }

    # Grade e eixos do tubo.
    for ($gx = -2; $gx -le 2; $gx++) {
        $x = [int][Math]::Round($cx + ($gx * 4.0))
        for ($y = 3; $y -le 15; $y += 2) {
            if ($x -gt 1 -and $x -lt 27 -and $y -gt 1 -and $y -lt 17) {
                $row = $canvas.GetValue($y)
                if ($row[$x] -eq ' ') { $row[$x] = '.' }
            }
        }
    }
    for ($gy = -2; $gy -le 2; $gy++) {
        $y = [int][Math]::Round($cy + ($gy * 2.5))
        for ($x = 4; $x -le 24; $x += 2) {
            $row = $canvas.GetValue($y)
            if ($row[$x] -eq ' ') { $row[$x] = '.' }
        }
    }
    for ($x = 4; $x -le 24; $x++) {
        $row = $canvas.GetValue([int]$cy)
        if ($row[$x] -eq ' ') { $row[$x] = '+' }
    }
    for ($y = 3; $y -le 15; $y++) {
        $row = $canvas.GetValue($y)
        if ($row[[int]$cx] -eq ' ') { $row[[int]$cx] = '+' }
    }

    # Evita arrays aninhados do PowerShell, que podem ser enumerados/achatados.
    $segment = [Math]::Min(4, [int][Math]::Floor(($TimeSeconds % 35.0) / 7.0))
    switch ($segment) {
        0 { $a = 1.0; $b = 2.0 }
        1 { $a = 2.0; $b = 3.0 }
        2 { $a = 3.0; $b = 4.0 }
        3 { $a = 1.0; $b = 3.0 }
        default { $a = 3.0; $b = 5.0 }
    }
    $phase = $TimeSeconds * 0.9
    $segmentProgress = (($TimeSeconds % 35.0) % 7.0) / 7.0
    $amp = 1.0
    if ($segmentProgress -lt 0.08) { $amp = $segmentProgress / 0.08 }
    elseif ($segmentProgress -gt 0.92) { $amp = (1.0 - $segmentProgress) / 0.08 }

    # Tracos com persistencia luminosa. Escrita direta no canvas para reduzir
    # chamadas de funcao durante a animacao permanente.
    $traceChars = @('.', ':', '*', '@')
    for ($trail = 0; $trail -lt 4; $trail++) {
        $trailTime = $TimeSeconds - (0.08 * (3 - $trail))
        for ($i = 0; $i -lt 180; $i++) {
            $s = ($i / 180.0) * (2.0 * [Math]::PI)
            $px = $cx + ([Math]::Sin(($a * $s) + ($trailTime * 0.9)) * ($rx - 1.5) * $amp)
            $py = $cy + ([Math]::Sin($b * $s) * ($ry - 1.2) * $amp)
            $xx = [int][Math]::Round($px); $yy = [int][Math]::Round($py)
            if ($xx -gt 1 -and $xx -lt 27 -and $yy -gt 1 -and $yy -lt 17) {
                $row = $canvas.GetValue($yy)
                $row[$xx] = [char]$traceChars[$trail]
            }
        }
    }

    # Leituras decorativas com valores deterministas, nao representam hardware real.
    $px = 29
    Set-FelixCanvasText $canvas $px 3 'X-Y MODE' 23
    Set-FelixCanvasText $canvas $px 5 'CH1 FREQ  CH2 FREQ' 23
    $knobSet = @('(|)', '(/)', '(-)', '(\)')
    $knobIndex = ([int][Math]::Floor($TimeSeconds * 2.0)) % 4
    Set-FelixCanvasText $canvas $px 6 ($knobSet[$knobIndex] + '       ' + $knobSet[($knobIndex + 1) % 4]) 23
    Set-FelixCanvasText $canvas $px 9 ('CH1   {0,3} Hz' -f [int](220 * $a)) 23
    Set-FelixCanvasText $canvas $px 10 ('CH2   {0,3} Hz' -f [int](220 * $b)) 23
    Set-FelixCanvasText $canvas $px 11 ('RATIO {0}:{1}' -f [int]$a, [int]$b) 23
    Set-FelixCanvasText $canvas $px 12 ('PHASE {0,3} deg' -f ([int](($phase * 180.0 / [Math]::PI) % 360))) 23
    Set-FelixCanvasText $canvas $px 15 'SIGNAL: ACTIVE' 23
    Set-FelixCanvasText $canvas $px 16 'FELIX / ANALOG' 23
    return ,$canvas
}

function Write-FelixScopeFrame {
    param($Ctx, [double]$TimeSeconds)
    if (-not $Ctx.ScopePanel) { return }
    $panel = $Ctx.ScopePanel
    $canvas = Get-FelixPhosphorFrame $TimeSeconds
    $oldX = 0; $oldY = 0; $oldColor = [ConsoleColor]::Gray
    try {
        $oldX = [Console]::CursorLeft; $oldY = [Console]::CursorTop
        $oldColor = [Console]::ForegroundColor
        for ($y = 0; $y -lt $canvas.Length; $y++) {
            [Console]::SetCursorPosition([int]$panel.Left, [int]$panel.Top + $y)
            if ($y -eq 0 -or $y -eq ($canvas.Length - 1) -or $y -eq 3) { [Console]::ForegroundColor = 'Red' }
            else { [Console]::ForegroundColor = 'DarkRed' }
            [Console]::Write((-join ($canvas.GetValue($y))))
        }
    } catch {
        $Ctx.ScopePanel = $null
    } finally {
        try { [Console]::ForegroundColor = $oldColor } catch { }
        try { [Console]::SetCursorPosition($oldX, $oldY) } catch { }
    }
}

function Enable-FelixScopePanel {
    param($Ctx)
    $Ctx.ScopePanel = $null
    if ($env:FELIX_SCOPE_OFF -eq '1') { return }
    if ($env:FELIX_NO_ANIMATION -eq '1') { return }
    if ($Ctx.Settings -and $Ctx.Settings.animations -eq $false) { return }
    if ($Host.Name -ne 'ConsoleHost') { return }
    try {
        if ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected) { return }
        $w = [Console]::WindowWidth; $h = [Console]::WindowHeight
        if ($w -lt 118 -or $h -lt 27) { return }
        $Ctx.ScopePanel = @{ Left = [Math]::Max(1, $w - 58); Top = 7; Width = 56; Height = 19 }
    } catch { $Ctx.ScopePanel = $null }
}

function Read-FelixAnimatedPrompt {
    param($Ctx, [string]$Prompt)
    $savedTreat = $false
    $savedCursor = $true
    $canRestoreTreat = $false
    try {
        $savedTreat = [Console]::TreatControlCAsInput
        $canRestoreTreat = $true
        [Console]::TreatControlCAsInput = $true
        $savedCursor = [Console]::CursorVisible
        [Console]::CursorVisible = $true
        $prefix = if ($Prompt) { $Prompt + ' ' } else { 'FELIX > ' }
        [Console]::Write($prefix)
        $startX = [Console]::CursorLeft
        $startY = [Console]::CursorTop
        $buffer = New-Object System.Text.StringBuilder
        if (-not $script:FelixAnimationClock) { $script:FelixAnimationClock = [System.Diagnostics.Stopwatch]::StartNew() }
        $nextFrame = 0.0
        while ($true) {
            if ([Console]::KeyAvailable) {
                $key = [Console]::ReadKey($true)
                if ($key.Key -eq [ConsoleKey]::Enter) {
                    [Console]::WriteLine()
                    return $buffer.ToString().Trim()
                }
                if ($key.Key -eq [ConsoleKey]::Escape) {
                    [Console]::WriteLine()
                    return ''
                }
                if ($key.Key -eq [ConsoleKey]::C -and ($key.Modifiers -band [ConsoleModifiers]::Control)) {
                    [Console]::WriteLine()
                    return ''
                }
                if ($key.Key -eq [ConsoleKey]::Backspace) {
                    if ($buffer.Length -gt 0) { [void]$buffer.Remove($buffer.Length - 1, 1) }
                } elseif (-not [char]::IsControl($key.KeyChar)) {
                    if ($buffer.Length -lt 120) { [void]$buffer.Append($key.KeyChar) }
                }
                [Console]::SetCursorPosition($startX, $startY)
                $available = [Math]::Max(1, [Console]::WindowWidth - $startX - 1)
                $shown = $buffer.ToString()
                if ($shown.Length -gt $available) { $shown = $shown.Substring($shown.Length - $available) }
                [Console]::Write((' ' * $available))
                [Console]::SetCursorPosition($startX, $startY)
                [Console]::Write($shown)
            }
            $animationTime = $script:FelixAnimationClock.Elapsed.TotalSeconds
            if ($animationTime -ge $nextFrame) {
                Write-FelixScopeFrame $Ctx $animationTime
                $nextFrame = $animationTime + 0.10
            }
            Start-Sleep -Milliseconds 15
        }
    } finally {
        try { if ($canRestoreTreat) { [Console]::TreatControlCAsInput = $savedTreat } } catch { }
        try { [Console]::CursorVisible = $savedCursor } catch { }
    }
}

function New-FelixMaintenanceFrame {
    param([double]$TimeSeconds, [string]$TaskName, [int]$TerminalWidth = 100)
    # Compact PowerShell port of the ASCII Magic Maintenance Mode composition:
    # rotating gear, rocking wrench, and live operation state (no fake %/ETA).
    $w = [Math]::Max(76, [Math]::Min(100, $TerminalWidth - 2))
    $h = 24
    $canvas = New-FelixCanvas $w $h
    $topRow = $canvas.GetValue(0)
    $bottomRow = $canvas.GetValue($h - 1)
    for ($x = 0; $x -lt $w; $x++) {
        $topRow[$x] = '='
        $bottomRow[$x] = '='
    }
    for ($y = 1; $y -lt ($h - 1); $y++) {
        $row = $canvas.GetValue($y)
        $row[0] = '|'
        $row[$w - 1] = '|'
    }
    foreach ($pt in @(@(0,0,'+'),@($w-1,0,'+'),@($w-1,$h-1,'+'),@(0,$h-1,'+'))) {
        Set-FelixCanvasCell $canvas ([int]$pt[0]) ([int]$pt[1]) ([string]$pt[2])
    }
    Set-FelixCanvasText $canvas 3 0 ' FELIX // MAINTENANCE MODE ' 34

    $gx = 17.0; $gy = 12.0; $rot = $TimeSeconds * 0.9
    # Gear teeth and hub, following the reference's rotating gear geometry.
    for ($y = 3; $y -le 21; $y++) {
        for ($x = 4; $x -le 30; $x++) {
            $dx = ($x - $gx) * 0.5
            $dy = $y - $gy
            $rr = [Math]::Sqrt(($dx * $dx) + ($dy * $dy))
            if ($rr -gt 8.4 -or $rr -lt 2.0) { continue }
            $angle = [Math]::Atan2($dy, $dx) - $rot
            $tooth = if ([Math]::Cos($angle * 8.0) -gt 0.1) { 8.2 } else { 6.5 }
            if ($rr -gt $tooth) { continue }
            $char = if ($rr -gt 4.1 -and $rr -lt 4.9) { ':' } elseif ($rr -lt 2.8) { '+' } else { '#' }
            $row = $canvas.GetValue($y)
            $row[$x] = [char]$char
        }
    }
    # Hub and spokes.
    for ($deg = 0; $deg -lt 360; $deg += 45) {
        $rad = ($deg * [Math]::PI / 180.0) - $rot
        for ($r = 2; $r -le 4; $r++) {
            $x = [int][Math]::Round($gx + ([Math]::Cos($rad) * $r * 2.0))
            $y = [int][Math]::Round($gy + ([Math]::Sin($rad) * $r))
            Set-FelixCanvasCell $canvas $x $y '+'
        }
    }
    Set-FelixCanvasCell $canvas ([int]$gx) ([int]$gy) 'O'

    # Chave de boca articulada: cabo e duas garras acompanham a oscilacao.
    $wrenchAngle = 1.52 + ([Math]::Sin($TimeSeconds * 2.2) * 0.20)
    $pivotX = 36.0; $pivotY = 5.0
    for ($i = 0; $i -le 12; $i++) {
        $x = [int][Math]::Round($pivotX + ([Math]::Cos($wrenchAngle) * $i * 0.82))
        $y = [int][Math]::Round($pivotY + ([Math]::Sin($wrenchAngle) * $i * 0.62))
        $char = if ([Math]::Abs([Math]::Cos($wrenchAngle)) -gt 0.55) { '/' } else { '|' }
        Set-FelixCanvasCell $canvas $x $y $char
    }
    $headX = $pivotX + ([Math]::Cos($wrenchAngle) * 12 * 0.82)
    $headY = $pivotY + ([Math]::Sin($wrenchAngle) * 12 * 0.62)
    $perpX = -[Math]::Sin($wrenchAngle) * 1.7
    $perpY = [Math]::Cos($wrenchAngle) * 1.1
    Set-FelixCanvasCell $canvas ([int][Math]::Round($headX + $perpX)) ([int][Math]::Round($headY + $perpY)) '('
    Set-FelixCanvasCell $canvas ([int][Math]::Round($headX - $perpX)) ([int][Math]::Round($headY - $perpY)) ')'
    Set-FelixCanvasCell $canvas ([int][Math]::Round($headX)) ([int][Math]::Round($headY)) 'O'

    $tx = 49
    if ($tx -gt ($w - 26)) { $tx = [Math]::Max(34, $w - 38) }
    Set-FelixCanvasText $canvas $tx 4 'SYSTEM MAINTENANCE' ($w - $tx - 3)
    Set-FelixCanvasText $canvas $tx 6 'Operation in progress' ($w - $tx - 3)
    Set-FelixCanvasText $canvas $tx 9 'CURRENT TASK:' ($w - $tx - 3)
    Set-FelixCanvasText $canvas $tx 10 (Limit-FelixText $TaskName ($w - $tx - 4)) ($w - $tx - 3)
    Set-FelixCanvasText $canvas $tx 13 'PROCESS: RUNNING' ($w - $tx - 3)
    Set-FelixCanvasText $canvas $tx 15 'OUTPUT: CAPTURED' ($w - $tx - 3)
    $spinChars = @('|','/','-','\')
    $spin = $spinChars[[int]([Math]::Floor($TimeSeconds * 10)) % 4]
    $elapsed = ([TimeSpan]::FromSeconds($TimeSeconds)).ToString('mm\:ss')
    Set-FelixCanvasText $canvas $tx 18 ($spin + ' RUNNING  ' + $elapsed) ($w - $tx - 3)
    Set-FelixCanvasText $canvas 4 22 'FELIX // REAL PROCESS OUTPUT // NO SIMULATED PROGRESS' ($w - 8)
    return ,$canvas
}

function Write-FelixMaintenanceFrame {
    param([double]$TimeSeconds, [string]$TaskName)
    try {
        $width = [Console]::WindowWidth
        $height = [Console]::WindowHeight
        if ([Console]::IsOutputRedirected -or $height -lt 25 -or $width -lt 80) { return }
        $canvas = New-FelixMaintenanceFrame $TimeSeconds $TaskName $width
        $w = $canvas.GetValue(0).Length
        $h = $canvas.Length
        $top = [Math]::Max(0, [int](($height - $h) / 2))
        $left = [Math]::Max(0, [int](($width - $w) / 2))
        $oldX = [Console]::CursorLeft; $oldY = [Console]::CursorTop
        $oldColor = [Console]::ForegroundColor
        try {
            for ($y = 0; $y -lt $h; $y++) {
                [Console]::SetCursorPosition($left, $top + $y)
                $rowColor = if ($y -eq 0 -or $y -eq ($h - 1)) { 'Red' } else { 'DarkRed' }
                [Console]::ForegroundColor = $rowColor
                [Console]::Write((-join $canvas[$y]))
            }
        } finally {
            [Console]::ForegroundColor = $oldColor
            [Console]::SetCursorPosition($oldX, $oldY)
        }
    } catch { }
}

function Invoke-FelixAnimatedNative {
    param([string]$Exe, [string[]]$Arguments, [string]$TaskName)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $quoted = @()
    foreach ($arg in $Arguments) {
        $v = [string]$arg
        if ($v -match '[\s"]') {
            $v = $v.Replace('\', '\\').Replace('"', '\"')
            $quoted += ('"' + $v + '"')
        } else { $quoted += $v }
    }
    $psi.Arguments = ($quoted -join ' ')
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $psi
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $oldCursorVisible = $true
    $cursorStateCaptured = $false
    try {
        if (-not $process.Start()) { throw "Nao foi possivel iniciar $Exe." }
        $stdoutTask = $process.StandardOutput.ReadToEndAsync()
        $stderrTask = $process.StandardError.ReadToEndAsync()
        $animate = ($Host.Name -eq 'ConsoleHost' -and -not [Console]::IsOutputRedirected -and $env:FELIX_NO_ANIMATION -ne '1')
        if ($animate) {
            try { $oldCursorVisible = [Console]::CursorVisible; $cursorStateCaptured = $true; [Console]::CursorVisible = $false } catch { $animate = $false }
        }
        while (-not $process.HasExited) {
            if ($animate) { Write-FelixMaintenanceFrame $sw.Elapsed.TotalSeconds $TaskName }
            Start-Sleep -Milliseconds 75
            $process.Refresh()
        }
        $process.WaitForExit()
        $stdout = $stdoutTask.Result
        $stderr = $stderrTask.Result
        $outputParts = @()
        if (-not [string]::IsNullOrWhiteSpace($stdout)) { $outputParts += $stdout }
        if (-not [string]::IsNullOrWhiteSpace($stderr)) { $outputParts += $stderr }
        $combined = $outputParts -join "`r`n"
        if ($animate) {
            try { [Console]::Clear() } catch { Clear-Host }
            try { [Console]::SetCursorPosition(0,0) } catch { }
            [Console]::ForegroundColor = 'Red'
            [Console]::WriteLine('FELIX // MAINTENANCE RESULT')
            [Console]::ForegroundColor = 'Gray'
            [Console]::WriteLine(('Operation: ' + $TaskName))
            [Console]::WriteLine(('Exit code: ' + $process.ExitCode))
            [Console]::WriteLine(('Output captured: ' + [bool](-not [string]::IsNullOrWhiteSpace($combined))))
            [Console]::WriteLine('')
            [Console]::ResetColor()
        }
        return @{ Code = [int]$process.ExitCode; Text = (($combined -split "`r?`n" | Where-Object { $_.Trim() }) -join ' / ') }
    } finally {
        if ($cursorStateCaptured) { try { [Console]::CursorVisible = $oldCursorVisible } catch { } }
        if ($process -and -not $process.HasExited) { try { $process.Kill(); $process.WaitForExit() } catch { } }
        if ($process) { $process.Dispose() }
    }
}

function Write-FelixCentered {
    param($Ctx, [string]$Text, [string]$Color = 'White')
    $width = Get-FelixTerminalWidth
    $visible = [Math]::Min($Text.Length, [Math]::Max(1, $width - 2))
    $safeText = Limit-FelixText $Text $visible
    $padding = [Math]::Max(0, [int](($width - $safeText.Length) / 2))
    Out-Felix $Ctx ((' ' * $padding) + $safeText) $Color
}

function Initialize-FelixTerminal {
    if (-not $script:FelixAnimationClock) { $script:FelixAnimationClock = [System.Diagnostics.Stopwatch]::StartNew() }
    try {
        $utf8 = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList $false
        [Console]::OutputEncoding = $utf8
        [Console]::InputEncoding = $utf8
        $script:OutputEncoding = $utf8
    } catch { }
    try {
        if ($Host.UI -and $Host.UI.RawUI) {
            $Host.UI.RawUI.BackgroundColor = 'Black'
            $Host.UI.RawUI.ForegroundColor = 'Gray'
        }
    } catch { }
}

function Show-FelixSplash {
    param($Ctx)
    Initialize-FelixTerminal
    & $Ctx.Io.Clear
    $width = Get-FelixTerminalWidth
    $height = Get-FelixTerminalHeight
    Write-FelixCentered $Ctx 'F E L I X' 'Red'
    Write-FelixCentered $Ctx 'SYSTEM OPERATIONS ENVIRONMENT' 'White'
    Write-FelixCentered $Ctx 'DIAGNOSTICS  //  REPAIR  //  CONTROL' 'DarkGray'

    $matrixWidth = [Math]::Max(20, [Math]::Min(72, $width - 8))
    $matrixRows = if ($height -ge 42) { 4 } else { 2 }
    $matrixTop = 0
    $matrixPadding = [Math]::Max(0, [int](($width - $matrixWidth) / 2))
    $interactive = $false
    try { $interactive = ($Host.Name -eq 'ConsoleHost' -and -not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected) } catch { }
    if ($interactive) { $matrixTop = [Console]::CursorTop }

    # Reserva uma faixa abaixo do titulo para a chuva de caracteres.
    for ($r = 0; $r -lt $matrixRows; $r++) { Out-Felix $Ctx '' 'DarkRed' }
    Out-Felix $Ctx '' 'Gray'
    Write-FelixMascot $Ctx
    Out-Felix $Ctx '' 'Gray'

    $coreReady = [bool](Get-Command Start-FelixMenu -ErrorAction SilentlyContinue)
    $toolsReady = ($Ctx.Procedures.Count -gt 0)
    $reportsReady = (Test-Path -LiteralPath $Ctx.ReportPath)
    $status = if ($coreReady -and $toolsReady -and $reportsReady) { 'SYSTEM READY  //  CORE ONLINE' } else { 'SYSTEM READY  //  LIMITED COMPONENTS' }
    Write-FelixCentered $Ctx $status $(if ($coreReady -and $toolsReady -and $reportsReady) { 'Red' } else { 'DarkRed' })
    Write-FelixCentered $Ctx 'PRESS ANY KEY TO ENTER' 'Red'
    $promptY = 0
    if ($interactive) { try { $promptY = [Console]::CursorTop - 1 } catch { } }

    if ($interactive -and $Ctx.Settings.animations -ne $false -and $env:FELIX_NO_ANIMATION -ne '1') {
        $oldCursor = [Console]::CursorVisible
        $rng = New-Object System.Random
        $heads = New-Object int[] $matrixWidth
        $tails = New-Object int[] $matrixWidth
        $chars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ#$%&*+-'
        for ($x = 0; $x -lt $matrixWidth; $x++) {
            $heads[$x] = $rng.Next(-$matrixRows, $matrixRows + 1)
            $tails[$x] = $rng.Next(2, [Math]::Max(3, $matrixRows + 3))
        }
        try {
            [Console]::CursorVisible = $false
            while (-not [Console]::KeyAvailable) {
                for ($row = 0; $row -lt $matrixRows; $row++) {
                    [Console]::SetCursorPosition($matrixPadding, $matrixTop + $row)
                    for ($col = 0; $col -lt $matrixWidth; $col++) {
                        $distance = $heads[$col] - $row
                        if ($distance -eq 0) {
                            [Console]::ForegroundColor = 'Red'
                            [Console]::Write($chars[$rng.Next(0, $chars.Length)])
                        } elseif ($distance -gt 0 -and $distance -le $tails[$col]) {
                            [Console]::ForegroundColor = 'DarkRed'
                            [Console]::Write($chars[$rng.Next(0, $chars.Length)])
                        } else {
                            [Console]::ForegroundColor = 'Black'
                            [Console]::Write(' ')
                        }
                    }
                }
                for ($col = 0; $col -lt $matrixWidth; $col++) {
                    if ($rng.NextDouble() -lt 0.55) { $heads[$col]++ }
                    if ($heads[$col] -gt ($matrixRows + $tails[$col])) {
                        $heads[$col] = -$rng.Next(1, $matrixRows + 4)
                        $tails[$col] = $rng.Next(2, [Math]::Max(3, $matrixRows + 4))
                    }
                }
                [Console]::SetCursorPosition(0, [Math]::Min([Console]::BufferHeight - 1, $promptY))
                Start-Sleep -Milliseconds 100
            }
            [void][Console]::ReadKey($true)
        } catch {
            try { [void][Console]::ReadKey($true) } catch { [void](Read-Felix $Ctx 'Pressione ENTER para continuar') }
        } finally {
            try { [Console]::CursorVisible = $oldCursor; [Console]::ForegroundColor = 'Gray'; [Console]::BackgroundColor = 'Black' } catch { }
        }
    } else {
        # Fallback estatico para hosts sem leitura de tecla/posicionamento de cursor.
        Write-FelixCentered $Ctx '01 10 01 11 00 10 01 01 10 00 11 01' 'DarkRed'
        [void](Read-Felix $Ctx 'Pressione ENTER para entrar')
    }
    & $Ctx.Io.Clear
}


function Show-FelixHeader {
    param($Ctx, [string]$Title)
    $Ctx.ScopePanel = $null
    & $Ctx.Io.Clear
    $width = Get-FelixTerminalWidth
    $inner = [Math]::Max(36, $width - 4)
    $contentWidth = $inner - 2
    $border = '+' + ('-' * ($inner - 2)) + '+'
    $top = ' FELIX  //  SYSTEM OPERATIONS ENVIRONMENT'
    $meta = (' HOST: {0}    USER: {1}    ACCESS: {2}' -f $Ctx.ComputerName, $Ctx.UserName, $(if ($Ctx.IsAdmin) { 'ADMIN' } else { 'STANDARD' }))
    Out-Felix $Ctx $border 'DarkRed'
    Out-Felix $Ctx ('|' + (Limit-FelixText $top $contentWidth).PadRight($contentWidth) + '|') 'Red'
    Out-Felix $Ctx ('|' + (Limit-FelixText $meta $contentWidth).PadRight($contentWidth) + '|') 'Gray'
    Out-Felix $Ctx $border 'DarkRed'
    Out-Felix $Ctx ('[ ' + $Title.ToUpperInvariant() + ' ]') 'White'
    if ($Ctx.Simulation) { Out-Felix $Ctx 'SIMULATION MODE — NO CHANGES WILL BE APPLIED' 'DarkRed' }
    Write-FelixLine $Ctx
}

function Show-FelixCategoryMenu {
    param($Ctx, $Category)
    while ($true) {
        Show-FelixHeader $Ctx $Category.name
        Enable-FelixScopePanel $Ctx
        $width = Get-FelixTerminalWidth
        $nameWidth = if ($Ctx.ScopePanel) { [Math]::Max(24, [int]$Ctx.ScopePanel.Left - 6) } else { [Math]::Max(24, $width - 12) }
        $i = 0
        foreach ($p in $Category.procedures) {
            $i++
            $active = $Ctx.Procedures.ContainsKey($p.id)
            $label = Limit-FelixText $p.name $nameWidth
            if ($active) {
                Out-Felix $Ctx ('  [{0,2}] {1}' -f $i, $label) 'White'
            } else {
                Out-Felix $Ctx ('  [{0,2}] {1}  [INDISPONIVEL]' -f $i, $label) 'DarkGray'
            }
        }
        Write-FelixLine $Ctx
        Out-Felix $Ctx '  [0] VOLTAR' 'Gray'
        $c = Read-Felix $Ctx 'FELIX >'
        if ($null -eq $c -or $c -eq '0') { return }
        $n = 0
        if ([int]::TryParse($c, [ref]$n) -and $n -ge 1 -and $n -le @($Category.procedures).Count) {
            $p = @($Category.procedures)[$n - 1]
            if ($Ctx.Procedures.ContainsKey($p.id)) {
                Invoke-FelixProcedure -Ctx $Ctx -Id $p.id
            } else {
                Out-Felix $Ctx 'Esta ferramenta ainda nao esta disponivel nesta versao.' 'DarkRed'
                Wait-Felix $Ctx
            }
        } elseif ($c) {
            Out-Felix $Ctx 'Opcao invalida.' 'Red'
            Start-Sleep -Milliseconds 250
        }
    }
}

function Start-FelixMenu {
    param($Ctx)
    $categories = @(Get-FelixCatalog -Ctx $Ctx)
    while ($true) {
        Show-FelixHeader $Ctx 'COMMAND CENTER'
        $width = Get-FelixTerminalWidth
        if ($width -ge 150) { Enable-FelixScopePanel $Ctx } else { $Ctx.ScopePanel = $null }
        $leftArea = if ($Ctx.ScopePanel) { [int]$Ctx.ScopePanel.Left - 4 } else { $width - 6 }
        $osCaption = 'Windows'
        try { $osCaption = (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).Caption } catch { }
        $status = @(
            'SYSTEM STATUS',
            ('HOST     {0}' -f $Ctx.ComputerName),
            ('USER     {0}' -f $Ctx.UserName),
            ('OS       {0}' -f $osCaption),
            ('SHELL    PowerShell {0}' -f $PSVersionTable.PSVersion.Major),
            ('ACCESS   {0}' -f $(if ($Ctx.IsAdmin) { 'ADMIN' } else { 'STANDARD' })),
            ('REPORTS  {0}' -f @(Get-ChildItem -LiteralPath $Ctx.ReportPath -Filter 'FELIX-*.json' -ErrorAction SilentlyContinue).Count)
        )
        $toolLines = @('AVAILABLE TOOLS')
        for ($i = 0; $i -lt $categories.Count; $i++) {
            $toolLines += ('[{0,2}] {1}' -f ($i + 1), $categories[$i].name.ToUpperInvariant())
        }

        if ($Ctx.ScopePanel -and $width -ge 150) {
            $statusWidth = 28
            $toolWidth = [Math]::Max(30, $leftArea - $statusWidth - 5)
            $rows = [Math]::Max($status.Count, $toolLines.Count)
            for ($row = 0; $row -lt $rows; $row++) {
                $s = if ($row -lt $status.Count) { [string]$status[$row] } else { '' }
                $t = if ($row -lt $toolLines.Count) { [string]$toolLines[$row] } else { '' }
                $s = Limit-FelixText $s $statusWidth
                $t = Limit-FelixText $t $toolWidth
                $color = if ($row -eq 0) { 'Red' } elseif ($row -eq 1) { 'DarkRed' } else { 'White' }
                Out-Felix $Ctx ('  ' + $s.PadRight($statusWidth) + ' | ' + $t) $color
            }
        } else {
            Out-Felix $Ctx 'SYSTEM STATUS' 'Red'
            foreach ($line in ($status | Select-Object -Skip 1)) {
                Out-Felix $Ctx ('  ' + (Limit-FelixText ([string]$line) ($leftArea - 2))) 'Gray'
            }
            Write-FelixLine $Ctx
            foreach ($line in $toolLines) {
                Out-Felix $Ctx ('  ' + (Limit-FelixText ([string]$line) ($leftArea - 2))) $(if ($line -eq 'AVAILABLE TOOLS') { 'Red' } else { 'White' })
            }
        }

        Write-FelixLine $Ctx
        Out-Felix $Ctx '  [D] DIAGNOSTICO POR SINTOMA    [I] INVENTARIO    [Q] FERRAMENTAS RAPIDAS' 'Red'
        Out-Felix $Ctx '  [R] HISTORICO                  [H] AJUDA         [A] ANIMACOES' 'Gray'
        Out-Felix $Ctx '  [0] SAIR' 'Gray'
        Write-FelixLine $Ctx
        $c = Read-Felix $Ctx 'FELIX >'
        if ($null -eq $c -or $c -eq '0') { return }
        switch ($c.ToUpperInvariant()) {
            'D' { Invoke-FelixGuided -Ctx $Ctx }
            'I' { Show-FelixInventory -Ctx $Ctx }
            'R' { Show-FelixHistory -Ctx $Ctx }
            'H' { Show-FelixHelp -Ctx $Ctx }
            'Q' { Show-FelixQuickTools -Ctx $Ctx }
            'A' { Show-FelixAnimationSettings -Ctx $Ctx }
            default {
                $n = 0
                if ([int]::TryParse($c, [ref]$n) -and $n -ge 1 -and $n -le $categories.Count) {
                    Show-FelixCategoryMenu $Ctx $categories[$n - 1]
                } else {
                    Out-Felix $Ctx 'Opcao invalida.' 'Red'
                    Start-Sleep -Milliseconds 250
                }
            }
        }
    }
}

function Show-FelixQuickTools {
    param($Ctx)
    while ($true) {
        Show-FelixHeader $Ctx 'QUICK TOOLS'
        Enable-FelixScopePanel $Ctx
        Out-Felix $Ctx '  [1] Consultar IP, gateway e DNS' 'White'
        Out-Felix $Ctx '  [2] Limpar cache DNS' 'White'
        Out-Felix $Ctx '  [3] Consultar processos com maior CPU' 'White'
        Out-Felix $Ctx '  [4] Consultar espaco livre em disco' 'White'
        Out-Felix $Ctx '  [5] Listar impressoras' 'White'
        Out-Felix $Ctx '  [0] Voltar' 'Gray'
        $choice = Read-Felix $Ctx 'FELIX >'
        switch ($choice) {
            '1' {
                Show-FelixHeader $Ctx 'NETWORK SNAPSHOT'
                try {
                    Get-NetIPConfiguration | ForEach-Object {
                        Out-Felix $Ctx ("  Interface: $($_.InterfaceAlias)") 'White'
                        Out-Felix $Ctx ("  IPv4: $((@($_.IPv4Address | ForEach-Object IPAddress) -join ', '))") 'Gray'
                        Out-Felix $Ctx ("  Gateway: $((@($_.IPv4DefaultGateway | ForEach-Object NextHop) -join ', '))") 'Gray'
                        $dns = Get-DnsClientServerAddress -InterfaceIndex $_.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue
                        Out-Felix $Ctx ("  DNS: $((@($dns.ServerAddresses) -join ', '))") 'Gray'
                        Write-FelixLine $Ctx
                    }
                } catch { Out-Felix $Ctx $_.Exception.Message 'Red' }
                Wait-Felix $Ctx
            }
            '2' {
                Show-FelixHeader $Ctx 'DNS CACHE'
                $action = A 'Limpar cache DNS' 'R1' 'Clear-DnsClientCache' 'Limpa o cache de resolucao de nomes deste computador.' -Admin -Run { Clear-DnsClientCache -ErrorAction Stop; 'Cache DNS limpo.' }
                [void](Invoke-FelixAction $Ctx $action)
                Wait-Felix $Ctx
            }
            '3' {
                Show-FelixHeader $Ctx 'TOP CPU PROCESSES'
                try { Get-Process | Sort-Object CPU -Descending | Select-Object -First 12 ProcessName, Id, CPU, WorkingSet64 | ForEach-Object { Out-Felix $Ctx ('  {0,-28} PID {1,7} CPU {2,10} RAM {3,8} MB' -f $_.ProcessName, $_.Id, ([Math]::Round([double]$_.CPU,1)), ([Math]::Round($_.WorkingSet64/1MB,0))) 'White' } }
                catch { Out-Felix $Ctx $_.Exception.Message 'Red' }
                Wait-Felix $Ctx
            }
            '4' {
                Show-FelixHeader $Ctx 'DISK SPACE'
                try { Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object { $free=[Math]::Round($_.FreeSpace/1GB,1); $size=[Math]::Round($_.Size/1GB,1); $pct=if ($_.Size) {[Math]::Round(100*$_.FreeSpace/$_.Size,1)} else {0}; Out-Felix $Ctx ('  {0}  {1} GB free / {2} GB  ({3}%)' -f $_.DeviceID,$free,$size,$pct) $(if($pct -lt 10){'Red'}else{'White'}) } }
                catch { Out-Felix $Ctx $_.Exception.Message 'Red' }
                Wait-Felix $Ctx
            }
            '5' {
                Show-FelixHeader $Ctx 'PRINTER INVENTORY'
                try { Get-Printer -ErrorAction Stop | ForEach-Object { Out-Felix $Ctx ('  {0}  [{1}]  {2}' -f $_.Name,$_.PrinterStatus,$_.PortName) 'White' } }
                catch { Out-Felix $Ctx 'Get-Printer indisponivel ou sem permissao.' 'Red' }
                Wait-Felix $Ctx
            }
            '0' { return }
            default { if ($choice) { Out-Felix $Ctx 'Opcao invalida.' 'Red'; Start-Sleep -Milliseconds 200 } }
        }
    }
}

function Show-FelixAnimationSettings {
    param($Ctx)
    Show-FelixHeader $Ctx 'ANIMATION SETTINGS'
    Enable-FelixScopePanel $Ctx
    $disabled = ($env:FELIX_SCOPE_OFF -eq '1' -or $env:FELIX_NO_ANIMATION -eq '1' -or ($Ctx.Settings -and $Ctx.Settings.animations -eq $false))
    Out-Felix $Ctx ("  Phosphor Scope: {0}" -f $(if ($disabled) { 'OFF' } else { 'ON' })) 'White'
    Out-Felix $Ctx '  [1] Reproduzir Phosphor Scope' 'White'
    Out-Felix $Ctx '  [2] Desativar animacoes nesta sessao' 'White'
    Out-Felix $Ctx '  [3] Ativar animacoes nesta sessao' 'White'
    Out-Felix $Ctx '  [4] Demonstrar Maintenance Mode' 'White'
    Out-Felix $Ctx '  [0] Voltar' 'Gray'
    $choice = Read-Felix $Ctx 'FELIX >'
    switch ($choice) {
        '1' {
            $saved = $env:FELIX_SCOPE_OFF
            Remove-Item Env:\FELIX_SCOPE_OFF -ErrorAction SilentlyContinue
            $terminalWidth = Get-FelixTerminalWidth
            $panel = @{ Left = [Math]::Max(1, [int](($terminalWidth - 56) / 2)); Top = 3; Width = 56; Height = 19 }
            $Ctx.ScopePanel = $panel
            if (-not $script:FelixAnimationClock) { $script:FelixAnimationClock = [System.Diagnostics.Stopwatch]::StartNew() }
            $previewClock = [System.Diagnostics.Stopwatch]::StartNew()
            while ($previewClock.Elapsed.TotalSeconds -lt 7.0) {
                Write-FelixScopeFrame $Ctx $script:FelixAnimationClock.Elapsed.TotalSeconds
                Start-Sleep -Milliseconds 100
            }
            $Ctx.ScopePanel = $null
            $env:FELIX_SCOPE_OFF = $saved
            & $Ctx.Io.Clear
        }
        '2' { $env:FELIX_SCOPE_OFF = '1'; $env:FELIX_NO_ANIMATION = '1'; if ($Ctx.Settings) { $Ctx.Settings.animations = $false }; Out-Felix $Ctx 'Animacoes desativadas nesta sessao.' 'Gray'; Wait-Felix $Ctx }
        '3' { Remove-Item Env:\FELIX_SCOPE_OFF -ErrorAction SilentlyContinue; Remove-Item Env:\FELIX_NO_ANIMATION -ErrorAction SilentlyContinue; if ($Ctx.Settings) { $Ctx.Settings.animations = $true }; Out-Felix $Ctx 'Animacoes ativadas nesta sessao.' 'Gray'; Wait-Felix $Ctx }
        '4' {
            $clock = [System.Diagnostics.Stopwatch]::StartNew()
            $oldColor = [Console]::ForegroundColor
            $oldCursor = [Console]::CursorVisible
            try {
                [Console]::CursorVisible = $false
                while ($clock.Elapsed.TotalSeconds -lt 6.0) {
                    $frame = New-FelixMaintenanceFrame $clock.Elapsed.TotalSeconds 'PREVIEW - NENHUMA OPERACAO EXECUTADA' (Get-FelixTerminalWidth)
                    [Console]::SetCursorPosition(0,0)
                    for ($y = 0; $y -lt $frame.Length; $y++) {
                        $rowColor = if ($y -eq 0 -or $y -eq ($frame.Length - 1)) { 'Red' } else { 'DarkRed' }
                        [Console]::ForegroundColor = $rowColor
                        [Console]::WriteLine((-join ($frame.GetValue($y))))
                    }
                    Start-Sleep -Milliseconds 80
                }
            } catch { }
            finally {
                try { [Console]::ForegroundColor = $oldColor } catch { }
                try { [Console]::CursorVisible = $oldCursor } catch { }
            }
            & $Ctx.Io.Clear
        }
    }
}

function Show-FelixHelp {
    param($Ctx)
    Show-FelixHeader $Ctx 'HELP / SAFETY'
    Out-Felix $Ctx '  Selecione uma categoria e execute a ferramenta desejada.' 'White'
    Out-Felix $Ctx '  Diagnosticos sao somente leitura. Correcoes pedem confirmacao.' 'Gray'
    Out-Felix $Ctx '  R0 = leitura | R1 = baixo impacto | R2 = interrupcao | R3 = alto impacto.' 'Gray'
    Out-Felix $Ctx '  Acoes que podem derrubar suporte remoto sao bloqueadas.' 'Gray'
    Out-Felix $Ctx '  Itens nao registrados aparecem como indisponiveis, nunca como ativos.' 'Gray'
    Out-Felix $Ctx '  Animacoes: FELIX_SCOPE_OFF=1 desativa o Phosphor Scope; FELIX_NO_ANIMATION=1 desativa todas.' 'Gray'
    Out-Felix $Ctx '  Mascote: arte original preservada; fallback ASCII usado quando a fonte nao suporta Braille.' 'Gray'
    Out-Felix $Ctx ("  Logs: {0}" -f (Split-Path -Parent $Ctx.LogFile)) 'Gray'
    Out-Felix $Ctx ("  Relatorios: {0}" -f $Ctx.ReportPath) 'Gray'
    Wait-Felix $Ctx
}

function Show-FelixInventory {
    param($Ctx)
    Show-FelixHeader $Ctx 'INVENTARIO BASICO (R0)'
    try {
        $inv = & $Ctx.Probe.GetInventory
        foreach ($k in $inv.Keys) { Out-Felix $Ctx ('   {0,-22} {1}' -f $k, $inv[$k]) }
    } catch { Out-Felix $Ctx "   Falha na coleta: $($_.Exception.Message)" 'Red' }
    Wait-Felix $Ctx
}

function Test-FelixWindows { return ($env:OS -eq 'Windows_NT') }

function Test-FelixAdmin {
    if (-not (Test-FelixWindows)) { return $false }
    $p = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Devolve @{ Allowed; Reason }. R1-R3 sempre pedem confirmacao.
function Request-FelixAuthorization {
    param($Ctx, $Action)
    $level = $Action.Level
    if ($level -notin 'R0','R1','R2','R3') { return @{ Allowed = $false; Reason = "Nivel de impacto invalido: $level" } }
    if ($level -eq 'R0') { return @{ Allowed = $true; Reason = 'Somente leitura' } }
    if ($Action.RequiresAdmin -and -not $Ctx.IsAdmin) {
        return @{ Allowed = $false; Reason = 'Requer PowerShell aberto como Administrador' }
    }
    if ($Action.DropsConnection -and $Ctx.RemoteSession) {
        return @{ Allowed = $false; Reason = 'Bloqueado: sessao remota. A acao poderia derrubar o seu acesso' }
    }
    if ($level -eq 'R3' -and -not $Action.Reversal) {
        return @{ Allowed = $false; Reason = 'Bloqueado: acao R3 sem plano de reversao' }
    }
    switch ($level) {
        'R1' { $ok = (Read-Felix $Ctx 'Confirmar? (S/N)') -eq 'S' }
        'R2' { $ok = (Read-Felix $Ctx 'A acao interrompe o servico/conexao. Digite SIM para executar') -ceq 'SIM' }
        'R3' {
            $phrase = "CONFIRMO $($Ctx.ComputerName)"
            $ok = (Read-Felix $Ctx "ALTO IMPACTO. Digite exatamente: $phrase") -ceq $phrase
        }
    }
    if ($ok) { return @{ Allowed = $true; Reason = 'Autorizado pelo tecnico' } }
    return @{ Allowed = $false; Reason = 'Nao autorizado pelo tecnico' }
}

function Read-FelixJson {
    param([string]$Path)
    Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
}
function Get-FelixCatalog { param($Ctx) (Read-FelixJson (Join-Path $Ctx.Root 'knowledge-base/catalog.json')).categories }
function Get-FelixProcedureDoc {
    param($Ctx, [string]$Id)
    if ($Id -notmatch '^[A-Z]+-\d{3}$') { throw "Identificador invalido: $Id" }
    Read-FelixJson (Join-Path $Ctx.Root "knowledge-base/procedures/$Id.json")
}
function Get-FelixSymptom { param($Ctx) (Read-FelixJson (Join-Path $Ctx.Root 'knowledge-base/symptoms/symptoms.json')).symptoms }

function ConvertTo-FelixPlain {
    param([string]$Text)
    if (-not $Text) { return '' }
    $d = $Text.ToLowerInvariant().Normalize([Text.NormalizationForm]::FormD)
    return ($d -replace '\p{Mn}', '')
}
# Pontua sintomas por palavras-chave. Apenas sugere onde investigar; nao diagnostica.
function Find-FelixSymptom {
    param($Ctx, [string]$Description)
    $text = ConvertTo-FelixPlain $Description
    $hits = foreach ($s in Get-FelixSymptom $Ctx) {
        $score = @($s.keywords | Where-Object { $text -match ('\b' + [regex]::Escape((ConvertTo-FelixPlain $_))) }).Count
        if ($score -gt 0) { [pscustomobject]@{ Score = $score; Symptom = $s } }
    }
    return @($hits | Sort-Object Score -Descending)
}

$script:FelixProcedures = @{}

function Register-FelixProcedure {
    param([string]$Id, [scriptblock]$Diagnose, [hashtable]$Actions = @{})
    if ($Id -notmatch '^[A-Z]+-\d{3}$') { throw "Identificador invalido: $Id" }
    if ($script:FelixProcedures.ContainsKey($Id) -and $script:FelixProcedures[$Id].Source -ne $MyInvocation.ScriptName) {
        throw "Procedimento duplicado: $Id"
    }
    foreach ($key in $Actions.Keys) {
        $a = $Actions[$key]
        foreach ($field in 'Title','Level','Command','Impact','Run') {
            if (-not $a[$field]) { throw "$Id/${key}: campo obrigatorio ausente: $field" }
        }
        $a.Id = $key
    }
    $script:FelixProcedures[$Id] = @{ Id = $Id; Diagnose = $Diagnose; Actions = $Actions; Source = $MyInvocation.ScriptName }
}

function Get-FelixModuleFile {
    param([string]$Root)
    $dir = Join-Path $Root 'modules'
    # Common*.ps1 primeiro: helpers compartilhados pelos procedimentos
    Get-ChildItem -LiteralPath $dir -Recurse -Filter '*.ps1' |
        Sort-Object @{ Expression = { if ($_.Name -like 'Common*') { 0 } else { 1 } } }, FullName |
        ForEach-Object { $_.FullName }
}

function New-FelixTest {
    param([string]$Id, [string]$Name, [ValidateSet('OK','FALHA','ALERTA','INCONCLUSIVO')][string]$Status, [string]$Detail)
    [pscustomobject]@{ Id = $Id; Name = $Name; Status = $Status; Detail = $Detail }
}
function New-FelixFinding {
    param([ValidateSet('CONFIRMADO','PROVAVEL','HIPOTESE','INCONCLUSIVO')][string]$Class, [string]$Text, [string]$Evidence, [string[]]$Actions = @(), [string]$Manual = '')
    [pscustomobject]@{ Class = $Class; Text = $Text; Evidence = $Evidence; Actions = $Actions; Manual = $Manual }
}

# ENTENDER: executa os testes nao invasivos. Erro de coleta vira resultado inconclusivo, nunca "OK".
function Invoke-FelixDiagnosis {
    param($Ctx, [string]$Id)
    try {
        $p = $script:FelixProcedures[$Id]
        $r = if ($p.Checks) { Invoke-FelixChecks $Ctx $p.Checks } else { & $p.Diagnose $Ctx }
        $result = @{ Tests = @($r.Tests); Findings = @($r.Findings) }
    } catch {
        Write-FelixLog $Ctx 'diagnosis.error' "${Id}: $($_.Exception.Message)" 'ERROR'
        $result = @{
            Tests = @(New-FelixTest 'ERRO' 'Coleta de dados' 'INCONCLUSIVO' $_.Exception.Message)
            Findings = @(New-FelixFinding 'INCONCLUSIVO' 'Nao foi possivel concluir o diagnostico' $_.Exception.Message)
        }
    }
    foreach ($t in $result.Tests) { Write-FelixLog $Ctx 'test' "$Id $($t.Id) $($t.Status): $($t.Detail)" }
    return $result
}

function Show-FelixDiagnosis {
    param($Ctx, $Diagnosis)
    $colors = @{ OK = 'Gray'; FALHA = 'Red'; ALERTA = 'DarkRed'; INCONCLUSIVO = 'DarkGray' }
    foreach ($t in $Diagnosis.Tests) { Out-Felix $Ctx ('   [{0,-12}] {1}: {2}' -f $t.Status, $t.Name, $t.Detail) $colors[$t.Status] }
}

# PLANEJAR: ordena os achados pela forca da evidencia e lista as acoes (menor impacto primeiro).
function Get-FelixPlan {
    param($Ctx, [string]$Id, $Diagnosis)
    $rank = @{ CONFIRMADO = 0; PROVAVEL = 1; HIPOTESE = 2; INCONCLUSIVO = 3 }
    $findings = @($Diagnosis.Findings | Sort-Object { $rank[$_.Class] })
    $defs = $script:FelixProcedures[$Id].Actions
    $keys = @($findings | ForEach-Object { $_.Actions } | Where-Object { $_ -and $defs.ContainsKey($_) } | Select-Object -Unique)
    $actions = @($keys | ForEach-Object { $defs[$_] } | Sort-Object { $_.Level })
    return @{ Findings = $findings; Actions = $actions }
}

function Show-FelixPlan {
    param($Ctx, $Plan, $Doc)
    if (-not $Plan.Findings.Count) { Out-Felix $Ctx '   Nenhuma falha foi detectada pelos testes executados.' 'Green' }
    foreach ($f in $Plan.Findings) {
        Out-Felix $Ctx "   $($f.Class): $($f.Text)" 'White'
        Out-Felix $Ctx "      Evidencia: $($f.Evidence)"
        if ($f.Manual) { Out-Felix $Ctx "      Orientacao: $($f.Manual)" 'Yellow' }
    }
    Write-FelixLine $Ctx
    Out-Felix $Ctx "   Plano: $(@($Doc.plan) -join ' > ')"
    Out-Felix $Ctx "   Riscos: $(@($Doc.risks) -join '; ')" 'Yellow'
}

# AGIR: autoriza, mostra o comando, executa e registra. "Executado" nao significa "resolvido".
function Invoke-FelixAction {
    param($Ctx, $Action)
    Write-FelixLine $Ctx
    Out-Felix $Ctx "   $($Action.Title)  [$($Action.Level)]" 'White'
    Out-Felix $Ctx "   Impacto : $($Action.Impact)" 'Yellow'
    Out-Felix $Ctx "   Comando : $($Action.Command)"
    if ($Action.Reversal) { Out-Felix $Ctx "   Reversao: $($Action.Reversal)" }

    $record = [ordered]@{ id = $Action.Id; title = $Action.Title; level = $Action.Level; command = $Action.Command
        time = (Get-Date).ToString('o'); status = ''; message = ''; backup = $null }

    $auth = Request-FelixAuthorization $Ctx $Action
    if (-not $auth.Allowed) {
        $record.status = 'NAO EXECUTADO'; $record.message = $auth.Reason
        Out-Felix $Ctx "   $($auth.Reason)" 'Yellow'
        Write-FelixLog $Ctx 'action.denied' "$($Action.Id): $($auth.Reason)" 'WARN'
        return [pscustomobject]$record
    }
    if ($Ctx.Simulation) {
        $record.status = 'SIMULADO'
        $record.message = 'Modo de simulacao: a acao foi exibida, mas NAO foi executada.'
        Out-Felix $Ctx '   SIMULACAO: nenhuma alteracao foi aplicada.' 'DarkRed'
        Write-FelixLog $Ctx 'action.simulated' "$($Action.Id): acao nao executada" 'WARN'
        return [pscustomobject]$record
    }
    try {
        if ($Action.Backup) {
            $record.backup = [string](& $Action.Backup $Ctx)
            Out-Felix $Ctx "   Estado anterior registrado: $($record.backup)"
        }
        Write-FelixLog $Ctx 'action.start' "$($Action.Id) [$($Action.Level)] $($Action.Command)"
        Out-Felix $Ctx '   Executando...' 'Green'
        $previousActiveContext = $script:FelixActiveContext
        $script:FelixActiveContext = $Ctx
        try { $record.message = Protect-FelixText ([string](& $Action.Run $Ctx)) }
        finally { $script:FelixActiveContext = $previousActiveContext }
        $record.status = if ($Ctx.Simulation) { 'SIMULADO' } else { 'EXECUTADO' }
        Out-Felix $Ctx "   Comando concluido. Sera feita nova validacao. $($record.message)" 'Green'
        Write-FelixLog $Ctx 'action.done' "$($Action.Id): $($record.message)"
    } catch {
        $record.status = 'ERRO'; $record.message = Protect-FelixText $_.Exception.Message
        Out-Felix $Ctx "   Falha: $($record.message)" 'Red'
        Write-FelixLog $Ctx 'action.error' "$($Action.Id): $($record.message)" 'ERROR'
    }
    return [pscustomobject]$record
}

function Compare-FelixTest {
    param($Before, $After)
    $ids = @(@($Before) + @($After) | ForEach-Object { $_.Id } | Select-Object -Unique)
    foreach ($id in $ids) {
        $b = @($Before) | Where-Object { $_.Id -eq $id } | Select-Object -First 1
        $a = @($After) | Where-Object { $_.Id -eq $id } | Select-Object -First 1
        $name = if ($a) { $a.Name } else { $b.Name }
        [pscustomobject]@{ id = $id; name = $name
            before = $(if ($b) { $b.Status } else { '-' })
            after  = $(if ($a) { $a.Status } else { '-' }) }
    }
}

# AVALIAR: a decisao final e do tecnico, mas o relatorio nunca esconde testes ainda em falha.
function Get-FelixOutcome {
    param([string]$Choice, $Tests)
    $pending = @($Tests | Where-Object { $_.Status -in 'FALHA','INCONCLUSIVO' }).Count
    switch ($Choice) {
        '1' {
            if ($pending) { return "RESOLVIDO SEGUNDO O TECNICO, COM $pending TESTE(S) EM FALHA OU INCONCLUSIVO(S)" }
            return 'RESOLVIDO (testes sem falha e confirmado pelo tecnico)'
        }
        '3' { return 'ENCAMINHAR AO N2' }
        default { return 'NAO RESOLVIDO' }
    }
}

function ConvertTo-FelixHtmlText { param($Value) return [Net.WebUtility]::HtmlEncode([string]$Value) }

function Save-FelixReport {
    param($Ctx, $Case)
    if (-not (Test-Path -LiteralPath $Ctx.ReportPath)) { New-Item -ItemType Directory -Path $Ctx.ReportPath -Force | Out-Null }
    $baseName = if ($Case.run_id) { [string]$Case.run_id } else { [string]$Case.atendimento }
    $base = Join-Path $Ctx.ReportPath $baseName
    # Todo texto livre passa pelo filtro de segredos antes de ser gravado
    $json = Protect-FelixText ($Case | ConvertTo-Json -Depth 6)
    $json | Set-Content -LiteralPath "$base.json" -Encoding UTF8
    $safe = $json | ConvertFrom-Json

    $lines = New-Object System.Collections.Generic.List[string]
    $html = New-Object System.Collections.Generic.List[string]
    $html.Add('<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><title>FELIX</title><style>body{background:#000;color:#ccc;font-family:Consolas,monospace;max-width:960px;margin:2em auto;padding:0 1em}h1,h2{color:#e32636;font-size:1.1em;border-bottom:1px solid #451015}pre{white-space:pre-wrap;word-break:break-word}</style></head><body>')
    $html.Add("<h1>FELIX // SYSTEM OPERATIONS - $(ConvertTo-FelixHtmlText $(if ($safe.run_id) { $safe.run_id } else { $safe.atendimento }))</h1>")
    foreach ($p in $safe.PSObject.Properties) {
        $items = @($p.Value | ForEach-Object {
            if ($_ -is [System.Management.Automation.PSCustomObject]) {
                (@($_.PSObject.Properties | Where-Object { $null -ne $_.Value -and '' -ne [string]$_.Value } | ForEach-Object { "$($_.Name)=$($_.Value)" }) -join ' | ')
            } else { [string]$_ }
        } | Where-Object { $_ })
        if (-not $items.Count) { $items = @('-') }
        $title = ($p.Name -replace '_', ' ').ToUpper()
        $lines.Add("== $title ==")
        foreach ($i in $items) { $lines.Add("  $i") }
        $html.Add("<h2>$(ConvertTo-FelixHtmlText $title)</h2><pre>$(ConvertTo-FelixHtmlText ($items -join "`n"))</pre>")
    }
    $html.Add('</body></html>')
    $lines | Set-Content -LiteralPath "$base.txt" -Encoding UTF8
    $html | Set-Content -LiteralPath "$base.html" -Encoding UTF8
    return $base
}

function Get-FelixHistory {
    param($Ctx)
    if (-not (Test-Path -LiteralPath $Ctx.ReportPath)) { return }
    Get-ChildItem -LiteralPath $Ctx.ReportPath -Filter 'FELIX-*.json' | Sort-Object Name -Descending | ForEach-Object {
        try { $r = Read-FelixJson $_.FullName; [pscustomobject]@{ File = $_.FullName; Data = $r } }
        catch { Write-FelixLog $Ctx 'history.error' $_.Exception.Message 'WARN' }
    }
}

function Show-FelixHistory {
    param($Ctx)
    Show-FelixHeader $Ctx 'RUN HISTORY'
    $all = @(Get-FelixHistory $Ctx | Select-Object -First 20)
    if (-not $all.Count) { Out-Felix $Ctx '  Nenhuma execucao registrada.' 'Gray'; Wait-Felix $Ctx; return }
    for ($i = 0; $i -lt $all.Count; $i++) {
        $d = $all[$i].Data
        $proc = if ($d.ferramenta) { $d.ferramenta } else { 'Execucao tecnica' }
        $result = if ($d.resultado_final) { $d.resultado_final } else { $d.resultado }
        $when = if ($d.data_hora) { try { ([datetime]$d.data_hora).ToString('dd/MM HH:mm') } catch { '' } } else { '' }
        Out-Felix $Ctx ('  [{0,2}] {1,-34} {2,-12} {3}' -f ($i + 1), (Limit-FelixText $proc 34), (Limit-FelixText $result 12), $when) 'White'
    }
    $n = 0
    $c = Read-Felix $Ctx 'Numero para abrir o resumo (0 volta)'
    if ([int]::TryParse($c, [ref]$n) -and $n -ge 1 -and $n -le $all.Count) {
        $txt = [IO.Path]::ChangeExtension($all[$n - 1].File, 'txt')
        if (Test-Path -LiteralPath $txt) { Get-Content -LiteralPath $txt -Encoding UTF8 | ForEach-Object { Out-Felix $Ctx "  $_" } }
        Wait-Felix $Ctx
    }
}

function Get-FelixRemoteSupportActive {
    # Heuristica conservadora: se um cliente de suporte remoto estiver ativo,
    # bloqueia reparos que possam derrubar a conectividade da sessao.
    $known = @('AnyDesk','TeamViewer','TeamViewer_Service','RustDesk','rustdesk','ScreenConnect.ClientService','ScreenConnect.WindowsClient','QuickAssist','msra','DWAgent')
    try {
        $active = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $known -contains $_.ProcessName })
        return ($active.Count -gt 0)
    } catch { return $false }
}

function New-FelixContext {
    param([string]$Root, [string]$DataPath, [hashtable]$Probe, [hashtable]$Io, [string]$Simulation = '')
    if (-not $DataPath) { $DataPath = $Root }
    if (-not $Io) { $Io = New-FelixIo }
    if (-not $Probe) { $Probe = New-FelixNetworkProbe }
    $settings = Read-FelixJson (Join-Path $Root 'config/settings.json')
    $logDir = Join-Path $DataPath 'logs'
    $reportDir = Join-Path $DataPath 'reports'
    foreach ($dir in @($logDir, $reportDir)) {
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    }
    $computer = if ($Simulation) { 'PC-SIMULADO' } else { [Environment]::MachineName }
    @{
        Root = $Root; Version = $script:FelixVersion; Settings = $settings; Io = $Io; Probe = $Probe
        Simulation = $Simulation; SessionId = [guid]::NewGuid().ToString('N').Substring(0, 8)
        ComputerName = $computer; UserName = [Environment]::UserName
        IsAdmin = $(if ($Simulation) { $true } else { Test-FelixAdmin })
        RemoteSession = [bool](($env:SESSIONNAME -like 'RDP*') -or ($env:SSH_CONNECTION -and -not $Simulation) -or (Get-FelixRemoteSupportActive))
        ReportPath = $reportDir; LogFile = (Join-Path $logDir ("felix-{0:yyyyMMdd}.log" -f (Get-Date)))
        Procedures = $script:FelixProcedures; Params = @{}
    }
}

function Read-FelixTarget {
    param($Ctx, [string]$ProcedureId)
    $Ctx.Params = @{}
    $h = Read-Felix $Ctx 'Servidor, dominio ou dispositivo (nome/IP)'
    if (-not $h) { return $false }
    if ($h -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,252}$') {
        Out-Felix $Ctx 'Nome invalido. Use hostname ou IP, sem protocolo ou caminho.' 'Red'
        return $false
    }
    $port = $null
    if ($ProcedureId -in @('NET-006','VPN-001','VPN-003','VPN-005','VPN-008')) {
        $p = Read-Felix $Ctx 'Porta TCP (padrao 443; deixe vazio para 443)'
        $port = 443
        if ($p -and (-not [int]::TryParse($p, [ref]$port) -or $port -lt 1 -or $port -gt 65535)) {
            Out-Felix $Ctx 'Porta invalida.' 'Red'
            return $false
        }
    }
    $Ctx.Params = @{ TargetHost = $h; TargetPort = $port }
    return $true
}

function Invoke-FelixProcedure {
    param($Ctx, [string]$Id)
    $doc = Get-FelixProcedureDoc $Ctx $Id
    $Ctx.Params = @{}
    Show-FelixHeader $Ctx $doc.name
    Out-Felix $Ctx (Limit-FelixText $doc.description ([Math]::Max(40, (Get-FelixTerminalWidth) - 6))) 'Gray'
    Write-FelixLine $Ctx

    if ($doc.asksTarget -and -not (Read-FelixTarget $Ctx $Id)) {
        Out-Felix $Ctx 'Operacao cancelada: destino nao informado ou invalido.' 'DarkRed'
        Wait-Felix $Ctx
        return
    }
    if ($doc.asksText) {
        $value = Read-Felix $Ctx $doc.asksText
        if (-not $value) { Out-Felix $Ctx 'Operacao cancelada: parametro obrigatorio ausente.' 'DarkRed'; Wait-Felix $Ctx; return }
        $Ctx.Params.Text = $value
    }

    Out-Felix $Ctx 'EXECUTANDO DIAGNOSTICO...' 'Red'
    $before = Invoke-FelixDiagnosis $Ctx $Id
    Show-FelixDiagnosis $Ctx $before
    $current = $before
    $actionsTaken = @()
    $runState = 'DIAGNOSTICO_CONCLUIDO'

    while ($true) {
        $plan = Get-FelixPlan $Ctx $Id $current
        Write-FelixLine $Ctx
        if ($plan.Findings.Count) {
            Out-Felix $Ctx 'FINDINGS' 'Red'
            foreach ($finding in $plan.Findings) {
                $labelColor = if ($finding.Class -eq 'CONFIRMADO' -or $finding.Class -eq 'PROVAVEL') { 'Red' } else { 'Gray' }
                Out-Felix $Ctx ("  [{0}] {1}" -f $finding.Class, $finding.Text) $labelColor
                if ($finding.Evidence) { Out-Felix $Ctx ('       Evidence: ' + (Limit-FelixText $finding.Evidence ([Math]::Max(40,(Get-FelixTerminalWidth)-14)))) 'Gray' }
                if ($finding.Manual) { Out-Felix $Ctx ('       Note: ' + (Limit-FelixText $finding.Manual ([Math]::Max(40,(Get-FelixTerminalWidth)-14)))) 'DarkGray' }
            }
        } else {
            Out-Felix $Ctx 'NO ISSUES DETECTED BY AVAILABLE CHECKS.' 'Gray'
        }

        if ($plan.Actions.Count) {
            Write-FelixLine $Ctx
            Out-Felix $Ctx 'AVAILABLE REPAIRS' 'Red'
            for ($i = 0; $i -lt $plan.Actions.Count; $i++) {
                $a = $plan.Actions[$i]
                Out-Felix $Ctx ('  [{0}] {1}  [{2}]' -f ($i + 1), $a.Title, $a.Level) 'White'
                Out-Felix $Ctx ('      Impact: ' + (Limit-FelixText $a.Impact ([Math]::Max(35,(Get-FelixTerminalWidth)-16)))) 'Gray'
            }
        } else {
            Out-Felix $Ctx 'No automatic repair is registered for these findings.' 'Gray'
        }

        Write-FelixLine $Ctx
        Out-Felix $Ctx '[R] RETEST   [D] DETAILS   [0] BACK' 'Gray'
        $selection = Read-Felix $Ctx 'FELIX >'
        if ($null -eq $selection -or $selection -eq '0') { break }
        if ($selection -match '^[Rr]$') {
            Out-Felix $Ctx 'REPETINDO TESTES...' 'Red'
            $current = Invoke-FelixDiagnosis $Ctx $Id
            Show-FelixDiagnosis $Ctx $current
            continue
        }
        if ($selection -match '^[Dd]$') {
            Show-FelixPlan $Ctx $plan $doc
            Wait-Felix $Ctx
            continue
        }

        $actionIndex = 0
        if ([int]::TryParse($selection, [ref]$actionIndex) -and $actionIndex -ge 1 -and $actionIndex -le $plan.Actions.Count) {
            $record = Invoke-FelixAction $Ctx $plan.Actions[$actionIndex - 1]
            $actionsTaken += $record
            if ($record.status -eq 'EXECUTADO') {
                Write-FelixLine $Ctx
                Out-Felix $Ctx 'VALIDANDO RESULTADO...' 'Red'
                $current = Invoke-FelixDiagnosis $Ctx $Id
                Show-FelixDiagnosis $Ctx $current
                $runState = if (@($current.Tests | Where-Object { $_.Status -in 'FALHA','INCONCLUSIVO' }).Count -eq 0) { 'VALIDACAO_SEM_FALHAS' } else { 'VALIDACAO_COM_PENDENCIAS' }
            } elseif ($record.status -eq 'SIMULADO') {
                $runState = 'SIMULACAO_SEM_ALTERACOES'
            }
            continue
        }
        Out-Felix $Ctx 'Opcao invalida.' 'Red'
    }

    $failed = @($current.Tests | Where-Object { $_.Status -eq 'FALHA' }).Count
    $unknown = @($current.Tests | Where-Object { $_.Status -eq 'INCONCLUSIVO' }).Count
    if ($Ctx.Simulation) { $runState = 'SIMULACAO' }
    elseif ($failed -gt 0) { $runState = 'PROBLEMAS_PENDENTES' }
    elseif ($unknown -gt 0) { $runState = 'VALIDACAO_INCONCLUSIVA' }
    elseif ($actionsTaken.Count -gt 0) { $runState = 'VALIDADO_SEM_FALHAS' }
    else { $runState = 'DIAGNOSTICO_SEM_FALHAS' }

    $runId = 'FELIX-{0:yyyyMMdd-HHmmss}-{1}-{2}' -f (Get-Date), $Id, ([guid]::NewGuid().ToString('N').Substring(0, 4))
    $case = [ordered]@{
        run_id = $runId
        data_hora = (Get-Date).ToString('o')
        computador = $Ctx.ComputerName
        usuario = $Ctx.UserName
        procedimento = $Id
        ferramenta = $doc.name
        parametros = $Ctx.Params
        testes_iniciais = @($before.Tests)
        testes_finais = @($current.Tests)
        achados = @($plan.Findings | Select-Object Class, Text, Evidence)
        acoes = @($actionsTaken)
        resultado = $runState
        versao = $Ctx.Version
        simulacao = [bool]$Ctx.Simulation
    }
    try {
        $path = Save-FelixReport $Ctx $case
        Out-Felix $Ctx ("EXECUCAO REGISTRADA: {0}" -f (Get-Date -Format 'dd/MM/yyyy HH:mm:ss')) 'Gray'
        Out-Felix $Ctx ("RELATORIOS SALVOS EM: {0}" -f $Ctx.ReportPath) 'Gray'
    } catch {
        Out-Felix $Ctx "Falha ao salvar relatorio: $($_.Exception.Message)" 'Red'
        Write-FelixLog $Ctx 'report.error' $_.Exception.Message 'ERROR'
    }
    Wait-Felix $Ctx
}

function Invoke-FelixGuided {
    param($Ctx)
    $Ctx.Params = @{}
    Show-FelixHeader $Ctx 'FIND TOOL BY SYMPTOM'
    $problem = Read-Felix $Ctx 'Descreva o sintoma (ex.: internet lenta, impressora offline, PC travando)'
    if (-not $problem) { return }
    $hits = @(Find-FelixSymptom $Ctx $problem)
    if (-not $hits.Count) {
        Out-Felix $Ctx 'Nenhuma correspondencia encontrada. Navegue pelas categorias para escolher uma ferramenta.' 'DarkRed'
        Wait-Felix $Ctx
        return
    }
    $ids = @($hits | ForEach-Object { $_.Symptom.procedures } | Select-Object -Unique)
    $ready = @($ids | Where-Object { $Ctx.Procedures.ContainsKey($_) })
    $later = @($ids | Where-Object { -not $Ctx.Procedures.ContainsKey($_) })
    if ($later.Count) { Out-Felix $Ctx 'Algumas ferramentas sugeridas ainda nao estao disponiveis nesta versao.' 'DarkGray' }
    if (-not $ready.Count) { Wait-Felix $Ctx; return }

    Write-FelixLine $Ctx
    Out-Felix $Ctx 'POSSIBLE TOOLS' 'Red'
    for ($i = 0; $i -lt $ready.Count; $i++) {
        $doc = Get-FelixProcedureDoc $Ctx $ready[$i]
        Out-Felix $Ctx ('  [{0}] {1}' -f ($i + 1), $doc.name) 'White'
    }
    Write-FelixLine $Ctx
    $n = 0
    $choice = Read-Felix $Ctx 'Escolha a ferramenta para executar (0 volta)'
    if ([int]::TryParse($choice, [ref]$n) -and $n -ge 1 -and $n -le $ready.Count) {
        Invoke-FelixProcedure -Ctx $Ctx -Id $ready[$n - 1]
    }
}

function Ok   { param($d) @{ s = 'OK'; d = [string]$d } }
function Warn { param($d) @{ s = 'ALERTA'; d = [string]$d } }
function Fail { param($d) @{ s = 'FALHA'; d = [string]$d } }
function Unk  { param($d) @{ s = 'INCONCLUSIVO'; d = [string]$d } }
function C { param([string]$Name, [scriptblock]$Test, [string]$Guide = '', [string[]]$Fix = @()) @{ Name = $Name; Test = $Test; Guide = $Guide; Fix = $Fix } }

# Programa externo: saida e codigo de retorno
function Native {
    param([string]$Exe, [string[]]$Arguments, [switch]$Animate)
    if (-not (Get-Command $Exe -ErrorAction SilentlyContinue)) { throw "$Exe indisponivel neste computador." }
    if ($Animate -and $script:FelixActiveContext -and $Host.Name -eq 'ConsoleHost') {
        return Invoke-FelixAnimatedNative -Exe $Exe -Arguments $Arguments -TaskName ($Exe + ' ' + ($Arguments -join ' '))
    }
    $ErrorActionPreference = 'Continue'
    $out = & $Exe @Arguments 2>&1 | ForEach-Object { [string]$_ }
    @{ Code = $LASTEXITCODE; Text = (($out | Where-Object { $_.Trim() }) -join ' / ') }
}
function Cut { param([string]$Text, [int]$Max = 400) if ($Text.Length -gt $Max) { $Text.Substring(0, $Max) + '...' } else { $Text } }
function Events {
    param([string]$Log = 'System', [int[]]$Level = @(1,2), [int]$Days = 3, [string]$Provider, [int[]]$Id)
    $f = @{ LogName = $Log; StartTime = (Get-Date).AddDays(-$Days) }
    if ($Level) { $f.Level = $Level }
    if ($Provider) { $f.ProviderName = $Provider }
    if ($Id) { $f.Id = $Id }
    try { @(Get-WinEvent -FilterHashtable $f -MaxEvents 50 -ErrorAction Stop) }
    catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { @() } else { throw } }
}
function EventResult {
    param($List, [string]$What)
    $List = @($List | Where-Object { $_ })
    if (-not $List.Count) { return Ok "nenhum evento: $What" }
    $top = $List | Group-Object ProviderName, Id | Sort-Object Count -Descending | Select-Object -First 3 | ForEach-Object { "$($_.Name) x$($_.Count)" }
    Warn "$($List.Count) evento(s): $($top -join '; ')"
}
function ServiceResult {
    param([string]$Name)
    $s = Get-Service -Name $Name -ErrorAction Stop
    if ($s.Status -eq 'Running') { Ok "$($s.Name) em execucao" } else { Fail "$($s.Name): $($s.Status)" }
}
function NeedTarget { param($Ctx) if (-not $Ctx.Params.TargetHost) { throw 'Servidor nao informado.' }; $Ctx.Params.TargetHost }
function NeedText { param($Ctx) if (-not $Ctx.Params.Text) { throw 'Informacao nao fornecida.' }; $Ctx.Params.Text }
function Domain {
    $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
    if (-not $cs.PartOfDomain) { throw 'Computador nao esta em um dominio.' }
    $cs.Domain
}

function A {
    param([string]$Title, [string]$Level, [string]$Command, [string]$Impact, [scriptblock]$Run, [switch]$Admin, [switch]$Drops, [string]$Reversal, [scriptblock]$Backup)
    @{ Title = $Title; Level = $Level; Command = $Command; Impact = $Impact; Run = $Run; RequiresAdmin = [bool]$Admin; DropsConnection = [bool]$Drops; Reversal = $Reversal; Backup = $Backup }
}

function P {
    param([string]$Id, [object[]]$Checks, [hashtable]$Actions = @{})
    if ($script:FelixProcedures.ContainsKey($Id)) { throw "Procedimento duplicado: $Id" }
    Register-FelixProcedure -Id $Id -Actions $Actions -Diagnose { throw 'Usa verificacoes' }
    $script:FelixProcedures[$Id].Checks = $Checks
}

function Invoke-FelixChecks {
    param($Ctx, $Checks)
    $tests = @(); $findings = @(); $n = 0
    foreach ($check in $Checks) {
        $n++
        if ($Ctx.Simulation) { $r = Unk 'consulta real nao executada em modo simulacao' }
        else {
            try { $ErrorActionPreference = 'Stop'; $r = @(& $check.Test $Ctx) | Select-Object -Last 1; if (-not $r.s) { $r = Unk 'sem resultado' } }
            catch { $r = Unk $_.Exception.Message }
        }
        $tests += New-FelixTest "V$n" $check.Name $r.s (Cut $r.d)
        if ($r.s -eq 'FALHA') { $findings += New-FelixFinding 'PROVAVEL' "$($check.Name): falhou" $r.d $check.Fix $check.Guide }
        elseif ($r.s -eq 'ALERTA') { $findings += New-FelixFinding 'HIPOTESE' "$($check.Name): requer atencao" (Cut $r.d) $check.Fix $check.Guide }
        elseif ($r.s -eq 'INCONCLUSIVO') { $findings += New-FelixFinding 'INCONCLUSIVO' "$($check.Name): nao foi possivel verificar" $r.d @() 'Conferir privilegios e disponibilidade do comando.' }
    }
    @{ Tests = $tests; Findings = $findings }
}

# Verificacoes e acoes usadas por mais de uma categoria
function PendingCheck { C 'Reinicializacao pendente' { $k = @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending','HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'); $null = Get-Item 'HKLM:\SOFTWARE'; if ($k | Where-Object { Test-Path $_ }) { Warn 'sim' } else { Ok 'nao detectada (Windows Update/CBS)' } } 'Reiniciar em horario combinado.' }
function DiskCheck { C 'Espaco livre no disco do sistema' { $d = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$env:SystemDrive'"; $pct = [int](100 * $d.FreeSpace / $d.Size); $m = "$pct% livre ($([int]($d.FreeSpace/1GB)) GB)"; if ($pct -lt 10) { Fail $m } elseif ($pct -lt 20) { Warn $m } else { Ok $m } } 'Liberar espaco sem apagar arquivos do usuario.' @('temp') }
function New-FelixTempAction { A 'Limpar temporarios do usuario com mais de 7 dias' 'R2' 'Remove-Item %TEMP% (arquivos > 7 dias)' 'Exclusao definitiva. Arquivos em uso sao ignorados.' -Run {
    $limit = (Get-Date).AddDays(-7); $n = 0
    foreach ($f in Get-ChildItem -LiteralPath ([IO.Path]::GetTempPath()) -File -Recurse -Force -Attributes !ReparsePoint -ErrorAction SilentlyContinue) { if ($f.LastWriteTime -lt $limit) { try { Remove-Item -LiteralPath $f.FullName -ErrorAction Stop; $n++ } catch { Write-Verbose $_ } } }
    "$n arquivo(s) removido(s)." } }
function MemCheck { C 'Memoria em uso' { $o = Get-CimInstance Win32_OperatingSystem; $u = [int](100 - 100 * $o.FreePhysicalMemory / $o.TotalVisibleMemorySize); if ($u -gt 90) { Fail "$u%" } elseif ($u -gt 80) { Warn "$u%" } else { Ok "$u%" } } 'Fechar programas com o usuario; avaliar mais RAM.' }
function TimeCheck { C 'Diferenca de horario para o dominio' { $r = Native w32tm.exe @('/stripchart',"/computer:$(Domain)",'/samples:1','/dataonly'); if ($r.Text -match '([+-]\d+[\.,]\d+)s') { $s = [math]::Abs([double]($Matches[1] -replace ',', '.')); if ($s -gt 300) { Fail "${s}s" } else { Ok "${s}s" } } else { Unk $r.Text } } 'Kerberos falha acima de 5 minutos.' @('time') }
function New-FelixTimeAction { A 'Ressincronizar horario' 'R1' 'w32tm /resync' 'Ajusta o relogio.' -Admin -Run { $r = Native w32tm.exe @('/resync'); if ($r.Code) { throw $r.Text }; $r.Text } }

# Unica camada que toca o sistema operacional. Os testes a substituem por cenarios simulados.
function New-FelixNetworkProbe {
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

# Adaptadores fisicos + virtuais que possuem gateway (VPN, por exemplo)
function Get-FelixAdapters { param($Ctx) @(& $Ctx.Probe.GetAdapters | Where-Object { $_.Physical -or $_.Gateway }) }

# Adaptador principal: conectado, de preferencia com gateway
function Get-FelixPrimary {
    param($Adapters)
    $up = @($Adapters | Where-Object { $_.Status -eq 'Up' })
    $gw = @($up | Where-Object { $_.Gateway })
    if ($gw.Count) { return $gw[0] }
    if ($up.Count) { return $up[0] }
    return $null
}

function Test-FelixApipa { param([string]$Ip) return $Ip -like '169.254.*' }

# Acoes reutilizadas. O alvo e recalculado na hora da execucao.
function New-FelixRenewAction {
    @{ Title = 'Renovar endereco DHCP'; Level = 'R2'; RequiresAdmin = $true; DropsConnection = $true
       Impact = 'A conexao pode cair por alguns segundos.'; Command = 'ipconfig /renew "<adaptador>"'
       Run = {
           param($Ctx)
           $a = Get-FelixPrimary (Get-FelixAdapters $Ctx)
           if (-not $a) { throw 'Nenhum adaptador conectado.' }
           if (-not $a.Dhcp) { throw 'O adaptador usa IP fixo; nada a renovar.' }
           & $Ctx.Probe.RenewDhcp $a.Name
       } }
}
function New-FelixRestartAction {
    @{ Title = 'Reiniciar adaptador de rede'; Level = 'R2'; RequiresAdmin = $true; DropsConnection = $true
       Impact = 'A rede fica indisponivel por cerca de 10 segundos; sessoes abertas podem cair.'; Command = 'Restart-NetAdapter -Name "<adaptador>"'
       Run = {
           param($Ctx)
           $a = Get-FelixPrimary (Get-FelixAdapters $Ctx)
           if (-not $a) { throw 'Nenhum adaptador conectado.' }
           & $Ctx.Probe.RestartAdapter $a.Name
       } }
}
function New-FelixFlushAction {
    @{ Title = 'Limpar cache DNS'; Level = 'R1'; RequiresAdmin = $true
       Impact = 'Nomes serao consultados novamente.'; Command = 'Clear-DnsClientCache'
       Run = { param($Ctx) & $Ctx.Probe.FlushDns } }
}

function AccountInfo { param($Ctx) $u = NeedText $Ctx; if ($u -notmatch '^[A-Za-z0-9._ -]{1,64}$') { throw 'Nome de usuario invalido.' }
    if (Get-Command Get-ADUser -ErrorAction SilentlyContinue) { $a = Get-ADUser -Identity $u -Properties Enabled,LockedOut,PasswordExpired; return @{ Source = 'AD'; Enabled = $a.Enabled; Locked = $a.LockedOut; Expired = $a.PasswordExpired } }
    $l = Get-LocalUser -Name $u; @{ Source = 'conta local'; Enabled = $l.Enabled; Locked = $null; Expired = $null } }
P 'ACC-001' @( (C 'Usuario conectado' { $r = Native whoami.exe @(); Ok $r.Text }) )
P 'ACC-002' @( (C 'Conta habilitada' { param($x) $a = AccountInfo $x; if ($a.Enabled) { Ok "habilitada ($($a.Source))" } else { Fail "desabilitada ($($a.Source))" } } 'Reativacao exige autorizacao do responsavel.') )
P 'ACC-003' @( (C 'Conta bloqueada' { param($x) $a = AccountInfo $x; if ($null -eq $a.Locked) { return Unk 'instale o modulo ActiveDirectory (RSAT) para consultar bloqueio' }; if ($a.Locked) { Fail 'bloqueada' } else { Ok 'nao bloqueada' } } 'Validar identidade antes de desbloquear no AD; procurar senha antiga salva.') )
P 'ACC-004' @( (C 'Perfil temporario' { if ($env:USERPROFILE -match '\\TEMP(\.|$)') { Fail $env:USERPROFILE } else { Ok $env:USERPROFILE } } 'Nao apagar o perfil; fazer backup e escalar.'), (C 'Eventos de perfil' { EventResult (Events -Log 'Application' -Level 2,3 -Days 7 -Provider 'Microsoft-Windows-User Profiles Service') 'perfil' }) )
P 'ACC-005' @( (C 'Permissoes NTFS do caminho' { param($x) $acl = Get-Acl -LiteralPath (NeedText $x); Ok (($acl.Access | ForEach-Object { "$($_.IdentityReference): $($_.FileSystemRights) $($_.AccessControlType)" }) -join '; ') } 'Alteracoes de permissao exigem o dono da pasta.') )
P 'ACC-006' @( (C 'Acesso ao compartilhamento' { param($x) $p = NeedText $x; if (Test-Path -LiteralPath $p) { Ok "$p acessivel" } else { Fail "$p inacessivel para este usuario" } } 'Conferir grupo de acesso no AD.'), (C 'Compartilhamentos locais' { Ok ((Get-SmbShare | ForEach-Object Name) -join ', ') }) )
P 'ACC-007' @( (C 'Unidades mapeadas' { $m = @(Get-SmbMapping); if (-not $m.Count) { return Warn 'nenhuma nesta sessao (sessao elevada nao ve as do usuario)' }; $s = ($m | ForEach-Object { "$($_.LocalPath) $($_.RemotePath) $($_.Status)" }) -join '; '; if ($m | Where-Object { [string]$_.Status -ne 'OK' }) { Fail $s } else { Ok $s } } 'Abrir a unidade para reconectar; conferir VPN.') )
P 'ACC-008' @( (C 'Credenciais salvas (somente destinos)' { $r = Native cmdkey.exe @('/list'); $t = @(($r.Text -split ' / ') | Where-Object { $_ -match 'Target|Destino' }); Ok "$($t.Count): $($t -join '; ')" } 'Remover credencial antiga pelo Gerenciador de Credenciais.'), (TimeCheck) ) @{ time = (New-FelixTimeAction) }

function DomainCheck { C 'Ingresso no dominio' { $cs = Get-CimInstance Win32_ComputerSystem; if ($cs.PartOfDomain) { Ok $cs.Domain } else { Fail "fora do dominio (grupo $($cs.Domain))" } } 'O ingresso exige autorizacao especifica.' }
function DcCheck { C 'Localizar controlador de dominio' { $r = Native nltest.exe @("/dsgetdc:$(Domain)"); if ($r.Code) { Fail $r.Text } else { Ok $r.Text } } 'Verificar DNS, rede e VPN.' }
function DnsAdCheck { C 'Registro SRV do dominio' { $d = Domain; try { $r = @(Resolve-DnsName "_ldap._tcp.dc._msdcs.$d" -Type SRV | Where-Object NameTarget); Ok ($r.NameTarget -join ', ') } catch [System.ComponentModel.Win32Exception] { Fail $_.Exception.Message } } 'O computador deve usar o DNS do dominio.' }
function ScCheck { C 'Canal seguro' { $null = Domain; if (Test-ComputerSecureChannel) { Ok 'integro' } else { Fail 'quebrado' } } 'Reparar exige credencial autorizada.' @('repair') }
function GpCheck { C 'Erros de diretiva de grupo' { EventResult (Events -Level 1,2 -Days 2 -Provider 'Microsoft-Windows-GroupPolicy') 'GroupPolicy' } '' @('gp') }
function New-FelixGpAction { A 'Atualizar politicas de grupo' 'R1' 'gpupdate /force' 'Reaplica politicas.' -Run { $r = Native gpupdate.exe @('/force'); if ($r.Code) { throw $r.Text }; 'gpupdate concluido.' } }
function New-FelixScAction { A 'Reparar canal seguro' 'R3' 'Test-ComputerSecureChannel -Repair -Credential <solicitada>' 'Redefine a senha da conta do computador.' -Admin -Reversal 'Se falhar, N2 redefine a conta no AD e reingressa (exige senha de administrador local)' -Run { $c = Get-Credential -Message 'Conta autorizada do dominio'; if (-not (Test-ComputerSecureChannel -Repair -Credential $c)) { throw 'reparo falhou' }; 'Canal reparado.' } }
P 'AD-001' @( (DomainCheck) )
P 'AD-002' @( (DcCheck), (C 'Portas do controlador' { param($x) $d = Domain; $bad = @(88,389,445 | Where-Object { -not (& $x.Probe.TestTcp $d $_) }); if ($bad.Count) { Fail "fechadas: $($bad -join ',')" } else { Ok '88, 389, 445' } } 'Verificar firewall e VPN.') )
P 'AD-003' @( (DnsAdCheck) )
P 'AD-004' @( (TimeCheck), (C 'Servico de horario' { ServiceResult W32Time }) ) @{ time = (New-FelixTimeAction) }
P 'AD-005' @( (DomainCheck), (DcCheck), (ScCheck) ) @{ repair = (New-FelixScAction) }
P 'AD-006' @( (DcCheck), (TimeCheck), (ScCheck) ) @{ time = (New-FelixTimeAction); repair = (New-FelixScAction) }
P 'AD-007' @( (C 'Resultado das politicas' { $r = Native gpresult.exe @('/r','/scope','user'); if ($r.Code) { Fail $r.Text } else { Ok $r.Text } }), (GpCheck), (DcCheck) ) @{ gp = (New-FelixGpAction) }
P 'AD-008' @( (DcCheck), (GpCheck), (C 'Aplicacao das politicas' { $null = Domain; Warn 'Atualize as politicas se houve mudanca recente' } '' @('gp')) ) @{ gp = (New-FelixGpAction) }
P 'AD-009' @( (C 'SYSVOL' { $d = Domain; if (Test-Path "\\$d\SYSVOL") { Ok 'acessivel' } else { Fail 'inacessivel' } } 'Verificar DNS, SMB e autenticacao.'), (C 'NETLOGON' { $d = Domain; if (Test-Path "\\$d\NETLOGON") { Ok 'acessivel' } else { Fail 'inacessivel' } }) )
P 'AD-010' @( (TimeCheck), (ScCheck), (C 'Tickets Kerberos' { $r = Native klist.exe @(); if ($r.Text -match 'krbtgt') { Ok 'ticket presente' } else { Warn 'sem TGT (logon em cache?)' } } 'Sair e entrar novamente conectado a rede.') ) @{ time = (New-FelixTimeAction); repair = (New-FelixScAction) }
P 'AD-011' @( (C 'Grupos do usuario conectado' { $r = Native whoami.exe @('/groups','/fo','csv','/nh'); Ok ((($r.Text -split ' / ') | ForEach-Object { ($_ -split '","')[0].Trim('"') }) -join '; ') }) )
P 'AD-012' @( (C 'Edicao do Windows' { $o = Get-CimInstance Win32_OperatingSystem; if ($o.Caption -match 'Home') { Fail "$($o.Caption) nao ingressa em dominio" } else { Ok $o.Caption } }), (C 'Resolver dominio informado' { param($x) $h = NeedTarget $x; if (@(& $x.Probe.Resolve $h).Count) { Ok "$h resolve" } else { Fail "$h nao resolve" } } 'Ajustar o DNS antes do ingresso.'), (C 'Porta LDAP do dominio' { param($x) $h = NeedTarget $x; if (& $x.Probe.TestTcp $h 389) { Ok '389 aberta' } else { Fail '389 fechada' } }) )

function PnpCheck { param([string]$Name, [string[]]$Class, [string]$Guide) C $Name ([scriptblock]::Create("`$d = @(Get-PnpDevice -PresentOnly | Where-Object { @('$($Class -join "','")') -contains `$_.Class }); if (-not `$d.Count) { return Fail 'nenhum dispositivo detectado' }; `$b = @(`$d | Where-Object Status -ne 'OK'); if (`$b.Count) { Fail ((`$b.FriendlyName) -join ', ') } else { Ok ((`$d.FriendlyName | Select-Object -Unique) -join ', ') }")) $Guide }
P 'HW-001' @( (C 'Equipamento' { $c = Get-CimInstance Win32_ComputerSystem; $b = Get-CimInstance Win32_BIOS; Ok "$($c.Manufacturer) $($c.Model), serie $($b.SerialNumber), RAM $([math]::Round($c.TotalPhysicalMemory/1GB,1)) GB" }), (C 'Processador' { Ok (Get-CimInstance Win32_Processor).Name }), (C 'Discos' { Ok ((Get-CimInstance Win32_DiskDrive | ForEach-Object { "$($_.Model) $([int]($_.Size/1GB))GB" }) -join '; ') }), (C 'Video' { Ok ((Get-CimInstance Win32_VideoController).Name -join '; ') }) )
P 'HW-002' @( (C 'Dispositivos com erro' { $d = @(Get-PnpDevice -PresentOnly | Where-Object Status -eq 'Error'); if ($d.Count) { Fail (($d | ForEach-Object { "$($_.FriendlyName) [$($_.Problem)]" }) -join '; ') } else { Ok 'nenhum' } } 'Instalar o driver do fabricante.') )
P 'HW-003' @( (PnpCheck 'Dispositivos USB' 'USB' 'Trocar porta e cabo; testar em outro computador.') )
P 'HW-004' @( (PnpCheck 'Monitores' 'Monitor' 'Conferir cabo, entrada do monitor e Win+P.'), (PnpCheck 'Adaptadores de video' 'Display' 'Atualizar o driver homologado.') )
P 'HW-005' @( (C 'Servico de audio' { ServiceResult Audiosrv } '' @('audio')), (PnpCheck 'Dispositivos de audio' @('MEDIA','AudioEndpoint') 'Conferir saida padrao, volume e conexao.') ) @{ audio = (A 'Reiniciar o audio do Windows' 'R2' 'Restart-Service Audiosrv -Force' 'Interrompe o som e chamadas em andamento.' -Admin -Run { Restart-Service Audiosrv -Force -ErrorAction Stop; 'Reiniciado.' }) }
P 'HW-006' @( (PnpCheck 'Teclado' 'Keyboard' 'Trocar porta, pilhas ou receptor.'), (PnpCheck 'Mouse' 'Mouse' 'Trocar porta, pilhas ou receptor.') )
P 'HW-007' @( (PnpCheck 'Camera' @('Camera','Image') 'Conferir tampa, tecla de privacidade e permissao em Privacidade > Camera.') )
P 'HW-008' @( (C 'Modulos de memoria' { Ok ((Get-CimInstance Win32_PhysicalMemory | ForEach-Object { "$($_.DeviceLocator) $([int]($_.Capacity/1GB))GB $($_.Speed)MHz" }) -join '; ') }), (C 'Diagnostico de memoria anterior' { EventResult (Events -Level 1,2,3 -Days 30 -Provider 'Microsoft-Windows-MemoryDiagnostics-Results') 'erro de memoria' } 'Agendar mdsched.exe com o usuario.'), (MemCheck) )
P 'HW-009' @( (C 'Saude reportada dos discos' { $d = @(Get-PhysicalDisk); $m = ($d | ForEach-Object { "$($_.FriendlyName) $($_.HealthStatus)/$($_.OperationalStatus)" }) -join '; '; if ($d | Where-Object HealthStatus -ne 'Healthy') { Fail $m } else { Ok $m } } 'Backup e escalonamento. Healthy nao garante disco sem defeito.'), (C 'Erros de disco' { EventResult (Events -Level 1,2,3 -Days 14 -Provider 'disk') 'disco' }) )
P 'HW-010' @( (C 'Bateria' { $b = @(Get-CimInstance Win32_Battery); if (-not $b.Count) { Ok 'sem bateria (desktop) ou nao detectada' } else { $p = $b[0].EstimatedChargeRemaining; if ($p -lt 20) { Warn "$p%" } else { Ok "$p%" } } } 'Gerar powercfg /batteryreport para avaliar desgaste.'), (C 'Plano de energia' { Ok (Native powercfg.exe @('/getactivescheme')).Text }) )

Register-FelixProcedure -Id 'NET-001' -Diagnose {
    param($Ctx)
    $all = Get-FelixAdapters $Ctx
    $phys = @($all | Where-Object { $_.Physical })
    $up = @($phys | Where-Object { $_.Status -eq 'Up' })
    $off = @($phys | Where-Object { $_.Status -eq 'Disabled' })
    $tests = @(); $findings = @()
    if (-not $phys.Count) {
        return @{ Tests = @(New-FelixTest 'ADAPTADOR' 'Adaptadores fisicos' 'FALHA' 'Nenhum detectado')
            Findings = @(New-FelixFinding 'PROVAVEL' 'Driver ausente, adaptador desativado no firmware ou falha de hardware' 'O Windows nao listou adaptador fisico' @() 'Verificar Gerenciador de Dispositivos e BIOS/UEFI.') }
    }
    foreach ($a in $phys) {
        $st = if ($a.Status -eq 'Up') { 'OK' } else { 'ALERTA' }
        $tests += New-FelixTest "ADP-$($a.Name)" "Adaptador $($a.Name)" $st "$($a.Status) | $($a.LinkSpeed) | $($a.Description)"
    }
    if ($up.Count) { $tests += New-FelixTest 'ADAPTADOR' 'Algum adaptador conectado' 'OK' "$($up.Count) conectado(s)" }
    else {
        $tests += New-FelixTest 'ADAPTADOR' 'Algum adaptador conectado' 'FALHA' 'Nenhum conectado'
        if ($off.Count) { $findings += New-FelixFinding 'CONFIRMADO' "Adaptador desabilitado: $($off[0].Name)" 'Estado Disabled e nenhum outro adaptador conectado' @('enable') 'Confirmar se nao foi desabilitado por politica.' }
        else { $findings += New-FelixFinding 'HIPOTESE' 'Cabo desconectado, Wi-Fi nao associado ou porta do switch sem link' 'Adaptadores habilitados, porem sem conexao' @() 'Conferir cabo, porta, chave/modo aviao e rede Wi-Fi.' }
    }
    @{ Tests = $tests; Findings = $findings }
} -Actions @{
    enable = @{ Title = 'Habilitar adaptador desabilitado'; Level = 'R2'; RequiresAdmin = $true
        Impact = 'Ativa uma interface de rede no computador.'; Command = 'Enable-NetAdapter -Name "<adaptador>"'
        Run = {
            param($Ctx)
            $a = @(Get-FelixAdapters $Ctx | Where-Object { $_.Physical -and $_.Status -eq 'Disabled' }) | Select-Object -First 1
            if (-not $a) { throw 'Nao ha adaptador desabilitado.' }
            & $Ctx.Probe.EnableAdapter $a.Name
        } }
}

Register-FelixProcedure -Id 'NET-002' -Diagnose {
    param($Ctx)
    $a = Get-FelixPrimary (Get-FelixAdapters $Ctx)
    if (-not $a) { return @{ Tests = @(New-FelixTest 'LINK' 'Conexao' 'FALHA' 'Nenhum adaptador conectado')
        Findings = @(New-FelixFinding 'CONFIRMADO' 'Sem adaptador conectado' 'Nenhuma interface Up' @() 'Executar NET-001.') } }
    $tests = @(); $findings = @()
    $mode = if ($a.Dhcp) { 'DHCP' } else { 'IP fixo' }
    if (-not $a.IPv4) {
        $tests += New-FelixTest 'IP' 'Endereco IPv4' 'FALHA' 'Ausente'
        $findings += New-FelixFinding 'CONFIRMADO' 'Adaptador conectado sem IPv4' "Interface $($a.Name) ($mode)" @('renew','restart')
    } elseif (Test-FelixApipa $a.IPv4) {
        $tests += New-FelixTest 'IP' 'Endereco IPv4' 'FALHA' "$($a.IPv4) (APIPA)"
        $findings += New-FelixFinding 'CONFIRMADO' 'Computador nao obteve endereco valido (APIPA)' "IP $($a.IPv4)" @('renew','restart') 'Se persistir, verificar servidor DHCP, escopo esgotado e VLAN.'
    } else { $tests += New-FelixTest 'IP' 'Endereco IPv4' 'OK' "$($a.IPv4)/$($a.Prefix) ($mode)" }
    if ($a.Gateway) { $tests += New-FelixTest 'GW' 'Gateway configurado' 'OK' $a.Gateway }
    else {
        $tests += New-FelixTest 'GW' 'Gateway configurado' 'FALHA' 'Ausente'
        $act = if ($a.Dhcp) { @('renew') } else { @() }
        $findings += New-FelixFinding 'PROVAVEL' 'Sem gateway padrao' "Interface $($a.Name) ($mode)" $act 'Comparar com a configuracao de um computador da mesma rede.'
    }
    if (@($a.Dns).Count) { $tests += New-FelixTest 'DNSCFG' 'DNS configurado' 'OK' (@($a.Dns) -join ', ') }
    else { $tests += New-FelixTest 'DNSCFG' 'DNS configurado' 'FALHA' 'Nenhum'; $findings += New-FelixFinding 'CONFIRMADO' 'Nenhum servidor DNS configurado' "Interface $($a.Name)" @() 'Executar NET-004.' }
    @{ Tests = $tests; Findings = $findings }
} -Actions @{ renew = (New-FelixRenewAction); restart = (New-FelixRestartAction) }

Register-FelixProcedure -Id 'NET-003' -Diagnose {
    param($Ctx)
    $a = Get-FelixPrimary (Get-FelixAdapters $Ctx)
    if (-not $a -or -not $a.Gateway) { return @{ Tests = @(New-FelixTest 'GW' 'Gateway configurado' 'FALHA' 'Nenhum gateway')
        Findings = @(New-FelixFinding 'CONFIRMADO' 'Nao ha gateway para testar' 'Sem interface conectada com rota padrao' @() 'Executar NET-001 e NET-002.') } }
    $tests = @(New-FelixTest 'GW' 'Gateway configurado' 'OK' $a.Gateway); $findings = @()
    if (& $Ctx.Probe.Ping $a.Gateway) {
        $tests += New-FelixTest 'GWPING' 'Ping no gateway' 'OK' 'Respondeu'
    } else {
        $beyond = [bool](@($Ctx.Settings.externalIps | Where-Object { & $Ctx.Probe.TestTcp $_ 443 }).Count)
        if ($beyond) {
            $tests += New-FelixTest 'GWPING' 'Ping no gateway' 'ALERTA' 'Sem resposta, mas ha trafego alem dele'
            $findings += New-FelixFinding 'HIPOTESE' 'Gateway apenas bloqueia ICMP' 'Conexao TCP externa funcionou' @() 'Nenhuma correcao necessaria com base neste teste.'
        } else {
            $tests += New-FelixTest 'GWPING' 'Ping no gateway' 'FALHA' 'Sem resposta e sem trafego externo'
            $acts = if ($a.Dhcp) { @('renew','restart') } else { @('restart') }
            $findings += New-FelixFinding 'PROVAVEL' 'Gateway inacessivel' "Sem resposta de $($a.Gateway)" $acts 'Verificar se outros computadores da rede tem o mesmo problema (se sim, escalar).'
        }
    }
    @{ Tests = $tests; Findings = $findings }
} -Actions @{ renew = (New-FelixRenewAction); restart = (New-FelixRestartAction) }

Register-FelixProcedure -Id 'NET-004' -Diagnose {
    param($Ctx)
    $a = Get-FelixPrimary (Get-FelixAdapters $Ctx)
    if (-not $a) { return @{ Tests = @(New-FelixTest 'LINK' 'Conexao' 'FALHA' 'Nenhum adaptador conectado')
        Findings = @(New-FelixFinding 'CONFIRMADO' 'Sem conexao de rede' 'Nenhuma interface Up' @() 'Executar NET-001.') } }
    $tests = @(); $findings = @()
    $names = @($Ctx.Settings.internalNames) + @($Ctx.Settings.externalNames)
    if ($Ctx.Params.TargetHost -and $Ctx.Params.TargetHost -notmatch '^[\d.]+$') { $names += $Ctx.Params.TargetHost }
    $names = @($names | Where-Object { $_ } | Select-Object -Unique)
    $failed = @()
    foreach ($n in $names) {
        $ips = @(& $Ctx.Probe.Resolve $n)
        if ($ips.Count) { $tests += New-FelixTest "DNS-$n" "Resolver $n" 'OK' ($ips -join ', ') }
        else { $failed += $n; $tests += New-FelixTest "DNS-$n" "Resolver $n" 'FALHA' 'Sem resposta' }
    }
    $dns = @($a.Dns) -join ', '
    if ($failed.Count -and $failed.Count -eq $names.Count) {
        $acts = @('flush'); if ($a.Dhcp) { $acts += 'autodns' }
        $findings += New-FelixFinding 'PROVAVEL' 'Falha de resolucao DNS' "Nenhum nome resolvido usando: $dns" $acts 'Comparar os DNS com os oficiais da empresa antes de alterar.'
    } elseif ($failed.Count) {
        $findings += New-FelixFinding 'HIPOTESE' "Falha apenas em: $($failed -join ', ')" "Outros nomes resolveram usando: $dns" @('flush') 'Nome incorreto, registro ausente ou DNS sem a zona interna (verificar VPN).'
    }
    @{ Tests = $tests; Findings = $findings }
} -Actions @{
    flush = (New-FelixFlushAction)
    autodns = @{ Title = 'Voltar DNS para automatico (DHCP)'; Level = 'R3'; RequiresAdmin = $true; DropsConnection = $true
        Impact = 'Substitui os DNS definidos manualmente. Em rede de dominio, DNS errado impede logon e acesso.'
        Command = 'Set-DnsClientServerAddress -InterfaceIndex <n> -ResetServerAddresses'
        Reversal = 'Set-DnsClientServerAddress com os enderecos registrados antes da alteracao'
        Backup = { param($Ctx) $a = Get-FelixPrimary (Get-FelixAdapters $Ctx); "Interface $($a.Index): DNS $(@($a.Dns) -join ',')" }
        Run = {
            param($Ctx)
            $a = Get-FelixPrimary (Get-FelixAdapters $Ctx)
            if (-not $a -or -not $a.Dhcp) { throw 'Somente permitido em adaptador com DHCP.' }
            & $Ctx.Probe.ResetDns $a.Index
        } }
}

Register-FelixProcedure -Id 'NET-005' -Diagnose {
    param($Ctx)
    $a = Get-FelixPrimary (Get-FelixAdapters $Ctx)
    if (-not $a) { return @{ Tests = @(New-FelixTest 'LINK' 'Conexao' 'FALHA' 'Nenhum adaptador conectado')
        Findings = @(New-FelixFinding 'CONFIRMADO' 'Sem conexao de rede' 'Nenhuma interface Up' @() 'Executar NET-001.') } }
    $tests = @(New-FelixTest 'LINK' 'Conexao' 'OK' $a.Name); $findings = @()

    $validIp = $a.IPv4 -and -not (Test-FelixApipa $a.IPv4)
    if ($validIp) { $tests += New-FelixTest 'IP' 'Endereco IPv4' 'OK' $a.IPv4 }
    else {
        $tests += New-FelixTest 'IP' 'Endereco IPv4' 'FALHA' "$(if ($a.IPv4) { $a.IPv4 } else { 'ausente' })"
        $findings += New-FelixFinding 'CONFIRMADO' 'Sem endereco IP valido' 'IPv4 ausente ou APIPA' @('renew','restart')
    }
    $gwOk = $false
    if ($a.Gateway) { $gwOk = [bool](& $Ctx.Probe.Ping $a.Gateway) }
    $tests += New-FelixTest 'GW' 'Gateway' $(if ($gwOk) { 'OK' } else { 'ALERTA' }) "$(if ($a.Gateway) { $a.Gateway } else { 'ausente' })$(if (-not $gwOk) { ' sem resposta' })"

    $tcp = [bool](@($Ctx.Settings.externalIps | Where-Object { & $Ctx.Probe.TestTcp $_ 443 }).Count)
    $dnsOk = [bool](@($Ctx.Settings.externalNames | Where-Object { @(& $Ctx.Probe.Resolve $_).Count }).Count)
    $web = [bool](@($Ctx.Settings.externalNames | Where-Object { & $Ctx.Probe.TestTcp $_ 443 }).Count)
    $proxy = & $Ctx.Probe.GetProxy
    $hasProxy = $proxy.Enabled -or $proxy.Pac
    $tests += New-FelixTest 'TCPIP' 'TCP 443 por IP externo' $(if ($tcp) { 'OK' } elseif ($hasProxy) { 'INCONCLUSIVO' } else { 'FALHA' }) "$(if ($tcp) { 'conectou' } else { 'nao conectou' })"
    $tests += New-FelixTest 'DNS' 'Resolucao de nomes externos' $(if ($dnsOk) { 'OK' } elseif ($hasProxy) { 'INCONCLUSIVO' } else { 'FALHA' }) "$(if ($dnsOk) { 'resolveu' } else { 'nao resolveu' })"
    $tests += New-FelixTest 'WEB' 'HTTPS direto por nome (porta 443)' $(if ($web) { 'OK' } elseif ($hasProxy) { 'INCONCLUSIVO' } else { 'FALHA' }) "$(if ($web) { 'conectou' } else { 'nao conectou' })"
    $tests += New-FelixTest 'PROXY' 'Proxy do usuario' $(if ($hasProxy) { 'ALERTA' } else { 'OK' }) $(if ($hasProxy) { "ativo: $($proxy.Server) $($proxy.Pac)" } else { 'nao configurado' })

    if ($hasProxy -and -not $web) {
        $findings += New-FelixFinding 'HIPOTESE' 'O acesso pode depender do proxy (nao testado atraves dele)' 'Proxy ativo e sem conexao direta' @() 'Conferir se o proxy e o padrao da empresa e testar no navegador.'
    } elseif ($validIp -and -not $tcp -and -not $web) {
        $acts = @(); if ($a.Dhcp) { $acts += 'renew' }; $acts += 'restart'
        $text = if ($gwOk) { 'Rede local responde, mas a saida para a internet falha (firewall, link ou provedor)' } else { 'Sem saida: gateway e destinos externos sem resposta' }
        if ($gwOk) { $findings += New-FelixFinding 'PROVAVEL' $text 'Gateway OK e TCP externo falhou' @() 'Verificar se outros computadores tem a falha e escalar ao N2.' }
        else { $findings += New-FelixFinding 'PROVAVEL' $text 'Ping ao gateway e TCP externo falharam' $acts }
    } elseif ($tcp -and -not $dnsOk) {
        $findings += New-FelixFinding 'PROVAVEL' 'Ha conectividade, mas o DNS nao resolve' 'TCP por IP funcionou e nomes falharam' @('flush') 'Executar NET-004.'
    }

    if ($Ctx.Params.TargetHost) {
        $h = $Ctx.Params.TargetHost; $port = $Ctx.Params.TargetPort
        $resolved = $h -match '^[\d.]+$' -or [bool](@(& $Ctx.Probe.Resolve $h).Count)
        $open = $resolved -and (& $Ctx.Probe.TestTcp $h $port)
        $tests += New-FelixTest 'ALVO' "Sistema ${h}:$port" $(if ($open) { 'OK' } else { 'FALHA' }) $(if ($open) { 'porta acessivel' } elseif (-not $resolved) { 'nome nao resolve' } else { 'porta inacessivel' })
        if (-not $resolved) { $findings += New-FelixFinding 'CONFIRMADO' "O nome $h nao resolve neste computador" 'Consulta DNS sem resposta' @('flush') 'Verificar o nome, a VPN e executar NET-004.' }
        elseif (-not $open) { $findings += New-FelixFinding 'HIPOTESE' 'Servico parado, firewall, rota ou VPN impedindo o acesso' "TCP ${h}:$port falhou" @() 'Testar de outro computador. Se falhar tambem, escalar.' }
    }
    @{ Tests = $tests; Findings = $findings }
} -Actions @{ flush = (New-FelixFlushAction); renew = (New-FelixRenewAction); restart = (New-FelixRestartAction) }

P 'NET-006' @( (C 'Porta TCP do sistema' { param($x) $h = NeedTarget $x; if (& $x.Probe.TestTcp $h $x.Params.TargetPort) { Ok "${h}:$($x.Params.TargetPort) aberta" } else { Fail "${h}:$($x.Params.TargetPort) inacessivel" } } 'Testar de outro computador; verificar servico e firewall.') )
P 'NET-007' @( (C 'Latencia e perda (20 pings)' { param($x) $h = $x.Params.TargetHost; if (-not $h) { $h = $x.Settings.externalIps[0] }
    $p = New-Object Net.NetworkInformation.Ping; $t = @(); foreach ($i in 1..20) { $r = $p.Send($h, 1000); if ($r.Status -eq 'Success') { $t += $r.RoundtripTime } }
    $loss = (20 - $t.Count) * 5
    if (-not $t.Count) { return Unk "$h nao respondeu (ICMP pode estar bloqueado)" }
    $avg = [int]($t | Measure-Object -Average).Average; $msg = "$h media ${avg}ms, perda $loss%"
    if ($loss -gt 5 -or $avg -gt 150) { Warn $msg } else { Ok $msg } } 'Comparar cabo x Wi-Fi e testar o gateway.') )
P 'NET-008' @( (C 'Rota padrao' { $r = @(Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction Stop); $d = ($r | ForEach-Object { "$($_.NextHop) via $($_.InterfaceAlias) m$($_.RouteMetric)" }) -join '; '; if ($r.Count -gt 1) { Warn "multiplas: $d" } else { Ok $d } } 'Multiplas rotas sao esperadas com VPN.') )
P 'NET-009' @( (C 'Proxy do usuario' { param($x) $p = & $x.Probe.GetProxy; if ($p.Enabled -or $p.Pac) { Warn "$($p.Server) $($p.Pac)" } else { Ok 'sem proxy' } } 'Comparar com o padrao da empresa. Nao alterar sem confirmar.'),
    (C 'Proxy WinHTTP' { $r = Native netsh.exe @('winhttp','show','proxy'); Ok $r.Text }) )
P 'NET-010' @( (C 'Sinal e interface Wi-Fi' { $r = Native netsh.exe @('wlan','show','interfaces'); if ($r.Code) { return Fail $r.Text }; if ($r.Text -match ':\s*(\d+)%') { if ([int]$Matches[1] -lt 50) { return Warn "sinal $($Matches[1])%" }; return Ok "sinal $($Matches[1])%" }; Unk 'nenhuma rede Wi-Fi conectada' } 'Aproximar do ponto de acesso e verificar interferencia.'),
    (C 'Eventos de Wi-Fi' { EventResult (Events -Log 'Microsoft-Windows-WLAN-AutoConfig/Operational' -Level 2,3) 'WLAN' }) )
P 'NET-011' @( (C 'Endereco duplicado' { $d = @(Get-NetIPAddress -ErrorAction Stop | Where-Object { [string]$_.AddressState -eq 'Duplicate' }); if ($d.Count) { Fail ($d.IPAddress -join ', ') } else { Ok 'nenhum marcado como duplicado' } } 'Identificar o outro equipamento pelo MAC no switch/DHCP.'),
    (C 'Eventos de conflito' { EventResult (Events -Level @() -Days 7 -Id 4199) 'conflito de IP' } 'Escalar com o MAC informado no evento.') )
P 'NET-012' @( (C 'Concessao DHCP' { param($x) $a = Get-FelixPrimary (Get-FelixAdapters $x); if (-not $a) { return Fail 'sem adaptador conectado' }; if (-not $a.Dhcp) { return Ok 'IP fixo, DHCP nao se aplica' }; if (-not $a.IPv4 -or (Test-FelixApipa $a.IPv4)) { Fail "IP invalido: $($a.IPv4)" } else { Warn "IP $($a.IPv4). Renovar somente se necessario" } } '' @('renew')) ) @{ renew = (New-FelixRenewAction) }
P 'NET-013' @( (C 'Cache DNS' { $c = @(Get-DnsClientCache -ErrorAction Stop); Warn "$($c.Count) registros em cache. Limpar se houver endereco desatualizado" } '' @('flush')) ) @{ flush = (New-FelixFlushAction) }
P 'NET-014' @( (C 'Loopback TCP/IP' { $p = New-Object Net.NetworkInformation.Ping; if ($p.Send('127.0.0.1', 1000).Status -eq 'Success') { Ok '127.0.0.1 responde' } else { Fail 'loopback sem resposta' } } 'Resetar somente apos descartar cabo, IP, DHCP e DNS.' @('reset')),
    (C 'Servicos de rede' { $bad = @('Dhcp','Dnscache','nsi' | Where-Object { (Get-Service $_).Status -ne 'Running' }); if ($bad.Count) { Fail "parados: $($bad -join ', ')" } else { Ok 'em execucao' } } '' @('reset')) ) @{
    reset = (A 'Redefinir pilha TCP/IP (exige reiniciar)' 'R3' 'netsh int ip reset' 'Apaga ajustes de IP, inclusive IP fixo. Requer reinicializacao.' -Admin -Drops -Reversal 'netsh -f <arquivo de backup gerado>' `
        -Backup { param($x) $f = Join-Path $x.ReportPath "rede-backup-$($x.SessionId).txt"; New-Item -ItemType Directory $x.ReportPath -Force | Out-Null; $r = Native netsh.exe @('-c','interface','dump'); ($r.Text -replace ' / ', "`r`n") | Set-Content $f; $f } `
        -Run { $r = Native netsh.exe @('int','ip','reset'); "codigo $($r.Code). Reinicie o computador." }) }
P 'NET-015' @( (C 'Drivers de rede' { $a = @(Get-NetAdapter -Physical -ErrorAction Stop); Ok (($a | ForEach-Object { "$($_.Name): $($_.DriverVersion) ($($_.DriverDate))" }) -join '; ') }),
    (C 'Dispositivos de rede com erro' { $d = @(Get-PnpDevice -Class Net -PresentOnly | Where-Object { $_.Status -ne 'OK' }); if ($d.Count) { Fail ($d.FriendlyName -join ', ') } else { Ok 'nenhum' } } 'Reinstalar o driver homologado do fabricante.') )

P 'PERF-001' @( (C 'Uso total de CPU' { $v = [int](Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'").PercentProcessorTime; if ($v -gt 85) { Warn "$v% (amostra unica)" } else { Ok "$v%" } } 'Repetir o teste; nao encerrar processos sem autorizacao.'),
    (C 'Processos com mais tempo de CPU' { Ok ((Get-Process | Sort-Object CPU -Descending | Select-Object -First 5 | ForEach-Object { "$($_.Name) $([int]$_.CPU)s" }) -join '; ') }) )
P 'PERF-002' @( (MemCheck), (C 'Maiores consumidores de memoria' { Ok ((Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 5 | ForEach-Object { "$($_.Name) $([int]($_.WorkingSet64/1MB))MB" }) -join '; ') }) )
P 'PERF-003' @( (DiskCheck) ) @{ temp = (New-FelixTempAction) }
P 'PERF-004' @( (C 'Saude reportada dos discos' { $d = @(Get-PhysicalDisk); $b = @($d | Where-Object HealthStatus -ne 'Healthy'); $m = ($d | ForEach-Object { "$($_.FriendlyName) $($_.MediaType) $($_.HealthStatus)" }) -join '; '; if ($b.Count) { Fail $m } else { Ok $m } } 'Fazer backup e escalar para diagnostico do fabricante.'),
    (C 'Erros de disco' { EventResult (Events -Level 1,2,3 -Days 7 -Provider 'disk') 'disco' } 'Fazer backup e escalar.') )
P 'PERF-005' @( (C 'Programas na inicializacao' { $s = @(Get-CimInstance Win32_StartupCommand); $m = "$($s.Count): $($s.Name -join ', ')"; if ($s.Count -gt 10) { Warn $m } else { Ok $m } } 'Desativar pelo Gerenciador de Tarefas apos validar com o usuario.'),
    (C 'Eventos de boot lento' { EventResult (Events -Log 'Microsoft-Windows-Diagnostics-Performance/Operational' -Level 1,2 -Days 14 -Id 100) 'boot lento' }) )
P 'PERF-006' @( (C 'Processos sem resposta' { $p = @(Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and -not $_.Responding }); if ($p.Count) { Fail (($p | ForEach-Object { "$($_.Name) (PID $($_.Id))" }) -join '; ') } else { Ok 'nenhum' } } 'Pedir ao usuario para salvar e fechar o programa.') )
P 'PERF-007' @( (C 'Servicos automaticos parados' { $s = @(Get-CimInstance Win32_Service -Filter "StartMode='Auto' AND State<>'Running' AND ExitCode<>0"); if ($s.Count) { Warn ($s.Name -join ', ') } else { Ok 'nenhum com erro' } } 'Consultar o log do servico antes de iniciar.') )
P 'PERF-008' @( (C 'Desligamentos inesperados' { EventResult (Events -Level @() -Days 14 -Id 41,6008) 'desligamento inesperado' } 'Verificar energia e temperatura.'), (C 'Telas azuis' { EventResult (Events -Level @() -Days 30 -Id 1001 -Provider 'Microsoft-Windows-WER-SystemErrorReporting') 'BugCheck' } 'Coletar o minidump e escalar.') )
P 'PERF-009' @( (C 'Plano de energia' { $r = Native powercfg.exe @('/getactivescheme'); Ok $r.Text }), (C 'Limitacao por firmware/temperatura' { EventResult (Events -Level @() -Days 7 -Id 37 -Provider 'Microsoft-Windows-Kernel-Processor-Power') 'CPU limitada' } 'Verificar ventilacao; medir temperatura com a ferramenta do fabricante.') )
P 'PERF-010' @( (C 'Tamanho dos temporarios do usuario' { $s = (Get-ChildItem ([IO.Path]::GetTempPath()) -File -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum; $mb = [int]($s/1MB); if ($mb -gt 1024) { Warn "$mb MB" } else { Ok "$mb MB" } } '' @('temp')), (DiskCheck) ) @{ temp = (New-FelixTempAction) }

function New-FelixSpoolerAction { A 'Reiniciar o Spooler' 'R2' 'Restart-Service Spooler -Force' 'Interrompe todas as impressoes por alguns segundos.' -Admin -Run { Restart-Service Spooler -Force -ErrorAction Stop; 'Spooler reiniciado.' } }
function SpoolerCheck { C 'Servico Spooler' { ServiceResult Spooler } 'Se parar novamente, investigar driver.' @('spooler') }
function Printers { $p = @(Get-Printer -ErrorAction Stop); $p }
P 'PRN-001' @( (C 'Impressoras instaladas' { $p = @(Printers); if ($p.Count) { Ok (($p | ForEach-Object { "$($_.Name) [$($_.PortName)]" }) -join '; ') } else { Warn 'nenhuma' } }) )
P 'PRN-002' @( (SpoolerCheck), (C 'Filas de impressao' { $j = @(Printers | ForEach-Object { Get-PrintJob -PrinterName $_.Name }); if ($j.Count) { Warn "$($j.Count) trabalho(s) na fila" } else { Ok 'filas vazias' } } 'Cancelar trabalhos apenas com autorizacao do dono.' @('spooler')) ) @{ spooler = (New-FelixSpoolerAction) }
P 'PRN-003' @( (SpoolerCheck), (C 'Falhas do Spooler' { EventResult (Events -Id 7031,7034 -Level @() | Where-Object { $_.Message -match 'Spooler' }) 'queda do Spooler' } 'Quedas repetidas indicam driver defeituoso.') ) @{ spooler = (New-FelixSpoolerAction) }
P 'PRN-004' @( (SpoolerCheck), (C 'Status das impressoras' { $b = @(Printers | Where-Object { [string]$_.PrinterStatus -ne 'Normal' }); if ($b.Count) { Fail (($b | ForEach-Object { "$($_.Name): $($_.PrinterStatus)" }) -join '; ') } else { Ok 'todas Normal' } } 'Verificar energia, papel, cabo e modo offline.' @('spooler')) ) @{ spooler = (New-FelixSpoolerAction) }
P 'PRN-005' @( (C 'Impressora na porta 9100' { param($x) $h = NeedTarget $x; if (& $x.Probe.TestTcp $h 9100) { Ok "$h aceita 9100" } elseif (& $x.Probe.TestTcp $h 631) { Ok "$h aceita IPP 631" } else { Fail "$h sem resposta em 9100 e 631" } } 'Verificar energia, IP no painel da impressora e VLAN.') )
P 'PRN-006' @( (C 'Portas das impressoras' { $r = @(); $bad = 0; foreach ($p in Printers) { $port = Get-PrinterPort -Name $p.PortName -ErrorAction SilentlyContinue; if ($port.PrinterHostAddress) { $r += "$($p.Name) -> $($port.PrinterHostAddress)" } else { $r += "$($p.Name) -> $($p.PortName)" } }; Ok ($r -join '; ') }) )
P 'PRN-007' @( (C 'Impressora padrao' { $d = Get-CimInstance Win32_Printer -Filter 'Default=TRUE'; if ($d) { Warn "$($d.Name): emita a pagina de teste e confira o papel" } else { Fail 'sem impressora padrao' } } 'Definir a impressora padrao.' @('test')) ) @{
    test = (A 'Imprimir pagina de teste na impressora padrao' 'R1' 'Win32_Printer.PrintTestPage' 'Gasta uma folha.' -Run { $d = Get-CimInstance Win32_Printer -Filter 'Default=TRUE'; if (-not $d) { throw 'sem impressora padrao' }; $r = Invoke-CimMethod -InputObject $d -MethodName PrintTestPage; if ($r.ReturnValue) { throw "retorno $($r.ReturnValue)" }; 'Pagina enviada.' }) }
P 'PRN-008' @( (C 'Servidor de impressao (SMB 445)' { param($x) $h = NeedTarget $x; if (& $x.Probe.TestTcp $h 445) { Ok "$h acessivel" } else { Fail "$h inacessivel" } } 'Verificar DNS, rede e o servidor.'),
    (C 'Compartilhamentos de impressora' { param($x) $p = @(Get-Printer -ComputerName (NeedTarget $x)); Ok "$($p.Count) impressora(s) no servidor" }) )
P 'PRN-009' @( (C 'Servico de imagem (WIA)' { ServiceResult stisvc } '' @('wia')), (C 'Scanners detectados' { $d = @(Get-PnpDevice -Class Image -PresentOnly); if (-not $d.Count) { return Fail 'nenhum dispositivo de imagem' }; $b = @($d | Where-Object Status -ne 'OK'); if ($b.Count) { Fail ($b.FriendlyName -join ', ') } else { Ok ($d.FriendlyName -join ', ') } } 'Conferir cabo/rede e driver do fabricante.') ) @{
    wia = (A 'Iniciar o servico de imagem' 'R1' 'Start-Service stisvc' 'Inicia o WIA.' -Admin -Run { Start-Service stisvc -ErrorAction Stop; 'Iniciado.' }) }
P 'PRN-010' @( (C 'Drivers de impressao' { $d = @(Get-PrinterDriver); Ok (($d | ForEach-Object Name) -join '; ') }), (C 'Erros de impressao' { EventResult (Events -Log 'Microsoft-Windows-PrintService/Admin' -Level 1,2) 'PrintService' } 'Reinstalar o driver homologado.') )

function DefCheck { C 'Microsoft Defender' { $s = Get-MpComputerStatus; $age = $s.AntivirusSignatureAge; $m = "protecao em tempo real=$($s.RealTimeProtectionEnabled), assinaturas com $age dia(s)"; if (-not $s.RealTimeProtectionEnabled) { Warn "$m (pode haver antivirus de terceiros)" } elseif ($age -gt 3) { Fail $m } else { Ok $m } } 'Nao desativar protecoes; atualizar assinaturas.' }
function ScanAction { param($Type) A "Verificacao antivirus ($Type)" 'R1' "Start-MpScan -ScanType $Type" 'Consome CPU e disco durante a verificacao.' -Run ([scriptblock]::Create("Start-MpScan -ScanType $Type -ErrorAction Stop; 'Verificacao concluida.'")) }
function ThreatCheck { C 'Ameacas detectadas' { $t = @(Get-MpThreatDetection); if ($t.Count) { Warn "$($t.Count) deteccao(oes); ultima: $(($t | Sort-Object InitialDetectionTime -Descending | Select-Object -First 1).InitialDetectionTime)" } else { Ok 'nenhuma no historico do Defender' } } 'Isolar da rede se houver ameaca ativa e escalar a Seguranca.' }
function FwCheck { C 'Firewall do Windows' { $p = @(Get-NetFirewallProfile); $off = @($p | Where-Object { [string]$_.Enabled -ne 'True' }); if ($off.Count) { Fail "desativado em: $($off.Name -join ', ')" } else { Ok 'ativo em todos os perfis' } } 'Reativar pela politica corporativa e investigar.' }
function BlCheck { C 'BitLocker' { $v = Get-CimInstance -Namespace 'root/cimv2/Security/MicrosoftVolumeEncryption' -ClassName Win32_EncryptableVolume -Filter "DriveLetter='$env:SystemDrive'"; if (-not $v) { return Unk 'volume nao reportado' }; if ($v.ProtectionStatus -eq 1) { Ok 'protecao ativa' } else { Warn 'protecao inativa' } } 'Nunca registrar a chave de recuperacao.' }
P 'SEC-001' @( (DefCheck) )
P 'SEC-002' @( (DefCheck), (C 'Ultima verificacao rapida' { $s = Get-MpComputerStatus; if ($s.QuickScanAge -gt 7) { Warn "ha $($s.QuickScanAge) dias" } else { Ok "ha $($s.QuickScanAge) dia(s)" } } '' @('scan')) ) @{ scan = (ScanAction 'QuickScan') }
P 'SEC-003' @( (DefCheck), (C 'Ultima verificacao completa' { $s = Get-MpComputerStatus; if ($s.FullScanAge -gt 30) { Warn 'nunca ou ha mais de 30 dias' } else { Ok "ha $($s.FullScanAge) dia(s)" } } 'Pode levar horas.' @('scan')) ) @{ scan = (ScanAction 'FullScan') }
P 'SEC-004' @( (ThreatCheck) )
P 'SEC-005' @( (FwCheck) )
P 'SEC-006' @( (BlCheck) )
P 'SEC-007' @( (DefCheck), (ThreatCheck), (FwCheck), (BlCheck), (PendingCheck) )

function VpnList { @(Get-VpnConnection -ErrorAction Stop) + @(Get-VpnConnection -AllUserConnection -ErrorAction SilentlyContinue) }
function VpnCheck { C 'Conexoes VPN do Windows' { $v = @(VpnList); if (-not $v.Count) { return Unk 'nenhuma VPN nativa (cliente de terceiros nao e listado)' }; $m = ($v | ForEach-Object { "$($_.Name): $($_.ConnectionStatus)" }) -join '; '; if ($v.ConnectionStatus -contains 'Connected') { Ok $m } else { Fail $m } } 'Verificar o cliente VPN e a internet (NET-005).' }
function TargetPort { param([string]$Name, [int]$Port, [string]$Guide) C $Name ([scriptblock]::Create("param(`$x) `$h = NeedTarget `$x; `$p = $Port; if (-not `$p) { `$p = `$x.Params.TargetPort }; if (& `$x.Probe.TestTcp `$h `$p) { Ok `"`${h}:`$p aberta`" } else { Fail `"`${h}:`$p inacessivel`" }")) $Guide }
function TargetDns { C 'Resolver o servidor' { param($x) $h = NeedTarget $x; $r = @(& $x.Probe.Resolve $h); if ($r.Count) { Ok ($r -join ', ') } else { Fail "$h nao resolve" } } 'Informe o nome correto; conferir DNS/VPN.' @('flush') }
P 'VPN-001' @( (VpnCheck), (TargetPort 'Gateway VPN (porta informada)' 0 'VPNs UDP (IKEv2/L2TP) nao sao testaveis por TCP.'), (C 'Erros do RAS' { EventResult (Events -Log 'Application' -Level @() -Id 20227) 'RasClient' } 'Anotar o codigo de erro do evento.') )
P 'VPN-002' @( (C 'Erros de autenticacao VPN' { EventResult (Events -Log 'Application' -Level @() -Id 20227) 'RasClient' } 'Codigo 691: conferir usuario/senha e bloqueio da conta.'), (TimeCheck) ) @{ time = (New-FelixTimeAction) }
P 'VPN-003' @( (VpnCheck), (TargetDns), (TargetPort 'Recurso interno' 0 'Conferir rotas e permissoes da VPN.') ) @{ flush = (New-FelixFlushAction) }
P 'VPN-004' @( (VpnCheck), (C 'Tabela de rotas' { Ok ((Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.NextHop -ne '0.0.0.0' } | Select-Object -First 15 | ForEach-Object { "$($_.DestinationPrefix) via $($_.NextHop)" }) -join '; ') }) )
P 'VPN-005' @( (TargetDns), (TargetPort 'Porta do servidor' 0 'Se falhar para varios usuarios, escalar.') ) @{ flush = (New-FelixFlushAction) }
P 'VPN-006' @( (TargetDns), (TargetPort 'SMB 445' 445 'Verificar firewall e VPN.'), (C 'Conexoes SMB ativas' { Ok ((Get-SmbConnection | ForEach-Object { "\\$($_.ServerName)\$($_.ShareName) SMB $($_.Dialect)" }) -join '; ') }) ) @{ flush = (New-FelixFlushAction) }
P 'VPN-007' @( (TargetDns), (TargetPort 'RDP 3389' 3389 'Confirmar se a Area de Trabalho Remota esta permitida no destino.'), (C 'Falhas do cliente RDP' { EventResult (Events -Log 'Microsoft-Windows-TerminalServices-RDPClient/Operational' -Level 2,3) 'RDP' }) ) @{ flush = (New-FelixFlushAction) }
P 'VPN-008' @( (TargetDns), (TargetPort 'Porta do sistema' 0 'Testar de outro computador e acionar o responsavel pelo sistema.'), (C 'Proxy' { param($x) $p = & $x.Probe.GetProxy; if ($p.Enabled -or $p.Pac) { Warn "$($p.Server) $($p.Pac)" } else { Ok 'sem proxy' } }) ) @{ flush = (New-FelixFlushAction) }

function InstalledApps { @(Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue | Where-Object DisplayName | Sort-Object DisplayName) }
function AppCrash { C 'Aplicativos que falharam' { EventResult (Events -Log 'Application' -Level @() -Days 7 -Id 1000,1002) 'falha de aplicativo' } 'Atualizar ou reparar o aplicativo citado.' }
P 'WIN-001' @( (C 'Versao e edicao' { $o = Get-CimInstance Win32_OperatingSystem; Ok "$($o.Caption) $($o.Version) $($o.OSArchitecture)" }) )
P 'WIN-002' @( (PendingCheck) )
P 'WIN-003' @( (C 'Servico Windows Update' { $s = Get-CimInstance Win32_Service -Filter "Name='wuauserv'"; if ($s.StartMode -eq 'Disabled') { Fail 'desabilitado' } else { Ok "$($s.State) ($($s.StartMode))" } } 'Verificar politica/WSUS antes de habilitar.'), (C 'Falhas de atualizacao' { EventResult (Events -Level 2 -Days 14 -Provider 'Microsoft-Windows-WindowsUpdateClient') 'WindowsUpdate' }), (PendingCheck), (DiskCheck) ) @{ temp = (New-FelixTempAction) }
P 'WIN-004' @( (C 'Integridade dos arquivos de sistema' { Warn 'Execute o SFC se houver suspeita de corrupcao' } 'O resultado detalhado fica em CBS.log.' @('sfc')) ) @{ sfc = (A 'Executar SFC /scannow' 'R2' 'sfc /scannow' 'Demora e pode reparar arquivos do Windows.' -Admin -Run { $r = Native -Exe 'sfc.exe' -Arguments @('/scannow') -Animate; if ($r.Code -ne 0) { throw "SFC retornou codigo $($r.Code). Consultar CBS.log." }; 'SFC concluiu. Consultar CBS.log para detalhes.' }) }
P 'WIN-005' @( (C 'Saude da imagem (DISM)' { $r = Native dism.exe @('/Online','/Cleanup-Image','/CheckHealth','/English'); if ($r.Code) { Unk $r.Text } elseif ($r.Text -match 'No component store corruption') { Ok 'sem corrupcao marcada' } else { Fail $r.Text } } '' @('dism')) ) @{ dism = (A 'Reparar imagem (DISM RestoreHealth)' 'R2' 'DISM /Online /Cleanup-Image /RestoreHealth' 'Demora e usa Windows Update/WSUS.' -Admin -Run { $r = Native -Exe 'dism.exe' -Arguments @('/Online','/Cleanup-Image','/RestoreHealth','/English') -Animate; if ($r.Code) { throw (Cut $r.Text) }; 'DISM concluido.' }) }
P 'WIN-006' @( (C 'Servico informado' { param($x) ServiceResult (NeedText $x) } 'Consultar dependencias e log.' @('start')) ) @{ start = (A 'Iniciar o servico informado' 'R2' 'Start-Service <nome>' 'Inicia o servico e dependencias.' -Admin -Run { param($x) Start-Service -Name (NeedText $x) -ErrorAction Stop; 'Iniciado.' }) }
P 'WIN-007' @( (C 'Erros do sistema (3 dias)' { EventResult (Events) 'System' } 'Pesquisar o Id mais frequente.') )
P 'WIN-008' @( (AppCrash) )
P 'WIN-009' @( (C 'Programas instalados' { $a = @(InstalledApps); Ok "$($a.Count) programas" }), (C 'Lista' { param($x) $f = Join-Path $x.ReportPath "programas-$($x.SessionId).csv"; New-Item -ItemType Directory $x.ReportPath -Force | Out-Null; InstalledApps | Select-Object DisplayName,DisplayVersion,Publisher | Export-Csv $f -NoTypeInformation -Encoding UTF8; Ok "salva em $f" }) )
P 'WIN-010' @( (C 'Atualizacoes via winget' { $r = Native winget.exe @('upgrade','--disable-interactivity'); if ($r.Code) { Unk $r.Text } else { Warn (Cut $r.Text 800) } } 'Atualizar somente software homologado.') )
P 'WIN-011' @( (AppCrash), (C 'Pacotes Appx com problema' { $b = @(Get-AppxPackage | Where-Object { [string]$_.Status -ne 'Ok' }); if ($b.Count) { Fail ($b.Name -join ', ') } else { Ok 'nenhum' } } 'Reparar em Configuracoes > Aplicativos > Opcoes avancadas.') )
P 'WIN-012' @( (C 'Itens de inicializacao' { Ok ((Get-CimInstance Win32_StartupCommand | ForEach-Object { "$($_.Name) ($($_.Location))" }) -join '; ') }), (C 'Falhas ao iniciar servicos' { EventResult (Events -Level 2 -Id 7000,7001,7009) 'servico' }) )

$script:FelixData = @{}
$script:FelixData['config/settings.json'] = @'
{"internalNames":[],"externalNames":["www.microsoft.com","github.com"],"externalIps":["1.1.1.1","8.8.8.8"],"animations":true}
'@
$script:FelixData['knowledge-base/catalog.json'] = @'
{"categories":[{"name":"Internet e Rede","prefix":"NET","procedures":[{"id":"NET-001","name":"Diagn\u00f3stico de adaptador de rede"},{"id":"NET-002","name":"Configura\u00e7\u00e3o IP, gateway, m\u00e1scara e DHCP"},{"id":"NET-003","name":"Gateway inacess\u00edvel"},{"id":"NET-004","name":"Falha de resolu\u00e7\u00e3o DNS"},{"id":"NET-005","name":"Computador sem acesso \u00e0 internet"},{"id":"NET-006","name":"Diagn\u00f3stico de portas TCP"},{"id":"NET-007","name":"Lat\u00eancia e perda de pacotes"},{"id":"NET-008","name":"Rotas de rede"},{"id":"NET-009","name":"Diagn\u00f3stico de proxy"},{"id":"NET-010","name":"Wi-Fi inst\u00e1vel"},{"id":"NET-011","name":"Conflito de IP"},{"id":"NET-012","name":"Renova\u00e7\u00e3o de endere\u00e7o DHCP"},{"id":"NET-013","name":"Limpeza de cache DNS"},{"id":"NET-014","name":"Repara\u00e7\u00e3o assistida da pilha TCP/IP"},{"id":"NET-015","name":"Driver de rede"}]},{"name":"Impressoras e Scanners","prefix":"PRN","procedures":[{"id":"PRN-001","name":"Invent\u00e1rio de impressoras"},{"id":"PRN-002","name":"Fila de impress\u00e3o"},{"id":"PRN-003","name":"Servi\u00e7o Spooler parado"},{"id":"PRN-004","name":"Impressora offline"},{"id":"PRN-005","name":"Impressora de rede inacess\u00edvel"},{"id":"PRN-006","name":"Portas de impress\u00e3o"},{"id":"PRN-007","name":"P\u00e1gina de teste"},{"id":"PRN-008","name":"Servidor de impress\u00e3o"},{"id":"PRN-009","name":"Scanner indispon\u00edvel"},{"id":"PRN-010","name":"Drivers de impress\u00e3o"}]},{"name":"Computador Lento e Travamentos","prefix":"PERF","procedures":[{"id":"PERF-001","name":"CPU com alto consumo"},{"id":"PERF-002","name":"Mem\u00f3ria RAM elevada"},{"id":"PERF-003","name":"Armazenamento quase cheio"},{"id":"PERF-004","name":"Disco lento ou com indicadores de falha"},{"id":"PERF-005","name":"Inicializa\u00e7\u00e3o lenta"},{"id":"PERF-006","name":"Processos sem resposta"},{"id":"PERF-007","name":"Servi\u00e7os do sistema com problemas"},{"id":"PERF-008","name":"Travamentos e erros recorrentes"},{"id":"PERF-009","name":"Temperatura e energia"},{"id":"PERF-010","name":"Limpeza controlada de tempor\u00e1rios"}]},{"name":"Active Directory","prefix":"AD","procedures":[{"id":"AD-001","name":"Computador fora do dom\u00ednio"},{"id":"AD-002","name":"Controlador de dom\u00ednio inacess\u00edvel"},{"id":"AD-003","name":"DNS do dom\u00ednio"},{"id":"AD-004","name":"Sincroniza\u00e7\u00e3o de hor\u00e1rio"},{"id":"AD-005","name":"Canal seguro"},{"id":"AD-006","name":"Repara\u00e7\u00e3o assistida do canal seguro"},{"id":"AD-007","name":"Pol\u00edticas de grupo n\u00e3o aplicadas"},{"id":"AD-008","name":"Atualiza\u00e7\u00e3o de pol\u00edticas de grupo"},{"id":"AD-009","name":"Acesso a SYSVOL e NETLOGON"},{"id":"AD-010","name":"Falhas de autentica\u00e7\u00e3o"},{"id":"AD-011","name":"Grupos e associa\u00e7\u00f5es do usu\u00e1rio"},{"id":"AD-012","name":"Checklist de pr\u00e9-ingresso no dom\u00ednio"}]},{"name":"Windows e Programas","prefix":"WIN","procedures":[{"id":"WIN-001","name":"Vers\u00e3o e edi\u00e7\u00e3o do Windows"},{"id":"WIN-002","name":"Reinicializa\u00e7\u00e3o pendente"},{"id":"WIN-003","name":"Windows Update"},{"id":"WIN-004","name":"Integridade SFC"},{"id":"WIN-005","name":"Imagem do Windows com DISM"},{"id":"WIN-006","name":"Servi\u00e7os do Windows"},{"id":"WIN-007","name":"Erros do sistema"},{"id":"WIN-008","name":"Aplicativos fechando"},{"id":"WIN-009","name":"Invent\u00e1rio de programas"},{"id":"WIN-010","name":"Programas desatualizados"},{"id":"WIN-011","name":"Repara\u00e7\u00e3o assistida de aplicativos"},{"id":"WIN-012","name":"Programas e servi\u00e7os na inicializa\u00e7\u00e3o"}]},{"name":"Hardware e Perif\u00e9ricos","prefix":"HW","procedures":[{"id":"HW-001","name":"Invent\u00e1rio de hardware"},{"id":"HW-002","name":"Dispositivos com erro"},{"id":"HW-003","name":"USB n\u00e3o reconhecido"},{"id":"HW-004","name":"Monitores externos"},{"id":"HW-005","name":"\u00c1udio"},{"id":"HW-006","name":"Teclado e mouse"},{"id":"HW-007","name":"Webcam"},{"id":"HW-008","name":"Mem\u00f3ria RAM"},{"id":"HW-009","name":"Sa\u00fade do disco"},{"id":"HW-010","name":"Bateria e energia"}]},{"name":"VPN e Servidores","prefix":"VPN","procedures":[{"id":"VPN-001","name":"VPN n\u00e3o conecta"},{"id":"VPN-002","name":"Autentica\u00e7\u00e3o VPN"},{"id":"VPN-003","name":"VPN sem acesso a recursos internos"},{"id":"VPN-004","name":"Rotas VPN"},{"id":"VPN-005","name":"Servidor interno inacess\u00edvel"},{"id":"VPN-006","name":"Compartilhamento SMB inacess\u00edvel"},{"id":"VPN-007","name":"\u00c1rea de Trabalho Remota"},{"id":"VPN-008","name":"Sistema corporativo indispon\u00edvel"}]},{"name":"Contas e Permiss\u00f5es","prefix":"ACC","procedures":[{"id":"ACC-001","name":"Usu\u00e1rio conectado"},{"id":"ACC-002","name":"Conta desabilitada"},{"id":"ACC-003","name":"Conta bloqueada"},{"id":"ACC-004","name":"Perfil tempor\u00e1rio"},{"id":"ACC-005","name":"Permiss\u00f5es NTFS"},{"id":"ACC-006","name":"Permiss\u00f5es de compartilhamento"},{"id":"ACC-007","name":"Unidades de rede mapeadas"},{"id":"ACC-008","name":"Credenciais e autentica\u00e7\u00e3o"}]},{"name":"Seguran\u00e7a","prefix":"SEC","procedures":[{"id":"SEC-001","name":"Microsoft Defender"},{"id":"SEC-002","name":"Verifica\u00e7\u00e3o r\u00e1pida antiv\u00edrus"},{"id":"SEC-003","name":"Verifica\u00e7\u00e3o completa antiv\u00edrus"},{"id":"SEC-004","name":"Amea\u00e7as detectadas"},{"id":"SEC-005","name":"Windows Firewall"},{"id":"SEC-006","name":"BitLocker"},{"id":"SEC-007","name":"Postura geral de seguran\u00e7a"}]},{"name":"Linux Ubuntu","prefix":"LNX","procedures":[{"id":"LNX-001","name":"Invent\u00e1rio de hardware e sistema"},{"id":"LNX-002","name":"Rede indispon\u00edvel"},{"id":"LNX-003","name":"IP e rotas"},{"id":"LNX-004","name":"DNS"},{"id":"LNX-005","name":"Wi-Fi"},{"id":"LNX-006","name":"Armazenamento"},{"id":"LNX-007","name":"Servi\u00e7os e logs"},{"id":"LNX-008","name":"Impressoras CUPS"}]}]}
'@
$script:FelixData['knowledge-base/symptoms/symptoms.json'] = @'
{"symptoms":[{"name":"Sem internet","keywords":["internet","sem rede","navegar","site"],"procedures":["NET-005","NET-004"]},{"name":"Sistema corporativo inacess\u00edvel","keywords":["sistema","empresa","servidor","acessar"],"procedures":["NET-005","NET-004","VPN-008"]},{"name":"Problema de conex\u00e3o","keywords":["cabo","wi-fi","wifi","conexao","rede"],"procedures":["NET-001","NET-002","NET-003","NET-010"]},{"name":"VPN","keywords":["vpn"],"procedures":["NET-005","VPN-001","VPN-003"]},{"name":"Impress\u00e3o","keywords":["impressora","imprimir","impressao","scanner"],"procedures":["PRN-002","PRN-003","PRN-004"]},{"name":"Lentid\u00e3o","keywords":["lento","lentidao","travando","trava"],"procedures":["PERF-001","PERF-002","PERF-003"]},{"name":"Senha e conta","keywords":["senha","bloqueado","logon","login"],"procedures":["ACC-003","AD-010"]}]}
'@
$script:FelixData['knowledge-base/procedures/ACC-001.json'] = @'
{"id":"ACC-001","name":"Usu\u00e1rio conectado","description":"Quem esta conectado","asksTarget":false,"symptoms":["Quem esta conectado"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Conta errada"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/ACC-002.json'] = @'
{"id":"ACC-002","name":"Conta desabilitada","description":"Conta pode estar desabilitada","asksTarget":false,"symptoms":["Conta pode estar desabilitada"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Desativacao"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"],"asksText":"Login do usuario"}
'@
$script:FelixData['knowledge-base/procedures/ACC-003.json'] = @'
{"id":"ACC-003","name":"Conta bloqueada","description":"Conta pode estar bloqueada","asksTarget":false,"symptoms":["Conta pode estar bloqueada"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Senha antiga salva"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"],"asksText":"Login do usuario"}
'@
$script:FelixData['knowledge-base/procedures/ACC-004.json'] = @'
{"id":"ACC-004","name":"Perfil tempor\u00e1rio","description":"Perfil temporario","asksTarget":false,"symptoms":["Perfil temporario"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Perfil corrompido"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/ACC-005.json'] = @'
{"id":"ACC-005","name":"Permiss\u00f5es NTFS","description":"Acesso negado em pasta","asksTarget":false,"symptoms":["Acesso negado em pasta"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["ACL","Grupo"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"],"asksText":"Caminho da pasta"}
'@
$script:FelixData['knowledge-base/procedures/ACC-006.json'] = @'
{"id":"ACC-006","name":"Permiss\u00f5es de compartilhamento","description":"Acesso negado em compartilhamento","asksTarget":false,"symptoms":["Acesso negado em compartilhamento"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Permissao de compartilhamento"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"],"asksText":"Caminho de rede (\\\\servidor\\pasta)"}
'@
$script:FelixData['knowledge-base/procedures/ACC-007.json'] = @'
{"id":"ACC-007","name":"Unidades de rede mapeadas","description":"Unidade mapeada sumiu","asksTarget":false,"symptoms":["Unidade mapeada sumiu"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Rede","Script de logon"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/ACC-008.json'] = @'
{"id":"ACC-008","name":"Credenciais e autentica\u00e7\u00e3o","description":"Pede senha repetidamente","asksTarget":false,"symptoms":["Pede senha repetidamente"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Credencial antiga","Horario"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/AD-001.json'] = @'
{"id":"AD-001","name":"Computador fora do dom\u00ednio","description":"Computador nao esta no dominio","asksTarget":false,"symptoms":["Computador nao esta no dominio"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Nunca ingressado","Removido"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/AD-002.json'] = @'
{"id":"AD-002","name":"Controlador de dom\u00ednio inacess\u00edvel","description":"Controlador de dominio nao responde","asksTarget":false,"symptoms":["Controlador de dominio nao responde"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["DNS","Rede","VPN"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/AD-003.json'] = @'
{"id":"AD-003","name":"DNS do dom\u00ednio","description":"DNS nao localiza o dominio","asksTarget":false,"symptoms":["DNS nao localiza o dominio"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["DNS incorreto"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/AD-004.json'] = @'
{"id":"AD-004","name":"Sincroniza\u00e7\u00e3o de hor\u00e1rio","description":"Relogio diferente do dominio","asksTarget":false,"symptoms":["Relogio diferente do dominio"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Servico de horario"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/AD-005.json'] = @'
{"id":"AD-005","name":"Canal seguro","description":"Relacao de confianca","asksTarget":false,"symptoms":["Relacao de confianca"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Senha da conta do computador"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/AD-006.json'] = @'
{"id":"AD-006","name":"Repara\u00e7\u00e3o assistida do canal seguro","description":"Reparar relacao de confianca","asksTarget":false,"symptoms":["Reparar relacao de confianca"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Canal seguro quebrado"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/AD-007.json'] = @'
{"id":"AD-007","name":"Pol\u00edticas de grupo n\u00e3o aplicadas","description":"GPO nao aparece","asksTarget":false,"symptoms":["GPO nao aparece"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Escopo","Rede","Filtro"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/AD-008.json'] = @'
{"id":"AD-008","name":"Atualiza\u00e7\u00e3o de pol\u00edticas de grupo","description":"Forcar atualizacao de GPO","asksTarget":false,"symptoms":["Forcar atualizacao de GPO"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Mudanca recente"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/AD-009.json'] = @'
{"id":"AD-009","name":"Acesso a SYSVOL e NETLOGON","description":"Scripts de logon nao acessiveis","asksTarget":false,"symptoms":["Scripts de logon nao acessiveis"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["DNS","SMB","Autenticacao"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/AD-010.json'] = @'
{"id":"AD-010","name":"Falhas de autentica\u00e7\u00e3o","description":"Usuario nao autentica","asksTarget":false,"symptoms":["Usuario nao autentica"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Horario","Canal seguro","Ticket"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/AD-011.json'] = @'
{"id":"AD-011","name":"Grupos e associa\u00e7\u00f5es do usu\u00e1rio","description":"Ver grupos do usuario","asksTarget":false,"symptoms":["Ver grupos do usuario"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Falta de associacao"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/AD-012.json'] = @'
{"id":"AD-012","name":"Checklist de pr\u00e9-ingresso no dom\u00ednio","description":"Requisitos para ingressar","asksTarget":true,"symptoms":["Requisitos para ingressar"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Edicao","DNS","Portas"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/HW-001.json'] = @'
{"id":"HW-001","name":"Invent\u00e1rio de hardware","description":"Dados do equipamento","asksTarget":false,"symptoms":["Dados do equipamento"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Levantamento"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/HW-002.json'] = @'
{"id":"HW-002","name":"Dispositivos com erro","description":"Dispositivo com alerta","asksTarget":false,"symptoms":["Dispositivo com alerta"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Driver ausente"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/HW-003.json'] = @'
{"id":"HW-003","name":"USB n\u00e3o reconhecido","description":"USB nao reconhecido","asksTarget":false,"symptoms":["USB nao reconhecido"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Porta","Cabo","Driver"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/HW-004.json'] = @'
{"id":"HW-004","name":"Monitores externos","description":"Monitor externo sem imagem","asksTarget":false,"symptoms":["Monitor externo sem imagem"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Cabo","Driver","Projecao"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/HW-005.json'] = @'
{"id":"HW-005","name":"\u00c1udio","description":"Sem som ou microfone","asksTarget":false,"symptoms":["Sem som ou microfone"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Servico","Saida padrao","Driver"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/HW-006.json'] = @'
{"id":"HW-006","name":"Teclado e mouse","description":"Teclado ou mouse falhando","asksTarget":false,"symptoms":["Teclado ou mouse falhando"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Conexao","Pilha"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/HW-007.json'] = @'
{"id":"HW-007","name":"Webcam","description":"Camera nao aparece","asksTarget":false,"symptoms":["Camera nao aparece"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Privacidade","Driver"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/HW-008.json'] = @'
{"id":"HW-008","name":"Mem\u00f3ria RAM","description":"Suspeita de memoria","asksTarget":false,"symptoms":["Suspeita de memoria"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Modulo defeituoso"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/HW-009.json'] = @'
{"id":"HW-009","name":"Sa\u00fade do disco","description":"Suspeita no disco","asksTarget":false,"symptoms":["Suspeita no disco"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Desgaste"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/HW-010.json'] = @'
{"id":"HW-010","name":"Bateria e energia","description":"Bateria descarrega","asksTarget":false,"symptoms":["Bateria descarrega"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Desgaste","Plano de energia"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/NET-001.json'] = @'
{"id":"NET-001","name":"Diagn\u00f3stico de adaptador de rede","description":"Verifica se os adaptadores existem, est\u00e3o habilitados e conectados.","asksTarget":false,"symptoms":["Sem rede","\u00cdcone de rede com X"],"questions":["Desde quando? O cabo ou o Wi-Fi mudou?","Outros computadores do local t\u00eam o problema?"],"causes":["Adaptador desabilitado","Cabo ou porta de switch","Wi-Fi n\u00e3o associado","Driver ou hardware"],"tests":["Listar adaptadores e estado do link"],"tools":["Get-NetAdapter"],"plan":["Listar adaptadores","Conferir meio f\u00edsico","Habilitar somente se desabilitado","Retestar"],"impact":"R2","risks":["Habilitar interface desabilitada de prop\u00f3sito pode contrariar pol\u00edtica"],"validation":["Ao menos um adaptador f\u00edsico conectado","Usu\u00e1rio confirma o acesso"],"escalation":["Adaptador n\u00e3o aparece","Sem link ap\u00f3s trocar cabo e porta"]}
'@
$script:FelixData['knowledge-base/procedures/NET-002.json'] = @'
{"id":"NET-002","name":"Configura\u00e7\u00e3o IP, gateway, m\u00e1scara e DHCP","description":"Confere o endere\u00e7amento da interface principal.","asksTarget":false,"symptoms":["Sem acesso \u00e0 rede","IP 169.254.x.x"],"questions":["O computador usa IP fixo?","Houve troca de sala, switch ou VLAN?"],"causes":["DHCP indispon\u00edvel","Escopo esgotado","IP fixo incorreto","VLAN incorreta"],"tests":["IPv4, gateway, DNS e origem DHCP"],"tools":["Get-NetIPConfiguration","ipconfig"],"plan":["Ler configura\u00e7\u00e3o","Comparar com o padr\u00e3o da rede","Renovar DHCP se aplic\u00e1vel","Retestar"],"impact":"R2","risks":["Queda moment\u00e2nea da conex\u00e3o"],"validation":["IPv4 v\u00e1lido com gateway e DNS"],"escalation":["APIPA persiste","V\u00e1rios computadores sem endere\u00e7o"]}
'@
$script:FelixData['knowledge-base/procedures/NET-003.json'] = @'
{"id":"NET-003","name":"Gateway inacess\u00edvel","description":"Testa o gateway e distingue bloqueio de ICMP de falha real.","asksTarget":false,"symptoms":["Sem acesso fora do computador"],"questions":["Outros computadores da mesma rede funcionam?"],"causes":["Falha no switch ou VLAN","Gateway fora","Configura\u00e7\u00e3o incorreta","ICMP bloqueado"],"tests":["Ping no gateway","TCP externo para confirmar tr\u00e1fego"],"tools":["ping","Get-NetRoute"],"plan":["Testar gateway","Confirmar tr\u00e1fego al\u00e9m dele","Renovar DHCP ou reiniciar adaptador","Retestar"],"impact":"R2","risks":["Queda de sess\u00f5es abertas"],"validation":["Gateway responde ou h\u00e1 tr\u00e1fego al\u00e9m dele"],"escalation":["V\u00e1rios computadores afetados","Persiste ap\u00f3s reiniciar o adaptador"]}
'@
$script:FelixData['knowledge-base/procedures/NET-004.json'] = @'
{"id":"NET-004","name":"Falha de resolu\u00e7\u00e3o DNS","description":"Testa a resolu\u00e7\u00e3o de nomes internos e externos.","asksTarget":true,"symptoms":["Sites n\u00e3o abrem pelo nome","Sistema interno n\u00e3o encontrado"],"questions":["Falha em todos os sites ou s\u00f3 em um?","Est\u00e1 usando VPN?"],"causes":["Cache desatualizado","DNS incorreto","Servidor DNS indispon\u00edvel","Zona interna inacess\u00edvel"],"tests":["Resolver nomes configurados e o alvo informado"],"tools":["Resolve-DnsName","nslookup"],"plan":["Resolver nomes","Limpar cache","S\u00f3 ent\u00e3o considerar DNS autom\u00e1tico","Retestar"],"impact":"R3","risks":["DNS incorreto impede logon no dom\u00ednio"],"validation":["Todos os nomes de teste resolvem"],"escalation":["Servidor DNS n\u00e3o responde a v\u00e1rios computadores"]}
'@
$script:FelixData['knowledge-base/procedures/NET-005.json'] = @'
{"id":"NET-005","name":"Computador sem acesso \u00e0 internet","description":"Verifica em camadas: link, IP, gateway, TCP, DNS, proxy e sistema alvo.","asksTarget":true,"symptoms":["Sem internet","Conectado mas n\u00e3o acessa sistema"],"questions":["Algum site ou sistema abre?","Est\u00e1 usando VPN ou proxy?"],"causes":["Link","Endere\u00e7amento","Gateway","DNS","Proxy","Firewall ou provedor"],"tests":["Link, IP, gateway, TCP por IP, DNS, HTTPS, proxy, porta do sistema"],"tools":["Get-NetIPConfiguration","Test-NetConnection (equivalente .NET)","Resolve-DnsName"],"plan":["Testar por camadas","Localizar a primeira falha","Aplicar a corre\u00e7\u00e3o de menor impacto","Retestar"],"impact":"R2","risks":["Queda moment\u00e2nea da conex\u00e3o"],"validation":["Conectividade restabelecida e usu\u00e1rio confirma o acesso"],"escalation":["Rede local OK e sa\u00edda falha","V\u00e1rios usu\u00e1rios afetados"]}
'@
$script:FelixData['knowledge-base/procedures/NET-006.json'] = @'
{"id":"NET-006","name":"Diagn\u00f3stico de portas TCP","description":"Porta de um sistema nao responde","asksTarget":true,"symptoms":["Porta de um sistema nao responde"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Servico parado","Firewall"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/NET-007.json'] = @'
{"id":"NET-007","name":"Lat\u00eancia e perda de pacotes","description":"Rede lenta ou oscilando","asksTarget":true,"symptoms":["Rede lenta ou oscilando"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Wi-Fi fraco","Cabo","Congestionamento"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/NET-008.json'] = @'
{"id":"NET-008","name":"Rotas de rede","description":"Trafego saindo pelo caminho errado","asksTarget":false,"symptoms":["Trafego saindo pelo caminho errado"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["VPN","Rota estatica","Duas interfaces"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/NET-009.json'] = @'
{"id":"NET-009","name":"Diagn\u00f3stico de proxy","description":"Navegacao falha por proxy","asksTarget":false,"symptoms":["Navegacao falha por proxy"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Proxy incorreto","PAC indisponivel"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/NET-010.json'] = @'
{"id":"NET-010","name":"Wi-Fi inst\u00e1vel","description":"Wi-Fi cai ou fica lento","asksTarget":false,"symptoms":["Wi-Fi cai ou fica lento"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Sinal fraco","Interferencia","Driver"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/NET-011.json'] = @'
{"id":"NET-011","name":"Conflito de IP","description":"Aviso de endereco IP em uso","asksTarget":false,"symptoms":["Aviso de endereco IP em uso"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["IP fixo duplicado","DHCP"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/NET-012.json'] = @'
{"id":"NET-012","name":"Renova\u00e7\u00e3o de endere\u00e7o DHCP","description":"Endereco precisa ser renovado","asksTarget":false,"symptoms":["Endereco precisa ser renovado"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Concessao expirada","Troca de rede"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/NET-013.json'] = @'
{"id":"NET-013","name":"Limpeza de cache DNS","description":"Nome aponta para endereco antigo","asksTarget":false,"symptoms":["Nome aponta para endereco antigo"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Cache desatualizado"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/NET-014.json'] = @'
{"id":"NET-014","name":"Repara\u00e7\u00e3o assistida da pilha TCP/IP","description":"Falhas de rede sem causa nas demais camadas","asksTarget":false,"symptoms":["Falhas de rede sem causa nas demais camadas"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Pilha TCP/IP corrompida"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/NET-015.json'] = @'
{"id":"NET-015","name":"Driver de rede","description":"Adaptador com comportamento anormal","asksTarget":false,"symptoms":["Adaptador com comportamento anormal"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Driver antigo ou corrompido"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PERF-001.json'] = @'
{"id":"PERF-001","name":"CPU com alto consumo","description":"Computador lento por CPU","asksTarget":false,"symptoms":["Computador lento por CPU"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Processo pesado","Antivirus"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PERF-002.json'] = @'
{"id":"PERF-002","name":"Mem\u00f3ria RAM elevada","description":"Memoria quase toda em uso","asksTarget":false,"symptoms":["Memoria quase toda em uso"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Muitos programas","Vazamento"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PERF-003.json'] = @'
{"id":"PERF-003","name":"Armazenamento quase cheio","description":"Disco cheio","asksTarget":false,"symptoms":["Disco cheio"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Temporarios","Arquivos grandes"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PERF-004.json'] = @'
{"id":"PERF-004","name":"Disco lento ou com indicadores de falha","description":"Disco lento ou com erro","asksTarget":false,"symptoms":["Disco lento ou com erro"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Disco degradado"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PERF-005.json'] = @'
{"id":"PERF-005","name":"Inicializa\u00e7\u00e3o lenta","description":"Demora para iniciar","asksTarget":false,"symptoms":["Demora para iniciar"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Muitos itens na inicializacao"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PERF-006.json'] = @'
{"id":"PERF-006","name":"Processos sem resposta","description":"Programa nao responde","asksTarget":false,"symptoms":["Programa nao responde"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Travamento do aplicativo"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PERF-007.json'] = @'
{"id":"PERF-007","name":"Servi\u00e7os do sistema com problemas","description":"Servicos automaticos com erro","asksTarget":false,"symptoms":["Servicos automaticos com erro"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Falha de servico"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PERF-008.json'] = @'
{"id":"PERF-008","name":"Travamentos e erros recorrentes","description":"Travamentos e reinicios","asksTarget":false,"symptoms":["Travamentos e reinicios"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Driver","Energia","Hardware"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PERF-009.json'] = @'
{"id":"PERF-009","name":"Temperatura e energia","description":"Lentidao por energia ou calor","asksTarget":false,"symptoms":["Lentidao por energia ou calor"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Plano economico","Ventilacao"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PERF-010.json'] = @'
{"id":"PERF-010","name":"Limpeza controlada de tempor\u00e1rios","description":"Acumulo de temporarios","asksTarget":false,"symptoms":["Acumulo de temporarios"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Falta de limpeza"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PRN-001.json'] = @'
{"id":"PRN-001","name":"Invent\u00e1rio de impressoras","description":"Levantar impressoras do computador","asksTarget":false,"symptoms":["Levantar impressoras do computador"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Instalacao ausente"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PRN-002.json'] = @'
{"id":"PRN-002","name":"Fila de impress\u00e3o","description":"Documentos presos na fila","asksTarget":false,"symptoms":["Documentos presos na fila"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Trabalho corrompido","Spooler"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PRN-003.json'] = @'
{"id":"PRN-003","name":"Servi\u00e7o Spooler parado","description":"Impressao nao funciona e Spooler cai","asksTarget":false,"symptoms":["Impressao nao funciona e Spooler cai"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Spooler parado","Driver"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PRN-004.json'] = @'
{"id":"PRN-004","name":"Impressora offline","description":"Impressora aparece offline","asksTarget":false,"symptoms":["Impressora aparece offline"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Energia","Cabo","Rede"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PRN-005.json'] = @'
{"id":"PRN-005","name":"Impressora de rede inacess\u00edvel","description":"Impressora de rede nao responde","asksTarget":true,"symptoms":["Impressora de rede nao responde"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["IP alterado","VLAN"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PRN-006.json'] = @'
{"id":"PRN-006","name":"Portas de impress\u00e3o","description":"Conferir para onde cada impressora envia","asksTarget":false,"symptoms":["Conferir para onde cada impressora envia"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Porta errada"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PRN-007.json'] = @'
{"id":"PRN-007","name":"P\u00e1gina de teste","description":"Validar impressao","asksTarget":false,"symptoms":["Validar impressao"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Sem impressora padrao"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PRN-008.json'] = @'
{"id":"PRN-008","name":"Servidor de impress\u00e3o","description":"Servidor de impressao inacessivel","asksTarget":true,"symptoms":["Servidor de impressao inacessivel"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Servidor","DNS","Rede"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PRN-009.json'] = @'
{"id":"PRN-009","name":"Scanner indispon\u00edvel","description":"Scanner nao aparece","asksTarget":false,"symptoms":["Scanner nao aparece"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Driver","WIA","Cabo"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/PRN-010.json'] = @'
{"id":"PRN-010","name":"Drivers de impress\u00e3o","description":"Erros ligados a driver","asksTarget":false,"symptoms":["Erros ligados a driver"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Driver incompativel"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/SEC-001.json'] = @'
{"id":"SEC-001","name":"Microsoft Defender","description":"Estado do antivirus","asksTarget":false,"symptoms":["Estado do antivirus"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Assinaturas antigas"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/SEC-002.json'] = @'
{"id":"SEC-002","name":"Verifica\u00e7\u00e3o r\u00e1pida antiv\u00edrus","description":"Verificacao rapida","asksTarget":false,"symptoms":["Verificacao rapida"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Suspeita de malware"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/SEC-003.json'] = @'
{"id":"SEC-003","name":"Verifica\u00e7\u00e3o completa antiv\u00edrus","description":"Verificacao completa","asksTarget":false,"symptoms":["Verificacao completa"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Suspeita persistente"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/SEC-004.json'] = @'
{"id":"SEC-004","name":"Amea\u00e7as detectadas","description":"Historico de ameacas","asksTarget":false,"symptoms":["Historico de ameacas"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Infeccao"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/SEC-005.json'] = @'
{"id":"SEC-005","name":"Windows Firewall","description":"Firewall desativado","asksTarget":false,"symptoms":["Firewall desativado"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Alteracao indevida"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/SEC-006.json'] = @'
{"id":"SEC-006","name":"BitLocker","description":"Criptografia do disco","asksTarget":false,"symptoms":["Criptografia do disco"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Protecao suspensa"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/SEC-007.json'] = @'
{"id":"SEC-007","name":"Postura geral de seguran\u00e7a","description":"Postura geral","asksTarget":false,"symptoms":["Postura geral"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Configuracoes fracas"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/VPN-001.json'] = @'
{"id":"VPN-001","name":"VPN n\u00e3o conecta","description":"VPN nao conecta","asksTarget":true,"symptoms":["VPN nao conecta"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Internet","Gateway","Cliente"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/VPN-002.json'] = @'
{"id":"VPN-002","name":"Autentica\u00e7\u00e3o VPN","description":"VPN recusa credencial","asksTarget":false,"symptoms":["VPN recusa credencial"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Senha","Conta","Horario"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/VPN-003.json'] = @'
{"id":"VPN-003","name":"VPN sem acesso a recursos internos","description":"VPN conecta sem acesso interno","asksTarget":true,"symptoms":["VPN conecta sem acesso interno"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Rotas","DNS","Permissao"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/VPN-004.json'] = @'
{"id":"VPN-004","name":"Rotas VPN","description":"Conferir rotas da VPN","asksTarget":false,"symptoms":["Conferir rotas da VPN"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Tunel parcial"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/VPN-005.json'] = @'
{"id":"VPN-005","name":"Servidor interno inacess\u00edvel","description":"Servidor nao responde","asksTarget":true,"symptoms":["Servidor nao responde"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Servidor","DNS","Firewall"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/VPN-006.json'] = @'
{"id":"VPN-006","name":"Compartilhamento SMB inacess\u00edvel","description":"Pasta de rede nao abre","asksTarget":true,"symptoms":["Pasta de rede nao abre"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["SMB","Credencial","DNS"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/VPN-007.json'] = @'
{"id":"VPN-007","name":"\u00c1rea de Trabalho Remota","description":"Acesso remoto falha","asksTarget":true,"symptoms":["Acesso remoto falha"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["RDP desabilitado","Firewall"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/VPN-008.json'] = @'
{"id":"VPN-008","name":"Sistema corporativo indispon\u00edvel","description":"Sistema fora do ar","asksTarget":true,"symptoms":["Sistema fora do ar"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Sistema","Rede","Proxy"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/WIN-001.json'] = @'
{"id":"WIN-001","name":"Vers\u00e3o e edi\u00e7\u00e3o do Windows","description":"Identificar o Windows","asksTarget":false,"symptoms":["Identificar o Windows"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Versao sem suporte"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/WIN-002.json'] = @'
{"id":"WIN-002","name":"Reinicializa\u00e7\u00e3o pendente","description":"Atualizacao aguardando reinicio","asksTarget":false,"symptoms":["Atualizacao aguardando reinicio"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Reinicio adiado"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/WIN-003.json'] = @'
{"id":"WIN-003","name":"Windows Update","description":"Atualizacoes falham","asksTarget":false,"symptoms":["Atualizacoes falham"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Servico","Espaco","WSUS"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/WIN-004.json'] = @'
{"id":"WIN-004","name":"Integridade SFC","description":"Arquivos de sistema suspeitos","asksTarget":false,"symptoms":["Arquivos de sistema suspeitos"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Corrupcao"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/WIN-005.json'] = @'
{"id":"WIN-005","name":"Imagem do Windows com DISM","description":"Imagem do Windows com problema","asksTarget":false,"symptoms":["Imagem do Windows com problema"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Componentes corrompidos"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/WIN-006.json'] = @'
{"id":"WIN-006","name":"Servi\u00e7os do Windows","description":"Servico especifico parado","asksTarget":false,"symptoms":["Servico especifico parado"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Dependencia","Configuracao"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"],"asksText":"Nome do servico (ex.: Spooler)"}
'@
$script:FelixData['knowledge-base/procedures/WIN-007.json'] = @'
{"id":"WIN-007","name":"Erros do sistema","description":"Erros recentes do sistema","asksTarget":false,"symptoms":["Erros recentes do sistema"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Variadas"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/WIN-008.json'] = @'
{"id":"WIN-008","name":"Aplicativos fechando","description":"Aplicativo fecha sozinho","asksTarget":false,"symptoms":["Aplicativo fecha sozinho"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Versao","Modulo defeituoso"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/WIN-009.json'] = @'
{"id":"WIN-009","name":"Invent\u00e1rio de programas","description":"Inventario de software","asksTarget":false,"symptoms":["Inventario de software"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Levantamento"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/WIN-010.json'] = @'
{"id":"WIN-010","name":"Programas desatualizados","description":"Software desatualizado","asksTarget":false,"symptoms":["Software desatualizado"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Sem atualizacao"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/WIN-011.json'] = @'
{"id":"WIN-011","name":"Repara\u00e7\u00e3o assistida de aplicativos","description":"Aplicativo da loja com defeito","asksTarget":false,"symptoms":["Aplicativo da loja com defeito"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Pacote corrompido"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
$script:FelixData['knowledge-base/procedures/WIN-012.json'] = @'
{"id":"WIN-012","name":"Programas e servi\u00e7os na inicializa\u00e7\u00e3o","description":"Inicializacao de programas e servicos","asksTarget":false,"symptoms":["Inicializacao de programas e servicos"],"questions":["Desde quando acontece e o que mudou?","Outros usuarios ou computadores tem o mesmo problema?"],"causes":["Item problematico"],"tests":["Verificacoes somente leitura exibidas na etapa Entender"],"tools":["PowerShell e ferramentas nativas do Windows"],"plan":["Coletar evidencias","Confirmar a causa","Aplicar a menor intervencao autorizada ou seguir a orientacao","Retestar"],"impact":"R0 nos testes; acoes informam o proprio nivel","risks":["Ver o impacto informado antes de cada acao; comparar hipoteses antes de agir"],"validation":["Testes repetidos sem falha","Usuario reproduz a tarefa com sucesso"],"escalation":["Falha persiste apos a intervencao","Varios usuarios afetados ou risco de perda de dados"]}
'@
function Read-FelixJson {
    param([string]$Path)
    $p = $Path.Replace('\', '/')
    foreach ($k in $script:FelixData.Keys) { if ($p.EndsWith("felix-embedded/$k")) { return ($script:FelixData[$k] | ConvertFrom-Json) } }
    Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
}

# -----------------------------------------------------------------------------
# FELIX 1.5.1 - SYSTEM HEALTH / FULL SCAN / QUICK FIX / AVAILABLE TOOLS
# New UI layer and tools. Existing diagnostic procedures are preserved.
# -----------------------------------------------------------------------------


function Get-FelixSmartctlReport {
    $command = Get-Command smartctl.exe -ErrorAction SilentlyContinue
    if (-not $command) {
        $common = @()
        if ($env:ProgramFiles) { $common += (Join-Path $env:ProgramFiles 'smartmontools\bin\smartctl.exe') }
        if (${env:ProgramFiles(x86)}) { $common += (Join-Path ${env:ProgramFiles(x86)} 'smartmontools\bin\smartctl.exe') }
        foreach ($path in $common) { if ($path -and (Test-Path -LiteralPath $path)) { $command = Get-Item -LiteralPath $path; break } }
    }
    if (-not $command) { return [pscustomobject]@{ Available=$false; Disks=@(); Note='smartctl nao instalado. Instale smartmontools pela biblioteca de ferramentas para leitura SMART ampliada.' } }
    $exe = if ($command.Source) { $command.Source } else { $command.FullName }
    $disks = @()
    try {
        $scanLines = @(& $exe --scan 2>$null | ForEach-Object { [string]$_ })
        foreach ($line in $scanLines) {
            $line = $line.Trim()
            if (-not $line -or $line.StartsWith('#')) { continue }
            if ($line -notmatch '^([^\s]+)(?:\s+-d\s+([^\s]+))?') { continue }
            $device = $Matches[1]
            $deviceType = [string]$Matches[2]
            $args = @('-a','-j')
            if ($deviceType) { $args += @('-d',$deviceType) }
            $args += $device
            try {
                $raw = @(& $exe @args 2>$null | ForEach-Object { [string]$_ })
                if (-not $raw.Count) { continue }
                $jsonText = $raw -join "`n"
                $data = $jsonText | ConvertFrom-Json -ErrorAction Stop
                $nvme = $data.nvme_smart_health_information_log
                $passed = $null
                if ($null -ne $data.smart_status -and $null -ne $data.smart_status.passed) { $passed = [bool]$data.smart_status.passed }
                $temperature = $null
                if ($nvme -and $null -ne $nvme.temperature) { $temperature = [int]$nvme.temperature }
                elseif ($data.temperature -and $null -ne $data.temperature.current) { $temperature = [int]$data.temperature.current }
                $wear = $null
                if ($nvme -and $null -ne $nvme.percentage_used) { $wear = [int]$nvme.percentage_used }
                $powerHours = $null
                if ($nvme -and $null -ne $nvme.power_on_hours) { $powerHours = [int64]$nvme.power_on_hours }
                elseif ($data.power_on_time -and $null -ne $data.power_on_time.hours) { $powerHours = [int64]$data.power_on_time.hours }
                $mediaErrors = $null
                if ($nvme -and $null -ne $nvme.media_errors) { $mediaErrors = [int64]$nvme.media_errors }
                $critical = $null
                if ($nvme -and $null -ne $nvme.critical_warning) { $critical = [int]$nvme.critical_warning }
                $model = ''
                if ($data.model_name) { $model = [string]$data.model_name }
                elseif ($data.product) { $model = [string]$data.product }
                $disks += [pscustomobject]@{
                    Device=$device; DeviceType=$deviceType; Model=$model; Passed=$passed
                    TemperatureC=$temperature; WearPercent=$wear; PowerOnHours=$powerHours
                    MediaErrors=$mediaErrors; CriticalWarning=$critical
                }
            } catch { $disks += [pscustomobject]@{ Device=$device; DeviceType=$deviceType; Model=''; Passed=$null; TemperatureC=$null; WearPercent=$null; PowerOnHours=$null; MediaErrors=$null; CriticalWarning=$null; Error=$_.Exception.Message } }
        }
        return [pscustomobject]@{ Available=$true; Disks=@($disks); Note=if($disks.Count){'Leitura SMART via smartctl.'}else{'smartctl instalado, mas nenhum disco compativel foi enumerado; verifique privilegios/controlador.'} }
    } catch {
        return [pscustomobject]@{ Available=$true; Disks=@($disks); Note=('Falha na enumeracao smartctl: ' + $_.Exception.Message) }
    }
}

function Get-FelixHealthSnapshot {
    $snapshot = [ordered]@{
        CollectedAt = (Get-Date).ToString('o')
        Computer = [Environment]::MachineName
        User = [Environment]::UserName
        OS = $null
        Uptime = $null
        CpuName = $null
        CpuLoad = $null
        RamTotalGB = $null
        RamUsedGB = $null
        RamUsedPercent = $null
        Volumes = @()
        PhysicalDisks = @()
        SmartctlAvailable = $false
        SmartctlDisks = @()
        SmartctlNote = ''
        DeviceErrors = @()
        Defender = $null
        Firewall = @()
        CriticalEvents = @()
        PendingReboot = $false
        Findings = @()
        CollectionNotes = @()
    }

    try {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
        $snapshot.OS = [pscustomobject]@{
            Caption = [string]$os.Caption
            Version = [string]$os.Version
            Build = [string]$os.BuildNumber
            LastBoot = $os.LastBootUpTime
        }
        if ($os.LastBootUpTime) { $snapshot.Uptime = (Get-Date) - [datetime]$os.LastBootUpTime }
        $totalKb = [double]$os.TotalVisibleMemorySize
        $freeKb = [double]$os.FreePhysicalMemory
        if ($totalKb -gt 0) {
            $snapshot.RamTotalGB = [math]::Round(($totalKb * 1KB) / 1GB, 1)
            $snapshot.RamUsedGB = [math]::Round((($totalKb - $freeKb) * 1KB) / 1GB, 1)
            $snapshot.RamUsedPercent = [math]::Round((($totalKb - $freeKb) / $totalKb) * 100, 0)
        }
    } catch { $snapshot.CollectionNotes += "Sistema operacional/memoria: $($_.Exception.Message)" }

    try {
        $cpu = @(Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop)
        if ($cpu.Count) {
            $snapshot.CpuName = [string]$cpu[0].Name
            $loads = @($cpu | Where-Object { $null -ne $_.LoadPercentage } | ForEach-Object { [double]$_.LoadPercentage })
            if ($loads.Count) { $snapshot.CpuLoad = [math]::Round(($loads | Measure-Object -Average).Average, 0) }
        }
    } catch { $snapshot.CollectionNotes += "CPU: $($_.Exception.Message)" }

    try {
        $snapshot.Volumes = @(
            Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction Stop |
            Where-Object { $_.Size -gt 0 } |
            ForEach-Object {
                $freePct = [math]::Round(100 * ([double]$_.FreeSpace / [double]$_.Size), 1)
                [pscustomobject]@{
                    Drive = [string]$_.DeviceID
                    Label = [string]$_.VolumeName
                    FileSystem = [string]$_.FileSystem
                    SizeGB = [math]::Round([double]$_.Size / 1GB, 1)
                    FreeGB = [math]::Round([double]$_.FreeSpace / 1GB, 1)
                    FreePercent = $freePct
                    UsedPercent = [math]::Round(100 - $freePct, 1)
                }
            }
        )
    } catch { $snapshot.CollectionNotes += "Volumes: $($_.Exception.Message)" }

    if (Get-Command Get-PhysicalDisk -ErrorAction SilentlyContinue) {
        try {
            $physical = @(Get-PhysicalDisk -ErrorAction Stop)
            foreach ($disk in $physical) {
                $reliability = $null
                if (Get-Command Get-StorageReliabilityCounter -ErrorAction SilentlyContinue) {
                    try { $reliability = Get-StorageReliabilityCounter -PhysicalDisk $disk -ErrorAction Stop } catch { }
                }
                $temp = $null
                $wear = $null
                $readErrors = $null
                $writeErrors = $null
                if ($reliability) {
                    if ($null -ne $reliability.Temperature) { $temp = [int]$reliability.Temperature }
                    if ($null -ne $reliability.Wear) { $wear = [int]$reliability.Wear }
                    if ($null -ne $reliability.ReadErrorsTotal) { $readErrors = [string]$reliability.ReadErrorsTotal }
                    if ($null -ne $reliability.WriteErrorsTotal) { $writeErrors = [string]$reliability.WriteErrorsTotal }
                }
                $snapshot.PhysicalDisks += [pscustomobject]@{
                    Name = [string]$disk.FriendlyName
                    Model = [string]$disk.Model
                    SerialNumber = $null
                    MediaType = [string]$disk.MediaType
                    BusType = [string]$disk.BusType
                    SizeGB = [math]::Round([double]$disk.Size / 1GB, 1)
                    HealthStatus = [string]$disk.HealthStatus
                    OperationalStatus = (@($disk.OperationalStatus) -join ', ')
                    TemperatureC = $temp
                    WearPercent = $wear
                    ReadErrors = $readErrors
                    WriteErrors = $writeErrors
                }
            }
        } catch { $snapshot.CollectionNotes += "Saude dos discos: $($_.Exception.Message)" }
    } else { $snapshot.CollectionNotes += 'Get-PhysicalDisk indisponivel; SMART detalhado requer smartmontools ou suporte do controlador.' }

    $smartReport = Get-FelixSmartctlReport
    $snapshot.SmartctlAvailable = [bool]$smartReport.Available
    $snapshot.SmartctlDisks = @($smartReport.Disks)
    $snapshot.SmartctlNote = [string]$smartReport.Note
    if (-not $smartReport.Available) { $snapshot.CollectionNotes += $smartReport.Note }
    if (Get-Command Get-PnpDevice -ErrorAction SilentlyContinue) {
        try { $snapshot.DeviceErrors = @(Get-PnpDevice -PresentOnly -ErrorAction Stop | Where-Object { $_.Status -ne 'OK' } | Select-Object -First 30 FriendlyName, Class, Status, Problem) }
        catch { $snapshot.CollectionNotes += "Dispositivos PnP: $($_.Exception.Message)" }
    }

    if (Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue) {
        try {
            $m = Get-MpComputerStatus -ErrorAction Stop
            $snapshot.Defender = [pscustomobject]@{
                AntivirusEnabled = [bool]$m.AntivirusEnabled
                RealTimeProtectionEnabled = [bool]$m.RealTimeProtectionEnabled
                AntispywareEnabled = [bool]$m.AntispywareEnabled
                SignatureAge = $m.AntivirusSignatureAge
            }
        } catch { $snapshot.CollectionNotes += "Microsoft Defender: $($_.Exception.Message)" }
    } else { $snapshot.CollectionNotes += 'Cmdlets do Defender indisponiveis neste computador.' }

    if (Get-Command Get-NetFirewallProfile -ErrorAction SilentlyContinue) {
        try { $snapshot.Firewall = @(Get-NetFirewallProfile -ErrorAction Stop | Select-Object Name, Enabled) }
        catch { $snapshot.CollectionNotes += "Firewall: $($_.Exception.Message)" }
    }

    try {
        $rebootKeys = @(
            'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending',
            'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
        )
        $snapshot.PendingReboot = [bool](@($rebootKeys | Where-Object { Test-Path -LiteralPath $_ }).Count -gt 0)
    } catch { $snapshot.CollectionNotes += "Reinicializacao pendente: $($_.Exception.Message)" }

    try {
        $from = (Get-Date).AddDays(-3)
        $systemEvents = @(Get-WinEvent -FilterHashtable @{ LogName='System'; Level=@(1,2); StartTime=$from } -MaxEvents 25 -ErrorAction SilentlyContinue)
        $appEvents = @(Get-WinEvent -FilterHashtable @{ LogName='Application'; Level=@(1,2); StartTime=$from } -MaxEvents 25 -ErrorAction SilentlyContinue)
        $snapshot.CriticalEvents = @($systemEvents + $appEvents | Select-Object -First 30 | ForEach-Object {
            [pscustomobject]@{ TimeCreated=$_.TimeCreated; LogName=$_.LogName; Provider=$_.ProviderName; Id=$_.Id; Level=$_.LevelDisplayName; Message=(Protect-FelixText (Limit-FelixText ([string]$_.Message) 300)) }
        })
    } catch { $snapshot.CollectionNotes += "Eventos do Windows: $($_.Exception.Message)" }

    $findings = New-Object System.Collections.Generic.List[object]
    if ($null -ne $snapshot.CpuLoad -and $snapshot.CpuLoad -ge 90) { $findings.Add([pscustomobject]@{ Status='CRITICO'; Area='CPU'; Message="Uso instantaneo elevado: $($snapshot.CpuLoad)%" }) }
    elseif ($null -ne $snapshot.CpuLoad -and $snapshot.CpuLoad -ge 80) { $findings.Add([pscustomobject]@{ Status='ATENCAO'; Area='CPU'; Message="Uso instantaneo: $($snapshot.CpuLoad)%" }) }
    if ($null -ne $snapshot.RamUsedPercent -and $snapshot.RamUsedPercent -ge 90) { $findings.Add([pscustomobject]@{ Status='CRITICO'; Area='RAM'; Message="Memoria em uso: $($snapshot.RamUsedPercent)%" }) }
    elseif ($null -ne $snapshot.RamUsedPercent -and $snapshot.RamUsedPercent -ge 80) { $findings.Add([pscustomobject]@{ Status='ATENCAO'; Area='RAM'; Message="Memoria em uso: $($snapshot.RamUsedPercent)%" }) }
    foreach ($v in $snapshot.Volumes) {
        if ($v.FreePercent -lt 10) { $findings.Add([pscustomobject]@{ Status='CRITICO'; Area='ARMAZENAMENTO'; Message="$($v.Drive) com $($v.FreePercent)% livre ($($v.FreeGB) GB)" }) }
        elseif ($v.FreePercent -lt 20) { $findings.Add([pscustomobject]@{ Status='ATENCAO'; Area='ARMAZENAMENTO'; Message="$($v.Drive) com $($v.FreePercent)% livre ($($v.FreeGB) GB)" }) }
    }
    foreach ($d in $snapshot.PhysicalDisks) {
        if ($d.HealthStatus -and $d.HealthStatus -notin @('Healthy','Unknown')) {
            $findings.Add([pscustomobject]@{ Status='CRITICO'; Area='DISCO'; Message="$($d.Name): HealthStatus $($d.HealthStatus) / $($d.OperationalStatus)" })
        }
        if ($null -ne $d.WearPercent -and $d.WearPercent -ge 90) {
            $findings.Add([pscustomobject]@{ Status='ATENCAO'; Area='DISCO'; Message="$($d.Name): desgaste reportado de $($d.WearPercent)%" })
        }
    }
    foreach ($sd in $snapshot.SmartctlDisks) {
        if ($sd.Passed -eq $false) { $findings.Add([pscustomobject]@{ Status='CRITICO'; Area='SMART'; Message="$($sd.Device) $($sd.Model): SMART reportou falha" }) }
        if ($null -ne $sd.CriticalWarning -and $sd.CriticalWarning -ne 0) { $findings.Add([pscustomobject]@{ Status='CRITICO'; Area='NVMe'; Message="$($sd.Device): critical_warning=$($sd.CriticalWarning)" }) }
        if ($null -ne $sd.MediaErrors -and $sd.MediaErrors -gt 0) { $findings.Add([pscustomobject]@{ Status='ATENCAO'; Area='SMART'; Message="$($sd.Device): media errors=$($sd.MediaErrors)" }) }
        if ($null -ne $sd.WearPercent -and $sd.WearPercent -ge 90) { $findings.Add([pscustomobject]@{ Status='ATENCAO'; Area='SMART'; Message="$($sd.Device): percentual de uso NVMe reportado de $($sd.WearPercent)%" }) }
    }
    if ($snapshot.DeviceErrors.Count -gt 0) { $findings.Add([pscustomobject]@{ Status='ATENCAO'; Area='DISPOSITIVOS'; Message="$($snapshot.DeviceErrors.Count) dispositivo(s) com status diferente de OK" }) }
    if ($snapshot.PendingReboot) { $findings.Add([pscustomobject]@{ Status='ATENCAO'; Area='WINDOWS'; Message='Ha indicacao de reinicializacao pendente' }) }
    if ($snapshot.Defender -and (-not $snapshot.Defender.AntivirusEnabled -or -not $snapshot.Defender.RealTimeProtectionEnabled)) {
        $findings.Add([pscustomobject]@{ Status='CRITICO'; Area='SEGURANCA'; Message='Microsoft Defender ou protecao em tempo real aparece desativado' })
    }
    if ($snapshot.Firewall.Count -gt 0 -and @($snapshot.Firewall | Where-Object { -not $_.Enabled }).Count -gt 0) {
        $findings.Add([pscustomobject]@{ Status='ATENCAO'; Area='FIREWALL'; Message='Um ou mais perfis do Firewall estao desativados' })
    }
    if ($snapshot.CriticalEvents.Count -ge 10) { $findings.Add([pscustomobject]@{ Status='ATENCAO'; Area='EVENTOS'; Message="$($snapshot.CriticalEvents.Count) eventos criticos/erro encontrados nos ultimos 3 dias (limite de coleta 30)" }) }
    $snapshot.Findings = @($findings.ToArray())
    return [pscustomobject]$snapshot
}

function Get-FelixStatusColor {
    param([string]$Status)
    switch ($Status) {
        'OK' { 'Green' }
        'NORMAL' { 'Green' }
        'ATENCAO' { 'Yellow' }
        'CRITICO' { 'Red' }
        'N/D' { 'DarkGray' }
        default { 'Gray' }
    }
}

function Write-FelixHealthBar {
    param($Ctx, [string]$Label, [double]$Percent, [int]$Width = 22)
    $p = [math]::Max(0, [math]::Min(100, $Percent))
    $filled = [int][math]::Round(($p / 100) * $Width)
    $bar = ('#' * $filled) + ('-' * ($Width - $filled))
    $status = if ($p -ge 90) { 'CRITICO' } elseif ($p -ge 80) { 'ATENCAO' } else { 'NORMAL' }
    Out-Felix $Ctx ('  {0,-14} [{1}] {2,5:N0}%  {3}' -f $Label, $bar, $p, $status) (Get-FelixStatusColor $status)
}

function Show-FelixSystemHealth {
    param($Ctx)
    Show-FelixHeader $Ctx 'SYSTEM HEALTH'
    Out-Felix $Ctx '  Coletando indicadores reais do computador...' 'DarkGray'
    $snap = Get-FelixHealthSnapshot
    Write-FelixLine $Ctx
    Out-Felix $Ctx ('  HOST: {0}    USER: {1}' -f $snap.Computer, $snap.User) 'White'
    if ($snap.OS) { Out-Felix $Ctx ('  OS: {0} | Build {1}' -f $snap.OS.Caption, $snap.OS.Build) 'Gray' }
    if ($snap.Uptime) { Out-Felix $Ctx ('  UPTIME: {0}d {1}h' -f [int]$snap.Uptime.TotalDays, $snap.Uptime.Hours) 'Gray' }
    Write-FelixLine $Ctx
    Out-Felix $Ctx '  PROCESSADOR / MEMORIA' 'Red'
    if ($snap.CpuName) { Out-Felix $Ctx ('  CPU: ' + (Limit-FelixText $snap.CpuName ([math]::Max(30,(Get-FelixTerminalWidth)-10)))) 'White' }
    if ($null -ne $snap.CpuLoad) { Write-FelixHealthBar $Ctx 'CPU LOAD' $snap.CpuLoad 24 } else { Out-Felix $Ctx '  CPU LOAD: N/D' 'DarkGray' }
    if ($null -ne $snap.RamUsedPercent) {
        Write-FelixHealthBar $Ctx 'RAM EM USO' $snap.RamUsedPercent 24
        Out-Felix $Ctx ('  RAM: {0} GB usados / {1} GB' -f $snap.RamUsedGB,$snap.RamTotalGB) 'Gray'
    } else { Out-Felix $Ctx '  RAM: N/D' 'DarkGray' }
    Write-FelixLine $Ctx
    Out-Felix $Ctx '  UNIDADES LOGICAS' 'Red'
    foreach ($v in $snap.Volumes) {
        $status = if ($v.FreePercent -lt 10) { 'CRITICO' } elseif ($v.FreePercent -lt 20) { 'ATENCAO' } else { 'NORMAL' }
        Out-Felix $Ctx ('  {0,-5} {1,7:N1} GB livres de {2,7:N1} GB  ({3,5:N1}% livre)  {4}' -f $v.Drive,$v.FreeGB,$v.SizeGB,$v.FreePercent,$status) (Get-FelixStatusColor $status)
    }
    if (-not $snap.Volumes.Count) { Out-Felix $Ctx '  Informacao de volumes indisponivel.' 'DarkGray' }
    Write-FelixLine $Ctx
    Out-Felix $Ctx '  LEITURA SMART DETALHADA' 'Red'
    if ($snap.SmartctlAvailable) {
        Out-Felix $Ctx ('  smartctl: DISPONIVEL | ' + $snap.SmartctlNote) 'Green'
        foreach ($sd in $snap.SmartctlDisks) {
            $smartColor = if ($sd.Passed -eq $false -or ($null -ne $sd.CriticalWarning -and $sd.CriticalWarning -ne 0)) { 'Red' } elseif ($sd.Passed -eq $true) { 'Green' } else { 'DarkGray' }
            $healthText = if ($null -eq $sd.Passed) { 'N/D' } elseif ($sd.Passed) { 'PASSED' } else { 'FAILED' }
            Out-Felix $Ctx ('  {0} | {1} | SMART {2}' -f $sd.Device,(Limit-FelixText $sd.Model 32),$healthText) $smartColor
            $detail = @()
            if ($null -ne $sd.TemperatureC) { $detail += "Temp $($sd.TemperatureC)C" }
            if ($null -ne $sd.WearPercent) { $detail += "NVMe used $($sd.WearPercent)%" }
            if ($null -ne $sd.PowerOnHours) { $detail += "Power-on $($sd.PowerOnHours)h" }
            if ($null -ne $sd.MediaErrors) { $detail += "Media errors $($sd.MediaErrors)" }
            if ($null -ne $sd.CriticalWarning) { $detail += "Critical warning $($sd.CriticalWarning)" }
            if ($detail.Count) { Out-Felix $Ctx ('      ' + ($detail -join ' | ')) 'Gray' }
        }
    } else { Out-Felix $Ctx '  smartctl nao instalado. Dados SMART detalhados podem nao estar disponiveis via Windows.' 'DarkGray' }
    Write-FelixLine $Ctx
    Out-Felix $Ctx '  SAUDE DOS DISCOS FISICOS' 'Red'
    foreach ($d in $snap.PhysicalDisks) {
        $diskStatus = if ($d.HealthStatus -eq 'Healthy') { 'OK' } elseif ($d.HealthStatus -and $d.HealthStatus -ne 'Unknown') { 'CRITICO' } else { 'N/D' }
        Out-Felix $Ctx ('  {0} | {1} | {2} GB | {3}' -f (Limit-FelixText $d.Name 30),$d.MediaType,$d.SizeGB,$d.HealthStatus) (Get-FelixStatusColor $diskStatus)
        $extras = @()
        if ($null -ne $d.TemperatureC) { $extras += "Temp $($d.TemperatureC)C" }
        if ($null -ne $d.WearPercent) { $extras += "Wear $($d.WearPercent)%" }
        if ($d.ReadErrors) { $extras += "Read errors $($d.ReadErrors)" }
        if ($d.WriteErrors) { $extras += "Write errors $($d.WriteErrors)" }
        if ($extras.Count) { Out-Felix $Ctx ('      ' + ($extras -join ' | ')) 'Gray' }
        else { Out-Felix $Ctx '      SMART detalhado/temperatura: N/D neste controlador. Use smartctl ou CrystalDiskInfo para leitura ampliada.' 'DarkGray' }
    }
    if (-not $snap.PhysicalDisks.Count) { Out-Felix $Ctx '  Get-PhysicalDisk indisponivel ou sem dados do controlador.' 'DarkGray' }
    Write-FelixLine $Ctx
    Out-Felix $Ctx '  SEGURANCA / DISPOSITIVOS' 'Red'
    if ($snap.Defender) {
        $defStatus = if ($snap.Defender.AntivirusEnabled -and $snap.Defender.RealTimeProtectionEnabled) { 'OK' } else { 'CRITICO' }
        Out-Felix $Ctx ('  Defender: AV={0} | Real-time={1} | Signatures age={2}' -f $snap.Defender.AntivirusEnabled,$snap.Defender.RealTimeProtectionEnabled,$snap.Defender.SignatureAge) (Get-FelixStatusColor $defStatus)
    } else { Out-Felix $Ctx '  Defender: N/D' 'DarkGray' }
    if ($snap.Firewall.Count) {
        foreach ($fw in $snap.Firewall) { Out-Felix $Ctx ('  Firewall {0}: {1}' -f $fw.Name,$fw.Enabled) (if ($fw.Enabled) {'Green'} else {'Red'}) }
    } else { Out-Felix $Ctx '  Firewall: N/D' 'DarkGray' }
    Out-Felix $Ctx ('  Dispositivos com erro: {0}' -f $snap.DeviceErrors.Count) (if ($snap.DeviceErrors.Count) {'Yellow'} else {'Green'})
    Out-Felix $Ctx ('  Reinicializacao pendente: {0}' -f $snap.PendingReboot) (if ($snap.PendingReboot) {'Yellow'} else {'Gray'})
    Write-FelixLine $Ctx
    if ($snap.Findings.Count) {
        Out-Felix $Ctx ('  ALERTAS ENCONTRADOS: {0}' -f $snap.Findings.Count) 'Red'
        foreach ($f in $snap.Findings) { Out-Felix $Ctx ('  [{0}] {1}: {2}' -f $f.Status,$f.Area,$f.Message) (Get-FelixStatusColor $f.Status) }
    } else { Out-Felix $Ctx '  Nenhum alerta foi identificado pelos indicadores coletados.' 'Green' }
    if ($snap.CollectionNotes.Count) {
        Write-FelixLine $Ctx
        Out-Felix $Ctx '  DADOS INDISPONIVEIS / OBSERVACOES' 'DarkGray'
        foreach ($n in $snap.CollectionNotes) { Out-Felix $Ctx ('  - ' + (Limit-FelixText $n ([math]::Max(45,(Get-FelixTerminalWidth)-8)))) 'DarkGray' }
    }
    $Ctx.LastHealthSnapshot = $snap
    Wait-Felix $Ctx
}

function Show-FelixFullSystemScan {
    param($Ctx)
    Show-FelixHeader $Ctx 'FULL SYSTEM SCAN'
    Out-Felix $Ctx '  Varredura somente leitura. Nenhuma configuracao sera alterada.' 'Gray'
    Out-Felix $Ctx '  Coletando hardware, armazenamento, seguranca, dispositivos e eventos...' 'Red'
    $snap = Get-FelixHealthSnapshot
    Write-FelixLine $Ctx
    $tests = @(
        [pscustomobject]@{ Name='Windows e uptime'; Status=$(if($snap.OS){'OK'}else{'INCONCLUSIVO'}); Detail=$(if($snap.OS){"$($snap.OS.Caption), build $($snap.OS.Build)"}else{'Nao foi possivel consultar'}) },
        [pscustomobject]@{ Name='CPU'; Status=$(if($null -eq $snap.CpuLoad){'INCONCLUSIVO'}elseif($snap.CpuLoad -ge 90){'ALERTA'}else{'OK'}); Detail=$(if($null -eq $snap.CpuLoad){'N/D'}else{"$($snap.CpuLoad)% de utilizacao instantanea"}) },
        [pscustomobject]@{ Name='Memoria RAM'; Status=$(if($null -eq $snap.RamUsedPercent){'INCONCLUSIVO'}elseif($snap.RamUsedPercent -ge 90){'FALHA'}elseif($snap.RamUsedPercent -ge 80){'ALERTA'}else{'OK'}); Detail=$(if($null -eq $snap.RamUsedPercent){'N/D'}else{"$($snap.RamUsedPercent)% em uso"}) },
        [pscustomobject]@{ Name='Volumes'; Status=$(if(-not $snap.Volumes.Count){'INCONCLUSIVO'}elseif(@($snap.Volumes | Where-Object FreePercent -lt 10).Count){'FALHA'}elseif(@($snap.Volumes | Where-Object FreePercent -lt 20).Count){'ALERTA'}else{'OK'}); Detail=(($snap.Volumes | ForEach-Object { "$($_.Drive) $($_.FreePercent)% livre" }) -join '; ') },
        [pscustomobject]@{ Name='Saude dos discos'; Status=$(if(-not $snap.PhysicalDisks.Count){'INCONCLUSIVO'}elseif(@($snap.PhysicalDisks | Where-Object { $_.HealthStatus -and $_.HealthStatus -notin @('Healthy','Unknown') }).Count){'FALHA'}else{'OK'}); Detail=$(if($snap.PhysicalDisks.Count){(($snap.PhysicalDisks | ForEach-Object { "$($_.Name): $($_.HealthStatus)" }) -join '; ')}else{'Get-PhysicalDisk nao retornou dados'}) },
        [pscustomobject]@{ Name='SMART detalhado'; Status=$(if(-not $snap.SmartctlAvailable){'INCONCLUSIVO'}elseif(@($snap.SmartctlDisks | Where-Object { $_.Passed -eq $false -or ($null -ne $_.CriticalWarning -and $_.CriticalWarning -ne 0) }).Count){'FALHA'}else{'OK'}); Detail=$(if($snap.SmartctlAvailable){"$($snap.SmartctlDisks.Count) disco(s) analisado(s) pelo smartctl"}else{'smartctl nao instalado; dados do controlador podem ser limitados'}) },
        [pscustomobject]@{ Name='Dispositivos'; Status=$(if($snap.DeviceErrors.Count){'ALERTA'}else{'OK'}); Detail="$($snap.DeviceErrors.Count) dispositivo(s) com erro" },
        [pscustomobject]@{ Name='Microsoft Defender'; Status=$(if(-not $snap.Defender){'INCONCLUSIVO'}elseif($snap.Defender.AntivirusEnabled -and $snap.Defender.RealTimeProtectionEnabled){'OK'}else{'FALHA'}); Detail=$(if($snap.Defender){"AV=$($snap.Defender.AntivirusEnabled), Real-time=$($snap.Defender.RealTimeProtectionEnabled)"}else{'N/D'}) },
        [pscustomobject]@{ Name='Firewall'; Status=$(if(-not $snap.Firewall.Count){'INCONCLUSIVO'}elseif(@($snap.Firewall | Where-Object { -not $_.Enabled }).Count){'ALERTA'}else{'OK'}); Detail=$(if($snap.Firewall.Count){(($snap.Firewall | ForEach-Object { "$($_.Name)=$($_.Enabled)" }) -join ', ')}else{'N/D'}) },
        [pscustomobject]@{ Name='Eventos recentes'; Status=$(if($snap.CriticalEvents.Count -ge 10){'ALERTA'}else{'OK'}); Detail="$($snap.CriticalEvents.Count) eventos criticos/erro coletados (ultimos 3 dias; maximo 30)" },
        [pscustomobject]@{ Name='Reinicializacao pendente'; Status=$(if($snap.PendingReboot){'ALERTA'}else{'OK'}); Detail=[string]$snap.PendingReboot }
    )
    foreach ($t in $tests) {
        $color = switch ($t.Status) { 'OK' {'Green'} 'ALERTA' {'Yellow'} 'FALHA' {'Red'} default {'DarkGray'} }
        Out-Felix $Ctx ('  [{0,-12}] {1,-28} {2}' -f $t.Status,$t.Name,(Limit-FelixText $t.Detail ([math]::Max(30,(Get-FelixTerminalWidth)-48)))) $color
    }
    Write-FelixLine $Ctx
    if ($snap.Findings.Count) {
        Out-Felix $Ctx '  PONTOS QUE MERECEM ATENCAO' 'Red'
        foreach ($f in $snap.Findings) { Out-Felix $Ctx ('  [{0}] {1}: {2}' -f $f.Status,$f.Area,$f.Message) (Get-FelixStatusColor $f.Status) }
    } else { Out-Felix $Ctx '  Nenhum problema foi confirmado pelos testes disponiveis.' 'Green' }
    $report = [ordered]@{
        product='FELIX'; version=$Ctx.Version; type='FULL_SYSTEM_SCAN'; collected_at=$snap.CollectedAt
        computer=$snap.Computer; user=$snap.User; snapshot=$snap; tests=$tests
        result=if(@($tests | Where-Object Status -in @('FALHA','ALERTA')).Count){'ATTENTION_REQUIRED'}else{'NO_ALERTS_FOUND'}
    }
    try {
        if (-not (Test-Path -LiteralPath $Ctx.ReportPath)) { New-Item -ItemType Directory -Path $Ctx.ReportPath -Force | Out-Null }
        $file = Join-Path $Ctx.ReportPath ('FELIX-SCAN-{0:yyyyMMdd-HHmmss}.json' -f (Get-Date))
        ($report | ConvertTo-Json -Depth 7) | Set-Content -LiteralPath $file -Encoding UTF8
        Out-Felix $Ctx ('  Relatorio salvo: ' + $file) 'Gray'
    } catch { Out-Felix $Ctx ('  Nao foi possivel salvar o relatorio: ' + $_.Exception.Message) 'Red' }
    $Ctx.LastHealthSnapshot = $snap
    Wait-Felix $Ctx
}

function Confirm-FelixQuickFix {
    param($Ctx, [string]$ActionName, [string]$Impact)
    Out-Felix $Ctx ('  ACAO: ' + $ActionName) 'White'
    Out-Felix $Ctx ('  IMPACTO: ' + $Impact) 'Yellow'
    $answer = Read-Felix $Ctx '  Executar agora? [S/N]'
    return ($answer -match '^(?i:s|sim|y|yes)$')
}

function Invoke-FelixQuickFix {
    param($Ctx, [string]$Id)
    $name = ''
    $impact = ''
    $needsAdmin = $false
    $long = $false
    switch ($Id) {
        'DNS' { $name='Limpar cache DNS'; $impact='O cache local sera esvaziado; novas consultas serao feitas quando necessario.'; $needsAdmin=$true }
        'TEMP' { $name='Limpar arquivos temporarios antigos do usuario'; $impact='Remove arquivos em %TEMP% com mais de 7 dias. Arquivos em uso serao ignorados; nada em Documentos/Downloads sera tocado.' }
        'SPOOLER' { $name='Reiniciar servico de impressao'; $impact='Impressoras podem ficar indisponiveis por alguns segundos; trabalhos em andamento podem ser afetados.'; $needsAdmin=$true }
        'SFC' { $name='Verificar e reparar arquivos do Windows (SFC)'; $impact='Pode levar varios minutos e consumir CPU/disco; nao desligue o computador durante a verificacao.'; $needsAdmin=$true; $long=$true }
        'DISM' { $name='Reparar imagem do Windows (DISM RestoreHealth)'; $impact='Pode levar varios minutos e utilizar Windows Update/WSUS e rede.'; $needsAdmin=$true; $long=$true }
        'DEFENDER' { $name='Atualizar assinaturas do Microsoft Defender'; $impact='Consulta a origem de atualizacao configurada pela politica da empresa.'; $needsAdmin=$true }
        'DEFSCAN' { $name='Executar verificacao rapida do Microsoft Defender'; $impact='A varredura pode aumentar temporariamente o uso de CPU e disco.'; $needsAdmin=$true; $long=$true }
        default { Out-Felix $Ctx 'Acao rapida desconhecida.' 'Red'; return }
    }
    if ($needsAdmin -and -not $Ctx.IsAdmin) {
        Out-Felix $Ctx 'Esta acao exige PowerShell executado como Administrador. Nenhuma alteracao foi feita.' 'Red'
        Wait-Felix $Ctx
        return
    }
    if (-not (Confirm-FelixQuickFix $Ctx $name $impact)) {
        Out-Felix $Ctx 'Cancelado. Nenhuma alteracao foi feita.' 'Gray'
        Start-Sleep -Milliseconds 350
        return
    }
    $previous = $script:FelixActiveContext
    $script:FelixActiveContext = $Ctx
    try {
        Out-Felix $Ctx ''
        Out-Felix $Ctx '  FELIX // EXECUTANDO' 'Red'
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $resultText = ''
        $exitCode = 0
        switch ($Id) {
            'DNS' {
                if (Get-Command Clear-DnsClientCache -ErrorAction SilentlyContinue) { Clear-DnsClientCache -ErrorAction Stop }
                else { $p = Native -Exe 'ipconfig.exe' -Arguments @('/flushdns'); if ($p.Code -ne 0) { throw $p.Text }; $resultText=$p.Text }
                $resolved = $false
                try { $null = Resolve-DnsName -Name 'www.microsoft.com' -Type A -ErrorAction Stop; $resolved = $true } catch { }
                if ($resolved) { $resultText = 'Cache DNS limpo. Teste de resolucao de www.microsoft.com concluido.' }
                else { $resultText = 'Cache DNS limpo. O teste externo de resolucao nao confirmou resposta; verifique conectividade/politica DNS.' }
            }
            'TEMP' {
                $root = [IO.Path]::GetTempPath()
                $cutoff = (Get-Date).AddDays(-7)
                [long]$bytes = 0; [int]$count = 0; [int]$failed = 0
                $files = @(Get-ChildItem -LiteralPath $root -File -Recurse -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt $cutoff -and -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) })
                foreach ($f in $files) { try { $len=$f.Length; Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $bytes += $len; $count++ } catch { $failed++ } }
                $resultText = ('{0} arquivo(s) removido(s), {1:N1} MB liberados. {2} arquivo(s) ignorado(s)/em uso.' -f $count,($bytes/1MB),$failed)
            }
            'SPOOLER' {
                $svc = Get-Service -Name Spooler -ErrorAction Stop
                Restart-Service -Name Spooler -Force -ErrorAction Stop
                $svc = Get-Service -Name Spooler -ErrorAction Stop
                if ($svc.Status -ne 'Running') { throw "Spooler nao ficou em execucao: $($svc.Status)" }
                $resultText = 'Spooler reiniciado e confirmado em execucao.'
            }
            'SFC' {
                $p = Native -Exe 'sfc.exe' -Arguments @('/scannow') -Animate
                $exitCode = $p.Code; $resultText = $p.Text
                if ($exitCode -ne 0) { throw "SFC retornou codigo $exitCode. $resultText" }
                if ($resultText -match '(?i)did not find any integrity violations|nao encontrou nenhuma violacao de integridade') { $resultText='SFC concluiu: nenhuma violacao de integridade encontrada.' }
                elseif ($resultText -match '(?i)successfully repaired|reparou com exito|reparou arquivos') { $resultText='SFC concluiu e informou reparo de arquivos. Consulte CBS.log para detalhes.' }
                else { $resultText='SFC terminou sem codigo de erro. Revise o resumo do comando e CBS.log para confirmar o estado.' }
            }
            'DISM' {
                $p = Native -Exe 'dism.exe' -Arguments @('/Online','/Cleanup-Image','/RestoreHealth','/English') -Animate
                $exitCode = $p.Code; $resultText = $p.Text
                if ($exitCode -ne 0) { throw "DISM retornou codigo $exitCode. $resultText" }
                $resultText='DISM RestoreHealth terminou sem erro reportado pelo processo. Recomenda-se executar SFC /scannow em seguida e revisar DISM.log.'
            }
            'DEFENDER' {
                if (-not (Get-Command Update-MpSignature -ErrorAction SilentlyContinue)) { throw 'Cmdlet Update-MpSignature indisponivel.' }
                Update-MpSignature -ErrorAction Stop
                $status = Get-MpComputerStatus -ErrorAction Stop
                $resultText = "Assinaturas atualizadas. Antimalware signature age: $($status.AntivirusSignatureAge) dia(s)."
            }
            'DEFSCAN' {
                if (-not (Get-Command Start-MpScan -ErrorAction SilentlyContinue)) { throw 'Cmdlet Start-MpScan indisponivel.' }
                Start-MpScan -ScanType QuickScan -ErrorAction Stop
                $resultText = 'Solicitacao de verificacao rapida enviada ao Microsoft Defender. Consulte Historico de protecao para resultado final.'
            }
        }
        $sw.Stop()
        Out-Felix $Ctx ('  [OK] ' + $resultText) 'Green'
        Out-Felix $Ctx ('  Duracao: ' + $sw.Elapsed.ToString('mm\:ss')) 'Gray'
        Write-FelixLog $Ctx 'quickfix.done' "${Id}: $resultText" 'INFO'
    } catch {
        Out-Felix $Ctx ('  [FALHA] ' + (Protect-FelixText $_.Exception.Message)) 'Red'
        Write-FelixLog $Ctx 'quickfix.error' "$Id`: $($_.Exception.Message)" 'ERROR'
    } finally { $script:FelixActiveContext = $previous }
    Wait-Felix $Ctx
}

function Show-FelixQuickFix {
    param($Ctx)
    while ($true) {
        Show-FelixHeader $Ctx 'QUICK FIX'
        Out-Felix $Ctx '  Escolha uma acao. O FELIX pedira uma unica confirmacao antes de alterar o computador.' 'Gray'
        Write-FelixLine $Ctx
        Out-Felix $Ctx '  [1] Limpar cache DNS' 'White'
        Out-Felix $Ctx '  [2] Limpar temporarios antigos do usuario (mais de 7 dias)' 'White'
        Out-Felix $Ctx '  [3] Reiniciar servico de impressao' 'White'
        Out-Felix $Ctx '  [4] Verificar e reparar arquivos do Windows (SFC)' 'White'
        Out-Felix $Ctx '  [5] Reparar imagem do Windows (DISM)' 'White'
        Out-Felix $Ctx '  [6] Atualizar assinaturas do Defender' 'White'
        Out-Felix $Ctx '  [7] Verificacao rapida do Defender' 'White'
        Write-FelixLine $Ctx
        Out-Felix $Ctx '  [0] VOLTAR' 'Gray'
        $choice = Read-Felix $Ctx 'FELIX >'
        switch ($choice) {
            '1' { Invoke-FelixQuickFix $Ctx 'DNS' }
            '2' { Invoke-FelixQuickFix $Ctx 'TEMP' }
            '3' { Invoke-FelixQuickFix $Ctx 'SPOOLER' }
            '4' { Invoke-FelixQuickFix $Ctx 'SFC' }
            '5' { Invoke-FelixQuickFix $Ctx 'DISM' }
            '6' { Invoke-FelixQuickFix $Ctx 'DEFENDER' }
            '7' { Invoke-FelixQuickFix $Ctx 'DEFSCAN' }
            '0' { return }
            default { if ($choice) { Out-Felix $Ctx 'Opcao invalida.' 'Red'; Start-Sleep -Milliseconds 250 } }
        }
    }
}

$script:FelixExternalTools = @(
    [pscustomobject]@{ Name='CrystalDiskInfo'; Purpose='Saude SMART, temperatura e informacoes de HDD/SSD/NVMe'; Url='https://crystalmark.info/en/software/CrystalDiskInfo/'; WingetId='CrystalDewWorld.CrystalDiskInfo'; License='MIT / open source'; Note='Ferramenta recomendada para leitura detalhada de SMART.' },
    [pscustomobject]@{ Name='smartmontools'; Purpose='Leitura SMART detalhada por smartctl em ATA/SATA, SCSI/SAS e NVMe compativeis'; Url='https://www.smartmontools.org/'; WingetId='smartmontools.smartmontools'; License='GPL-2.0'; Note='O FELIX usa smartctl se instalado; o acesso depende do controlador, do driver e de privilegios.' },
    [pscustomobject]@{ Name='HopToDesk'; Purpose='Acesso remoto e suporte assistido'; Url='https://www.hoptodesk.com/download'; WingetId=''; License='Gratuito para uso pessoal e empresarial, conforme termos do fornecedor'; Note='Requer autorizacao do usuario e politica corporativa para acesso remoto.' },
    [pscustomobject]@{ Name='Driver Booster'; Purpose='Inventario e atualizacao assistida de drivers'; Url='https://www.iobit.com/en/driver-booster.php'; WingetId=''; License='Proprietario'; Note='Revise a EULA e a licenca por computador antes de uso empresarial. Priorize drivers do fabricante e Windows Update.' },
    [pscustomobject]@{ Name='Microsoft Sysinternals'; Purpose='Process Explorer, Autoruns, TCPView, RAMMap e Process Monitor'; Url='https://learn.microsoft.com/en-us/sysinternals/downloads/'; WingetId=''; License='Termos Microsoft Sysinternals'; Note='Baixar somente da Microsoft. Alguns pacotes Winget de terceiros podem estar desatualizados.' },
    [pscustomobject]@{ Name='BleachBit'; Purpose='Limpeza seletiva de cache e arquivos temporarios'; Url='https://www.bleachbit.org/download/windows'; WingetId='BleachBit.BleachBit'; License='GPL-3.0'; Note='Utilize Preview antes de limpar; revisar cada categoria.' },
    [pscustomobject]@{ Name='HWiNFO'; Purpose='Sensores e inventario detalhado de hardware'; Url='https://www.hwinfo.com/download/'; WingetId=''; License='Comercial: Pro para HWiNFO 64/ARM64'; Note='A versao gratuita nao e licenciada para ambiente comercial; adquirir Pro antes de uso corporativo.' },
    [pscustomobject]@{ Name='WizTree'; Purpose='Localizar pastas e arquivos que ocupam mais espaco'; Url='https://www.diskanalyzer.com/download'; WingetId=''; License='Uso comercial exige Supporter Code/licenca por local'; Note='Nao remover arquivos automaticamente. Revisar EULA para uso empresarial.' },
    [pscustomobject]@{ Name='7-Zip'; Purpose='Compactacao e extracao de arquivos'; Url='https://www.7-zip.org/'; WingetId='7zip.7zip'; License='LGPL / open source'; Note='Instalacao opcional por WinGet.' },
    [pscustomobject]@{ Name='VLC Media Player'; Purpose='Reproducao e diagnostico de audio/video'; Url='https://www.videolan.org/vlc/'; WingetId='VideoLAN.VLC'; License='GPL / open source'; Note='Instalacao opcional por WinGet.' },
    [pscustomobject]@{ Name='Notepad++'; Purpose='Editor de texto e logs'; Url='https://notepad-plus-plus.org/downloads/'; WingetId='Notepad++.Notepad++'; License='GPL / open source'; Note='Instalacao opcional por WinGet.' }
)

function Install-FelixToolWithWinget {
    param($Ctx, $Tool)
    if (-not $Tool.WingetId) {
        Out-Felix $Ctx 'Esta ferramenta nao possui instalacao automatica configurada. Abra a pagina oficial.' 'Yellow'
        return
    }
    $wg = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $wg) { Out-Felix $Ctx 'WinGet nao esta instalado ou nao esta disponivel para este usuario.' 'Red'; return }
    Out-Felix $Ctx ('  Pacote: ' + $Tool.WingetId) 'White'
    Out-Felix $Ctx ('  Licenca: ' + $Tool.License) 'Gray'
    Out-Felix $Ctx '  O WinGet exibira os detalhes e eventuais acordos do pacote antes da instalacao.' 'Yellow'
    $confirm = Read-Felix $Ctx '  Consultar pacote e instalar? [S/N]'
    if ($confirm -notmatch '^(?i:s|sim|y|yes)$') { Out-Felix $Ctx 'Instalacao cancelada.' 'Gray'; return }
    try {
        $show = Start-Process -FilePath $wg.Source -ArgumentList @('show','--id',$Tool.WingetId,'--exact','--source','winget') -NoNewWindow -Wait -PassThru
        if ($show.ExitCode -ne 0) { throw "WinGet nao confirmou o pacote (codigo $($show.ExitCode)). Nenhuma instalacao iniciada." }
        Out-Felix $Ctx '  Iniciando instalador oficial do repositorio WinGet. Siga as telas e os acordos apresentados.' 'Red'
        $install = Start-Process -FilePath $wg.Source -ArgumentList @('install','--id',$Tool.WingetId,'--exact','--source','winget') -NoNewWindow -Wait -PassThru
        if ($install.ExitCode -eq 0) { Out-Felix $Ctx '  [OK] WinGet terminou com codigo 0. Confira o aplicativo no menu Iniciar.' 'Green' }
        else { Out-Felix $Ctx "  [FALHA] WinGet terminou com codigo $($install.ExitCode)." 'Red' }
    } catch { Out-Felix $Ctx ('  Erro: ' + $_.Exception.Message) 'Red' }
}

function Show-FelixAvailableTools {
    param($Ctx)
    while ($true) {
        Show-FelixHeader $Ctx 'AVAILABLE TOOLS / DOWNLOAD CENTER'
        Out-Felix $Ctx '  Ferramentas externas. Origem oficial e licenca aparecem antes da instalacao.' 'Gray'
        Write-FelixLine $Ctx
        for ($i = 0; $i -lt $script:FelixExternalTools.Count; $i++) {
            $tool = $script:FelixExternalTools[$i]
            $method = if ($tool.WingetId) { 'WINGET' } else { 'SITE OFICIAL' }
            Out-Felix $Ctx ('  [{0,2}] {1,-24} {2}' -f ($i + 1),$tool.Name,$method) 'White'
            Out-Felix $Ctx ('      ' + (Limit-FelixText $tool.Purpose ([math]::Max(35,(Get-FelixTerminalWidth)-14)))) 'Gray'
        }
        Write-FelixLine $Ctx
        Out-Felix $Ctx '  [0] VOLTAR' 'Gray'
        $choice = Read-Felix $Ctx 'FELIX >'
        if ($choice -eq '0' -or $null -eq $choice) { return }
        $n = 0
        if (-not [int]::TryParse($choice,[ref]$n) -or $n -lt 1 -or $n -gt $script:FelixExternalTools.Count) { Out-Felix $Ctx 'Opcao invalida.' 'Red'; continue }
        $tool = $script:FelixExternalTools[$n - 1]
        Show-FelixHeader $Ctx $tool.Name
        Out-Felix $Ctx $tool.Purpose 'White'
        Out-Felix $Ctx ('  LICENCA: ' + $tool.License) 'Yellow'
        Out-Felix $Ctx ('  NOTA: ' + $tool.Note) 'Gray'
        Out-Felix $Ctx ('  SITE: ' + $tool.Url) 'Gray'
        Write-FelixLine $Ctx
        if ($tool.WingetId) { Out-Felix $Ctx '  [1] Instalar/consultar pelo WinGet' 'White' }
        Out-Felix $Ctx '  [W] Abrir pagina oficial de download' 'White'
        Out-Felix $Ctx '  [0] Voltar' 'Gray'
        $action = Read-Felix $Ctx 'FELIX >'
        if ($action -eq '1' -and $tool.WingetId) { Install-FelixToolWithWinget $Ctx $tool; Wait-Felix $Ctx }
        elseif ($action -match '^(?i:w)$') {
            try { Start-Process -FilePath $tool.Url -ErrorAction Stop | Out-Null; Out-Felix $Ctx 'Pagina oficial aberta no navegador padrao.' 'Green' }
            catch { Out-Felix $Ctx ('Nao foi possivel abrir o navegador: ' + $_.Exception.Message) 'Red' }
            Wait-Felix $Ctx
        }
    }
}

function Show-FelixCategoryMenu {
    param($Ctx, $Category)
    while ($true) {
        Show-FelixHeader $Ctx $Category.name
        $width = Get-FelixTerminalWidth
        $nameWidth = [math]::Max(30,$width - 14)
        for ($i = 0; $i -lt @($Category.procedures).Count; $i++) {
            $p = @($Category.procedures)[$i]
            $isReady = $Ctx.Procedures.ContainsKey($p.id)
            $label = Limit-FelixText $p.name $nameWidth
            if ($isReady) { Out-Felix $Ctx ('  [{0,2}] {1}' -f ($i + 1),$label) 'White' }
            else { Out-Felix $Ctx ('  [{0,2}] {1}  [EM DESENVOLVIMENTO]' -f ($i + 1),$label) 'DarkGray' }
        }
        Write-FelixLine $Ctx
        Out-Felix $Ctx '  [0] VOLTAR' 'Gray'
        $c = Read-Felix $Ctx 'FELIX >'
        if ($null -eq $c -or $c -eq '0') { return }
        $n = 0
        if ([int]::TryParse($c,[ref]$n) -and $n -ge 1 -and $n -le @($Category.procedures).Count) {
            $p = @($Category.procedures)[$n - 1]
            if ($Ctx.Procedures.ContainsKey($p.id)) { Invoke-FelixProcedure -Ctx $Ctx -Id $p.id }
            else { Out-Felix $Ctx 'Esta ferramenta ainda nao possui implementacao executavel nesta versao.' 'Yellow'; Wait-Felix $Ctx }
        } elseif ($c) { Out-Felix $Ctx 'Opcao invalida.' 'Red' }
    }
}

function Request-FelixAuthorization {
    param($Ctx, $Action)
    $level = $Action.Level
    if ($level -notin 'R0','R1','R2','R3') { return @{ Allowed=$false; Reason="Nivel de impacto invalido: $level" } }
    if ($level -eq 'R0') { return @{ Allowed=$true; Reason='Somente leitura' } }
    if ($Action.RequiresAdmin -and -not $Ctx.IsAdmin) { return @{ Allowed=$false; Reason='Requer PowerShell aberto como Administrador' } }
    if ($Action.DropsConnection -and $Ctx.RemoteSession) { return @{ Allowed=$false; Reason='Bloqueado: a acao poderia derrubar sua sessao remota' } }
    if ($level -eq 'R3' -and -not $Action.Reversal) { return @{ Allowed=$false; Reason='Bloqueado: acao R3 sem plano de reversao' } }
    if ($level -eq 'R3') {
        $phrase = "CONFIRMO $($Ctx.ComputerName)"
        $ok = (Read-Felix $Ctx "Alto impacto. Digite exatamente: $phrase") -ceq $phrase
    } else {
        $ok = (Read-Felix $Ctx 'Executar agora? [S/N]') -match '^(?i:s|sim|y|yes)$'
    }
    if ($ok) { return @{ Allowed=$true; Reason='Autorizado pelo tecnico' } }
    return @{ Allowed=$false; Reason='Cancelado pelo tecnico' }
}

function Invoke-FelixProcedure {
    param($Ctx, [string]$Id)
    $doc = Get-FelixProcedureDoc $Ctx $Id
    $Ctx.Params = @{}
    Show-FelixHeader $Ctx $doc.name
    Out-Felix $Ctx (Limit-FelixText $doc.description ([math]::Max(40,(Get-FelixTerminalWidth)-6))) 'Gray'
    if ($doc.asksTarget -and -not (Read-FelixTarget $Ctx $Id)) { Out-Felix $Ctx 'Destino nao informado. Operacao cancelada.' 'Yellow'; Wait-Felix $Ctx; return }
    if ($doc.asksText) {
        $value = Read-Felix $Ctx $doc.asksText
        if (-not $value) { Out-Felix $Ctx 'Parametro obrigatorio ausente.' 'Yellow'; Wait-Felix $Ctx; return }
        $Ctx.Params.Text = $value
    }
    Out-Felix $Ctx 'Executando diagnostico...' 'Red'
    $before = Invoke-FelixDiagnosis $Ctx $Id
    Show-FelixDiagnosis $Ctx $before
    $plan = Get-FelixPlan $Ctx $Id $before
    if ($plan.Findings.Count) {
        Write-FelixLine $Ctx
        Out-Felix $Ctx 'PROBLEMAS / ALERTAS' 'Red'
        foreach ($f in $plan.Findings) {
            $c = if ($f.Class -in @('CONFIRMADO','PROVAVEL')) {'Red'} elseif ($f.Class -eq 'HIPOTESE') {'Yellow'} else {'DarkGray'}
            Out-Felix $Ctx ('  ' + $f.Text) $c
            if ($f.Evidence) { Out-Felix $Ctx ('    Evidencia: ' + (Limit-FelixText $f.Evidence ([math]::Max(40,(Get-FelixTerminalWidth)-14)))) 'Gray' }
        }
    } else { Out-Felix $Ctx 'Nenhuma falha detectada pelos testes disponiveis.' 'Green' }
    $actionsTaken = @()
    if ($plan.Actions.Count -eq 1) {
        $record = Invoke-FelixAction $Ctx $plan.Actions[0]
        $actionsTaken += $record
        if ($record.status -eq 'EXECUTADO') {
            Out-Felix $Ctx 'Validando resultado...' 'Red'
            $after = Invoke-FelixDiagnosis $Ctx $Id
            Show-FelixDiagnosis $Ctx $after
        }
    } elseif ($plan.Actions.Count -gt 1) {
        Write-FelixLine $Ctx
        Out-Felix $Ctx 'CORRECOES DISPONIVEIS' 'Red'
        for ($i=0; $i -lt $plan.Actions.Count; $i++) {
            $a=$plan.Actions[$i]
            Out-Felix $Ctx ('  [{0}] {1} ({2})' -f ($i+1),$a.Title,$a.Level) 'White'
            Out-Felix $Ctx ('      ' + $a.Impact) 'Gray'
        }
        Out-Felix $Ctx '  [0] Nao executar' 'Gray'
        $pick = Read-Felix $Ctx 'Escolha a correcao'
        $idx=0
        if ([int]::TryParse($pick,[ref]$idx) -and $idx -ge 1 -and $idx -le $plan.Actions.Count) {
            $record = Invoke-FelixAction $Ctx $plan.Actions[$idx-1]
            $actionsTaken += $record
            if ($record.status -eq 'EXECUTADO') {
                Out-Felix $Ctx 'Validando resultado...' 'Red'
                $after = Invoke-FelixDiagnosis $Ctx $Id
                Show-FelixDiagnosis $Ctx $after
            }
        }
    } else {
        if ($plan.Findings.Count) { Out-Felix $Ctx 'Nao ha correcao automatica registrada para estes achados. Veja a orientacao acima.' 'Yellow' }
    }
    $runId = 'FELIX-{0:yyyyMMdd-HHmmss}-{1}-{2}' -f (Get-Date),$Id,([guid]::NewGuid().ToString('N').Substring(0,4))
    $case = [ordered]@{ run_id=$runId; data_hora=(Get-Date).ToString('o'); computador=$Ctx.ComputerName; usuario=$Ctx.UserName; procedimento=$Id; ferramenta=$doc.name; parametros=$Ctx.Params; testes_iniciais=@($before.Tests); achados=@($plan.Findings | Select-Object Class,Text,Evidence); acoes=@($actionsTaken); versao=$Ctx.Version; simulacao=[bool]$Ctx.Simulation }
    try { $path=Save-FelixReport $Ctx $case; Out-Felix $Ctx ('Relatorio: ' + $path) 'Gray' } catch { Out-Felix $Ctx ('Falha ao salvar relatorio: ' + $_.Exception.Message) 'Red' }
    Wait-Felix $Ctx
}

function Start-FelixMenu {
    param($Ctx)
    $allCategories = @(Get-FelixCatalog -Ctx $Ctx)
    $categories = @($allCategories | Where-Object { $_.prefix -ne 'AD' })
    while ($true) {
        Show-FelixHeader $Ctx 'COMMAND CENTER'
        $width = Get-FelixTerminalWidth
        if ($width -ge 150) { Enable-FelixScopePanel $Ctx } else { $Ctx.ScopePanel = $null }
        $osCaption = 'Windows'
        try { $osCaption = (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).Caption } catch { }
        $access = if ($Ctx.IsAdmin) { 'ADMINISTRADOR' } else { 'PADRAO' }
        Out-Felix $Ctx ('  HOST: {0}    USER: {1}    ACCESS: {2}' -f $Ctx.ComputerName,$Ctx.UserName,$access) 'Gray'
        Out-Felix $Ctx ('  OS: ' + (Limit-FelixText $osCaption ([math]::Max(30,$width-12)))) 'Gray'
        Write-FelixLine $Ctx
        Out-Felix $Ctx '  [01] SYSTEM HEALTH              Visao geral de hardware, discos, RAM e seguranca' 'White'
        Out-Felix $Ctx '  [02] FULL SYSTEM SCAN            Varredura completa e relatorio de achados' 'White'
        Out-Felix $Ctx '  [03] QUICK FIX                   Reparos diretos: selecionar, confirmar e executar' 'White'
        Out-Felix $Ctx '  [04] AVAILABLE TOOLS             Downloads e instaladores de ferramentas oficiais' 'White'
        Write-FelixLine $Ctx
        $menuLabels = @(
            'INTERNET E REDE',
            'IMPRESSORAS E SCANNERS',
            'COMPUTADOR LENTO E TRAVAMENTOS',
            'WINDOWS E PROGRAMAS',
            'HARDWARE E PERIFERICOS',
            'VPN E SERVIDORES',
            'CONTAS E PERMISSOES',
            'SEGURANCA',
            'LINUX UBUNTU'
        )
        for ($i=0; $i -lt $categories.Count; $i++) {
            $label = if ($i -lt $menuLabels.Count) { $menuLabels[$i] } else { $categories[$i].name.ToUpperInvariant() }
            Out-Felix $Ctx ('  [{0,2}] {1}' -f ($i+5),$label) 'White'
        }
        Write-FelixLine $Ctx
        Out-Felix $Ctx '  [I] INVENTARIO     [R] HISTORICO     [A] ANIMACOES     [H] AJUDA     [0] SAIR' 'Red'
        Write-FelixLine $Ctx
        $c = Read-Felix $Ctx 'FELIX >'
        if ($null -eq $c -or $c -eq '0') { return }
        switch ($c.ToUpperInvariant()) {
            '1' { Show-FelixSystemHealth $Ctx; continue }
            '01' { Show-FelixSystemHealth $Ctx; continue }
            '2' { Show-FelixFullSystemScan $Ctx; continue }
            '02' { Show-FelixFullSystemScan $Ctx; continue }
            '3' { Show-FelixQuickFix $Ctx; continue }
            '03' { Show-FelixQuickFix $Ctx; continue }
            '4' { Show-FelixAvailableTools $Ctx; continue }
            '04' { Show-FelixAvailableTools $Ctx; continue }
            'I' { Show-FelixInventory -Ctx $Ctx; continue }
            'R' { Show-FelixHistory -Ctx $Ctx; continue }
            'A' { Show-FelixAnimationSettings -Ctx $Ctx; continue }
            'H' { Show-FelixHelp -Ctx $Ctx; continue }
            default {
                $n=0
                if ([int]::TryParse($c,[ref]$n) -and $n -ge 5 -and $n -le ($categories.Count+4)) {
                    Show-FelixCategoryMenu $Ctx $categories[$n-5]
                } else { Out-Felix $Ctx 'Opcao invalida.' 'Red'; Start-Sleep -Milliseconds 200 }
            }
        }
    }
}


$script:FelixVersion = '1.5.1'
$dataPath = Join-Path $env:LOCALAPPDATA 'FELIX'
$ctx = New-FelixContext -Root (Join-Path $env:TEMP 'felix-embedded') -DataPath $dataPath
Write-FelixLog $ctx 'session.start' "usuario=$($ctx.UserName) admin=$($ctx.IsAdmin)"
try { Show-FelixSplash $ctx; Start-FelixMenu $ctx } finally { Write-FelixLog $ctx 'session.end' 'fim' }
}
