# Pearl Helper
# A free offline helper. No API key, no account, and no internet.
# It is not a paid chatbot. It matches a problem name or words in the
# error, then tells you what went wrong and what to do next.

param(
    [string]$Code = "",
    [string]$Detail = "",
    [switch]$Continue
)

if ($ScriptDir) {
    $script:PearlHelperFolder = $ScriptDir
} else {
    $script:PearlHelperFolder = Split-Path -Parent $PSCommandPath
}

function Resolve-PearlHelperCode([string]$Problem, [string]$Text) {
    $known = @(
        "defender",
        "wallet-missing",
        "wallet-invalid",
        "no-gpu",
        "download-network",
        "miner-mismatch",
        "pool-reject",
        "not-admin"
    )
    if ($known -contains $Problem) { return $Problem }

    $blob = "$Text"
    if ($blob -match '(?i)virus|defender|quarantin|0x800700e1|potentially unwanted|cannot be read|checksum') { return "defender" }
    if ($blob -match '(?i)PASTE-YOUR-ADDRESS|WALLET line|cannot find PUT INFO HERE|still need to add your wallet') { return "wallet-missing" }
    if ($blob -match '(?i)does not look right|prl1p|You wrote:') { return "wallet-invalid" }
    if ($blob -match '(?i)graphics chip|no gpu|unsupported gpu|not a separate mining') { return "no-gpu" }
    if ($blob -match '(?i)reject|connection refused|failed to connect|could not connect|timed out|no route') { return "pool-reject" }
    if ($blob -match '(?i)not admin|exclusion|access is denied|canceled by the user') { return "not-admin" }
    if ($blob -match '(?i)download failed|unable to connect|name resolution|internet|network path|404|503') { return "download-network" }
    if ($blob -match '(?i)nvidia|amd card|krig|forge|miner named|does not match this computer') { return "miner-mismatch" }
    return "generic"
}

