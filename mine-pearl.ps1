# Pearl Easy Miner (Windows)
# A simple starter for Pearl (PRL) mining on the Kryptex pool.
#
# This miner gives 2% of mining time to the creator.
# That's about 1 minute every hour (72 seconds), in ONE block.
# We do it once per hour so the miner does not reconnect over and over.
# The other 59 minutes (3528 seconds), coins go to YOUR wallet.
# There is nothing hidden. The fee address and times are right here.

$ErrorActionPreference = "Stop"

# --- Fee settings (visible on purpose) ---
$DevFeePercent = 2
$DevFeeSeconds = 72          # about 1 minute, once each hour
$UserSeconds   = 3528        # the rest of the hour (72 + 3528 = 3600)
# Creator wallet that receives the 2% time:
$DevFeeAddress = "prl1p7hw6c2fqld8p0yledm0556zh40tvnfp0vvsev6helys40anz7jfs6d0xz7"

# Official miner downloads (pinned versions, from each author's GitHub)
$SrbVersion = "3.9.1"
$SrbWinUrl  = "https://github.com/doktor83/SRBMiner-Multi/releases/download/3.9.1/SRBMiner-Multi-3-9-1-win64.zip"
$SrbWinZip  = "SRBMiner-Multi-3-9-1-win64.zip"
$SrbWinMd5  = "eb73eebe4182511a08697c5f61945277"

$PeakVersion = "2.21.0"
$PeakWinUrl  = "https://github.com/peakminer/peakminer/releases/download/v2.21.0/peakminer-2.21.0-windows-x86_64.zip"
$PeakWinZip  = "peakminer-2.21.0-windows-x86_64.zip"
$PeakWinSha  = "4ca63c593cc8b7b224f2681ee80a94190aa875275e287bc9c6ec06c08c8c6dc7"

$ForgeVersion = "2.1.2"
$ForgeWinUrl  = "https://github.com/0xHashRaptor/ForgeMiner/releases/download/v2.1.2/ForgeMiner-2.1.2-windows.zip"
$ForgeWinZip  = "ForgeMiner-2.1.2-windows.zip"
$ForgeWinSha  = "690ca13ff4c2a072caa2ad7f3006e9c4241589f86cff1aeea32f093aac50b9ee"

$KrigVersion = "1.8.2"
$KrigWinUrl  = "https://github.com/kryptex/krig-miner/releases/download/v1.8.2/krig-miner-1.8.2-win-x64.zip"
$KrigWinZip  = "krig-miner-1.8.2-win-x64.zip"
$KrigWinSha  = "5229a95db3f8b0ded5f746d8f114f8b677e8ed79b235b663319125f488ab88ee"

$ScriptDir   = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $ScriptDir "help-bot.ps1")
$ConfigFile  = Join-Path $ScriptDir "PUT INFO HERE.txt"
$MinersDir   = Join-Path $ScriptDir "miners"
$MinerProc   = $null

$PoolHosts = @(
    "prl-us.kryptex.network",
    "prl-eu.kryptex.network",
    "prl-br.kryptex.network",
    "prl-sg.kryptex.network",
    "prl-hk.kryptex.network",
    "prl-ae.kryptex.network",
    "prl-ru.kryptex.network",
    "prl.kryptex.network"
)

function Say([string]$Text) { Write-Host $Text }

function Say-Box([string]$Text) {
    Write-Host ""
    Write-Host "========================================================"
    Write-Host "  $Text"
    Write-Host "========================================================"
}

function Stop-MinerSafely {
    if ($null -ne $script:MinerProc -and -not $script:MinerProc.HasExited) {
        try { Stop-Process -Id $script:MinerProc.Id -Force -ErrorAction SilentlyContinue } catch {}
        try { $script:MinerProc.WaitForExit(8000) | Out-Null } catch {}
    }
    $script:MinerProc = $null
}

