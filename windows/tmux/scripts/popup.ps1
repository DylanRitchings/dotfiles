param([Parameter(Mandatory)][string]$Script)

$tmux = "C:\Users\dylan\scoop\shims\tmux.exe"
$pwsh = "C:\Users\dylan\scoop\shims\pwsh.exe"
$scriptPath = Join-Path $PSScriptRoot $Script

& $tmux display-popup -E "$pwsh -NoLogo -NoProfile -File `"$scriptPath`""
