# Move between tabs (windows) by group: Claude tabs, and the rest (nvim,
# shells). PowerShell port of bash/scripts/tmux/tab-group, bound in
# windows/tmux/tmux.conf.
#   tab-group.ps1 next|prev   next/previous tab in the current tab's group
#   tab-group.ps1 other       last-used tab of the other group; with no Claude
#                             tab yet, opens one in this pane's directory
param([string]$Mode)

$tmux = "C:\Users\dylan\scoop\shims\tmux.exe"
# Same Claude test as the tab colours in tmux.conf.
$g = '#{?#{||:#{@claude},#{m:*claude*,#{pane_current_command}}},claude,code}'

# Session from list-clients: display-message misreports it from run-shell
# on this tmux build (see sessionizer.ps1).
$s = & $tmux list-clients -F '#{session_name}' | Select-Object -First 1
$wins = & $tmux list-windows -t $s -F "#{window_index} #{window_active} #{window_last_flag} $g #{pane_current_path}" |
    ForEach-Object {
        $i, $active, $last, $grp, $path = $_ -split ' ', 5
        [pscustomobject]@{ I = $i; Active = $active -eq '1'; Last = $last -eq '1'; G = $grp; Path = $path }
    }
$cur = $wins | Where-Object Active | Select-Object -First 1
if (-not $cur) { exit 0 }

if ($Mode -eq 'other') {
    # The tab C-o last left that group from, else the last-used window, else
    # the first. (psmux has no #{session_stack} for a real recent-first list.)
    $other = if ($cur.G -eq 'claude') { 'code' } else { 'claude' }
    $back = & $tmux show-options -qv -t $s "@tab_group_$other"
    $target = $wins | Where-Object G -eq $other |
        Sort-Object -Stable { $_.I -ne $back }, { -not $_.Last } | Select-Object -First 1
    & $tmux set-option -t $s "@tab_group_$($cur.G)" $cur.I
    if ($target) {
        & $tmux select-window -t "${s}:$($target.I)"
    } elseif ($cur.G -eq 'code') {
        # Marked @claude in the same command list (Claude line from the
        # start), as on Linux.
        $pane = & $tmux new-window -P -F '#{pane_id}' -t "${s}:" -c $cur.Path ';' set-option -w '@claude' 1
        & $tmux send-keys -t $pane 'claude; exit' Enter   # tab closes with Claude
    }
} else {
    $same = @($wins | Where-Object G -eq $cur.G | ForEach-Object I)
    $pos = [array]::IndexOf($same, $cur.I)
    $step = if ($Mode -eq 'prev') { -1 } else { 1 }
    & $tmux select-window -t "${s}:$($same[($pos + $step + $same.Count) % $same.Count])"
}
