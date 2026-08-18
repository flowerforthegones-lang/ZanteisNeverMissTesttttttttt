# ==========================================
#  ZANTEIS NEVER MISS - PC Security Check
#  Script 100% local, sem downloads externos
# ==========================================

$ErrorActionPreference = "SilentlyContinue"
$startTime = Get-Date

function Show-Banner {
    Clear-Host
    Write-Host ""
    Write-Host "  ███████╗ █████╗ ███╗   ██╗████████╗███████╗██╗███████╗" -ForegroundColor Cyan
    Write-Host "  ╚══███╔╝██╔══██╗████╗  ██║╚══██╔══╝██╔════╝██║██╔════╝" -ForegroundColor Cyan
    Write-Host "    ███╔╝ ███████║██╔██╗ ██║   ██║   █████╗  ██║███████╗" -ForegroundColor Cyan
    Write-Host "   ███╔╝  ██╔══██║██║╚██╗██║   ██║   ██╔══╝  ██║╚════██║" -ForegroundColor Cyan
    Write-Host "  ███████╗██║  ██║██║ ╚████║   ██║   ███████╗██║███████║" -ForegroundColor Cyan
    Write-Host "  ╚══════╝╚═╝  ╚═╝╚═╝  ╚═══╝   ╚═╝   ╚══════╝╚═╝╚══════╝" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "              N E V E R   M I S S" -ForegroundColor Cyan
    Write-Host ""
}

function Write-Section($titulo) {
    Write-Host ""
    Write-Host "-------------------------------------------------------" -ForegroundColor DarkCyan
    Write-Host $titulo -ForegroundColor Yellow
    Write-Host "-------------------------------------------------------" -ForegroundColor DarkCyan
}

function Write-Stage($num, $total, $nome) {
    $elapsed = (Get-Date) - $startTime
    $tempo = "{0:D2}:{1:D2}:{2:D2}" -f $elapsed.Hours, $elapsed.Minutes, $elapsed.Seconds
    Write-Host ""
    Write-Host "[ ETAPA $num de $total ]" -ForegroundColor Cyan -NoNewline
    Write-Host ("`t+ " + $tempo) -ForegroundColor DarkGray
    Write-Host $nome -ForegroundColor White
}

Show-Banner
$totalEtapas = 8

# ================= ETAPA 1 - VERIFICACAO DO SISTEMA =================
Write-Stage 1 $totalEtapas "Verificacao do Sistema"

Write-Section "TELAS CONECTADAS"
$monitores = Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorID -ErrorAction SilentlyContinue
$qtdMonitores = @($monitores).Count
if ($qtdMonitores -gt 0) {
    Write-Host "  $qtdMonitores monitor(es) detectado(s)" -ForegroundColor Green
} else {
    Write-Host "  Nenhum monitor detectado via WMI" -ForegroundColor Yellow
}

Write-Section "APLICATIVOS ABERTOS"
Get-Process | Where-Object { $_.ProcessName -ne "" } | Sort-Object ProcessName | ForEach-Object {
    Write-Host ("  {0,-25} [{1}]" -f $_.ProcessName, $_.Id) -ForegroundColor Green
}

Write-Section "ANTIVIRUS / DEFENDER"
$mpStatus = Get-MpComputerStatus -ErrorAction SilentlyContinue
if ($mpStatus) {
    $avOn = if ($mpStatus.AntivirusEnabled) { "ON" } else { "OFF" }
    $rtOn = if ($mpStatus.RealTimeProtectionEnabled) { "ON" } else { "OFF" }
    $tamper = if ($mpStatus.IsTamperProtected) { "Ativado" } else { "Desativado" }
    $avColor = if ($mpStatus.AntivirusEnabled) { "Green" } else { "Red" }
    $rtColor = if ($mpStatus.RealTimeProtectionEnabled) { "Green" } else { "Red" }
    $tamperColor = if ($mpStatus.IsTamperProtected) { "Green" } else { "Red" }
    Write-Host "  Antivirus   : $avOn" -ForegroundColor $avColor
    Write-Host "  Tempo Real  : $rtOn" -ForegroundColor $rtColor
    Write-Host "  Tamper Prot : $tamper" -ForegroundColor $tamperColor
} else {
    Write-Host "  Nao foi possivel consultar o Windows Defender" -ForegroundColor Yellow
}

