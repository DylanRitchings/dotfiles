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

# zsh HIST_IGNORE_SPACE: a leading space keeps a command out of history.
# Everything else keeps the default handler, which filters secrets.
Set-PSReadLineOption -AddToHistoryHandler {
    param([string]$Line)
    if ($Line.StartsWith(' ')) { return $false }
    [Microsoft.PowerShell.PSConsoleReadLine]::GetDefaultAddToHistoryOption($Line)
}

# Up/down arrow = substring history search (zsh-history-substring-search parity).
# PSReadLine's own HistorySearchBackward only matches prefixes.
$global:HistSearch = @{ Shown = $null; Query = ''; Found = @(); Pos = -1 }
function global:Search-HistorySubstring([int]$Step) {
    $line = $null; $cursor = 0
    [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)
    $s = $global:HistSearch
    if ($null -eq $s.Shown -or $line -cne $s.Shown) {
        $s.Query = $line
        $s.Pos = -1
        $seen = [System.Collections.Generic.HashSet[string]]::new()
        $items = [Microsoft.PowerShell.PSConsoleReadLine]::GetHistoryItems()
        $s.Found = @(for ($i = $items.Count - 1; $i -ge 0; $i--) {
            $cmd = $items[$i].CommandLine
            if ($cmd.IndexOf($line, [StringComparison]::OrdinalIgnoreCase) -ge 0 -and $cmd -cne $line -and $seen.Add($cmd)) { $cmd }
        })
    }
    $pos = $s.Pos + $Step
    if ($pos -lt -1 -or $pos -ge $s.Found.Count) { return }
    $s.Pos = $pos
    # Back at the typed text: forget the search, so the next one sees new history.
    $s.Shown = if ($pos -ge 0) { $s.Found[$pos] } else { $null }
    $text = if ($pos -ge 0) { $s.Shown } else { $s.Query }
    [Microsoft.PowerShell.PSConsoleReadLine]::Replace(0, $line.Length, $text)
    [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($text.Length)
}
Set-PSReadLineKeyHandler -Key UpArrow -ScriptBlock { Search-HistorySubstring 1 }
Set-PSReadLineKeyHandler -Key DownArrow -ScriptBlock { Search-HistorySubstring -1 }

# Autosuggestions (zsh-autosuggestions: grey inline text, Right accepts) and
# syntax highlighting (F-Sy-H). In tmux this also needs allow-predictions on
# (tmux.conf), or psmux turns predictions off after this profile has run.
# Predictions error on redirected hosts, hence the check.
if ([Environment]::UserInteractive -and -not [Console]::IsOutputRedirected) {
    Set-PSReadLineOption -PredictionSource History -PredictionViewStyle InlineView
}
Set-PSReadLineOption -Colors @{
    Command          = 'Green'
    Parameter        = 'Cyan'
    String           = 'Yellow'
    Error            = 'Red'
    InlinePrediction = 'DarkGray'
}

# fzf-tab parity (Tab: fuzzy completion, Ctrl+T: insert path, Ctrl+R: history search)
Import-Module PSFzf
Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
Set-PSReadLineKeyHandler -Key Tab -ScriptBlock { Invoke-FzfTabCompletion }

# oh-my-zsh web-search parity (the engines worth having)
function Search-Web([string]$Url, [string[]]$Words) { Start-Process ($Url + [uri]::EscapeDataString($Words -join ' ')) }
function google { Search-Web 'https://www.google.com/search?q=' $args }
function ddg { Search-Web 'https://www.duckduckgo.com/?q=' $args }
function github { Search-Web 'https://github.com/search?q=' $args }
function youtube { Search-Web 'https://www.youtube.com/results?search_query=' $args }

Invoke-Expression (& starship init powershell)
