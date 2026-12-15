if ($IsMacOS) {
    $env:PATH += ":/usr/local/bin"
    Add-Content -Path $PROFILE.CurrentUserAllHosts -Value '$(#{HOMEBREW_PREFIX}/bin/brew shellenv) | Invoke-Expression'
}
elseif ($IsWindows) {
    $env:PATH += ";$env:APPDATA\local\bin"
    $env:Path = "$env:LOCALAPPDATA\Microsoft\WinGet\Links;$env:Path"
    $env:HOME = "$env:userprofile"
    $env:SHELL = Join-Path $PSHOME 'pwsh.exe'
    $env:CC = "gcc"
}
elseif ($IsLinux) {
    Add-Content -Path $PROFILE.CurrentUserAllHosts -Value '$(#{HOMEBREW_PREFIX}/bin/brew shellenv) | Invoke-Expression'
}

# Install-Module VSSetup -Scope CurrentUser
# Install-Module Pscx -Scope CurrentUser (-AllowClobber)
# Import-VisualStudioVars -- Make visual studi variables available in session (cmake etc)

Import-Module PSfzf 

# posh-git costs ~350 ms to import; defer it to the first git tab completion.
Register-ArgumentCompleter -Native -CommandName git -ScriptBlock {
    param($wordToComplete, $commandAst, $cursorPosition)
    Import-Module posh-git -Global
    # Expand-GitCommand expects the trailing space PowerShell strips from "git checkout <tab>".
    $padLength = $cursorPosition - $commandAst.Extent.StartOffset
    Expand-GitCommand $commandAst.ToString().PadRight($padLength, ' ').Substring(0, $padLength)
}

$env:POSH_GIT_ENABLED = $true
#$GitPromptSettings.EnableFileStatus = $false # when oh-my-posh uses posh-git
$env:BAT_THEME = "TwoDark"

function Invoke-Starship-PreCommand {
    $f = (Split-Path -Leaf $pwd)
    $host.ui.Write("`e]0; $f `a")
}

if ($Host.UI.SupportsVirtualTerminal) {
    Invoke-Expression (&starship init powershell)
}

Invoke-Expression (& {
        $hook = if ($PSVersionTable.PSVersion.Major -lt 6) {
            'prompt' 
        }
        else {
            'pwd' 
        }
        (zoxide init --hook $hook powershell | Out-String)
    })

############################################ fzf
# press the directory separator (\) character to complete the current selection and start tab completion for the next part of the container path
Set-PSReadLineKeyHandler -Chord Tab -ScriptBlock { Invoke-FzfTabCompletion }
Set-PSReadLineKeyHandler -Chord UpArrow -Function HistorySearchBackward
Set-PSReadLineKeyHandler -Chord DownArrow -Function HistorySearchForward

Set-PSReadLineOption -HistorySearchCursorMovesToEnd:$true

Set-PSReadLineOption -ShowToolTips
Set-PSReadLineOption -PredictionSource History
Set-PSReadLineOption -Colors @{ InlinePrediction = '#000055' }
Set-PSReadLineOption -HistorySavePath "$HOME/.powershell/history"

# ctrl+r - history search
Set-PsFzfOption -PSReadlineChordReverseHistory 'Ctrl+r' 
Set-PsFzfOption -TabExpansion
Set-PsFzfOption -EnableAliasFuzzyZLocation

$env:FZF_DEFAULT_COMMAND = 'fd --type f --color=never --hidden'
$env:FZF_DEFAULT_OPTS = '--no-height --color=bg+:#343d46,gutter:-1,pointer:#ff3c3c,info:#0dbc79,hl:#0dbc79,hl+:#23d18b'

# ctrl+t - find
$env:FZF_CTRL_T_COMMAND = "$FZF_DEFAULT_COMMAND"
$env:FZF_CTRL_T_OPTS = "--preview 'bat --color=always --line-range :50 {}'"

# alt+c - change directory
$env:FZF_ALT_C_COMMAND = 'fd --type d . --color=never --hidden'

# alt+a - select one or more command line arguments from history

############################################

# Alias
Set-Alias vim nvim
function ls { eza --icons @args }
Remove-Item Alias:ls -ErrorAction SilentlyContinue
if ($IsWindows) {
    Set-Alias htop ntop
}
Set-Alias tig 'C:\Program Files\Git\usr\bin\tig.exe'

function which($name) {
    Get-Command $name | Select-Object -ExpandProperty Definition
}

function cat($name) {
    Get-Content $name
}

function base64([string]$Text) {
    [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($Text))
}


$env:OPENCODE_CONFIG = "$HOME/.config/opencode/opencode.local.json"

function tcp_prog {
    param (
        [PSDefaultValue(Help = 'TCP Port to lookup')]
        $Port
    )

    Get-Process -Id (Get-NetTCPConnection -LocalPort $Port).OwningProcess
}
