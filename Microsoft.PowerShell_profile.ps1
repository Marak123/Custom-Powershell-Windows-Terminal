
# --- 1. SZYBKI START I UI ---
Clear-Host
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$host.ui.RawUI.WindowTitle = "No to lecimy!"

# Baner (wyświetla się natychmiast)
$banner = @"
      _   __        __          __          _                     
     / | / /____   / /_____    / /__  _____(_)___ ___  __  __
    /  |/ / __ \  / __/ __ \  / / _ \/ ___/ / __ `__ \/ / / /
   / /|  / /_/ / / /_/ /_/ / / /  __/ /__/ / / / / / / /_/ / 
  /_/ |_/\____/  \__/\____/ /_/\___/\___/_/_/ /_/ /_/\__, /  
                                                    /____/   
"@
Write-Host $banner -ForegroundColor Cyan
Write-Host ""
# Write-Host "   > System gotowy. No to lecimy!" -ForegroundColor DarkGray
# Write-Host "   ------------------------------------------------`n" -ForegroundColor DarkGray

# --- 2. ŁADOWANIE MOTYWU (Z BUFORA) ---
if (Test-Path "$HOME\.posh_init.ps1") {
    . "$HOME\.posh_init.ps1"
} else {
    # Rezerwowe ładowanie, jeśli plik nie istnieje
    oh-my-posh init pwsh --config "$env:USERPROFILE\AppData\Local\Programs\oh-my-posh\themes\night-owl.omp.json" | Invoke-Expression
}

# --- 3. MODUŁY (MAKSYMALNA OPTYMALIZACJA) ---
Import-Module PSReadLine -ErrorAction SilentlyContinue

# Używamy Start-ThreadJob (wątek), który startuje niemal natychmiast
$BackgroundJob = Start-ThreadJob -ScriptBlock {
    Import-Module Terminal-Icons -ErrorAction SilentlyContinue
    Import-Module PSFzf -ErrorAction SilentlyContinue
}


# --- 4. KONFIGURACJA PSREADLINE ---
Set-PSReadLineOption -PredictionSource History
Set-PSReadLineOption -PredictionViewStyle ListView
Set-PSReadLineOption -ShowToolTips
Set-PSReadLineKeyHandler -Key RightArrow -Function AcceptNextSuggestionWord
Set-PSReadLineKeyHandler -Key Enter -Function AcceptLine
Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete

# FZF Hotkey (zabezpieczony przed brakiem modułu)
Set-PSReadlineKeyHandler -Key "Ctrl+r" -ScriptBlock {
    if (Get-Command Invoke-FzfHistory -ErrorAction SilentlyContinue) { Invoke-FzfHistory }
    elseif (Get-Command Invoke-PSFzfHistory -ErrorAction SilentlyContinue) { Invoke-PSFzfHistory }
    else { [Microsoft.PowerShell.PSConsoleReadLine]::ReverseSearchHistory() }
}

# --- 5. FUNKCJE I ALIASY ---
$env:BAT_THEME = "Dracula"

# Zastąpienie cat -> bat
if (Test-Path Alias:cat) { Remove-Item Alias:cat -Force }
function cat { if ($args.Count -gt 0) { bat --style="header,grid,numbers" $args } else { Get-Content $args } }

# Funkcja touch + micro
function touch {
    param([Parameter(Mandatory=$true, Position=0)][string]$Path)
    if (!(Test-Path $Path)) { New-Item -ItemType File -Path $Path | Out-Null }
    else { (Get-Item $Path).LastWriteTime = Get-Date }
    micro $Path
}

# Funkcje LSD (ls, ll, lt)
if (Test-Path Alias:ls) { Remove-Item Alias:ls -Force }
function lc { Get-ChildItem $args | Format-Table } 
function ls { lsd -a --icon always --color always --group-dirs first $args }
function ll { lsd -la --header --icon always --color always --group-dirs first --size short $args }
function lt { lsd -a --tree --depth 2 --ignore-glob "node_modules" $args }

# Skróty do aplikacji
function Start-App { param([string]$Path, [string[]]$Args); Start-Process $Path -ArgumentList $Args }
function npp { Start-App "C:\Programs\Notepad++\notepad++.exe" $args }
function code { Start-App "C:\Programs\Microsoft VS Code\Code.exe" $args }
function np { Start-App "notepad.exe" $args }
function open { if ($args) { npp $args } else { Write-Host "Podaj plik!" -ForegroundColor Yellow } }

Set-Alias n++ npp
Set-Alias vscode code

function ip {
    & $env:windir\system32\ipconfig.exe $args | ForEach-Object {
        $line = $_
        # Nagłówki sekcji (np. Karta Ethernet) na Cyan
        if ($line -match "adapter|Karta|Konfiguracja") {
            Write-Host $line -ForegroundColor Cyan
        }
        # Opisy (lewa strona) na biało, Wartości (prawa strona) na żółto/zielono
        elseif ($line -match ":") {
            $parts = $line -split ":"
            Write-Host $parts[0] -NoNewline -ForegroundColor Gray
            Write-Host ":" -NoNewline -ForegroundColor White
            Write-Host $parts[1] -ForegroundColor Yellow
        }
        # Adresy IP (v4) na zielono dla lepszej widoczności
        elseif ($line -match "\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}") {
            Write-Host $line -ForegroundColor Green
        }
        else {
            Write-Host $line -ForegroundColor DarkGray
        }
    }
}

function ipa { ip -all }


# --- 6. OBSŁUGA BŁĘDÓW ---
$ExecutionContext.InvokeCommand.CommandNotFoundAction = {
    param($CommandName, $CommandLookupEventArgs)
    if ($CommandName -match "Get-AzContext|Prompt|__") { return }
    Write-Host "[-] ERROR: Polecenie '$CommandName' nie istnieje." -ForegroundColor Red
    $CommandLookupEventArgs.CommandScriptBlock = { }
    $CommandLookupEventArgs.StopSearch = $true
}