Write-Section "FIREWALL"
$fw = Get-NetFirewallProfile -ErrorAction SilentlyContinue
if ($fw) {
    foreach ($perfil in $fw) {
        $status = if ($perfil.Enabled) { "ON" } else { "OFF" }
        $cor = if ($perfil.Enabled) { "Green" } else { "Red" }
        Write-Host "  $($perfil.Name): $status" -ForegroundColor $cor
    }
} else {
    Write-Host "  Nao foi possivel consultar o Firewall" -ForegroundColor Yellow
}

Write-Section "ISOLAMENTO DE NUCLEO"
try {
    $ci = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" -ErrorAction Stop
    if ($ci.Enabled -eq 1) {
        Write-Host "  Ativado" -ForegroundColor Green
    } else {
        Write-Host "  Desativado" -ForegroundColor Red
    }
} catch {
    Write-Host "  Desativado" -ForegroundColor Red
}

Write-Host ""
Write-Host "Pressione ENTER para continuar..." -ForegroundColor Yellow
Read-Host | Out-Null

# Limpa a tela e mostra o banner de novo - a partir daqui so aparece a Etapa 2 em diante
Show-Banner

# ================= ETAPA 2 - INFORMACOES DO SISTEMA =================
Write-Stage 2 $totalEtapas "Informacoes do Sistema"
Write-Section "SISTEMA OPERACIONAL"
$os = Get-CimInstance Win32_OperatingSystem
Write-Host "  Nome        : $($os.Caption)" -ForegroundColor Green
Write-Host "  Versao      : $($os.Version)" -ForegroundColor Green
Write-Host "  Build       : $($os.BuildNumber)" -ForegroundColor Green
$uptime = (Get-Date) - $os.LastBootUpTime
Write-Host "  Uptime      : $($uptime.Days)d $($uptime.Hours)h $($uptime.Minutes)m" -ForegroundColor Green

Write-Section "HARDWARE"
$cpu = Get-CimInstance Win32_Processor
$ram = Get-CimInstance Win32_ComputerSystem
Write-Host "  CPU         : $($cpu.Name)" -ForegroundColor Green
Write-Host "  Nucleos     : $($cpu.NumberOfCores) fisicos / $($cpu.NumberOfLogicalProcessors) logicos" -ForegroundColor Green
Write-Host "  RAM Total   : $([math]::Round($ram.TotalPhysicalMemory / 1GB, 2)) GB" -ForegroundColor Green

# ================= ETAPA 3 - BUSCA DE ARQUIVOS SUSPEITOS =================
Write-Stage 3 $totalEtapas "Busca de Arquivos Suspeitos"

Write-Section "EXCLUSOES DO DEFENDER"
$prefs = Get-MpPreference
$exclusoesPath = $prefs.ExclusionPath
$exclusoesExt  = $prefs.ExclusionExtension
$exclusoesProc = $prefs.ExclusionProcess
$totalExclusoes = @($exclusoesPath).Count + @($exclusoesExt).Count + @($exclusoesProc).Count

if ($totalExclusoes -eq 0) {
    Write-Host "  Nenhuma exclusao encontrada" -ForegroundColor Green
} else {
    if ($exclusoesPath) { $exclusoesPath | ForEach-Object { Write-Host "  [PATH] $_" -ForegroundColor Red } }
    if ($exclusoesExt)  { $exclusoesExt  | ForEach-Object { Write-Host "  [EXT]  $_" -ForegroundColor Red } }
    if ($exclusoesProc) { $exclusoesProc | ForEach-Object { Write-Host "  [PROC] $_" -ForegroundColor Red } }
}

Write-Section "ARQUIVOS SUSPEITOS (Downloads / Desktop)"
$extensoesSuspeitas = @(".exe", ".bat", ".vbs", ".ps1", ".scr", ".jar", ".hta", ".cmd")
$pastasAlvo = @("$env:USERPROFILE\Downloads", "$env:USERPROFILE\Desktop")
$achados = @()
foreach ($pasta in $pastasAlvo) {
    if (Test-Path $pasta) {
        $achados += Get-ChildItem -Path $pasta -File -Recurse -ErrorAction SilentlyContinue |
            Where-Object { $extensoesSuspeitas -contains $_.Extension.ToLower() }
    }
}
if ($achados.Count -eq 0) {
    Write-Host "  Nenhum arquivo suspeito encontrado" -ForegroundColor Green
} else {
    $achados | ForEach-Object { Write-Host "  $($_.FullName)" -ForegroundColor Red }
}