function Load-Config {
    if (-not (Test-Path $ConfigFile)) {
        Show-PearlHelper -Code wallet-missing -Detail "Cannot find PUT INFO HERE.txt next to START.bat."
    }

    $script:Wallet = ""
    $script:Worker = "my-pc"
    $script:Pool   = "auto"
    $script:MinerChoice = "auto"

    Get-Content -Path $ConfigFile -Encoding UTF8 | ForEach-Object {
        $line = $_.Trim()
        if ($line -eq "" -or $line.StartsWith("#")) { return }
        $eq = $line.IndexOf("=")
        if ($eq -lt 1) { return }
        $key = $line.Substring(0, $eq).Trim()
        $value = $line.Substring($eq + 1).Trim().Trim('"').Trim("'")
        switch ($key.ToUpperInvariant()) {
            "WALLET" { $script:Wallet = $value }
            "WORKER" { $script:Worker = $value }
            "POOL"   { $script:Pool   = $value }
            "MINER"  { $script:MinerChoice = $value.ToLowerInvariant() }
        }
    }
}

function Validate-Settings {
    if ([string]::IsNullOrWhiteSpace($script:Wallet) -or $script:Wallet -eq "PASTE-YOUR-ADDRESS-HERE") {
        Show-PearlHelper -Code wallet-missing -Detail "The WALLET line in PUT INFO HERE.txt is still empty."
    }

    if ($script:Wallet -notmatch '^prl1p[a-z0-9]{20,}$') {
        Show-PearlHelper -Code wallet-invalid -Detail "You wrote: $($script:Wallet)"
    }

    if ([string]::IsNullOrWhiteSpace($script:Worker)) { $script:Worker = "my-pc" }
    $script:Worker = [regex]::Replace($script:Worker, '[^A-Za-z0-9_-]', '-')
    if ([string]::IsNullOrWhiteSpace($script:Worker)) { $script:Worker = "my-pc" }

    if ([string]::IsNullOrWhiteSpace($script:Pool)) { $script:Pool = "auto" }

    if ($script:MinerChoice -eq "srbminer") { $script:MinerChoice = "srb" }
    if ($script:MinerChoice -eq "krig-miner") { $script:MinerChoice = "krig" }
    if ([string]::IsNullOrWhiteSpace($script:MinerChoice)) { $script:MinerChoice = "auto" }
    $allowed = @("auto", "forge", "peak", "srb", "krig")
    if ($allowed -notcontains $script:MinerChoice) {
        Show-PearlHelper -Code miner-mismatch -Detail "I do not know the miner named '$($script:MinerChoice)'."
    }
}

function Test-DiscreteAmdGpu([string]$Label) {
    if ([string]::IsNullOrWhiteSpace($Label)) { return $false }
    # A separate AMD card says RX, Radeon Pro, or Instinct.
    # Built-in graphics do not: "AMD Radeon(TM) Graphics", "Radeon Vega", "Radeon 780M", "Radeon 680M".
    if ($Label -match 'Radeon Pro') { return $true }
    if ($Label -match 'Instinct') { return $true }
    if ($Label -match '(?i)(^|[^A-Za-z])RX([^A-Za-z]|$)') { return $true }
    return $false
}

function Detect-Gpus {
    $script:HasNvidia = $false
    $script:HasAmd = $false
    $script:HasAmdIgpu = $false
    $notes = New-Object System.Collections.Generic.List[string]

    $smi = Get-Command nvidia-smi.exe -ErrorAction SilentlyContinue
    if ($smi) {
        try {
            $smiNames = & nvidia-smi.exe --query-gpu=name --format=csv,noheader 2>$null
            foreach ($n in $smiNames) {
                if (-not [string]::IsNullOrWhiteSpace($n)) {
                    $script:HasNvidia = $true
                    $line = "$($n.Trim()) (Nvidia)"
                    if (-not $notes.Contains($line)) { $notes.Add($line) }
                }
            }
        } catch {}
    }

    try {
        $controllers = Get-CimInstance -ClassName Win32_VideoController -ErrorAction Stop
        foreach ($c in $controllers) {
            $label = @($c.Name, $c.AdapterCompatibility, $c.PNPDeviceID) -join " "
            $shown = $c.Name
            if ([string]::IsNullOrWhiteSpace($shown)) { $shown = $label }
            if ($label -match 'NVIDIA|GeForce|Quadro|Tesla|GTX|RTX') {
                $script:HasNvidia = $true
                $line = "$shown (Nvidia)"
                if (-not $notes.Contains($line)) { $notes.Add($line) }
            } elseif ($label -match 'AMD|ATI|Radeon|Advanced Micro Devices') {
                if (Test-DiscreteAmdGpu $label) {
                    $script:HasAmd = $true
                    $line = "$shown (AMD graphics card)"
                } else {
                    $script:HasAmdIgpu = $true
                    $line = "$shown (AMD graphics built into the processor, ignored)"
                }
                if (-not $notes.Contains($line)) { $notes.Add($line) }
            }
        }
    } catch {}

    Say "Graphics chips I found:"
    if ($notes.Count -eq 0) {
        Say "  I could not tell which graphics chip you have."
        $script:GpuSummary = "I could not tell which graphics chip you have."
    } else {
        foreach ($line in $notes) { Say "  $line" }
        $script:GpuSummary = ($notes -join "; ")
    }
}

