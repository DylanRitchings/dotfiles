# Windows PowerShell profile, mirrors bash/init.sh + zsh feature set.
# Real $PROFILE just dot-sources this file; edit here, not there.

$env:EDITOR = 'nvim'

$script:Dotfiles = "$HOME\dev\repos\dotfiles"
$env:XDG_CONFIG_HOME = "$Dotfiles\.config"
$env:STARSHIP_CONFIG = "$Dotfiles\windows\powershell\starship.toml"
$script:Scripts = "$Dotfiles\bash\scripts"
if ($env:Path -notlike "*$Scripts*") {
    $env:Path = "$Scripts;$env:Path"
}

# Aliases (bash/aliases.sh parity)
Set-Alias -Name vim -Value nvim
Set-Alias -Name vi -Value nvim
function dev { Set-Location "$HOME\dev" }
function cdd { Set-Location "$HOME\dev" }
function glog {
    git log --graph --abbrev-commit --decorate --format=format:'%C(bold blue)%h%C(reset) - %C(bold green)(%ar)%C(reset) %C(white)%s%C(reset) %C(dim white)- %an%C(reset)%C(bold yellow)%d%C(reset)' --all
}
function nixsrc { Push-Location "$Dotfiles\.config\nix"; just rebuild_system; Pop-Location }
function ga {
    git ls-files --others --exclude-standard | fzf -m --prompt="Select files to add: " --layout=reverse-list | ForEach-Object { git add $_ }
}

# History (zsh: HISTSIZE/SAVEHIST=10000, shared/dedup'd history)
Set-PSReadLineOption -HistorySaveStyle SaveIncrementally -HistoryNoDuplicates -MaximumHistoryCount 10000

# Up/down arrow = substring history search (zsh-history-substring-search parity)
Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward

# Autosuggestions + inline "syntax highlighting" (zsh-autosuggestions / F-Sy-H parity)
# shortcut: errors (harmlessly) on non-interactive/redirected hosts, only works in a real terminal
if ([Environment]::UserInteractive -and -not [Console]::IsOutputRedirected) {
    Set-PSReadLineOption -PredictionSource History -PredictionViewStyle ListView
}
Set-PSReadLineOption -Colors @{
    Command   = 'Cyan'
    Parameter = 'Green'
    String    = 'Yellow'
    Error     = 'Red'
}

# fzf-tab parity (Ctrl+T: insert path, Ctrl+R: history search)
Import-Module PSFzf
Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'

Invoke-Expression (& starship init powershell)