function Get-PearlHelperAdvice([string]$Problem, [string]$Text) {
    $folder = $script:PearlHelperFolder
    switch ($Problem) {
        "defender" {
            return @{
                Title = "WINDOWS SECURITY BLOCKED THE MINER"
                Says  = "Windows Security stopped the download. That is normal for crypto miners. This project is not a virus. I will not keep a file that was blocked or did not match the official checksum."
                Steps = @(
                    "Open Windows Security.",
                    "Click Virus & threat protection, then Manage settings.",
                    "Under Exclusions, click Add an exclusion, then Folder.",
                    "Pick this folder: $folder",
                    "Delete the miners folder inside it.",
                    "Double-click START.bat again."
                )
            }
        }
        "wallet-missing" {
            return @{
                Title = "YOUR WALLET ADDRESS IS MISSING"
                Says  = "The miner does not know where to send your coins. A wallet address is like your account number. It belongs in PUT INFO HERE.txt, next to START.bat."
                Steps = @(
                    "Open the official Pearl Wallet and copy your address. It starts with prl1p.",
                    "Open PUT INFO HERE.txt in this folder.",
                    "Replace PASTE-YOUR-ADDRESS-HERE with your address.",
                    "Save the file, then double-click START.bat again."
                )
            }
        }
        "wallet-invalid" {
            return @{
                Title = "THAT WALLET ADDRESS DOES NOT LOOK RIGHT"
                Says  = "A Pearl address starts with prl1p and then has a long string of letters and numbers. The address in PUT INFO HERE.txt will not work."
                Steps = @(
                    "Open the official Pearl Wallet and copy the address again.",
                    "Open PUT INFO HERE.txt and replace the WALLET line.",
                    "Do not add spaces. It must start with prl1p.",
                    "Save, then double-click START.bat again."
                )
            }
        }
        "no-gpu" {
            return @{
                Title = "I CANNOT SEE A MINING GRAPHICS CARD"
                Says  = "Mining uses a graphics card. The small AMD graphics built into many processors do not count. I did not find an Nvidia card or a separate AMD card (a name with RX, Radeon Pro, or Instinct)."
                Steps = @(
                    "Check that the graphics card is plugged in and shows up in Windows.",
                    "Install the Nvidia or AMD driver, then double-click START.bat again.",
                    "You need an Nvidia RTX 2000-series or newer, or an AMD RX 6600-6950.",
                    "Read the README section about how this starter picks a miner."
                )
            }
        }
        "download-network" {
            return @{
                Title = "THE MINER DOWNLOAD FAILED"
                Says  = "I could not download the mining program from its official page. This is usually the internet, not your wallet."
                Steps = @(
                    "Check that the internet works by opening a web page.",
                    "Double-click START.bat again.",
                    "If it keeps failing, read the README section If Windows Defender blocks it."
                )
            }
        }
        "miner-mismatch" {
            return @{
                Title = "THAT MINER DOES NOT MATCH THIS COMPUTER"
                Says  = "Nvidia cards should use ForgeMiner. A separate AMD card should use KRig. Graphics built into the processor are not an AMD mining card. MINER=auto lets me pick."
                Steps = @(
                    "Open PUT INFO HERE.txt.",
                    "Set MINER=auto, or forge for Nvidia, or krig for a separate AMD card.",
                    "Save, then double-click START.bat again."
                )
            }
        }
        "pool-reject" {
            return @{
                Title = "THE POOL IS NOT TAKING THE WORK"
                Says  = "The pool rejected a lot of work, or the connection failed. Your coins are not lost. The pool just did not count that work. A few rejects are normal. A lot means something is wrong."
                Steps = @(
                    "Leave POOL=auto in PUT INFO HERE.txt so I can pick the closest pool again.",
                    "Check the internet, then double-click START.bat again.",
                    "When you see the word accepted, this computer is mining."
                )
            }
        }
        "not-admin" {
            return @{
                Title = "WINDOWS DID NOT ALLOW THIS FOLDER"
                Says  = "I need a Yes click on the Windows permission box before Windows Security will ignore this folder. You can add the folder yourself if you clicked No."
                Steps = @(
                    "Double-click START.bat again and click Yes.",
                    "Or add this folder by hand: $folder",
                    "The steps are in the README section If Windows Defender blocks it.",
                    "Then delete the miners folder and double-click START.bat again."
                )
            }
        }
        default {
            return @{
                Title = "SOMETHING WENT WRONG"
                Says  = "I am not sure which problem this is. The error is on the next line. Try the steps, and open the README in this folder if you are stuck."
                Steps = @(
                    "Read the error line above.",
                    "Double-click START.bat again.",
                    "If you are stuck, open the README in this folder."
                )
            }
        }
    }
}

function Show-PearlHelper {
    param(
        [string]$Code = "generic",
        [string]$Detail = "",
        [switch]$Continue
    )

    $problem = Resolve-PearlHelperCode $Code $Detail
    $advice = Get-PearlHelperAdvice $problem $Detail

    Write-Host ""
    Write-Host $advice.Title -ForegroundColor Red
    Write-Host ""
    Write-Host "Pearl Helper says: $($advice.Says)" -ForegroundColor Cyan

    $showDetail = $false
    if (-not [string]::IsNullOrWhiteSpace($Detail)) {
        if ($problem -eq "generic" -or $problem -eq "wallet-invalid" -or $problem -eq "download-network" -or $problem -eq "miner-mismatch") {
            $showDetail = $true
        }
    }
    if ($showDetail) {
        $one = ($Detail -replace '\s+', ' ').Trim()
        if ($one.Length -gt 200) { $one = $one.Substring(0, 200) + "..." }
        Write-Host "Error: $one" -ForegroundColor White
    }

    $n = 1
    foreach ($step in $advice.Steps) {
        Write-Host "$n. $step" -ForegroundColor White
        $n++
    }
    Write-Host ""

    if (-not $Continue) { exit 1 }
}

# Running this file directly (START.bat does that) shows one answer.
# Dot-sourcing it from mine-pearl.ps1 only loads the functions.
if ($MyInvocation.InvocationName -ne '.') {
    Show-PearlHelper -Code $Code -Detail $Detail -Continue:$Continue
}