function Miner-FeeText([string]$Miner) {
    switch ($Miner) {
        "forge" { return "1% (ForgeMiner's own fee)" }
        "peak"  { return "2% (PeakMiner's own fee)" }
        "srb"   { return "2% (SRBMiner-MULTI's own fee)" }
        "krig"  { return "0% on Kryptex (KRig's own fee)" }
        default { return "unknown" }
    }
}

function Miner-DisplayName([string]$Miner) {
    switch ($Miner) {
        "forge" { return "ForgeMiner $ForgeVersion" }
        "peak"  { return "PeakMiner $PeakVersion" }
        "srb"   { return "SRBMiner-MULTI $SrbVersion" }
        "krig"  { return "KRig $KrigVersion" }
        default { return $Miner }
    }
}

function Choose-Miner {
    if ($script:MinerChoice -ne "auto") {
        $script:ChosenMiner = $script:MinerChoice
        $script:ChosenReason = "You chose this miner in PUT INFO HERE.txt."
        return
    }

    # Any Nvidia card wins, even if the processor also has AMD graphics built in.
    # KRig is only for a separate AMD card (RX, Radeon Pro, or Instinct) when there is no Nvidia.
    if ($script:HasNvidia) {
        $script:ChosenMiner = "forge"
        if ($script:HasAmdIgpu -and -not $script:HasAmd) {
            $script:ChosenReason = "I found an Nvidia GPU. I also found AMD graphics built into the processor, and those do not count. ForgeMiner is built for Nvidia Pearl mining and keeps a 1% miner fee. PeakMiner and SRBMiner keep 2%."
        } else {
            $script:ChosenReason = "I found an Nvidia GPU. ForgeMiner is built for Nvidia Pearl mining and keeps a 1% miner fee. PeakMiner and SRBMiner keep 2%."
        }
    } elseif ($script:HasAmd) {
        $script:ChosenMiner = "krig"
        $script:ChosenReason = "I found an AMD graphics card and no Nvidia GPU. KRig is the Kryptex pool's own miner, tuned for AMD, and keeps 0% for itself on this pool."
    } else {
        $script:ChosenMiner = "srb"
        if ($script:HasAmdIgpu) {
            $script:ChosenReason = "I only found AMD graphics built into the processor, not a separate mining card, so I will use SRBMiner-MULTI, which works on Nvidia and AMD."
        } else {
            $script:ChosenReason = "I could not clearly see your GPU, so I will use SRBMiner-MULTI, which works on Nvidia and AMD."
        }
        Show-PearlHelper -Code no-gpu -Continue
    }
}

function Warn-MinerMismatch {
    if ($script:MinerChoice -eq "auto") { return }
    $wantsNvidia = @("forge", "peak") -contains $script:MinerChoice
    $wantsAmd = $script:MinerChoice -eq "krig"
    if ($wantsNvidia -and -not $script:HasNvidia) {
        Show-PearlHelper -Code miner-mismatch -Detail "You picked $($script:MinerChoice), but I did not find an Nvidia graphics card." -Continue
    } elseif ($wantsAmd -and $script:HasNvidia -and -not $script:HasAmd) {
        Show-PearlHelper -Code miner-mismatch -Detail "You picked krig, but this computer has an Nvidia card and no separate AMD card." -Continue
    }
}

