# Puts Microsoft's ConPTY beside herdr-core.exe: <Dest>\conpty\conpty.dll and
# <Dest>\conpty\x64\OpenConsole.exe. Windows' own ConPTY swallows the answers
# hc gives programs (7501, DA), so hc ships this one. Pinned and checked.
param([Parameter(Mandatory)][string]$Dest)
$ErrorActionPreference = "Stop"
$version = "1.25.261221001"
$url = "https://github.com/microsoft/terminal/releases/download/v1.25.3551.0/Microsoft.Windows.Console.ConPTY.$version.nupkg"
$sha = @{
    nupkg = "96fed34fb8bc8b48eca8b092ca5a11ea39235938ad92827490a108877dcff237"
    "runtimes/win-x64/native/conpty.dll" = "e8df1f6736d612ce87e98f297df525886cd2e084c63957fef9788c514e3b4eed"
    "build/native/runtimes/x64/OpenConsole.exe" = "2e5cc8d417a065b55815b5ad8e9ade134a7fe6f964025f4ca7a81f32fd67d952"
}
function Check($path, $want) {
    # .NET, not Get-FileHash: that one fails when PowerShell 7 starts 5.1.
    $stream = [IO.File]::OpenRead($path)
    try { $got = -join ([Security.Cryptography.SHA256]::Create().ComputeHash($stream) | ForEach-Object { $_.ToString("x2") }) } finally { $stream.Close() }
    if ($got -ne $want) { throw "$path`: sha256 $got, expected $want" }
}
$work = Join-Path ([IO.Path]::GetTempPath()) "hc-conpty-$version"
$zip = "$work.zip"
if (-not (Test-Path $zip)) {
    Invoke-WebRequest -UseBasicParsing $url -OutFile "$zip.part"
    Move-Item -Force "$zip.part" $zip
}
Check $zip $sha.nupkg
if (Test-Path $work) { Remove-Item -Recurse -Force $work }
Expand-Archive $zip $work
New-Item -ItemType Directory -Force "$Dest\conpty\x64" | Out-Null
foreach ($pair in @(("runtimes/win-x64/native/conpty.dll", "conpty\conpty.dll"), ("build/native/runtimes/x64/OpenConsole.exe", "conpty\x64\OpenConsole.exe"))) {
    Check (Join-Path $work $pair[0]) $sha[$pair[0]]
    Copy-Item -Force (Join-Path $work $pair[0]) (Join-Path $Dest $pair[1])
}
Remove-Item -Recurse -Force $work
"ConPTY $version in $Dest\conpty"
