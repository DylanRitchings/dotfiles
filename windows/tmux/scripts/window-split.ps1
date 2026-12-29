$tmux = "C:\Users\dylan\scoop\shims\tmux.exe"
$paneCount = (& $tmux list-windows | Measure-Object -Line).Lines

if ($paneCount -eq 2) {
    $currentWindow = [int](& $tmux display-message -p '#I')
    $otherWindow = 1 - $currentWindow
    & $tmux join-pane -h -s ":$otherWindow"
    & $tmux bind-key -n C-t select-pane -R
} else {
    & $tmux break-pane
    & $tmux bind-key -n C-t run-shell '#{@PWSH} -NoLogo -NoProfile -File #{@SCRIPTS}/tab-group.ps1 next'
}