function Fallback-List([string]$Miner) {
    switch ($Miner) {
        "forge" { return @("forge", "peak", "srb") }
        "peak"  { return @("peak", "forge", "srb") }
        "krig"  { return @("krig", "srb") }
        "srb"   { return @("srb") }
        default { return @("srb") }
    }
}

function Get-PingMs([string]$HostName) {
    try {
        $r = Test-Connection -ComputerName $HostName -Count 1 -ErrorAction Stop
        if ($null -ne $r.Latency) { return [int]$r.Latency }
        if ($null -ne $r.ResponseTime) { return [int]$r.ResponseTime }
    } catch {}
    try {
        $sw = [Diagnostics.Stopwatch]::StartNew()
        $tcp = New-Object System.Net.Sockets.TcpClient
        $iar = $tcp.BeginConnect($HostName, 7048, $null, $null)
        $ok = $iar.AsyncWaitHandle.WaitOne(1000, $false)
        if ($ok -and $tcp.Connected) {
            $sw.Stop()
            $tcp.Close()
            return [int]$sw.ElapsedMilliseconds
        }
        try { $tcp.Close() } catch {}
    } catch {}
    return $null
}

function Choose-Pool {
    $raw = $script:Pool
    $raw = $raw -replace '^stratum\+tcp://', ''
    $raw = $raw -replace '^stratum\+ssl://', ''
    $raw = $raw -replace '^ssl://', ''

    if ($raw -ne "auto") {
        if ($raw -match '^(.*):(\d+)$') {
            $script:PoolHost = $Matches[1]
            $script:PoolPort = $Matches[2]
        } else {
            $script:PoolHost = $raw
            $script:PoolPort = "7048"
        }
        $script:PoolPickReason = "You set this pool in PUT INFO HERE.txt."
        return
    }

    Say "Looking for the closest pool computer (this takes a few seconds)..."
    $bestHost = $null
    $bestMs = 999999
    foreach ($h in $PoolHosts) {
        $ms = Get-PingMs $h
        if ($null -ne $ms) {
            Say "  ${h}: $ms ms"
            if ($ms -lt $bestMs) {
                $bestMs = $ms
                $bestHost = $h
            }
        } else {
            Say "  ${h}: no answer"
        }
    }

    if ($bestHost) {
        $script:PoolHost = $bestHost
        $script:PoolPort = "7048"
        $script:PoolPickReason = "It answered fastest, in $bestMs ms."
    } else {
        $script:PoolHost = "prl.kryptex.network"
        $script:PoolPort = "7048"
        $script:PoolPickReason = "I could not reach the regional computers, so I will use the global pool."
    }
}

function Pool-ArgFor([string]$Miner) {
    if ($Miner -eq "krig") {
        return "stratum+ssl://$($script:PoolHost):8048"
    }
    return "$($script:PoolHost):$($script:PoolPort)"
}

function Find-Binary([string]$Dir, [string[]]$Names) {
    if (-not (Test-Path $Dir)) { return $null }
    foreach ($name in $Names) {
        $found = Get-ChildItem -Path $Dir -Filter $name -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) { return $found.FullName }
    }
    return $null
}

function Test-SecurityBlock([string]$Message) {
    if ([string]::IsNullOrWhiteSpace($Message)) { return $false }
    return $Message -match '(?i)virus|potentially unwanted|windows defender|windows security|0x800700e1|quarantin|cannot be read'
}

function Show-WindowsSecurityBlock {
    Show-PearlHelper -Code defender -Detail "Windows Security blocked the download or the checksum did not match."
}

