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