Write-Section "APPDATA / LOCALAPPDATA"
$appDataPaths = @("$env:APPDATA", "$env:LOCALAPPDATA")
$suspeitosAppData = @()
foreach ($p in $appDataPaths) {
    if (Test-Path $p) {
        $suspeitosAppData += Get-ChildItem -Path $p -File -ErrorAction SilentlyContinue |
            Where-Object { $extensoesSuspeitas -contains $_.Extension.ToLower() }
    }
}
if ($suspeitosAppData.Count -eq 0) {
    Write-Host "  Nenhum suspeito encontrado no AppData" -ForegroundColor Green
} else {
    $suspeitosAppData | ForEach-Object { Write-Host "  $($_.FullName)" -ForegroundColor Red }
}

Write-Section "POSSIVEIS EXECUTORS / EXTERNALS (ROBLOX)"

# Lista de palavras-chave associadas a executors/externals conhecidos
$palavrasChave = @(
    "matcha", "matrix", "xeno", "xeno_executor", "valex", "real", "velocity",
    "synapse", "krnl", "fluxus", "electron", "codex", "hydrogen",
    "arceus", "vega", "wave", "delta", "sentinel", "sirhurt",
    "swift", "solara", "cryptic", "seliware", "zorara", "trigon",
    "wrd", "nihon", "evon", "comet", "celery", "jjsploit", "oxygen",
    "executor", "external", "bypass", "injector", "cheat", "exploit"
) | Sort-Object -Unique

Write-Host "  Buscando por $($palavrasChave.Count) palavras-chave em arquivos e pastas..." -ForegroundColor DarkGray

$pastasBuscaExec = @(
    "$env:USERPROFILE\Downloads",
    "$env:USERPROFILE\Desktop",
    "$env:USERPROFILE\Documents",
    "$env:APPDATA",
    "$env:LOCALAPPDATA",
    "$env:USERPROFILE\Documents\Roblox",
    "$env:LOCALAPPDATA\Roblox",
    "$env:USERPROFILE\Documents\WindowsPowerShell",
    "$env:USERPROFILE\AppData\LocalLow"
) | Select-Object -Unique

# Estrutura: guarda o item encontrado JUNTO com a(s) palavra-chave(s) que bateram
$achadosExec = @{}

foreach ($pasta in $pastasBuscaExec) {
    if (Test-Path $pasta) {
        # -Recurse busca arquivos E pastas (subdiretorios) automaticamente
        $itens = Get-ChildItem -Path $pasta -Recurse -Force -ErrorAction SilentlyContinue
        foreach ($item in $itens) {
            $nomeLower = $item.Name.ToLower()
            $chavesBatidas = @()
            foreach ($palavra in $palavrasChave) {
                if ($nomeLower -like "*$palavra*") {
                    $chavesBatidas += $palavra
                }
            }
            if ($chavesBatidas.Count -gt 0) {
                # usa o FullName como chave unica no hashtable pra evitar duplicados
                $achadosExec[$item.FullName] = [PSCustomObject]@{
                    Item    = $item
                    Chaves  = ($chavesBatidas -join ", ")
                }
            }
        }
    }
}

if ($achadosExec.Count -eq 0) {
    Write-Host "  Nenhum arquivo ou pasta com nome suspeito de executor encontrado" -ForegroundColor Green
} else {
    $achadosExec.Values | Sort-Object { $_.Item.FullName } | ForEach-Object {
        $tipo = if ($_.Item.PSIsContainer) { "[PASTA]" } else { "[ARQ]  " }
        Write-Host "  $tipo $($_.Item.FullName)" -ForegroundColor Red
        Write-Host "         -> chave detectada: $($_.Chaves)" -ForegroundColor DarkYellow
    }
    Write-Host ""
    Write-Host "  Total encontrado: $($achadosExec.Count)" -ForegroundColor Red
}

Write-Section "LOGS DO SISTEMA - ULTIMA HORA"
$logs = Get-WinEvent -FilterHashtable @{ LogName='System'; StartTime=(Get-Date).AddHours(-1) } -MaxEvents 5 -ErrorAction SilentlyContinue
if ($logs) {
    $logs | ForEach-Object {
        Write-Host ("  {0:HH:mm} | ID:{1} | {2}" -f $_.TimeCreated, $_.Id, $_.ProviderName) -ForegroundColor DarkGray
    }
} else {
    Write-Host "  Nenhum log relevante na ultima hora" -ForegroundColor Green
}