function Download-Archive([string]$Url, [string]$Zip, [string]$Algo, [string]$Expected) {
    Say "Downloading from the official page:"
    Say "  $Url"
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $Url -OutFile $Zip -UseBasicParsing -ErrorAction Stop
    } catch {
        $msg = $_.Exception.Message
        if (Test-SecurityBlock $msg) { Show-WindowsSecurityBlock }
        $script:LastDownloadError = $msg
        return $false
    }
    Say "Checking that the download is complete and genuine..."
    $actual = ""
    try {
        if (-not (Test-Path -LiteralPath $Zip)) { Show-WindowsSecurityBlock }
        $actual = (Get-FileHash -LiteralPath $Zip -Algorithm $Algo -ErrorAction Stop).Hash.ToLowerInvariant()
    } catch {
        Show-WindowsSecurityBlock
    }
    if ([string]::IsNullOrWhiteSpace($actual) -or $actual -ne $Expected.ToLowerInvariant()) {
        Remove-Item -LiteralPath $Zip -Force -ErrorAction SilentlyContinue
        Show-WindowsSecurityBlock
    }
    Say "Checksum looks good."
    return $true
}

function Ensure-MinerBin([string]$Miner) {
    if (-not (Test-Path $MinersDir)) { New-Item -ItemType Directory -Path $MinersDir | Out-Null }

    switch ($Miner) {
        "srb" {
            $dest = Join-Path $MinersDir "srb"
            $url = $SrbWinUrl; $zipName = $SrbWinZip; $algo = "MD5"; $hash = $SrbWinMd5
            $names = @("SRBMiner-MULTI.exe")
        }
        "peak" {
            $dest = Join-Path $MinersDir "peak"
            $url = $PeakWinUrl; $zipName = $PeakWinZip; $algo = "SHA256"; $hash = $PeakWinSha
            $names = @("peakminer.exe")
        }
        "forge" {
            $dest = Join-Path $MinersDir "forge"
            $url = $ForgeWinUrl; $zipName = $ForgeWinZip; $algo = "SHA256"; $hash = $ForgeWinSha
            $names = @("forge.exe")
        }
        "krig" {
            $dest = Join-Path $MinersDir "krig"
            $url = $KrigWinUrl; $zipName = $KrigWinZip; $algo = "SHA256"; $hash = $KrigWinSha
            $names = @("krig-miner.exe")
        }
        default { return $false }
    }

    if (-not (Test-Path $dest)) { New-Item -ItemType Directory -Path $dest | Out-Null }
    $bin = Find-Binary $dest $names
    if ($bin) {
        $script:MinerBin = $bin
        return $true
    }

    Say-Box "Downloading $(Miner-DisplayName $Miner)"
    $zip = Join-Path $MinersDir $zipName
    if (-not (Download-Archive $url $zip $algo $hash)) { return $false }
    Say "Unpacking the miner..."
    try {
        if (-not (Test-Path -LiteralPath $zip)) { Show-WindowsSecurityBlock }
        Expand-Archive -LiteralPath $zip -DestinationPath $dest -Force -ErrorAction Stop
    } catch {
        $msg = $_.Exception.Message
        if ((Test-SecurityBlock $msg) -or -not (Test-Path -LiteralPath $zip)) { Show-WindowsSecurityBlock }
        $script:LastDownloadError = $msg
        return $false
    }
    Remove-Item -Force $zip -ErrorAction SilentlyContinue
    $bin = Find-Binary $dest $names
    if ($bin) {
        $script:MinerBin = $bin
        return $true
    }
    $script:LastDownloadError = "I unpacked the files, but I still cannot find the miner program."
    return $false
}

function Prepare-ChosenMiner {
    if ($script:MinerChoice -ne "auto") {
        $list = @($script:ChosenMiner)
    } else {
        $list = Fallback-List $script:ChosenMiner
    }
    foreach ($miner in $list) {
        if (Ensure-MinerBin $miner) {
            if ($miner -ne $script:ChosenMiner) {
                Say "I could not set up $(Miner-DisplayName $script:ChosenMiner), so I will use $(Miner-DisplayName $miner) instead."
                $script:ChosenMiner = $miner
                $script:ChosenReason = "This was the backup miner after the first choice did not start."
            }
            return
        }
        Say "I could not set up $(Miner-DisplayName $miner)."
    }
    if ([string]::IsNullOrWhiteSpace($script:LastDownloadError)) {
        $script:LastDownloadError = "The miner download failed."
    }
    Show-PearlHelper -Code download-network -Detail $script:LastDownloadError
}

