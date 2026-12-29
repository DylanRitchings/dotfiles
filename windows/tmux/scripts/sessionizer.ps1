param([string]$Selected)

$ParentDirs = @("$HOME\notes")
$ChildDirs = @("$HOME\work\repos", "$HOME\dev\repos", "$HOME\dev\apps")

if (-not $Selected) {
    $candidates = @($ParentDirs | Where-Object { Test-Path $_ })
    foreach ($dir in $ChildDirs) {
        if (Test-Path $dir) {
            $candidates += Get-ChildItem -Path $dir -Directory | ForEach-Object { $_.FullName }
        }
    }
    $Selected = $candidates | & "C:\Users\dylan\scoop\shims\fzf.exe"
}

if (-not $Selected) { exit 0 }

$SelectedName = (Split-Path $Selected -Leaf) -replace '\.', '_'

$tmux = "C:\Users\dylan\scoop\shims\tmux.exe"
& $tmux has-session -t "=$SelectedName" 2>$null
if ($LASTEXITCODE -ne 0) {
    & $tmux new-session -ds $SelectedName -c $Selected
    & $tmux send-keys -t $SelectedName "nvim" Enter
    & $tmux new-window -t $SelectedName -c $Selected
    # Claude tab for the project (its own status line, C-o jumps to it).
    # Session-qualified target: each psmux session is its own server, so a bare
    # %id can hit another one. -p, not -w: window @options are server-wide.
    $ClaudeTab = & $tmux new-window -d -P -F '#{window_index}' -t "${SelectedName}:" -c $Selected
    & $tmux set-option -p -t "${SelectedName}:$ClaudeTab" '@claude' 1
    & $tmux send-keys -t "${SelectedName}:$ClaudeTab" "claude; exit" Enter   # tab closes with Claude

    # shortcut: new-session can return before the session is fully
    # registered server-side on this tmux build, making an immediate
    # switch-client silently miss it. Poll until has-session confirms it.
    for ($i = 0; $i -lt 20; $i++) {
        & $tmux has-session -t "=$SelectedName" 2>$null
        if ($LASTEXITCODE -eq 0) { break }
        Start-Sleep -Milliseconds 100
    }
}

# shortcut: switch-client with no -c targets the wrong/ambiguous client
# from inside a popup on this tmux build, and even with -c a single call
# can silently no-op or briefly flicker to the right session then revert.
# Target the client explicitly, verify via list-clients (display-message
# misreports the current session here), and require two consecutive
# confirmed reads before trusting it landed.
$ClientTty = (& $tmux list-clients -F '#{client_tty}' | Select-Object -First 1)
$Confirmed = 0
for ($i = 0; $i -lt 30 -and $Confirmed -lt 2; $i++) {
    & $tmux switch-client -c $ClientTty -t $SelectedName 2>$null
    Start-Sleep -Milliseconds 100
    $CurrentSession = (& $tmux list-clients -F '#{session_name}' | Select-Object -First 1)
    if ($CurrentSession -eq $SelectedName) { $Confirmed++ } else { $Confirmed = 0 }
}
