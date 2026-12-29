$tmux = "C:\Users\dylan\scoop\shims\tmux.exe"
$name = Read-Host "Session name"
if ($name) {
    & $tmux new-session -d -s $name
    & $tmux switch-client -t $name
}
