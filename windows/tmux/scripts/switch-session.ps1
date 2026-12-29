$tmux = "C:\Users\dylan\scoop\shims\tmux.exe"
$current = (& $tmux display-message -p '#S')
$selected = (& $tmux list-sessions -F '#S' | Where-Object { $_ -ne $current } | fzf)
if ($selected) {
    & $tmux switch-client -t $selected
}