function Print-Intro {
    Say ""
    Say "========================================================"
    Say "  Pearl Easy Miner"
    Say "========================================================"
    Say ""
    Say "This miner gives $DevFeePercent% of mining time to the creator."
    Say "That's about 1 minute every hour, in one block,"
    Say "so the miner does not reconnect over and over."
    Say "The other 59 minutes, coins go to YOUR wallet."
    Say ""
    Say "Your wallet:     $($script:Wallet)"
    if ($script:Wallet -eq $DevFeeAddress) {
        Say "Creator wallet:  same as yours, so you keep all of the time."
    } else {
        Say "Creator wallet:  $DevFeeAddress"
    }
    Say ""
    Say "GPU (graphics chip): $($script:GpuSummary)"
    Say "Miner program:       $(Miner-DisplayName $script:ChosenMiner)"
    Say "  Why: $($script:ChosenReason)"
    Say "This miner's own fee: $(Miner-FeeText $script:ChosenMiner)"
    Say "  (That fee is separate from the 2% creator time above.)"
    Say "Pool:                $($script:PoolHost)"
    Say "  (A pool is the shared computer that collects mining work.)"
    Say "  Why: $($script:PoolPickReason)"
    Say "Computer name:       $($script:Worker)"
    Say ""
    Say "A GPU is the graphics chip in your computer that does the mining."
    Say "You need an Nvidia RTX 2000-series or newer, or an AMD RX 6600-6950."
    Say ""
    Say "Press Ctrl+C anytime to stop. This does not install anything"
    Say "in the background, and it will not start again by itself."
    Say ""
}

function Get-MinerArgs([string]$Address) {
    $pool = Pool-ArgFor $script:ChosenMiner
    switch ($script:ChosenMiner) {
        "srb"   { return @("--disable-cpu", "--algorithm", "pearlhash", "--pool", $pool, "--wallet", "$Address.$($script:Worker)") }
        "peak"  { return @("--coin", "pearl", "-o", $pool, "-u", "$Address/$($script:Worker)") }
        "forge" { return @("--algorithm", "pearlhash", "--pool", $pool, "--wallet", "$Address.$($script:Worker)") }
        "krig"  { return @("--url", $pool, "--user", "$Address/$($script:Worker)") }
        default { return @() }
    }
}

function Format-Duration([int]$Seconds) {
    $minutes = [int][Math]::Floor($Seconds / 60)
    $extra = $Seconds % 60
    if ($minutes -gt 0 -and $extra -eq 0) { return "$minutes minutes" }
    if ($minutes -gt 0) { return "$minutes minutes and $extra seconds" }
    return "$Seconds seconds"
}

function Convert-MinerArgs([string[]]$ArgList) {
    $parts = foreach ($a in $ArgList) {
        if ($a -match '[\s"]') { '"' + ($a -replace '"', '\"') + '"' } else { $a }
    }
    return ($parts -join " ")
}

function Add-MinerOutputLine([string]$Line) {
    if ([string]::IsNullOrEmpty($Line)) { return }
    Write-Host $Line
    if ($Line -match '(?i)reject') { $script:MinerRejects++ }
    if ($Line -match '(?i)accepted') { $script:MinerAccepts++ }
    if ($Line -match '(?i)connection refused|failed to connect|could not connect|timed out|no route to host') {
        $script:MinerConnBad = $true
    }
}

function Read-NewLogLines([string]$Path, [ref]$Seen) {
    try {
        if (-not (Test-Path -LiteralPath $Path)) { return }
        $lines = @(Get-Content -LiteralPath $Path -ErrorAction SilentlyContinue)
        for ($i = $Seen.Value; $i -lt $lines.Count; $i++) {
            Add-MinerOutputLine ([string]$lines[$i])
        }
        $Seen.Value = $lines.Count
    } catch {}
}