Write-Section "INDICIOS DE LOGS APAGADOS / LIMPOS"
# Evento 104 = log "System" foi limpo manualmente
# Evento 1102 = log de auditoria "Security" foi limpo manualmente
# (precisa rodar como Administrador para ler o log Security)
$logsLimpos = @()
$logsLimpos += Get-WinEvent -FilterHashtable @{ LogName='System'; Id=104 } -ErrorAction SilentlyContinue
$logsLimpos += Get-WinEvent -FilterHashtable @{ LogName='Security'; Id=1102 } -ErrorAction SilentlyContinue

if ($logsLimpos.Count -eq 0) {
    Write-Host "  Nenhum indicio de log apagado/limpo encontrado" -ForegroundColor Green
} else {
    Write-Host "  ALERTA: $($logsLimpos.Count) evento(s) de limpeza de log detectado(s)!" -ForegroundColor Red
    $logsLimpos | Sort-Object TimeCreated -Descending | ForEach-Object {
        $usuario = if ($_.UserId) { $_.UserId.Value } else { "desconhecido" }
        Write-Host ("  {0} | Log: {1,-8} | ID:{2} | Usuario: {3}" -f $_.TimeCreated, $_.LogName, $_.Id, $usuario) -ForegroundColor Red
    }
    Write-Host ""
    Write-Host "  * Log limpo nao apaga eventos individuais, mas indica tentativa" -ForegroundColor DarkYellow
    Write-Host "    de esconder atividade. Rode como Administrador para checar o log Security." -ForegroundColor DarkYellow
}

Write-Host ""
Write-Host "Pressione ENTER para continuar..." -ForegroundColor Yellow
Read-Host | Out-Null

# ================= ETAPA 4 - DISCO =================
Write-Stage 4 $totalEtapas "Uso de Disco"
Write-Section "DISCOS"
Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" | ForEach-Object {
    $livre = [math]::Round($_.FreeSpace / 1GB, 1)
    $total = [math]::Round($_.Size / 1GB, 1)
    $usoPerc = [math]::Round((($total - $livre) / $total) * 100, 1)
    Write-Host "  $($_.DeviceID)  $livre GB livres de $total GB  ($usoPerc`% usado)" -ForegroundColor Green
}

# ================= ETAPA 5 - REDE =================
Write-Stage 5 $totalEtapas "Rede"
Write-Section "ADAPTADORES ATIVOS"
Get-NetAdapter | Where-Object { $_.Status -eq "Up" } | ForEach-Object {
    Write-Host "  $($_.Name) - $($_.LinkSpeed)" -ForegroundColor Green
}
Write-Section "CONECTIVIDADE"
$ping = Test-Connection -ComputerName 8.8.8.8 -Count 2 -Quiet
if ($ping) { Write-Host "  Internet: OK" -ForegroundColor Green }
else { Write-Host "  Internet: SEM CONEXAO" -ForegroundColor Red }

# ================= ETAPA 6 - PROCESSOS =================
Write-Stage 6 $totalEtapas "Processos com Maior Consumo"
Write-Section "TOP 5 CPU"
Get-Process | Sort-Object CPU -Descending | Select-Object -First 5 | ForEach-Object {
    Write-Host ("  {0,-25} CPU:{1,8:N1}s   RAM:{2,6:N0}MB" -f $_.ProcessName, $_.CPU, ($_.WorkingSet/1MB)) -ForegroundColor Green
}

# ================= ETAPA 7 - SERVICOS/INICIALIZACAO =================
Write-Stage 7 $totalEtapas "Programas de Inicializacao"
Write-Section "STARTUP"
Get-CimInstance Win32_StartupCommand | ForEach-Object {
    Write-Host "  $($_.Name) -> $($_.Command)" -ForegroundColor Green
}

# ================= ETAPA 8 - RESUMO FINAL =================
Write-Stage 8 $totalEtapas "Resumo Final"
$elapsedFinal = (Get-Date) - $startTime
Write-Section "CONCLUIDO"
Write-Host "  Tempo total de execucao: $($elapsedFinal.Minutes)m $($elapsedFinal.Seconds)s" -ForegroundColor Cyan
Write-Host ""
Write-Host "  ZANTEIS NEVER MISS - checagem finalizada." -ForegroundColor Cyan
Write-Host ""