function Test-HighRejects {
    $total = $script:MinerAccepts + $script:MinerRejects
    if ($script:MinerRejects -ge 5 -and $script:MinerRejects -gt $script:MinerAccepts) { return $true }
    if ($total -ge 10 -and (($script:MinerRejects / [double]$total) -ge 0.25)) { return $true }
    return $false
}

function Show-PoolTroubleOnce {
    if ($script:PearlHelperPoolTold) { return }
    if (-not ((Test-HighRejects) -or $script:MinerConnBad)) { return }
    $script:PearlHelperPoolTold = $true
    Show-PearlHelper -Code pool-reject -Continue
}

function Run-Phase([string]$Label, [string]$Address, [int]$Seconds) {
    $timeText = Format-Duration $Seconds
    Say ""
    Say "--------------------------------------------------------"
    Say "  $Label"
    Say "  Time: $timeText"
    Say "  Coins go to: $Address"
    Say "--------------------------------------------------------"
    Say "When you see the word 'accepted', this computer is doing work."
    Say ""

    $argList = Get-MinerArgs $Address
    Stop-MinerSafely
    $script:MinerAccepts = 0
    $script:MinerRejects = 0
    $script:MinerConnBad = $false
    $log = Join-Path $MinersDir "last-output.log"
    $errLog = Join-Path $MinersDir "last-error.log"
    Remove-Item -LiteralPath $log, $errLog -Force -ErrorAction SilentlyContinue
    try {
        $workDir = Split-Path $script:MinerBin
        $script:MinerProc = Start-Process -FilePath $script:MinerBin -ArgumentList $argList -WorkingDirectory $workDir -RedirectStandardOutput $log -RedirectStandardError $errLog -PassThru -WindowStyle Hidden
    } catch {
        $msg = $_.Exception.Message
        if (Test-SecurityBlock $msg) { Show-WindowsSecurityBlock }
        Show-PearlHelper -Code generic -Detail "I could not start the miner: $msg"
    }

    $deadline = (Get-Date).AddSeconds($Seconds)
    $seenOut = 0
    $seenErr = 0
    while ((Get-Date) -lt $deadline) {
        Read-NewLogLines $log ([ref]$seenOut)
        Read-NewLogLines $errLog ([ref]$seenErr)
        if ($script:MinerProc.HasExited) { break }
        Start-Sleep -Milliseconds 400
    }
    Read-NewLogLines $log ([ref]$seenOut)
    Read-NewLogLines $errLog ([ref]$seenErr)
    Show-PoolTroubleOnce

    if (-not $script:MinerProc.HasExited) {
        Stop-MinerSafely
    } else {
        $code = $script:MinerProc.ExitCode
        $script:MinerProc = $null
        if ($code -ne 0) {
            if (-not $script:PearlHelperEarlyTold -and -not $script:PearlHelperPoolTold) {
                $script:PearlHelperEarlyTold = $true
                Show-PearlHelper -Code generic -Detail "The miner stopped early (code $code)." -Continue
            }
            Say "The miner stopped early (code $code). I will try again in a few seconds."
            Start-Sleep -Seconds 5
        }
    }
    Remove-Item -LiteralPath $log, $errLog -Force -ErrorAction SilentlyContinue
}

# ---- start ----
try {
    Load-Config
    Validate-Settings
    Detect-Gpus
    Choose-Miner
    Warn-MinerMismatch
    Choose-Pool
    Prepare-ChosenMiner
    Print-Intro

    try {
        if ($script:Wallet -eq $DevFeeAddress) {
            while ($true) {
                Run-Phase "YOUR TIME" $script:Wallet 3600
            }
        } else {
            while ($true) {
                Run-Phase "YOUR TIME (59 minutes)" $script:Wallet $UserSeconds
                Say ""
                Say "This miner gives $DevFeePercent% of mining time to the creator."
                Say "That's about 1 minute every hour, in one block. Switching now."
                Run-Phase "CREATOR TIME (1 minute, this is the $DevFeePercent% fee)" $DevFeeAddress $DevFeeSeconds
            }
        }
    } finally {
        Stop-MinerSafely
    }
} catch {
    Stop-MinerSafely
    Show-PearlHelper -Code auto -Detail $_.Exception.Message
}
